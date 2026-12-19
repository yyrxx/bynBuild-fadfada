
-- FADFADA: Private group privacy and safe join requests

begin;

create or replace function public.can_join_group(p_group uuid, p_status text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select
    auth.uid() is not null
    and exists (
      select 1
      from public.groups g
      where g.id = p_group
        and (
          (g.is_private = false and p_status = 'active')
          or
          (g.is_private = true and p_status = 'pending')
        )
    );
$$;

revoke all on function public.can_join_group(uuid, text)
from public, anon;

grant execute on function public.can_join_group(uuid, text)
to authenticated;

drop policy if exists group_members_join on public.group_members;

create policy group_members_join
on public.group_members
for insert
to authenticated
with check (
  user_id = auth.uid()
  and role = 'member'
  and public.can_join_group(group_id, status)
);

create or replace view public.feed as
select
  p.id,
  p.body,
  p.category,
  p.created_at,
  p.comments_disabled,
  case when pr.show_nick then pr.nickname else null end as author_nick,
  (select count(*) from public.likes l where l.post_id = p.id) as likes_count,
  (select count(*) from public.comments c where c.post_id = p.id and not c.hidden) as comments_count,
  exists (select 1 from public.likes l where l.post_id = p.id and l.user_id = auth.uid()) as liked,
  exists (select 1 from public.saves s where s.post_id = p.id and s.user_id = auth.uid()) as saved,
  (p.user_id = auth.uid()) as mine,
  p.media_url,
  p.media_type,
  p.group_id,
  case when pr.show_nick then pr.avatar_url else null end as author_avatar_url
from public.posts p
join public.profiles pr on pr.id = p.user_id
where not p.hidden
  and not exists (
    select 1 from public.blocks b
    where b.blocker = auth.uid() and b.blocked = p.user_id
  )
  and (
    p.group_id is null
    or exists (
      select 1
      from public.groups g
      where g.id = p.group_id
        and (
          g.is_private = false
          or g.owner_id = auth.uid()
          or public.is_active_group_member(g.id)
        )
    )
  );

commit;

notify pgrst, 'reload schema';
