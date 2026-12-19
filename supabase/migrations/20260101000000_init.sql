-- =====================================================================
--  Fadfada (فضفضة) — full schema
--  Run this file once in Supabase → SQL Editor (or `supabase db push`).
--  It is idempotent-ish: safe to re-run on a fresh project.
-- =====================================================================

create extension if not exists pgcrypto;
create extension if not exists citext;

-- =====================================================================
--  1. TABLES
-- =====================================================================

create table if not exists public.profiles (
  id                  uuid primary key references auth.users (id) on delete cascade,
  username            citext not null unique,
  display_name        text not null default '',
  bio                 text not null default '',
  avatar_url          text,
  cover_url           text,
  role                text not null default 'user' check (role in ('user','moderator','admin')),
  is_banned           boolean not null default false,
  banned_reason       text,
  show_followers      boolean not null default true,
  show_following      boolean not null default true,
  show_groups         boolean not null default true,
  anonymous_by_default boolean not null default false,
  locale              text not null default 'ar',
  followers_count     integer not null default 0,
  following_count     integer not null default 0,
  posts_count         integer not null default 0,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),
  constraint profiles_username_format check (username ~ '^[A-Za-z0-9_]{3,24}$'),
  constraint profiles_display_len check (char_length(display_name) between 1 and 60),
  constraint profiles_bio_len check (char_length(bio) <= 300)
);

create table if not exists public.follows (
  follower_id  uuid not null references public.profiles (id) on delete cascade,
  following_id uuid not null references public.profiles (id) on delete cascade,
  created_at   timestamptz not null default now(),
  primary key (follower_id, following_id),
  constraint follow_not_self check (follower_id <> following_id)
);

create table if not exists public.groups (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null references public.profiles (id) on delete cascade,
  name        text not null,
  description text not null default '',
  avatar_url  text,
  is_private  boolean not null default false,
  member_count integer not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  constraint groups_name_len check (char_length(name) between 2 and 60),
  constraint groups_desc_len check (char_length(description) <= 400)
);

create table if not exists public.group_members (
  group_id  uuid not null references public.groups (id) on delete cascade,
  user_id   uuid not null references public.profiles (id) on delete cascade,
  role      text not null default 'member' check (role in ('owner','admin','member')),
  joined_at timestamptz not null default now(),
  primary key (group_id, user_id)
);

create table if not exists public.group_join_requests (
  id         uuid primary key default gen_random_uuid(),
  group_id   uuid not null references public.groups (id) on delete cascade,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  status     text not null default 'pending' check (status in ('pending','accepted','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (group_id, user_id)
);

create table if not exists public.posts (
  id            uuid primary key default gen_random_uuid(),
  author_id     uuid not null references public.profiles (id) on delete cascade,
  group_id      uuid references public.groups (id) on delete cascade,
  content       text not null default '',
  media_url     text,
  media_type    text check (media_type in ('image','video')),
  is_anonymous  boolean not null default false,
  like_count    integer not null default 0,
  comment_count integer not null default 0,
  save_count    integer not null default 0,
  is_hidden     boolean not null default false,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  constraint posts_content_len check (char_length(content) <= 5000),
  constraint posts_body check (char_length(btrim(content)) > 0 or media_url is not null),
  constraint posts_media_pair check ((media_url is null) = (media_type is null))
);

create table if not exists public.comments (
  id           uuid primary key default gen_random_uuid(),
  post_id      uuid not null references public.posts (id) on delete cascade,
  author_id    uuid not null references public.profiles (id) on delete cascade,
  parent_id    uuid references public.comments (id) on delete cascade,
  content      text not null,
  is_anonymous boolean not null default false,
  like_count   integer not null default 0,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  constraint comments_content_len check (char_length(content) between 1 and 1500)
);

create table if not exists public.post_likes (
  post_id    uuid not null references public.posts (id) on delete cascade,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table if not exists public.comment_likes (
  comment_id uuid not null references public.comments (id) on delete cascade,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (comment_id, user_id)
);

create table if not exists public.saves (
  post_id    uuid not null references public.posts (id) on delete cascade,
  user_id    uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table if not exists public.stories (
  id         uuid primary key default gen_random_uuid(),
  author_id  uuid not null references public.profiles (id) on delete cascade,
  media_url  text not null,
  media_type text not null default 'image' check (media_type in ('image','video')),
  caption    text not null default '',
  view_count integer not null default 0,
  expires_at timestamptz not null default (now() + interval '24 hours'),
  created_at timestamptz not null default now()
);

create table if not exists public.story_views (
  story_id  uuid not null references public.stories (id) on delete cascade,
  viewer_id uuid not null references public.profiles (id) on delete cascade,
  viewed_at timestamptz not null default now(),
  primary key (story_id, viewer_id)
);

create table if not exists public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  actor_id   uuid references public.profiles (id) on delete cascade,
  type       text not null,
  post_id    uuid references public.posts (id) on delete cascade,
  comment_id uuid references public.comments (id) on delete cascade,
  group_id   uuid references public.groups (id) on delete cascade,
  is_read    boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.reports (
  id          uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id) on delete cascade,
  target_type text not null check (target_type in ('post','comment','user','group')),
  target_id   uuid not null,
  reason      text not null default 'other',
  details     text not null default '',
  status      text not null default 'open' check (status in ('open','resolved','dismissed')),
  reviewed_by uuid references public.profiles (id) on delete set null,
  reviewed_at timestamptz,
  created_at  timestamptz not null default now()
);

create table if not exists public.blocks (
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint block_not_self check (blocker_id <> blocked_id)
);

-- =====================================================================
--  2. INDEXES
-- =====================================================================
create index if not exists posts_created_idx on public.posts (created_at desc);
create index if not exists posts_author_idx on public.posts (author_id, created_at desc);
create index if not exists posts_group_idx on public.posts (group_id, created_at desc);
create index if not exists comments_post_idx on public.comments (post_id, created_at);
create index if not exists notifications_user_idx on public.notifications (user_id, created_at desc);
create index if not exists reports_status_idx on public.reports (status, created_at desc);
create index if not exists stories_author_idx on public.stories (author_id, created_at desc);
create index if not exists group_members_user_idx on public.group_members (user_id);
create index if not exists profiles_username_search_idx on public.profiles (lower(username::text));
create index if not exists follows_following_idx on public.follows (following_id);

-- =====================================================================
--  3. HELPER FUNCTIONS (security definer → bypass RLS, safe by construction)
-- =====================================================================

create or replace function public.touch_updated_at() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((
    select p.role in ('admin','moderator') from public.profiles p where p.id = auth.uid()
  ), false);
$$;

create or replace function public.is_super_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((
    select p.role = 'admin' from public.profiles p where p.id = auth.uid()
  ), false);
$$;

create or replace function public.is_blocked(a uuid, b uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.blocks bl
    where (bl.blocker_id = a and bl.blocked_id = b)
       or (bl.blocker_id = b and bl.blocked_id = a)
  );
$$;

create or replace function public.is_group_member(gid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.group_members gm
    where gm.group_id = gid and gm.user_id = auth.uid()
  );
$$;

create or replace function public.is_group_admin(gid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.group_members gm
    where gm.group_id = gid and gm.user_id = auth.uid() and gm.role in ('owner','admin')
  );
$$;

create or replace function public.can_view_group(gid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select case
    when gid is null then true
    else exists (
      select 1 from public.groups g
      where g.id = gid and (g.is_private = false or public.is_group_member(gid))
    )
  end;
$$;

create or replace function public.can_view_post(p uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.posts po
    where po.id = p
      and po.is_hidden = false
      and public.can_view_group(po.group_id)
      and (po.author_id = auth.uid() or not public.is_blocked(auth.uid(), po.author_id))
  );
$$;

create or replace function public.notify(
  p_user uuid, p_actor uuid, p_type text,
  p_post uuid default null, p_comment uuid default null, p_group uuid default null
) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_user is null or p_actor is null or p_user = p_actor then
    return;
  end if;
  insert into public.notifications (user_id, actor_id, type, post_id, comment_id, group_id)
  values (p_user, p_actor, p_type, p_post, p_comment, p_group);
end $$;

-- =====================================================================
--  4. TRIGGERS — counters + notifications + guards
-- =====================================================================

-- 4.1 create profile on signup --------------------------------------
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  base text;
  uname text;
  i int := 0;
begin
  base := regexp_replace(coalesce(new.raw_user_meta_data->>'username', ''), '[^A-Za-z0-9_]', '', 'g');
  if char_length(base) < 3 then
    base := 'user' || substr(replace(new.id::text, '-', ''), 1, 6);
  end if;
  base := left(base, 18);
  uname := base;
  while exists (select 1 from public.profiles p where p.username = uname) loop
    i := i + 1;
    uname := base || i::text;
  end loop;

  insert into public.profiles (id, username, display_name, locale)
  values (
    new.id,
    uname,
    coalesce(nullif(new.raw_user_meta_data->>'display_name', ''), uname),
    coalesce(nullif(new.raw_user_meta_data->>'locale', ''), 'ar')
  )
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- 4.2 follows --------------------------------------------------------
create or replace function public.on_follow_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    update public.profiles set following_count = following_count + 1 where id = new.follower_id;
    update public.profiles set followers_count = followers_count + 1 where id = new.following_id;
    if not exists (
      select 1 from public.notifications n
      where n.user_id = new.following_id and n.actor_id = new.follower_id and n.type = 'follow'
    ) then
      perform public.notify(new.following_id, new.follower_id, 'follow');
    end if;
    return new;
  else
    update public.profiles set following_count = greatest(following_count - 1, 0) where id = old.follower_id;
    update public.profiles set followers_count = greatest(followers_count - 1, 0) where id = old.following_id;
    return old;
  end if;
end $$;

drop trigger if exists trg_follow_change on public.follows;
create trigger trg_follow_change
after insert or delete on public.follows
for each row execute function public.on_follow_change();

-- 4.3 posts ----------------------------------------------------------
create or replace function public.on_post_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    update public.profiles set posts_count = posts_count + 1 where id = new.author_id;
    return new;
  elsif tg_op = 'DELETE' then
    update public.profiles set posts_count = greatest(posts_count - 1, 0) where id = old.author_id;
    return old;
  end if;
  return null;
end $$;

drop trigger if exists trg_post_change on public.posts;
create trigger trg_post_change
after insert or delete on public.posts
for each row execute function public.on_post_change();

-- 4.4 post likes -----------------------------------------------------
create or replace function public.on_post_like() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  owner_id uuid;
begin
  if tg_op = 'INSERT' then
    update public.posts set like_count = like_count + 1 where id = new.post_id
      returning author_id into owner_id;
    perform public.notify(owner_id, new.user_id, 'like', new.post_id);
    return new;
  else
    update public.posts set like_count = greatest(like_count - 1, 0) where id = old.post_id;
    return old;
  end if;
end $$;

drop trigger if exists trg_post_like on public.post_likes;
create trigger trg_post_like
after insert or delete on public.post_likes
for each row execute function public.on_post_like();

-- 4.5 comment likes --------------------------------------------------
create or replace function public.on_comment_like() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  owner_id uuid;
  pid uuid;
begin
  if tg_op = 'INSERT' then
    update public.comments set like_count = like_count + 1 where id = new.comment_id
      returning author_id, post_id into owner_id, pid;
    perform public.notify(owner_id, new.user_id, 'comment_like', pid, new.comment_id);
    return new;
  else
    update public.comments set like_count = greatest(like_count - 1, 0) where id = old.comment_id;
    return old;
  end if;
end $$;

drop trigger if exists trg_comment_like on public.comment_likes;
create trigger trg_comment_like
after insert or delete on public.comment_likes
for each row execute function public.on_comment_like();

-- 4.6 comments -------------------------------------------------------
create or replace function public.on_comment_change() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  post_owner uuid;
  parent_owner uuid;
begin
  if tg_op = 'INSERT' then
    update public.posts set comment_count = comment_count + 1 where id = new.post_id
      returning author_id into post_owner;

    if new.parent_id is not null then
      select author_id into parent_owner from public.comments where id = new.parent_id;
      perform public.notify(parent_owner, new.author_id, 'reply', new.post_id, new.id);
    else
      perform public.notify(post_owner, new.author_id, 'comment', new.post_id, new.id);
    end if;
    return new;
  elsif tg_op = 'DELETE' then
    update public.posts set comment_count = greatest(comment_count - 1, 0) where id = old.post_id;
    return old;
  end if;
  return null;
end $$;

drop trigger if exists trg_comment_change on public.comments;
create trigger trg_comment_change
after insert or delete on public.comments
for each row execute function public.on_comment_change();

-- 4.7 saves ----------------------------------------------------------
create or replace function public.on_save_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    update public.posts set save_count = save_count + 1 where id = new.post_id;
    return new;
  else
    update public.posts set save_count = greatest(save_count - 1, 0) where id = old.post_id;
    return old;
  end if;
end $$;

drop trigger if exists trg_save_change on public.saves;
create trigger trg_save_change
after insert or delete on public.saves
for each row execute function public.on_save_change();

-- 4.8 group members --------------------------------------------------
create or replace function public.on_group_member_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    update public.groups set member_count = member_count + 1 where id = new.group_id;
    return new;
  else
    update public.groups set member_count = greatest(member_count - 1, 0) where id = old.group_id;
    return old;
  end if;
end $$;

drop trigger if exists trg_group_member_change on public.group_members;
create trigger trg_group_member_change
after insert or delete on public.group_members
for each row execute function public.on_group_member_change();

-- 4.9 story views ----------------------------------------------------
create or replace function public.on_story_view() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update public.stories set view_count = view_count + 1 where id = new.story_id;
  return new;
end $$;

drop trigger if exists trg_story_view on public.story_views;
create trigger trg_story_view
after insert on public.story_views
for each row execute function public.on_story_view();

-- 4.10 block guards: no interactions across a block ------------------
create or replace function public.guard_block() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  other uuid;
begin
  if tg_table_name = 'follows' then
    other := new.following_id;
    if public.is_blocked(new.follower_id, other) then
      raise exception 'blocked' using errcode = '42501';
    end if;
  elsif tg_table_name = 'post_likes' then
    if exists (select 1 from public.posts p where p.id = new.post_id and public.is_blocked(p.author_id, new.user_id)) then
      raise exception 'blocked' using errcode = '42501';
    end if;
  elsif tg_table_name = 'comments' then
    if exists (select 1 from public.posts p where p.id = new.post_id and public.is_blocked(p.author_id, new.author_id)) then
      raise exception 'blocked' using errcode = '42501';
    end if;
  end if;
  return new;
end $$;

drop trigger if exists trg_block_guard_follow on public.follows;
create trigger trg_block_guard_follow before insert on public.follows
for each row execute function public.guard_block();

drop trigger if exists trg_block_guard_like on public.post_likes;
create trigger trg_block_guard_like before insert on public.post_likes
for each row execute function public.guard_block();

drop trigger if exists trg_block_guard_comment on public.comments;
create trigger trg_block_guard_comment before insert on public.comments
for each row execute function public.guard_block();

-- 4.11 updated_at timestamps ----------------------------------------
drop trigger if exists trg_profiles_touch on public.profiles;
create trigger trg_profiles_touch before update on public.profiles
for each row execute function public.touch_updated_at();

drop trigger if exists trg_posts_touch on public.posts;
create trigger trg_posts_touch before update on public.posts
for each row execute function public.touch_updated_at();

drop trigger if exists trg_comments_touch on public.comments;
create trigger trg_comments_touch before update on public.comments
for each row execute function public.touch_updated_at();

drop trigger if exists trg_groups_touch on public.groups;
create trigger trg_groups_touch before update on public.groups
for each row execute function public.touch_updated_at();

-- 4.12 banned accounts cannot write anything ------------------------
create or replace function public.guard_banned_writes() returns trigger
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid();
begin
  if uid is null then
    return new;
  end if;
  if exists (select 1 from public.profiles p where p.id = uid and p.is_banned) then
    raise exception 'account_disabled' using errcode = '42501';
  end if;
  return new;
end $$;

drop trigger if exists trg_banned_posts on public.posts;
create trigger trg_banned_posts before insert on public.posts
for each row execute function public.guard_banned_writes();

drop trigger if exists trg_banned_comments on public.comments;
create trigger trg_banned_comments before insert on public.comments
for each row execute function public.guard_banned_writes();

drop trigger if exists trg_banned_stories on public.stories;
create trigger trg_banned_stories before insert on public.stories
for each row execute function public.guard_banned_writes();

drop trigger if exists trg_banned_likes on public.post_likes;
create trigger trg_banned_likes before insert on public.post_likes
for each row execute function public.guard_banned_writes();

drop trigger if exists trg_banned_follows on public.follows;
create trigger trg_banned_follows before insert on public.follows
for each row execute function public.guard_banned_writes();

drop trigger if exists trg_banned_reports on public.reports;
create trigger trg_banned_reports before insert on public.reports
for each row execute function public.guard_banned_writes();

-- =====================================================================
--  5. VIEWS — anonymous masking happens server-side
-- =====================================================================

create or replace view public.posts_feed with (security_invoker = on) as
select
  p.id,
  p.content,
  p.media_url,
  p.media_type,
  p.is_anonymous,
  p.like_count,
  p.comment_count,
  p.save_count,
  p.group_id,
  p.created_at,
  p.updated_at,
  case when p.is_anonymous then null else p.author_id end as author_id,
  case when p.is_anonymous then null else pr.username::text end as author_username,
  case when p.is_anonymous then null else pr.display_name end as author_display_name,
  case when p.is_anonymous then null else pr.avatar_url end as author_avatar_url
from public.posts p
join public.profiles pr on pr.id = p.author_id
where p.is_hidden = false
  and public.can_view_group(p.group_id)
  and (p.author_id = auth.uid() or not public.is_blocked(auth.uid(), p.author_id));

create or replace view public.comments_feed with (security_invoker = on) as
select
  c.id,
  c.post_id,
  c.parent_id,
  c.content,
  c.is_anonymous,
  c.like_count,
  c.created_at,
  case when c.is_anonymous then null else c.author_id end as author_id,
  case when c.is_anonymous then null else pr.username::text end as author_username,
  case when c.is_anonymous then null else pr.display_name end as author_display_name,
  case when c.is_anonymous then null else pr.avatar_url end as author_avatar_url
from public.comments c
join public.profiles pr on pr.id = c.author_id
where public.can_view_post(c.post_id)
  and (c.author_id = auth.uid() or not public.is_blocked(auth.uid(), c.author_id));

create or replace view public.stories_active with (security_invoker = on) as
select
  s.id, s.author_id, s.media_url, s.media_type, s.caption, s.view_count,
  s.expires_at, s.created_at,
  pr.username::text as author_username,
  pr.display_name as author_display_name,
  pr.avatar_url as author_avatar_url
from public.stories s
join public.profiles pr on pr.id = s.author_id
where s.expires_at > now()
  and s.author_id <> auth.uid()
  and not public.is_blocked(auth.uid(), s.author_id);

-- =====================================================================
--  6. RPCs (group flows, admin actions, stats)
-- =====================================================================

create or replace function public.join_group(p_group uuid) returns text
language plpgsql security definer set search_path = public as $$
declare
  g record;
  uid uuid := auth.uid();
begin
  if uid is null then raise exception 'auth required'; end if;
  select * into g from public.groups where id = p_group;
  if not found then raise exception 'group not found'; end if;
  if exists (select 1 from public.group_members where group_id = p_group and user_id = uid) then
    return 'joined';
  end if;
  if g.is_private then
    insert into public.group_join_requests (group_id, user_id, status)
    values (p_group, uid, 'pending')
    on conflict (group_id, user_id) do update set status = 'pending', updated_at = now();
    perform public.notify(g.owner_id, uid, 'group_request', null, null, p_group);
    return 'requested';
  end if;
  insert into public.group_members (group_id, user_id, role)
  values (p_group, uid, 'member') on conflict do nothing;
  return 'joined';
end $$;

create or replace function public.leave_group(p_group uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
  g record;
begin
  select * into g from public.groups where id = p_group;
  if not found then return; end if;
  if g.owner_id = auth.uid() then
    raise exception 'owner cannot leave; delete the group instead';
  end if;
  delete from public.group_members where group_id = p_group and user_id = auth.uid();
end $$;

create or replace function public.respond_join_request(p_request uuid, p_accept boolean)
returns void language plpgsql security definer set search_path = public as $$
declare
  r record;
begin
  select * into r from public.group_join_requests where id = p_request;
  if not found then raise exception 'request not found'; end if;
  if not public.is_group_admin(r.group_id) then raise exception 'not allowed'; end if;

  if p_accept then
    update public.group_join_requests set status = 'accepted', updated_at = now() where id = p_request;
    insert into public.group_members (group_id, user_id, role)
    values (r.group_id, r.user_id, 'member') on conflict do nothing;
    perform public.notify(r.user_id, auth.uid(), 'group_accepted', null, null, r.group_id);
  else
    update public.group_join_requests set status = 'rejected', updated_at = now() where id = p_request;
    perform public.notify(r.user_id, auth.uid(), 'group_rejected', null, null, r.group_id);
  end if;
end $$;

create or replace function public.remove_group_member(p_group uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
declare
  owner uuid;
begin
  select owner_id into owner from public.groups where id = p_group;
  if owner is null then raise exception 'group not found'; end if;
  if p_user = owner then raise exception 'cannot remove the owner'; end if;
  if not public.is_group_admin(p_group) then raise exception 'not allowed'; end if;
  delete from public.group_members where group_id = p_group and user_id = p_user;
end $$;

create or replace function public.promote_member(p_group uuid, p_user uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_group_admin(p_group) then raise exception 'not allowed'; end if;
  update public.group_members set role = 'admin'
  where group_id = p_group and user_id = p_user and role = 'member';
end $$;

create or replace function public.mark_story_viewed(p_story uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  insert into public.story_views (story_id, viewer_id)
  values (p_story, auth.uid()) on conflict do nothing;
end $$;

create or replace function public.create_group(
  p_name text, p_description text default '', p_is_private boolean default false, p_avatar text default null
) returns uuid language plpgsql security definer set search_path = public as $$
declare
  gid uuid;
begin
  if auth.uid() is null then raise exception 'auth required'; end if;
  if char_length(btrim(p_name)) < 2 then raise exception 'invalid name'; end if;

  insert into public.groups (owner_id, name, description, is_private, avatar_url)
  values (auth.uid(), btrim(p_name), coalesce(p_description, ''), coalesce(p_is_private, false), p_avatar)
  returning id into gid;

  insert into public.group_members (group_id, user_id, role) values (gid, auth.uid(), 'owner');
  return gid;
end $$;

create or replace function public.delete_group(p_group uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not (public.is_super_admin() or exists (
    select 1 from public.groups g where g.id = p_group and g.owner_id = auth.uid()
  )) then
    raise exception 'not allowed';
  end if;
  delete from public.groups where id = p_group;
end $$;

-- ---- admin RPCs (server-side authorisation, never UI-only) ----------
create or replace function public.admin_stats() returns json
language plpgsql stable security definer set search_path = public as $$
declare r json;
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  select json_build_object(
    'users', (select count(*) from public.profiles),
    'banned', (select count(*) from public.profiles where is_banned),
    'posts', (select count(*) from public.posts where is_hidden = false),
    'hidden_posts', (select count(*) from public.posts where is_hidden = true),
    'comments', (select count(*) from public.comments),
    'groups', (select count(*) from public.groups),
    'stories', (select count(*) from public.stories where expires_at > now()),
    'open_reports', (select count(*) from public.reports where status = 'open'),
    'admins', (select count(*) from public.profiles where role in ('admin','moderator'))
  ) into r;
  return r;
end $$;

create or replace function public.admin_ban_user(p_user uuid, p_banned boolean, p_reason text default null)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  if exists (select 1 from public.profiles where id = p_user and role = 'admin') then
    raise exception 'cannot ban an admin';
  end if;
  update public.profiles
     set is_banned = p_banned,
         banned_reason = case when p_banned then coalesce(p_reason, 'policy violation') else null end
   where id = p_user;
end $$;

create or replace function public.admin_set_role(p_user uuid, p_role text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_super_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  if p_role not in ('user','moderator','admin') then raise exception 'invalid role'; end if;
  update public.profiles set role = p_role where id = p_user;
end $$;

create or replace function public.admin_hide_post(p_post uuid, p_hidden boolean)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  update public.posts set is_hidden = p_hidden where id = p_post;
end $$;

create or replace function public.admin_delete_post(p_post uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  delete from public.posts where id = p_post;
end $$;

create or replace function public.admin_delete_comment(p_comment uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  delete from public.comments where id = p_comment;
end $$;

create or replace function public.admin_resolve_report(p_report uuid, p_status text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  if p_status not in ('open','resolved','dismissed') then raise exception 'invalid status'; end if;
  update public.reports
     set status = p_status,
         reviewed_by = auth.uid(),
         reviewed_at = now()
   where id = p_report;
end $$;

create or replace function public.admin_delete_group(p_group uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'not allowed' using errcode = '42501'; end if;
  delete from public.groups where id = p_group;
end $$;

-- housekeeping: remove expired stories (schedule with pg_cron if available)
create or replace function public.cleanup_expired_stories() returns integer
language plpgsql security definer set search_path = public as $$
declare n integer;
begin
  with gone as (
    delete from public.stories where expires_at < now() - interval '1 hour' returning 1
  )
  select count(*) into n from gone;
  return n;
end $$;

-- =====================================================================
--  7. ROW LEVEL SECURITY
-- =====================================================================

alter table public.profiles enable row level security;
alter table public.follows enable row level security;
alter table public.groups enable row level security;
alter table public.group_members enable row level security;
alter table public.group_join_requests enable row level security;
alter table public.posts enable row level security;
alter table public.comments enable row level security;
alter table public.post_likes enable row level security;
alter table public.comment_likes enable row level security;
alter table public.saves enable row level security;
alter table public.stories enable row level security;
alter table public.story_views enable row level security;
alter table public.notifications enable row level security;
alter table public.reports enable row level security;
alter table public.blocks enable row level security;

-- profiles
drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles for select to authenticated using (true);

drop policy if exists profiles_insert on public.profiles;
create policy profiles_insert on public.profiles for insert to authenticated
  with check (id = auth.uid());

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists profiles_admin_update on public.profiles;
create policy profiles_admin_update on public.profiles for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

drop policy if exists profiles_admin_delete on public.profiles;
create policy profiles_admin_delete on public.profiles for delete to authenticated
  using (public.is_super_admin());

-- follows
drop policy if exists follows_select on public.follows;
create policy follows_select on public.follows for select to authenticated using (true);

drop policy if exists follows_insert on public.follows;
create policy follows_insert on public.follows for insert to authenticated
  with check (follower_id = auth.uid());

drop policy if exists follows_delete on public.follows;
create policy follows_delete on public.follows for delete to authenticated
  using (follower_id = auth.uid());

-- groups
drop policy if exists groups_select on public.groups;
create policy groups_select on public.groups for select to authenticated
  using (is_private = false or public.is_group_member(id) or owner_id = auth.uid() or public.is_admin());

drop policy if exists groups_insert on public.groups;
create policy groups_insert on public.groups for insert to authenticated
  with check (owner_id = auth.uid());

drop policy if exists groups_update on public.groups;
create policy groups_update on public.groups for update to authenticated
  using (owner_id = auth.uid() or public.is_group_admin(id))
  with check (owner_id = auth.uid() or public.is_group_admin(id));

drop policy if exists groups_delete on public.groups;
create policy groups_delete on public.groups for delete to authenticated
  using (owner_id = auth.uid() or public.is_admin());

-- group members
drop policy if exists group_members_select on public.group_members;
create policy group_members_select on public.group_members for select to authenticated
  using (
    user_id = auth.uid()
    or exists (select 1 from public.groups g where g.id = group_id and g.is_private = false)
    or public.is_group_member(group_id)
    or public.is_admin()
  );

drop policy if exists group_members_delete on public.group_members;
create policy group_members_delete on public.group_members for delete to authenticated
  using (user_id = auth.uid() or public.is_group_admin(group_id) or public.is_admin());

-- join requests: read by requester + group admins; writes only via RPC
drop policy if exists group_requests_select on public.group_join_requests;
create policy group_requests_select on public.group_join_requests for select to authenticated
  using (user_id = auth.uid() or public.is_group_admin(group_id) or public.is_admin());

-- posts
drop policy if exists posts_select on public.posts;
create policy posts_select on public.posts for select to authenticated
  using (
    public.can_view_group(group_id)
    and (author_id = auth.uid() or public.is_admin() or not public.is_blocked(auth.uid(), author_id))
  );

drop policy if exists posts_insert on public.posts;
create policy posts_insert on public.posts for insert to authenticated
  with check (
    author_id = auth.uid()
    and (group_id is null or public.is_group_member(group_id))
  );

drop policy if exists posts_update_own on public.posts;
create policy posts_update_own on public.posts for update to authenticated
  using (author_id = auth.uid()) with check (author_id = auth.uid());

drop policy if exists posts_delete_own on public.posts;
create policy posts_delete_own on public.posts for delete to authenticated
  using (author_id = auth.uid() or public.is_admin());

-- comments
drop policy if exists comments_select on public.comments;
create policy comments_select on public.comments for select to authenticated
  using (public.can_view_post(post_id) or public.is_admin());

drop policy if exists comments_insert on public.comments;
create policy comments_insert on public.comments for insert to authenticated
  with check (author_id = auth.uid() and public.can_view_post(post_id));

drop policy if exists comments_update_own on public.comments;
create policy comments_update_own on public.comments for update to authenticated
  using (author_id = auth.uid()) with check (author_id = auth.uid());

drop policy if exists comments_delete_own on public.comments;
create policy comments_delete_own on public.comments for delete to authenticated
  using (author_id = auth.uid() or public.is_admin());

-- likes
drop policy if exists post_likes_select on public.post_likes;
create policy post_likes_select on public.post_likes for select to authenticated using (true);

drop policy if exists post_likes_insert on public.post_likes;
create policy post_likes_insert on public.post_likes for insert to authenticated
  with check (user_id = auth.uid());

drop policy if exists post_likes_delete on public.post_likes;
create policy post_likes_delete on public.post_likes for delete to authenticated
  using (user_id = auth.uid());

drop policy if exists comment_likes_select on public.comment_likes;
create policy comment_likes_select on public.comment_likes for select to authenticated using (true);

drop policy if exists comment_likes_insert on public.comment_likes;
create policy comment_likes_insert on public.comment_likes for insert to authenticated
  with check (user_id = auth.uid());

drop policy if exists comment_likes_delete on public.comment_likes;
create policy comment_likes_delete on public.comment_likes for delete to authenticated
  using (user_id = auth.uid());

-- saves
drop policy if exists saves_select on public.saves;
create policy saves_select on public.saves for select to authenticated using (user_id = auth.uid());

drop policy if exists saves_insert on public.saves;
create policy saves_insert on public.saves for insert to authenticated with check (user_id = auth.uid());

drop policy if exists saves_delete on public.saves;
create policy saves_delete on public.saves for delete to authenticated using (user_id = auth.uid());

-- stories
drop policy if exists stories_select on public.stories;
create policy stories_select on public.stories for select to authenticated
  using (
    author_id = auth.uid()
    or public.is_admin()
    or (expires_at > now() and not public.is_blocked(auth.uid(), author_id))
  );

drop policy if exists stories_insert on public.stories;
create policy stories_insert on public.stories for insert to authenticated
  with check (author_id = auth.uid());

drop policy if exists stories_delete on public.stories;
create policy stories_delete on public.stories for delete to authenticated
  using (author_id = auth.uid() or public.is_admin());

drop policy if exists story_views_select on public.story_views;
create policy story_views_select on public.story_views for select to authenticated
  using (viewer_id = auth.uid() or exists (
    select 1 from public.stories s where s.id = story_id and s.author_id = auth.uid()
  ));

drop policy if exists story_views_insert on public.story_views;
create policy story_views_insert on public.story_views for insert to authenticated
  with check (viewer_id = auth.uid());

-- notifications
drop policy if exists notifications_select on public.notifications;
create policy notifications_select on public.notifications for select to authenticated
  using (user_id = auth.uid());

drop policy if exists notifications_update on public.notifications;
create policy notifications_update on public.notifications for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists notifications_delete on public.notifications;
create policy notifications_delete on public.notifications for delete to authenticated
  using (user_id = auth.uid());

-- reports
drop policy if exists reports_insert on public.reports;
create policy reports_insert on public.reports for insert to authenticated
  with check (reporter_id = auth.uid());

drop policy if exists reports_select on public.reports;
create policy reports_select on public.reports for select to authenticated
  using (reporter_id = auth.uid() or public.is_admin());

drop policy if exists reports_update_admin on public.reports;
create policy reports_update_admin on public.reports for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- blocks
drop policy if exists blocks_select on public.blocks;
create policy blocks_select on public.blocks for select to authenticated using (blocker_id = auth.uid());

drop policy if exists blocks_insert on public.blocks;
create policy blocks_insert on public.blocks for insert to authenticated with check (blocker_id = auth.uid());

drop policy if exists blocks_delete on public.blocks;
create policy blocks_delete on public.blocks for delete to authenticated using (blocker_id = auth.uid());

-- =====================================================================
--  8. GRANTS (column-level protection on sensitive columns)
-- =====================================================================

grant usage on schema public to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant select on public.posts_feed, public.comments_feed, public.stories_active to authenticated;

revoke update on public.profiles from authenticated;
grant update (username, display_name, bio, avatar_url, cover_url,
              show_followers, show_following, show_groups,
              anonymous_by_default, locale)
  on public.profiles to authenticated;

revoke update on public.posts from authenticated;
grant update (content, media_url, media_type, is_anonymous) on public.posts to authenticated;

revoke update on public.comments from authenticated;
grant update (content) on public.comments to authenticated;

revoke all on public.profiles from anon;
revoke all on public.posts from anon;
revoke all on public.comments from anon;
revoke all on public.stories from anon;

revoke execute on function public.notify(uuid, uuid, text, uuid, uuid, uuid) from public;

-- =====================================================================
--  9. STORAGE — bucket `fadfada-media`
--     path convention: {kind}/{userId}/{file}
--     kinds: avatars | covers | posts | stories | groups
-- =====================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'fadfada-media', 'fadfada-media', true, 52428800,
  array['image/jpeg','image/png','image/webp','image/gif','video/mp4','video/quicktime','video/webm']
)
on conflict (id) do update
  set public = true,
      file_size_limit = 52428800,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists fadfada_media_read on storage.objects;
create policy fadfada_media_read on storage.objects for select
  using (bucket_id = 'fadfada-media');

drop policy if exists fadfada_media_insert on storage.objects;
create policy fadfada_media_insert on storage.objects for insert to authenticated
  with check (
    bucket_id = 'fadfada-media'
    and (storage.foldername(name))[2] = auth.uid()::text
  );

drop policy if exists fadfada_media_update on storage.objects;
create policy fadfada_media_update on storage.objects for update to authenticated
  using (
    bucket_id = 'fadfada-media'
    and (storage.foldername(name))[2] = auth.uid()::text
  );

drop policy if exists fadfada_media_delete on storage.objects;
create policy fadfada_media_delete on storage.objects for delete to authenticated
  using (
    bucket_id = 'fadfada-media'
    and (storage.foldername(name))[2] = auth.uid()::text
  );

-- =====================================================================
--  10. First admin
--  After creating your account in the app, run:
--    update public.profiles set role = 'admin' where username = 'YOUR_USERNAME';
-- =====================================================================
