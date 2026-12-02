# GSO Custodian Inventory System

Inventory management system for the General Services Office (ICS & PAR tracking) backed by **Supabase Auth**, **Postgres with Row Level Security (RLS)**, and **Vercel Serverless Functions**.

---

## Easy VS Code + GitHub Setup Guide (Copy & Paste)

Follow these steps if you own the GitHub repository and want to edit code in **VS Code** and push updates so **Vercel automatically updates the live website**.

### Step 1: Make sure Git & VS Code are installed
1. Install [VS Code](https://code.visualstudio.com/) and [Git](https://git-scm.com/downloads) (keep default options during install).
2. *(Optional, recommended)* Install [GitHub CLI (`gh`)](https://cli.github.com/) for easy terminal login.

### Step 2: Clone the repository & open it in VS Code
Open **Command Prompt / PowerShell** (or VS Code Terminal via **Terminal → New Terminal**), then copy and paste:

```powershell
cd Desktop
git clone https://github.com/GSOjustine/gso.git
cd gso
code .
```

> If `code .` does not open VS Code automatically, open VS Code manually and click **File → Open Folder…** → select the `gso` folder on your Desktop.

### Step 3: Connect your GitHub account in VS Code Terminal
Inside VS Code, open the terminal (**`` Ctrl + ` ``** or **Terminal → New Terminal**) and run:

1. **Set your Git author name and email** (use your GitHub name and GitHub email):
   ```powershell
   git config --global user.name "GSOjustine"
   git config --global user.email "your-github-email@gmail.com"
   ```

2. **Connect your GitHub account for pushing & pulling:**
   - **Option A (Easiest with GitHub CLI):**
     ```powershell
     gh auth login
     ```
     Choose: `GitHub.com` → `HTTPS` → `Yes` (Authenticate Git with your GitHub credentials) → `Login with a web browser`, then press Enter and authorize in your browser.
     Next, link Git to use that login:
     ```powershell
     gh auth setup-git
     ```
   - **Option B (Without `gh` CLI):**
     Just run `git push` in Step 5 below — Windows **Git Credential Manager** will pop up a browser window asking you to sign in to your GitHub account (`GSOjustine`).

3. **Verify the repository connection:**
   ```powershell
   git remote -v
   ```
   You should see:
   ```text
   origin  https://github.com/GSOjustine/gso.git (fetch)
   origin  https://github.com/GSOjustine/gso.git (push)
   ```
   *(If `origin` is missing or points somewhere else, fix it with:)*
   ```powershell
   git remote set-url origin https://github.com/GSOjustine/gso.git
   ```

4. **Install project dependencies (one-time per computer):**
   ```powershell
   npm install
   ```

---

## Daily Workflow: Pull, Edit, Commit & Push (Auto-Updates Vercel)

Because your GitHub repository is connected to **Vercel**, every time you push to `main`, **Vercel automatically rebuilds and updates your live website**.

1. **Before making edits, pull the latest changes:**
   ```powershell
   git pull origin main
   ```

2. **Edit your files in VS Code** and save (`Ctrl + S`).

3. **Commit and push your changes to update the live site:**
   ```powershell
   git add .
   git commit -m "Describe what you changed"
   git push origin main
   ```

Wait ~20–30 seconds and refresh your Vercel URL to see your changes live.

*(Never commit `.env`! It is already ignored in `.gitignore` so your keys stay safe.)*

---

## Backend Setup (Supabase & Vercel)

### 1. Supabase Database & Auth
1. Open your Supabase project **SQL Editor** and run the migrations in order:
   - [`supabase/migrations/001_initial_schema.sql`](supabase/migrations/001_initial_schema.sql)
   - [`supabase/migrations/002_auto_renumber_doc_no.sql`](supabase/migrations/002_auto_renumber_doc_no.sql)
   - [`supabase/migrations/003_allow_user_delete.sql`](supabase/migrations/003_allow_user_delete.sql)
   - [`supabase/migrations/004_add_ics_custodian_fields.sql`](supabase/migrations/004_add_ics_custodian_fields.sql)
   - [`supabase/migrations/005_add_par_received_by_fields.sql`](supabase/migrations/005_add_par_received_by_fields.sql) (adds PAR recipient name, office, and position columns to existing projects)
   - [`supabase/migrations/006_start_document_numbers_at_one.sql`](supabase/migrations/006_start_document_numbers_at_one.sql) (starts ICS and PAR numbering at `000001`)
   - [`supabase/migrations/007_require_manual_document_numbers.sql`](supabase/migrations/007_require_manual_document_numbers.sql) (requires manually entered ICS and PAR numbers and disables automatic renumbering)
   - [`supabase/migrations/008_allow_manual_document_number_edits.sql`](supabase/migrations/008_allow_manual_document_number_edits.sql) (allows editing existing ICS and PAR numbers)
   - [`supabase/migrations/009_add_par_fund_cluster.sql`](supabase/migrations/009_add_par_fund_cluster.sql) (adds a Fund Cluster to PAR records and sets existing records to `Trust Fund`)
2. In **Authentication → Providers → Email**, disable **Allow new users to sign up** so only admins can create accounts.
3. Create your first admin user in **Authentication → Users → Add user** (check **Auto Confirm User**), then promote them in **SQL Editor**:
   ```sql
   update auth.users
   set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) || '{"role":"admin"}'::jsonb,
       raw_user_meta_data = coalesce(raw_user_meta_data, '{}'::jsonb) || '{"full_name":"GSO Administrator"}'::jsonb
   where email = 'admin@gso.gov';

   update public.profiles
   set role = 'admin', full_name = 'GSO Administrator', is_active = true
   where email = 'admin@gso.gov';
   ```

### 2. Vercel Environment Variables
Add these in **Vercel → Project Settings → Environment Variables** (then redeploy if you just added/changed them):
- `SUPABASE_URL` — your Supabase Project URL
- `SUPABASE_ANON_KEY` — your Supabase public `anon` / publishable key
- `SUPABASE_SERVICE_ROLE_KEY` — your Supabase `service_role` / `sb_secret_...` secret key (**server-only**, never expose to client)
