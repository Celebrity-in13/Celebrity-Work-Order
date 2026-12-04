# Work Order Management Suite — GitHub Pages + Supabase

This package keeps the existing yellow/gold interface and two-portal structure while moving operational data from browser-only IndexedDB into a shared Supabase PostgreSQL database.

## বাংলা Setup Guide

For step-by-step setup in Bengali, read [`SETUP_GUIDE_BN.md`](SETUP_GUIDE_BN.md).

## What is included

- `index.html` — portal selection page
- `manager.html` — Manager Dashboard, analytics, Work Order Register, backlog, cost register, Excel import, backup/restore and settings
- `worker.html` — Worker login, shared Work Order search and online progress/issue updates
- `css/style.css` — original yellow/gold interface styles
- `js/app.js` — Supabase Auth, database operations, Realtime synchronization and dashboard logic
- `js/config.js` — Supabase Project URL and publishable/anon key placeholders
- `js/xlsx-lite.js` — local XLSX/CSV reader
- `supabase/schema.sql` — PostgreSQL tables, indexes, RLS policies, role helpers and Realtime publication setup
- `SETUP_GUIDE_BN.md` — complete Bengali setup, account creation, migration and GitHub deployment guide

## 1. Create your free Supabase project

1. Open https://supabase.com/dashboard and create a project on the Free plan.
2. Choose a strong database password and keep it private.
3. Wait for the project to finish provisioning.
4. Open **SQL Editor → New query**.
5. Open `supabase/schema.sql`, copy the entire file, paste it into the SQL Editor and click **Run**.
6. The final query returns the five expected public tables. Confirm all five show `rowsecurity = true`.

The project uses these tables:

- `profiles` — maps Supabase Auth accounts to `manager` or `worker` roles
- `work_orders` — full Excel records, Manager-only
- `worker_work_orders` — Worker-safe fields for shared search
- `maintenance_expenses` — Manager-only additional expense ledger
- `worker_updates` — Worker-submitted progress/issue notes; Manager can review all

## 2. Create Manager and Worker login accounts

Public self-registration is not used. Create each user yourself in Supabase:

1. In **Authentication settings**, disable public sign-ups / new user registration.
2. Open **Authentication → Users → Add user**.
3. Create the Manager account with the Manager email and a strong password. Confirm/auto-confirm the email if the dashboard offers that option.
4. Copy the user's UUID from the Users table.
5. Repeat for each Worker account.
6. Open **SQL Editor → New query** and run SQL like this, replacing the UUIDs and names:

```sql
insert into public.profiles (user_id, role, display_name)
values
  ('MANAGER-USER-UUID-HERE', 'manager', 'Maintenance Manager'),
  ('WORKER-USER-UUID-HERE', 'worker', 'Worker One');
```

For additional workers, add another row with the new user UUID and `worker` role. Do not give a Worker the `manager` role. The app checks the profile role at login, and Row Level Security enforces permissions in PostgreSQL.

## 3. Configure the frontend (publishable key only)

1. In Supabase open **Project Settings → API Keys** (in some dashboards this is under **Connect** or **Data API**).
2. Copy the Project URL (looks like `https://PROJECT_REF.supabase.co`).
3. Copy the **publishable key** (`sb_publishable_...`) or legacy `anon` / public key.
4. Open this project's `js/config.js` and replace the two placeholders:

```js
window.WORK_ORDER_CONFIG = {
  SUPABASE_URL: "https://YOUR_PROJECT_REF.supabase.co",
  SUPABASE_PUBLIC_KEY: "YOUR_SUPABASE_PUBLISHABLE_OR_ANON_KEY"
};
```

The publishable/anon key is designed for browser use when RLS is configured. **Never use or publish `service_role`, secret, or database password credentials in `config.js`, HTML, JavaScript, or GitHub.**

## 4. Publish on GitHub Pages

1. Keep the full project directory structure intact. Do not upload just the HTML files.
2. Commit the complete contents to the root of your GitHub repository.
3. Confirm these paths exist in the repository:
   - `index.html`
   - `manager.html`
   - `worker.html`
   - `css/style.css`
   - `js/app.js`
   - `js/config.js`
   - `js/xlsx-lite.js`
   - `supabase/schema.sql`
4. In **Repository → Settings → Pages**, select **Deploy from a branch**, branch `main`, folder `/(root)`, then Save.
5. After the Pages workflow succeeds, open your site URL.

## 5. Migrate existing local data (if you already imported a workbook in the old version)

Before replacing the old local-only JavaScript on GitHub, open the old Manager portal and use its **Full Local Backup** download button. After deploying this Supabase version and signing in as Manager, use **Excel Import & Backup → Restore Backup** to upload that JSON file. The app will insert the old work orders, expenses and worker notes into the new shared Supabase tables. If you still have the original Excel workbook, you can instead upload it again through the new online Excel import.

## 6. Sign in and test

- Manager portal: `https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/manager.html`
- Worker portal: `https://YOUR-USERNAME.github.io/YOUR-REPOSITORY/worker.html`

Sign in using the email/password accounts created in Supabase Auth. A Manager account can upload `.xlsx` or `.csv`; the app merges records using the Excel `Order` value as the unique key. It writes the full record to `work_orders` and the limited Worker-safe projection to `worker_work_orders`.

Workers sign in from the Worker Portal, search by exact Work Order or Notification Number, and submit progress/issue notes. Those notes are stored in `worker_updates` and appear in the Manager's Work Order detail history. The Manager and Worker portals listen for Supabase Realtime database events and refresh the shared data.

## 7. Cost calculation logic

- SAP Planned Cost = sum of Excel `Total planned costs`
- SAP Actual Cost = sum of Excel `Total actual costs`
- Additional Logged Expenses = sum of `maintenance_expenses.amount`
- Combined Tracked Cost = SAP Actual Cost + Additional Logged Expenses

Do not double-count expenses that are already included in SAP actual cost.

Period selection uses the Work Order's `Scheduled start` (fallback: `Basic start date`, then `Created On`) and expense date for manually logged expenses. Weeks are Monday-based calendar weeks within each month.

## 8. Security, limits and backups

- RLS is enabled on all exposed tables. Anonymous visitors receive no operational data access.
- `work_orders` and `maintenance_expenses` are Manager-only. Workers can read only the Worker-safe projection and submit updates under their own authenticated identity.
- Manager and Worker portal access is role-checked using the `profiles` table.
- The browser contains only the public publishable/anon key. RLS is the security boundary; never expose a service-role key.
- Use HTTPS (GitHub Pages provides it). Add your deployed Pages URL to Supabase Auth URL Configuration if you later add password-reset or email-link flows.
- Supabase Free includes a 500 MB database quota and may pause a low-activity Free project after a week. Free projects do not include automatic database backups. Regularly download the app's Full Database Backup and store it securely. Check current plan limits before relying on it for office operations.
- Keep all real company data private. Public GitHub repositories expose source code and any file committed into them; do not commit Excel exports, JSON backups, passwords, user lists or confidential records.
- Free tier is appropriate for small/testing workloads but comes with no service-level guarantee. Validate your organization's IT/security requirements before using live maintenance records.

## Troubleshooting

- **Missing Supabase configuration:** edit `js/config.js` and check URL/key spelling.
- **Invalid login:** check the Auth user email/password and whether the email is confirmed.
- **Account has no role profile:** insert the user's UUID into `public.profiles` with role `manager` or `worker`.
- **Permission denied / 403:** re-run `supabase/schema.sql` in SQL Editor; verify RLS, grants and the user's `profiles` role.
- **Realtime not updating:** verify the SQL migration enabled the tables in `supabase_realtime`; refresh once; ensure the user is authenticated.
- **XLSX import error:** save legacy `.xls` files as `.xlsx` or `.csv` in Excel. The built-in reader supports `.xlsx` and `.csv`.

This is a static frontend connected directly to Supabase using the publishable key and strict database RLS. It does not use Firebase, Google Sheets, Google Apps Script, or a GitHub-stored database.
