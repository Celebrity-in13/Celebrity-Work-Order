# Deployment checklist

- [ ] Create Supabase Free project
- [ ] Run `supabase/schema.sql` completely
- [ ] Confirm five tables have RLS enabled
- [ ] Create Manager user in Authentication
- [ ] Insert Manager UUID into `public.profiles` with role `manager`
- [ ] Create Worker user(s) in Authentication
- [ ] Insert each Worker UUID into `public.profiles` with role `worker`
- [ ] Add Project URL and publishable/anon key to `js/config.js`
- [ ] Never put the service-role/secret key in frontend files
- [ ] Upload the complete folder structure to GitHub repository root
- [ ] Enable GitHub Pages from `main` / `root`
- [ ] Test Manager login, Excel import, Manager dashboard
- [ ] Test Worker login, Work Order search, progress update
- [ ] Confirm a Worker update appears in Manager detail history
- [ ] Download a Full Database Backup and store it securely
