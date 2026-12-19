-- FADFADA · Supabase schema. Run once in: Supabase > SQL Editor.

create extension if not exists pgcrypto;

-- ============================================================ tables
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nickname text check (char_length(nickname) <= 20),
  show_nick boolean not null default false,
  notify boolean not null default true,
  is_admin boolean not null default false,
  banned boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.posts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 1000),
  category text not null,
  comments_disabled boolean not null default false,
  hidden boolean not null default false,
  crisis boolean not null default false,
  reviewed boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 500),
  hidden boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.likes (
  user_id uuid not null references public.profiles(id) on delete cascade,
  post_id uuid not null references public.posts(id) on delete cascade,
  primary key (user_id, post_id)
);

create table public.saves (
  user_id uuid not null references public.profiles(id) on delete cascade,
  post_id uuid not null references public.posts(id) on delete cascade,
  primary key (user_id, post_id)
);

create table public.blocks (
  blocker uuid not null references public.profiles(id) on delete cascade,
  blocked uuid not null references public.profiles(id) on delete cascade,
  primary key (blocker, blocked)
);

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('post', 'comment')),
  target_id uuid not null,
  reason text,
  status text not null default 'open',
  created_at timestamptz not null default now(),
  unique (reporter, target_type, target_id)
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  post_id uuid references public.posts(id) on delete cascade,
  kind text not null default 'comment',
  read boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.banned_words (word text primary key);
insert into public.banned_words values
  ('سأقتلك'), ('سأذبحك'), ('اقتلك'), ('اغتصبك'), ('kill you'), ('rape you');

create index on public.posts (created_at desc);
create index on public.comments (post_id, created_at);
create index on public.likes (post_id);
create index on public.saves (user_id);
create index on public.notifications (user_id, created_at desc);

-- ============================================================ new user -> profile
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id) values (new.id) on conflict do nothing;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ============================================================ content filter
-- Blocks personal info (email, links, phone-like numbers) and banned words.
create function public.clean(t text) returns void
language plpgsql stable security definer set search_path = public as $$
declare w text;
begin
  if t ~* '[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}'
     or t ~* '(https?://|www\.)'
     or t ~ '[0-9٠-٩۰-۹](?:[ .-]?[0-9٠-٩۰-۹]){8,}' then
    raise exception 'PERSONAL_INFO';
  end if;
  for w in select word from public.banned_words loop
    if position(lower(w) in lower(t)) > 0 then
      raise exception 'BAD_CONTENT';
    end if;
  end loop;
end $$;

-- ============================================================ guards (rate limit, ban, filter)
create function public.posts_guard() returns trigger language plpgsql as $$
begin
  if exists (select 1 from public.profiles where id = new.user_id and banned) then
    raise exception 'BANNED_USER';
  end if;
  if (select count(*) from public.posts where user_id = new.user_id and created_at > now() - interval '1 hour') >= 5 then
    raise exception 'RATE_LIMIT';
  end if;
  perform public.clean(new.body);
  new.crisis := new.body ~* '(انتحر|اقتل نفسي|أقتل نفسي|ابي اموت|أبي أموت|اريد ان اموت|أريد أن أموت|انهي حياتي|أنهي حياتي|suicide|kill myself|end my life|want to die)';
  return new;
end $$;
create trigger posts_guard before insert on public.posts
  for each row execute function public.posts_guard();

create function public.comments_guard() returns trigger language plpgsql as $$
begin
  if exists (select 1 from public.profiles where id = new.user_id and banned) then
    raise exception 'BANNED_USER';
  end if;
  if (select comments_disabled from public.posts where id = new.post_id) then
    raise exception 'COMMENTS_OFF';
  end if;
  if (select count(*) from public.comments where user_id = new.user_id and created_at > now() - interval '1 hour') >= 30 then
    raise exception 'RATE_LIMIT';
  end if;
  perform public.clean(new.body);
  return new;
end $$;
create trigger comments_guard before insert on public.comments
  for each row execute function public.comments_guard();

create function public.comments_notify() returns trigger language plpgsql as $$
declare a uuid;
begin
  select user_id into a from public.posts where id = new.post_id;
  if a is not null and a <> new.user_id
     and exists (select 1 from public.profiles where id = a and notify) then
    insert into public.notifications (user_id, post_id, kind) values (a, new.post_id, 'comment');
  end if;
  return null;
end $$;
create trigger comments_notify after insert on public.comments
  for each row execute function public.comments_notify();

create function public.profiles_guard() returns trigger language plpgsql as $$
begin
  new.nickname := nullif(btrim(new.nickname), '');
  if new.nickname is not null then perform public.clean(new.nickname); end if;
  return new;
end $$;
create trigger profiles_guard before insert or update of nickname on public.profiles
  for each row execute function public.profiles_guard();

-- ============================================================ views (author id is never exposed)
create view public.feed as
select p.id, p.body, p.category, p.created_at, p.comments_disabled,
  case when pr.show_nick then pr.nickname end as author_nick,
  (select count(*) from public.likes l where l.post_id = p.id) as likes_count,
  (select count(*) from public.comments c where c.post_id = p.id and not c.hidden) as comments_count,
  exists (select 1 from public.likes l where l.post_id = p.id and l.user_id = auth.uid()) as liked,
  exists (select 1 from public.saves s where s.post_id = p.id and s.user_id = auth.uid()) as saved,
  (p.user_id = auth.uid()) as mine
from public.posts p
join public.profiles pr on pr.id = p.user_id
where not p.hidden
  and not exists (select 1 from public.blocks b where b.blocker = auth.uid() and b.blocked = p.user_id);

create view public.comments_feed as
select c.id, c.post_id, c.body, c.created_at, (c.user_id = auth.uid()) as mine
from public.comments c
where not c.hidden
  and not exists (select 1 from public.blocks b where b.blocker = auth.uid() and b.blocked = c.user_id);

-- ============================================================ user functions
create function public.me() returns uuid language plpgsql stable as $$
declare u uuid := auth.uid();
begin
  if u is null then raise exception 'AUTH'; end if;
  return u;
end $$;

create function public.create_post(p_body text, p_category text) returns uuid
language plpgsql security definer set search_path = public as $$
declare i uuid;
begin
  if p_category not in ('general', 'love', 'family', 'work', 'study', 'health', 'friends', 'dreams') then
    raise exception 'BAD_CONTENT';
  end if;
  insert into posts (user_id, body, category) values (me(), btrim(p_body), p_category) returning id into i;
  return i;
end $$;

create function public.add_comment(p_post uuid, p_body text) returns void
language plpgsql security definer set search_path = public as $$
begin
  insert into comments (post_id, user_id, body) values (p_post, me(), btrim(p_body));
end $$;

create function public.set_like(p_post uuid, p_on boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_on then
    insert into likes (user_id, post_id) values (me(), p_post) on conflict do nothing;
  else
    delete from likes where user_id = me() and post_id = p_post;
  end if;
end $$;

create function public.set_save(p_post uuid, p_on boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_on then
    insert into saves (user_id, post_id) values (me(), p_post) on conflict do nothing;
  else
    delete from saves where user_id = me() and post_id = p_post;
  end if;
end $$;

create function public.report_item(p_type text, p_id uuid, p_reason text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_type not in ('post', 'comment') then raise exception 'BAD_CONTENT'; end if;
  insert into reports (reporter, target_type, target_id, reason)
    values (me(), p_type, p_id, left(p_reason, 100)) on conflict do nothing;
  -- auto-hide after 5 different reporters; moderators can restore it
  if (select count(*) from reports where target_type = p_type and target_id = p_id) >= 5 then
    if p_type = 'post' then update posts set hidden = true where id = p_id;
    else update comments set hidden = true where id = p_id; end if;
  end if;
end $$;

create function public.block_author(p_type text, p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare a uuid;
begin
  if p_type = 'post' then select user_id into a from posts where id = p_id;
  else select user_id into a from comments where id = p_id; end if;
  if a is not null and a <> me() then
    insert into blocks (blocker, blocked) values (me(), a) on conflict do nothing;
  end if;
end $$;

create function public.unblock_all() returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from blocks where blocker = me();
end $$;

create function public.delete_post(p_post uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from posts where id = p_post and user_id = me();
end $$;

create function public.delete_comment(p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from comments where id = p_id and user_id = me();
end $$;

create function public.set_comments_off(p_post uuid, p_off boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  update posts set comments_disabled = p_off where id = p_post and user_id = me();
end $$;

create function public.mark_notifications_read() returns void
language plpgsql security definer set search_path = public as $$
begin
  update notifications set read = true where user_id = me() and not read;
end $$;

create function public.delete_my_account() returns void
language plpgsql security definer set search_path = public as $$
begin
  delete from auth.users where id = me();
end $$;

-- ============================================================ admin functions
create function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select is_admin from profiles where id = auth.uid()), false)
$$;

create function public.admin_items()
returns table (kind text, ref uuid, target_type text, target_id uuid, body text,
               reason text, author uuid, hidden boolean, created_at timestamptz)
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'FORBIDDEN'; end if;
  return query
    select 'report'::text, r.id, r.target_type, r.target_id,
           coalesce(p.body, c.body), r.reason, coalesce(p.user_id, c.user_id),
           coalesce(p.hidden, c.hidden), r.created_at
    from reports r
    left join posts p on r.target_type = 'post' and p.id = r.target_id
    left join comments c on r.target_type = 'comment' and c.id = r.target_id
    where r.status = 'open'
    union all
    select 'crisis'::text, p.id, 'post'::text, p.id, p.body, 'crisis'::text,
           p.user_id, p.hidden, p.created_at
    from posts p where p.crisis and not p.reviewed
    order by 9 desc limit 200;
end $$;

create function public.admin_hide(p_type text, p_id uuid, p_hide boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'FORBIDDEN'; end if;
  if p_type = 'post' then update posts set hidden = p_hide where id = p_id;
  else update comments set hidden = p_hide where id = p_id; end if;
end $$;

create function public.admin_ban(p_user uuid, p_ban boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'FORBIDDEN'; end if;
  update profiles set banned = p_ban where id = p_user;
end $$;

create function public.admin_resolve(p_kind text, p_ref uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'FORBIDDEN'; end if;
  if p_kind = 'report' then update reports set status = 'closed' where id = p_ref;
  else update posts set reviewed = true where id = p_ref; end if;
end $$;

create function public.admin_add_word(p_word text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'FORBIDDEN'; end if;
  insert into banned_words (word) values (btrim(p_word)) on conflict do nothing;
end $$;

-- ============================================================ security
alter table public.profiles enable row level security;
alter table public.posts enable row level security;
alter table public.comments enable row level security;
alter table public.likes enable row level security;
alter table public.saves enable row level security;
alter table public.blocks enable row level security;
alter table public.reports enable row level security;
alter table public.notifications enable row level security;
alter table public.banned_words enable row level security;

create policy own_profile_select on public.profiles for select to authenticated using (id = auth.uid());
create policy own_profile_update on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());
create policy own_notifications on public.notifications for select to authenticated using (user_id = auth.uid());

revoke all on all tables in schema public from anon, authenticated;
revoke all on all functions in schema public from public, anon, authenticated;

grant select on public.feed, public.comments_feed, public.profiles, public.notifications to authenticated;
grant update (nickname, show_nick, notify) on public.profiles to authenticated;
grant execute on all functions in schema public to authenticated;

notify pgrst, 'reload schema'; 
