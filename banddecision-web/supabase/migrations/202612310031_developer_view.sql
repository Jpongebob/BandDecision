-- 031: one membership may preview leader screens. Writes still use the original role.
begin;
create table if not exists private.developer_viewer (
  singleton boolean primary key default true check (singleton),
  band_id uuid not null,
  member_id uuid not null,
  user_id uuid not null references public.profiles(id) on delete cascade,
  foreign key (member_id, band_id) references public.band_members(id, band_id) on delete cascade
);
alter table private.developer_viewer enable row level security;
revoke all on private.developer_viewer from public, anon, authenticated;

create or replace function public.current_band_identity() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', p.id, 'nickname', p.nickname, 'band_id', m.band_id,
    'admin_unlocked', coalesce(private.is_band_leader(m.band_id), false),
    'code_enabled', c.band_id is not null, 'context_version', 1,
    'member', case when m.id is null then null else jsonb_build_object(
      'id', m.id, 'band_id', m.band_id, 'role', m.role,
      'developer_view', m.role = 'member' and exists (
        select 1 from private.developer_viewer v
        where v.member_id = m.id and v.band_id = m.band_id and v.user_id = p.id
      ), 'part_label', m.part_label) end,
    'band', case when b.id is null then null else jsonb_build_object('id', b.id, 'name', b.name,'skill_enabled',b.skill_enabled,
      'leader_user_id', b.leader_user_id) end)
  from public.profiles p
  left join public.band_members m on m.user_id = p.id and m.status = 'active'
  left join public.bands b on b.id = m.band_id
  left join private.band_login_credentials c on c.band_id = m.band_id
  where p.id = private.actor_id()
$$;
revoke all on function public.current_band_identity() from public,anon;
grant execute on function public.current_band_identity() to authenticated;
notify pgrst,'reload schema';
commit;

-- Supabase SQL Editor에서 본인의 member_id를 확인한 뒤 별도 부여 SQL에 입력하세요.
select b.name, p.nickname, m.part_label, m.id as member_id, m.role
from public.band_members m join public.bands b on b.id=m.band_id
join public.profiles p on p.id=m.user_id
where m.status='active' and b.name='니은밴드'
order by m.joined_at;
