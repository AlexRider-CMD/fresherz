# Fresherz

A welcoming campus community for freshers across Karnataka and India, built with React, Vite and Supabase.

## Features

- Email/password and Google authentication.
- First-login profile setup with college, skills and a compressed profile photo.
- Community feed with posts, likes, comments and optional image/link attachments.
- Realtime group chat.
- Private member-to-admin conversations.
- Admin moderation dashboard for members, posts and conversations.
- Dark/light theme and responsive mobile navigation.
- Row Level Security (RLS) policies for application data.

## Technology

- React 18 + Vite
- Supabase Auth, PostgreSQL, Realtime and Storage
- GitHub Actions for build verification and deployment

## Run locally

1. Install Node.js 20 or newer.
2. Clone this repository and run `npm install`.
3. Copy `.env.example` to `.env` and add your Supabase project URL and anon/publishable key.
4. Run `supabase/schema.sql` in the Supabase SQL Editor.
5. Ensure the `avatars` and `post-media` public storage buckets exist. The SQL schema creates them and adds storage policies.
6. Enable Google in Supabase Authentication > Providers and configure the OAuth redirect URLs.
7. Run `npm run dev`.

## Configure Supabase

Set these environment variables for local development and the production build:

- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_ANON_KEY`

Only use the anon/publishable key in the browser. Never add the Supabase service-role key to this repository or frontend environment variables.

## Make a trusted admin

Create your account normally, then run this in the Supabase SQL Editor, replacing the email:

```sql
update public.profiles
set role = 'admin'
where id = (select id from auth.users where email = 'YOUR_EMAIL');
```

Do not expose an admin password or service-role key in client code. Role changes must be made from the trusted Supabase dashboard/SQL editor.

## GitHub Actions checks

The **Fresherz CI** workflow installs dependencies and runs a production Vite build on pushes and pull requests to `main`. It uses the two Supabase GitHub Actions secrets above when available; without them, the app can still build and show its setup/demo screen.

## Deploy with GitHub Pages

1. Open **Settings → Pages** for this repository.
2. Under **Build and deployment**, set **Source** to **GitHub Actions**.
3. In **Settings → Secrets and variables → Actions**, add `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` as repository secrets.
4. Open **Actions → Deploy Fresherz to GitHub Pages** and click **Run workflow**.
5. After the first successful deployment, the site is published at `https://alexrider-cmd.github.io/fresherz/`.

The deployment workflow is manual until GitHub Pages is enabled for the repository. The CI build runs automatically on every push and pull request.

## Security

All application tables use Supabase Row Level Security. Review the SQL policies before production use, keep admin access limited, and never commit credentials or private user data.
