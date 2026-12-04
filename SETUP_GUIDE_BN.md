# Work Order Suite — Supabase Setup Guide (বাংলা)

এই সংস্করণে আগের Yellow/Gold interface, Manager Portal এবং Worker Portal রাখা হয়েছে। Browser-এর IndexedDB database বাদ দিয়ে Supabase PostgreSQL-এ shared online data রাখা হয়েছে। Firebase, Firestore, Google Sheets বা Google Apps Script ব্যবহার করা হয়নি।

> **গুরুত্বপূর্ণ:** Supabase Project URL এবং publishable key না বসানো পর্যন্ত Login/Database কাজ করবে না। `js/config.js`-এ শুধু publishable/anon key বসাবে। `service_role`, secret key বা database password কখনো HTML/JavaScript/GitHub-এ দেবে না।

## 0. পুরোনো Local Data Backup (আগে করো)

যদি পুরোনো GitHub Version-এ Excel Upload করে থাকো:

1. নতুন Code GitHub-এ Upload করার আগে পুরোনো Manager Portal খুলে Login করো।
2. `Excel Import & Backup` বা আগের Version-এর `Full Local Backup` থেকে JSON backup Download করো।
3. JSON ফাইলটি Computer-এর নিরাপদ Folder-এ রাখো; GitHub Repository-তে Upload করবে না।
4. Supabase Version চালু হওয়ার পর Manager Login করে `Excel Import & Backup → Restore Backup` থেকে JSON Restore করতে পারবে।
5. পুরোনো JSON না থাকলে আসল `.xlsx`/`.csv` Workbook নতুন করে Import করতে পারবে।

পুরোনো Data backup না নিয়ে নতুন app-এ switch কোরো না।

## 1. Free Supabase Project তৈরি

1. https://supabase.com/dashboard খোলো এবং Sign in করো।
2. `New project` নির্বাচন করো।
3. Organization নির্বাচন/তৈরি করো।
4. Project Name দাও, যেমন `Celebrity-Work-Order`।
5. Database password শক্তিশালী দাও এবং Password Manager/নিরাপদ জায়গায় রাখো। এই Password app-এর মধ্যে লাগবে না।
6. Region হিসেবে তোমার কাছাকাছি Region নির্বাচন করো (যেমন India region পাওয়া গেলে সেটি)।
7. Plan: `Free` নির্বাচন করে Project তৈরি করো। Provisioning শেষ হওয়া পর্যন্ত অপেক্ষা করো।

বর্তমান Free Plan-এ 500 MB Database quota রয়েছে; 10 MB data রাখার জন্য এটি যথেষ্ট হওয়ার কথা, তবে row/index/backup growth-ও quota-তে গণনা হয়। Free project এক সপ্তাহ যথেষ্ট activity না পেলে pause হতে পারে এবং Free Plan-এ automatic database backup নেই। তাই নিয়মিত app থেকে JSON Backup Download করে নিরাপদে রাখবে।

## 2. Database Tables ও Security তৈরি

1. Supabase Project-এ `SQL Editor` খোলো।
2. `New query` নির্বাচন করো।
3. এই Project-এর `supabase/schema.sql` ফাইল খোলো।
4. সম্পূর্ণ SQL Copy করে Supabase SQL Editor-এ Paste করো।
5. `Run` ক্লিক করো।
6. Query-এর শেষে পাঁচটি table-এর তালিকা আসবে: `profiles`, `work_orders`, `worker_work_orders`, `maintenance_expenses`, `worker_updates`। `rowsecurity` কলামে প্রতিটি `true` হওয়া উচিত।

**এই SQL-এ কী তৈরি হয়:**

- `profiles`: কোন Login Manager আর কোনটি Worker তা নির্ধারণ করে।
- `work_orders`: সম্পূর্ণ Excel Record; শুধু Manager পড়তে/লিখতে পারে।
- `worker_work_orders`: Worker Portal-এর জন্য সীমিত/প্রয়োজনীয় Work Order তথ্য।
- `maintenance_expenses`: Manager-এর অতিরিক্ত Maintenance Expense Register।
- `worker_updates`: Worker-এর Progress / Issue Note; Manager সব দেখতে পারে।

## 3. Manager ও Worker Login Account তৈরি

Public registration ব্যবহার করা হচ্ছে না। প্রতিটি User Admin Supabase Dashboard থেকে তৈরি করবে।

1. `Authentication → Users` খোলো।
2. `Add user` / `Create user` ক্লিক করো।
3. Manager-এর Email ও শক্তিশালী Password দিয়ে Account তৈরি করো। Dashboard-এ `Auto Confirm User` অপশন থাকলে Enable/Confirm করে দাও।
4. তৈরি হওয়া Manager User-এর UUID কপি করো।
5. একইভাবে প্রতিটি Worker-এর আলাদা Email/Password Account তৈরি করো এবং UUID কপি করো।
6. `SQL Editor → New query` খুলে নিচের SQL নিজের UUID ও নাম দিয়ে পরিবর্তন করে Run করো:

```sql
insert into public.profiles (user_id, role, display_name)
values
  ('PASTE-MANAGER-UUID-HERE', 'manager', 'Maintenance Manager'),
  ('PASTE-WORKER-UUID-HERE', 'worker', 'Worker One');
```

আরও Worker হলে আরও row যোগ করো:

```sql
insert into public.profiles (user_id, role, display_name)
values ('ANOTHER-WORKER-UUID-HERE', 'worker', 'Worker Two');
```

একটি Account-কে `manager` এবং অন্য Account-গুলোকে `worker` Role দেবে। Worker-কে কখনো `manager` Role দেবে না। Role ভুল হলে সংশ্লিষ্ট Portal Login প্রত্যাখ্যান করবে।

## 4. Frontend Config বসাও

1. Supabase Project-এর `Project Settings → API Keys` খোলো (Dashboard layout অনুযায়ী API/Data API section-এও থাকতে পারে)।
2. Project URL কপি করো — উদাহরণ: `https://abcdefgh.supabase.co`।
3. `publishable key` (`sb_publishable_...`) কপি করো। পুরোনো Dashboard হলে public `anon` key ব্যবহার করা যায়।
4. Project Folder-এর `js/config.js` ফাইল খোলো।
5. Placeholder-এর জায়গায় নিজের URL ও key বসাও:

```js
window.WORK_ORDER_CONFIG = {
  SUPABASE_URL: "https://YOUR_PROJECT_REF.supabase.co",
  SUPABASE_PUBLIC_KEY: "YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY"
};
```

কেবল public publishable/anon key Frontend-এ থাকবে। **কখনোই `service_role` key, secret key বা Database Password এখানে বসাবে না।** RLS policy-ই Database Access নিয়ন্ত্রণ করে।

## 5. GitHub Repository-তে Project Replace/Upload

পুরোনো app backup করার পরে:

1. এই ZIP Extract করো।
2. Extract করা Project Folder-এর ভিতরের সব Files/Folders Repository-এর Root-এ Upload করো। বাইরের Folder-টি আলাদা করে Nest করবে না।
3. GitHub-এর `Upload files` ব্যবহার করলে overwrite confirmation এলে এই নতুন Version-এর ফাইলগুলো Commit করো।
4. আগের Firebase/IndexedDB ভিত্তিক `js/app.js`, `manager.html`, `worker.html` যেন নতুন ফাইল দিয়ে Replace হয়, তা নিশ্চিত করো।
5. এই Folder Structure ঠিক রাখতে হবে:

```text
index.html
manager.html
worker.html
css/style.css
js/app.js
js/config.js
js/xlsx-lite.js
supabase/schema.sql
```

6. Repository → `Settings → Pages` → Source `Deploy from a branch`, Branch `main`, Folder `/(root)` → `Save`।
7. `Actions` Tab-এ `pages build and deployment` Green Check হওয়া পর্যন্ত দেখো।

## 6. প্রথম Login ও Data Restore

- Manager: `https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/manager.html`
- Worker: `https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/worker.html`

Manager Email/Password দিয়ে Manager Portal-এ Login করো। তারপর:

1. আগের Local JSON Backup থাকলে `Excel Import & Backup → Restore Backup` দিয়ে Restore করো।
2. নাহলে `Import Work Order Excel` থেকে `.xlsx` বা `.csv` Upload করো।
3. Upload শেষে Dashboard-এ Total Work Orders, Planned Cost, Actual Cost, TECO, Backlog ইত্যাদি যাচাই করো।
4. অন্য Computer-এ Worker Portal খোলো এবং Supabase-এ তৈরি Worker Email/Password দিয়ে Login করো।
5. একটি Work Order Number / Notification Number Search করো।
6. Worker থেকে একটি Test Progress Update দাও। Manager Portal-এ সংশ্লিষ্ট Work Order Detail খুলে Update History দেখো।

## 7. Cost & Period Logic

- `Total planned costs` থেকে SAP Planned Cost যোগ হয়।
- `Total actual costs` থেকে SAP Actual Cost যোগ হয়।
- Manager-এর Cost Register-এ যোগ করা Expense `maintenance_expenses` table-এ আলাদা থাকে।
- Combined Tracked Cost = SAP Actual Cost + Additional Expense। একই খরচ SAP Actual Cost-এ থাকলে সেটি আবার Additional Expense হিসেবে যোগ করবে না।
- Work Order-এর period নির্ধারণে `Scheduled start` ব্যবহার হয়; না থাকলে `Basic start date`, তারপর `Created On`। Additional Expense-এর period `Expense Date` দিয়ে নির্ধারণ হয়।
- Weekly calculation Monday-based calendar week, মাসের ভেতরে Week 1–6 হিসেবে হয়।

## 8. Data কোথায় থাকবে ও নিরাপত্তা

- সব Work Order, additional expense ও worker update Supabase PostgreSQL-এ থাকবে। একই Supabase Project-এ সব Computer/Browser-এর Manager ও Worker Portal একই online dataset ব্যবহার করবে।
- Realtime publication চালু করা হয়েছে; Manager ও Worker Portal পরিবর্তনের notification পেয়ে data refresh করবে।
- RLS (Row Level Security) সব public table-এ enabled। Manager-only full Work Order / expense data Worker Role থেকে পড়া যাবে না; Worker শুধু Worker projection পড়তে পারে এবং নিজের পরিচয়ে update জমা দেয়।
- GitHub Repository-তে Excel workbook, JSON backup, company-sensitive information, passwords বা secret key upload করবে না।
- Supabase Free Plan-এ automatic backup নেই; app-এর `Download Backup` নিয়মিত ব্যবহার করবে। Free project inactivity-তে pause হতে পারে।
- এই package code-এ syntax checks করা হয়েছে, কিন্তু তোমার Supabase account-এ সংযোগ, SQL execution ও cross-device end-to-end operation তোমার Project URL/key ও accounts বসানোর পরেই পরীক্ষা করা সম্ভব।

## Troubleshooting

- `Supabase is not configured`: `js/config.js`-এ Project URL ও Publishable/anon key ঠিকমতো বসাও।
- `Invalid login credentials`: Auth Users-এ Email/Password যাচাই করো।
- `no role profile`: Auth user-এর UUID `public.profiles`-এ সঠিক Role দিয়ে Insert করো।
- `permission denied` / `403`: `supabase/schema.sql` সম্পূর্ণ Run হয়েছে কি না, profiles row এবং RLS policies পরীক্ষা করো।
- Realtime update না এলে SQL publication setup সম্পন্ন হয়েছে কি না দেখো; একবার Refresh করো।
- Excel Import-এ error হলে legacy `.xls`-কে Excel থেকে `.xlsx` বা `.csv` করে Save করো।
