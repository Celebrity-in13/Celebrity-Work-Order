# Maintenance Work Order Suite — GitHub Pages Edition

A two-portal static Work Order Tracking application built from the supplied `S-Work-Celebrity.html` project concept. It includes a Manager Portal and a Worker Portal, SAP Excel import, dashboard analytics, planned/actual cost summaries, Year/Month/Week filters, TECO/CNF/REL/CRTD status tracking, backlog review, follow-up records, additional expense logging, CSV exports, JSON backup and Worker Data Package export/import.

## Important architecture and security limitations

This is a **GitHub Pages + browser IndexedDB** edition. It contains no Firebase, Firestore, Google Sheets, Google Apps Script, server, or hosted database.

- GitHub Pages hosts the HTML, CSS and JavaScript files only.
- Work order rows, follow-up edits, worker updates, and expense entries are stored in IndexedDB in the browser where the project is opened.
- Manager and Worker pages share the same IndexedDB when opened on the same browser profile and the same GitHub Pages site origin.
- A different computer/browser has a different local database. Use **Worker Data Package** export in Manager Portal and import the resulting JSON in the Worker Portal on the other computer. Repeat the export/import after each update that must be shared.
- Full backups and worker packages are downloaded to the device. The app does **not** upload or commit operational data into GitHub.
- The PIN screen is a local convenience lock only. It is not server authentication and does not protect the data from someone who can inspect browser storage or the JavaScript. Anyone can read/modify client-side code and bypass a client-side login.
- GitHub Free Pages sites are generally published from public repositories. Do not put actual confidential workbooks, employee information, credentials, or exported JSON data into a public repository. Do not use this edition as a secure production system for confidential business records.

GitHub Pages is a static hosting service and does not run server-side PHP, Python, or Node.js request handlers. See the official GitHub documentation:
- https://docs.github.com/en/pages/getting-started-with-github-pages/what-is-github-pages
- https://docs.github.com/en/pages/getting-started-with-github-pages/creating-a-github-pages-site
- https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits

## Project structure

```text
workorder-github-project/
├── index.html              # Portal selector
├── manager.html            # Manager Portal
├── worker.html             # Worker Portal
├── css/
│   └── style.css           # Yellow/gold responsive design
├── js/
│   ├── app.js              # IndexedDB, authentication UI, tracking and analytics
│   └── xlsx-lite.js        # Self-contained XLSX / CSV parser
├── .nojekyll
├── .gitignore
├── sample-workorders.csv   # Sample import template (not real data)
└── README.md
```

## Deploy to GitHub Pages

1. Create a new GitHub repository, for example `work-order-suite`.
2. Upload the **contents** of this folder. Keep the folder names (`css` and `js`) and file paths unchanged. `index.html` must remain in the repository root.
3. Commit the files. Do not upload your real SAP Excel workbook, JSON backup, Worker Data Package, passwords, tokens, or company data.
4. Open repository **Settings → Pages**.
5. Under **Build and deployment**, select **Deploy from a branch**.
6. Select branch **main** and folder **/(root)**, then click **Save**.
7. Wait for the Pages deployment to complete. Open the published URL shown on the Pages settings page.
8. Open the published site first, choose **Manager Portal**, and create the local Manager PIN and Worker PIN for that browser.
9. Sign in to Manager Portal and import your SAP `.xlsx` or `.csv` file. The first worksheet is read; the header row must include an `Order` column.
10. Open **Worker Portal** in another tab on the same browser profile. It will read the same local IndexedDB database.

The project will normally be available at:

```text
https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/
```

## Using on a second computer

1. On the Manager computer, open **Manager Portal → Excel Import & Backup → Worker Data Package → Export Worker Package**.
2. Transfer the downloaded `Worker_Work_Order_Data_Package.json` securely by your organization's approved method. Do not commit it to GitHub.
3. On the second computer, open the same GitHub Pages site and Manager Portal once to create local PINs for that browser.
4. Open Worker Portal and import the Worker Data Package.
5. Export and import a fresh package whenever the worker computer needs the latest dataset. This is a manual snapshot process, not live synchronization.

## Excel import requirements

- Supported: `.xlsx` and `.csv`.
- Legacy `.xls` is not supported. Open it in Excel and use **Save As → Excel Workbook (.xlsx)** or CSV.
- The first worksheet is imported.
- The unique record key is `Order` (SAP export header).
- Matching Order numbers are updated; manager follow-up fields already saved locally are retained.
- Common columns used by analytics include `System status`, `Scheduled start`, `Scheduled finish`, `Total planned costs`, and `Total actual costs`.

## Cost calculation

- **Planned Maintenance Cost** = sum of `Total planned costs` for records in the selected period.
- **Actual Maintenance Cost** = sum of `Total actual costs` for records in the selected period.
- **Additional Logged Expenses** = sum of manual Cost Register entries by their Expense Date.
- **Combined Tracked Cost** = SAP Actual Maintenance Cost + Additional Logged Expenses.

Check your SAP cost semantics before using Combined Tracked Cost: if manual entries are already included in SAP actual cost, adding them again would double-count them.

## Date filters

The global Year, Month and Week selectors affect dashboard KPIs, yearly/monthly/weekly reports, work order list, backlog and cost summaries. Week numbering is Monday-first and is calculated as Week 1–6 within the selected calendar month.

## Local development / testing

For browser testing, serve the folder from a local web server (for example VS Code Live Server). Do not open `manager.html` directly as a `file://` URL. IndexedDB data created on localhost is separate from data on the deployed GitHub Pages origin; import the workbook again after deployment.

## Sample data

Use `sample-workorders.csv` to test the import flow. Replace it with your real workbook only inside the app after deploying, and keep the source workbook outside the public GitHub repository.

## Manual worker-to-manager update handoff

Worker progress notes entered from another computer remain in that browser's local database. In Worker Portal, click **Export My Updates** to download `Worker_Progress_Updates.json`. Transfer it securely to the Manager computer, then in Manager Portal open **Excel Import & Backup → Import Worker Updates**. Updates will appear in the Work Order detail panel and dataset information. This is a manual transfer, not a live connection.
