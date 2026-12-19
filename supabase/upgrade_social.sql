-- FADFADA Social Upgrade
-- Additive migration for an existing FADFADA database. Does not drop existing data.
-- Run in Supabase SQL Editor after backing up the project.

begin;

-- 1) Profile identity and presentation
alter table public.profiles
  add column if not exists username text,
  add column if not exists bio text not null default '',
  add column if not exists avatar_url text,
  add column if not exists cover_url text,
  add column if not exists updated_at timestamptz not null default now();

alter table public.profiles
  drop constraint if exists profiles_username_format;
alter table public.profiles
  add constraint profiles_username_format
  check (username is null or username ~ '^[a-zA-Z0-9_]{3,20}$');
alter table public.profiles
  drop constraint if exists profiles_bio_length;
alter table public.profiles
  add constraint profiles_bio_length check (char_length(bio) <= 160);
create unique index if not exists profiles_username_lower_uq
  on public.profiles (lower(username)) where username is not null;

-- 2) Media attachments for existing posts
alter table public.posts
  add column if not exists media_url text,
  add column if not exists media_type text;
alter table public.posts
  drop constraint if exists posts_media_type_check;
alter table public.posts
  add constraint posts_media_type_check
  check (media_type is null or media_type in ('image','video'));

-- 3) Stories (expire automatically in queries after 24 hours)
create table if not exists public.stories (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  media_url text not null,
  media_type text not null check (media_type in ('image','video')),
  caption text not null default '' check (char_length(caption) <= 180),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '24 hours')
);
create index if not exists stories_active_idx on public.stories (expires_at desc, created_at desc);

-- 4) Groups and membership
create table if not exists public.groups (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  name text not null check (char_length(name) between 3 and 48),
  description text not null default '' check (char_length(description) <= 300),
  avatar_url text,
  is_private boolean not null default false,
  created_at timestamptz not null default now()
);
create table if not exists public.group_members (
  group_id uuid not null references public.groups(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','admin','member')),
  status text not null default 'active' check (status in ('pending','active','banned')),
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);
alter table public.posts add column if not exists group_id uuid references public.groups(id) on delete cascade;
create index if not exists posts_group_created_idx on public.posts (group_id, created_at desc) where group_id is not null;
create index if not exists group_members_user_idx on public.group_members (user_id, status);


-- Group creator is automatically an active owner member.
create or replace function public.add_group_owner_member() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.group_members (group_id, user_id, role, status)
  values (new.id, new.owner_id, 'owner', 'active') on conflict do nothing;
  return new;
end $$;
drop trigger if exists groups_add_owner_member on public.groups;
create trigger groups_add_owner_member after insert on public.groups
for each row execute function public.add_group_owner_member();
revoke all on function public.add_group_owner_member() from public, anon, authenticated;

-- 5) Story views (only the owner can inspect viewers; duplicate views are prevented)
create table if not exists public.story_views (
  story_id uuid not null references public.stories(id) on delete cascade,
  viewer_id uuid not null references public.profiles(id) on delete cascade,
  viewed_at timestamptz not null default now(),
  primary key (story_id, viewer_id)
);

-- 6) Public-safe profile projection. Never includes email or internal account identifiers beyond profile id.
create or replace view public.public_profiles as
select id, username, case when show_nick then nickname else null end as nickname, bio, avatar_url, cover_url, created_at
from public.profiles;

-- RLS
alter table public.stories enable row level security;
alter table public.groups enable row level security;
alter table public.group_members enable row level security;
alter table public.story_views enable row level security;

-- Stories: active stories readable by signed-in users; users manage only their own.
drop policy if exists stories_read_active on public.stories;
create policy stories_read_active on public.stories for select to authenticated
  using (expires_at > now());
drop policy if exists stories_insert_own on public.stories;
create policy stories_insert_own on public.stories for insert to authenticated
  with check (user_id = auth.uid() and expires_at <= now() + interval '25 hours' and expires_at > now());
drop policy if exists stories_delete_own on public.stories;
create policy stories_delete_own on public.stories for delete to authenticated
  using (user_id = auth.uid());

-- Private membership helper avoids recursive RLS policies and only answers for the caller.
create or replace function public.is_active_group_member(p_group uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.group_members gm
    where gm.group_id = p_group and gm.user_id = auth.uid() and gm.status = 'active')
$$;
revoke all on function public.is_active_group_member(uuid) from public, anon;
grant execute on function public.is_active_group_member(uuid) to authenticated;

-- A post author may attach or replace media only on their own post.
drop policy if exists posts_select_own_media on public.posts;
create policy posts_select_own_media on public.posts for select to authenticated using (user_id = auth.uid());
drop policy if exists posts_update_own_media on public.posts;
create policy posts_update_own_media on public.posts for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Groups: public groups are discoverable; private groups visible only to members/owner.
drop policy if exists groups_read on public.groups;
create policy groups_read on public.groups for select to authenticated
  using (not is_private or owner_id = auth.uid() or public.is_active_group_member(id));
drop policy if exists groups_create on public.groups;
create policy groups_create on public.groups for insert to authenticated
  with check (owner_id = auth.uid());
drop policy if exists groups_update_owner on public.groups;
create policy groups_update_owner on public.groups for update to authenticated
  using (owner_id = auth.uid()) with check (owner_id = auth.uid());
drop policy if exists groups_delete_owner on public.groups;
create policy groups_delete_owner on public.groups for delete to authenticated
  using (owner_id = auth.uid());

-- Membership: members can see membership rows for groups they belong to; owners/admins manage membership.
drop policy if exists group_members_read on public.group_members;
create policy group_members_read on public.group_members for select to authenticated
  using (user_id = auth.uid() or exists (select 1 from public.groups g where g.id = group_id and (not g.is_private or g.owner_id = auth.uid())));
drop policy if exists group_members_join on public.group_members;
create policy group_members_join on public.group_members for insert to authenticated
  with check (user_id = auth.uid() and role = 'member' and status in ('active','pending'));
drop policy if exists group_members_leave on public.group_members;
create policy group_members_leave on public.group_members for delete to authenticated
  using (user_id = auth.uid());
drop policy if exists group_members_manage on public.group_members;
create policy group_members_manage on public.group_members for update to authenticated
  using (exists (select 1 from public.groups g where g.id = group_id and g.owner_id = auth.uid()))
  with check (exists (select 1 from public.groups g where g.id = group_id and g.owner_id = auth.uid()));

-- Story views: signed-in users can register their own view; story owners can read viewers.
drop policy if exists story_views_insert_self on public.story_views;
create policy story_views_insert_self on public.story_views for insert to authenticated
  with check (viewer_id = auth.uid() and exists (select 1 from public.stories s where s.id = story_id and s.expires_at > now()));
drop policy if exists story_views_read_owner on public.story_views;
create policy story_views_read_owner on public.story_views for select to authenticated
  using (exists (select 1 from public.stories s where s.id = story_id and s.user_id = auth.uid()));

-- Storage: one public bucket for user-visible media. Files are namespaced by auth.uid().
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('fadfada-media', 'fadfada-media', true, 52428800,
        array['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/webm','video/quicktime'])
on conflict (id) do update set public = true, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists fadfada_media_read on storage.objects;
create policy fadfada_media_read on storage.objects for select to authenticated
  using (bucket_id = 'fadfada-media');
drop policy if exists fadfada_media_upload_own on storage.objects;
create policy fadfada_media_upload_own on storage.objects for insert to authenticated
  with check (bucket_id = 'fadfada-media' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists fadfada_media_update_own on storage.objects;
create policy fadfada_media_update_own on storage.objects for update to authenticated
  using (bucket_id = 'fadfada-media' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'fadfada-media' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists fadfada_media_delete_own on storage.objects;
create policy fadfada_media_delete_own on storage.objects for delete to authenticated
  using (bucket_id = 'fadfada-media' and (storage.foldername(name))[1] = auth.uid()::text);

-- Extend the existing feed view with media fields while preserving its original columns.
create or replace view public.feed as
select p.id, p.body, p.category, p.created_at, p.comments_disabled,
  case when pr.show_nick then pr.nickname end as author_nick,
  (select count(*) from public.likes l where l.post_id = p.id) as likes_count,
  (select count(*) from public.comments c where c.post_id = p.id and not c.hidden) as comments_count,
  exists (select 1 from public.likes l where l.post_id = p.id and l.user_id = auth.uid()) as liked,
  exists (select 1 from public.saves s where s.post_id = p.id and s.user_id = auth.uid()) as saved,
  (p.user_id = auth.uid()) as mine,
  p.media_url, p.media_type, p.group_id,
  case when pr.show_nick then pr.avatar_url else null end as author_avatar_url
from public.posts p
join public.profiles pr on pr.id = p.user_id
where not p.hidden
  and not exists (select 1 from public.blocks b where b.blocker = auth.uid() and b.blocked = p.user_id);

-- Grants remain subject to RLS.
grant select on public.public_profiles to authenticated;
grant select, insert, delete on public.stories to authenticated;
grant select, insert, update, delete on public.groups to authenticated;
grant select, insert, update, delete on public.group_members to authenticated;
grant select, insert on public.story_views to authenticated;
grant update (username, bio, avatar_url, cover_url, updated_at) on public.profiles to authenticated;
grant select on public.posts to authenticated;
grant update (media_url, media_type, group_id) on public.posts to authenticated;
grant insert on public.posts to authenticated;

commit;

notify pgrst, 'reload schema';
