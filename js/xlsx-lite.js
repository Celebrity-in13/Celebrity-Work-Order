/* Minimal dependency-free XLSX/CSV reader for modern browsers.
   Supports normal .xlsx workbooks using ZIP STORE/DEFLATE and the first worksheet.
   Legacy binary .xls files are not supported; save those as .xlsx first. */
(function () {
  'use strict';
  const decoder = new TextDecoder('utf-8');
  function csvRows(text) {
    const rows=[]; let row=[], cell='', quoted=false;
    for(let i=0;i<text.length;i++){
      const ch=text[i];
      if(quoted){ if(ch==='"'&&text[i+1]==='"'){cell+='"';i++;} else if(ch==='"') quoted=false; else cell+=ch; }
      else if(ch==='"') quoted=true;
      else if(ch===','){row.push(cell);cell='';}
      else if(ch==='\n'){row.push(cell.replace(/\r$/,''));rows.push(row);row=[];cell='';}
      else cell+=ch;
    }
    if(cell.length||row.length){row.push(cell.replace(/\r$/,''));rows.push(row);}
    return rows;
  }
  function columnIndex(ref){let s=(ref.match(/^[A-Z]+/i)||['A'])[0].toUpperCase(),n=0;for(const c of s)n=n*26+c.charCodeAt(0)-64;return n-1;}
  async function inflateRaw(bytes){
    if(typeof DecompressionStream==='undefined') throw new Error('This browser cannot decompress XLSX files. Use a recent Chrome or Edge version, or import a CSV export.');
    const stream=new Blob([bytes]).stream().pipeThrough(new DecompressionStream('deflate-raw'));
    return new Uint8Array(await new Response(stream).arrayBuffer());
  }
  function locateEOCD(view){for(let p=view.byteLength-22;p>=Math.max(0,view.byteLength-65557);p--){if(view.getUint32(p,true)===0x06054b50)return p;}throw new Error('Invalid XLSX ZIP container.');}
  async function unzipEntries(buffer){
    const view=new DataView(buffer),end=locateEOCD(view),count=view.getUint16(end+10,true),centralOffset=view.getUint32(end+16,true),out=new Map();let p=centralOffset;
    for(let i=0;i<count;i++){
      if(view.getUint32(p,true)!==0x02014b50) throw new Error('Invalid XLSX directory entry.');
      const method=view.getUint16(p+10,true),compressed=view.getUint32(p+20,true),nameLen=view.getUint16(p+28,true),extraLen=view.getUint16(p+30,true),commentLen=view.getUint16(p+32,true),localOffset=view.getUint32(p+42,true);
      const name=decoder.decode(new Uint8Array(buffer,p+46,nameLen));
      const lp=localOffset,localName=view.getUint16(lp+26,true),localExtra=view.getUint16(lp+28,true),start=lp+30+localName+localExtra;
      const compressedBytes=new Uint8Array(buffer,start,compressed);
      let content;
      if(method===0)content=compressedBytes;
      else if(method===8)content=await inflateRaw(compressedBytes);
      else throw new Error('Unsupported XLSX ZIP compression method: '+method);
      out.set(name,decoder.decode(content));
      p+=46+nameLen+extraLen+commentLen;
    }
    return out;
  }
  function xml(text){const doc=new DOMParser().parseFromString(text,'application/xml');if(doc.querySelector('parsererror'))throw new Error('Could not read workbook XML.');return doc;}
  function dateSerial(value){const d=new Date(Date.UTC(1899,11,30)+Number(value)*86400000);return `${d.getUTCFullYear()}-${String(d.getUTCMonth()+1).padStart(2,'0')}-${String(d.getUTCDate()).padStart(2,'0')}`;}
  async function xlsxRows(buffer){
    const files=await unzipEntries(buffer);
    const workbook=files.get('xl/workbook.xml');if(!workbook)throw new Error('Workbook file not found inside XLSX.');
    const wb=xml(workbook),sheet=wb.getElementsByTagName('sheet')[0];if(!sheet)throw new Error('No worksheet found in workbook.');
    const rid=sheet.getAttribute('r:id');
    const relsText=files.get('xl/_rels/workbook.xml.rels');let target='worksheets/sheet1.xml';
    if(relsText&&rid){const rels=xml(relsText);for(const r of rels.getElementsByTagName('Relationship'))if(r.getAttribute('Id')===rid){target=r.getAttribute('Target');break;}}
    const sheetPath=target.startsWith('/')?target.slice(1):target.startsWith('xl/')?target:'xl/'+target.replace(/^\.\//,'');
    const sheetText=files.get(sheetPath);if(!sheetText)throw new Error('First worksheet XML was not found: '+sheetPath);
    const shared=[];if(files.has('xl/sharedStrings.xml')){const ss=xml(files.get('xl/sharedStrings.xml'));for(const si of ss.getElementsByTagName('si'))shared.push(Array.from(si.getElementsByTagName('t')).map(t=>t.textContent).join(''));}
    const doc=xml(sheetText),rows=[];
    for(const rowEl of doc.getElementsByTagName('row')){
      const row=[];
      for(const c of rowEl.children){if(c.localName!=='c')continue;const idx=columnIndex(c.getAttribute('r')||'A1');while(row.length<=idx)row.push('');const type=c.getAttribute('t');const v=c.getElementsByTagName('v')[0];let value=v?v.textContent:'';
        if(type==='s')value=shared[Number(value)]??'';
        else if(type==='inlineStr')value=Array.from(c.getElementsByTagName('t')).map(t=>t.textContent).join('');
        row[idx]=value;
      }
      rows.push(row);
    }
    if(!rows.length)throw new Error('The first worksheet is empty.');
    const headers=rows.shift().map(h=>String(h??'').trim());
    return rows.filter(r=>r.some(v=>String(v??'').trim()!=='' )).map(r=>{const obj={};headers.forEach((h,i)=>{if(!h)return;let v=r[i]??'';if(/date|start|finish|created/i.test(h)&&typeof v==='string'&&/^\d+(\.\d+)?$/.test(v)&&Number(v)>20000&&Number(v)<80000)v=dateSerial(v);obj[h]=v;});return obj;});
  }
  async function readFile(file){
    const name=file.name.toLowerCase();
    if(name.endsWith('.csv')){const text=await file.text();const rows=csvRows(text);if(!rows.length)throw new Error('CSV file is empty.');const headers=rows.shift().map(h=>String(h??'').trim());return rows.filter(r=>r.some(v=>String(v??'').trim())).map(r=>{const o={};headers.forEach((h,i)=>{if(h)o[h]=r[i]??'';});return o;});}
    if(name.endsWith('.xls'))throw new Error('Legacy .xls is not supported by this self-contained edition. Open it in Excel and Save As .xlsx or .csv.');
    if(!name.endsWith('.xlsx'))throw new Error('Please choose an .xlsx or .csv file.');
    return xlsxRows(await file.arrayBuffer());
  }
  window.WorkOrderFileReader={readFile,csvRows};
})();
