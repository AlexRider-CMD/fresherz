-- Fresherz schema. Run in Supabase SQL Editor.
create extension if not exists pgcrypto;

create type public.member_role as enum ('member', 'admin');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  college text not null default '',
  skills text[] not null default '{}',
  avatar_url text,
  role public.member_role not null default 'member',
  is_banned boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  body text not null default '',
  image_url text,
  link_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint post_has_content check (length(trim(body)) > 0 or image_url is not null or link_url is not null)
);

create table public.post_likes (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table public.comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (length(trim(body)) > 0),
  created_at timestamptz not null default now()
);

create table public.group_messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (length(trim(body)) > 0),
  created_at timestamptz not null default now()
);

create table public.admin_conversations (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.profiles(id) on delete cascade,
  subject text not null default 'Message to admin',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.admin_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.admin_conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (length(trim(body)) > 0),
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create index posts_created_idx on public.posts(created_at desc);
create index comments_post_idx on public.comments(post_id, created_at);
create index group_messages_created_idx on public.group_messages(created_at);
create index admin_conversations_member_idx on public.admin_conversations(member_id, updated_at desc);
create index admin_messages_conversation_idx on public.admin_messages(conversation_id, created_at);

create or replace function public.is_admin()
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin' and is_banned = false
  );
$$;

create or replace function public.is_active_member()
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (select 1 from public.profiles where id = auth.uid() and is_banned = false);
$$;

-- New accounts always start as members; clients cannot set role.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name', ''));
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.posts enable row level security;
alter table public.post_likes enable row level security;
alter table public.comments enable row level security;
alter table public.group_messages enable row level security;
alter table public.admin_conversations enable row level security;
alter table public.admin_messages enable row level security;

drop policy if exists "profiles visible to active community" on public.profiles;
create policy "profiles visible to active community" on public.profiles
for select to authenticated using (
  id = auth.uid()
  or (public.is_active_member() and is_banned = false)
  or public.is_admin()
);
create or replace function public.protect_profile_privileges()
returns trigger language plpgsql security definer
set search_path = public
as $function$
begin
  if auth.uid() = old.id and not public.is_admin() then
    new.role := old.role;
    new.is_banned := old.is_banned;
  end if;
  new.updated_at := now();
  return new;
end;
$function$;

drop trigger if exists protect_profile_privileges on public.profiles;
create trigger protect_profile_privileges
before update on public.profiles
for each row execute procedure public.protect_profile_privileges();

create policy "members update own profile or admin updates any" on public.profiles
for update to authenticated using (id = auth.uid() or public.is_admin())
with check (id = auth.uid() or public.is_admin());
create policy "profiles admin insert" on public.profiles for insert to authenticated with check (public.is_admin());

create policy "active members read posts" on public.posts for select to authenticated using (public.is_active_member());
create policy "members create own posts" on public.posts for insert to authenticated with check (author_id = auth.uid() and public.is_active_member());
create policy "author or admin update posts" on public.posts for update to authenticated using (author_id = auth.uid() or public.is_admin()) with check (author_id = auth.uid() or public.is_admin());
create policy "author or admin delete posts" on public.posts for delete to authenticated using (author_id = auth.uid() or public.is_admin());

create policy "read likes" on public.post_likes for select to authenticated using (public.is_active_member());
create policy "like as self" on public.post_likes for insert to authenticated with check (user_id = auth.uid() and public.is_active_member());
create policy "unlike self or admin" on public.post_likes for delete to authenticated using (user_id = auth.uid() or public.is_admin());

create policy "read comments" on public.comments for select to authenticated using (public.is_active_member());
create policy "create own comments" on public.comments for insert to authenticated with check (author_id = auth.uid() and public.is_active_member());
create policy "delete own comments or admin" on public.comments for delete to authenticated using (author_id = auth.uid() or public.is_admin());

create policy "read group chat" on public.group_messages for select to authenticated using (public.is_active_member());
create policy "send group chat" on public.group_messages for insert to authenticated with check (sender_id = auth.uid() and public.is_active_member());
create policy "delete own chat or admin" on public.group_messages for delete to authenticated using (sender_id = auth.uid() or public.is_admin());

create policy "member sees own conversations admin sees all" on public.admin_conversations
for select to authenticated using (member_id = auth.uid() or public.is_admin());
create policy "member creates own conversation" on public.admin_conversations
for insert to authenticated with check (member_id = auth.uid() and public.is_active_member());
create policy "member or admin updates conversation" on public.admin_conversations
for update to authenticated using (member_id = auth.uid() or public.is_admin()) with check (member_id = auth.uid() or public.is_admin());
create policy "admin deletes conversations" on public.admin_conversations
for delete to authenticated using (public.is_admin());

create policy "conversation messages scoped to member and admin" on public.admin_messages
for select to authenticated using (
  public.is_admin() or exists (
    select 1 from public.admin_conversations c
    where c.id = conversation_id and c.member_id = auth.uid()
  )
);
create policy "member or admin sends scoped messages" on public.admin_messages
for insert to authenticated with check (
  sender_id = auth.uid() and public.is_active_member() and (
    public.is_admin() or exists (
      select 1 from public.admin_conversations c
      where c.id = conversation_id and c.member_id = auth.uid()
    )
  )
);
create policy "admin marks messages read" on public.admin_messages
for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admin deletes messages" on public.admin_messages
for delete to authenticated using (public.is_admin());

-- Storage buckets must be created in Supabase Storage as public buckets named avatars and post-media.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('avatars', 'avatars', true, 102400, array['image/webp','image/jpeg','image/png']),
  ('post-media', 'post-media', true, 5242880, array['image/webp','image/jpeg','image/png'])
on conflict (id) do nothing;

create policy "public can view community images" on storage.objects
for select using (bucket_id in ('avatars', 'post-media'));
create policy "users upload own images" on storage.objects
for insert to authenticated with check (
  bucket_id in ('avatars', 'post-media')
  and (storage.foldername(name))[1] = auth.uid()::text
  and public.is_active_member()
);
create policy "users update own images" on storage.objects
for update to authenticated using (
  bucket_id in ('avatars', 'post-media')
  and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
) with check (
  bucket_id in ('avatars', 'post-media')
  and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
);
create policy "users delete own images or admin" on storage.objects
for delete to authenticated using (
  bucket_id in ('avatars', 'post-media')
  and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin())
);

-- Enable realtime for chat and feed tables where not already enabled.
do $$
begin
  alter publication supabase_realtime add table public.group_messages;
exception when duplicate_object then null;
end $$;