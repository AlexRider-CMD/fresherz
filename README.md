# Fresherz

A campus community for freshers across Karnataka and India. Built with React, Vite and Supabase.

## Features
- Email/password and Google sign-in (Google must be enabled in Supabase Auth).
- First-login profile setup with college, skills and profile photo.
- Campus-wide feed with likes, comments and optional images/links.
- One realtime group chat.
- Private member-to-admin conversations.
- Admin moderation dashboard.
- Dark/light theme and responsive mobile navigation.

## Run locally
1. Install Node.js 20 or newer.
2. Run `npm install`.
3. Copy `.env.example` to `.env` and add your Supabase project URL and anon key.
4. Run the SQL in `supabase/schema.sql` in the Supabase SQL Editor.
5. In Supabase Storage, create a **public** bucket named `avatars` and a **public** bucket named `post-media`. Apply the storage policies in the SQL file.
6. Enable Google in Supabase Authentication > Providers and configure the OAuth redirect URLs.
7. Run `npm run dev`.

## Make an admin
Create your account normally, then run this in the Supabase SQL Editor, replacing the email:
```sql
update public.profiles
set role = 'admin'
where id = (select id from auth.users where email = 'YOUR_EMAIL');
```
Never expose the Supabase service-role key in the browser. Admin role changes must be made from the trusted Supabase dashboard/SQL editor.

## Deploy
Import this repository into Cloudflare Pages. Build command: `npm run build`. Build output directory: `dist`. Add `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` as build environment variables.

## Security
All application data is protected by Supabase Row Level Security. The browser uses only the anon/publishable key. Keep the Supabase service-role key private.