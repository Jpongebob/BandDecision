-- 031 결과에서 본인의 member_id를 복사해 아래 한 곳에 입력한 뒤 실행하세요.
-- 권한 해제 시에는 이 줄만 실행: delete from private.developer_viewer where singleton;
do $$
declare
  target uuid := '여기에 본인 member_id 입력';
begin
  insert into private.developer_viewer (band_id, member_id, user_id)
  select m.band_id, m.id, m.user_id
  from public.band_members m join public.bands b on b.id=m.band_id
  where m.id=target and m.status='active' and m.role='member' and b.name='니은밴드'
  on conflict (singleton) do update
  set band_id=excluded.band_id, member_id=excluded.member_id, user_id=excluded.user_id;
  if not found then raise exception '니은밴드의 활성 일반 멤버 ID를 확인하세요.'; end if;
end $$;
select b.name,p.nickname,m.part_label,m.role,'개발자 · 조회 전용' as access_mode
from private.developer_viewer v join public.band_members m on m.id=v.member_id
join public.profiles p on p.id=v.user_id join public.bands b on b.id=v.band_id;
