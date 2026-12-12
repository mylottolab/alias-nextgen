-- =====================================================================
-- 부름 · 누름 · 바로너 · 와파 — 단체방 대화에 프로필 사진 (2026-12-12) · 부름 Supabase SQL Editor 에서 Run
--   단체방에서 말한 사람 동그라미에, 그 사람이 이 방에서 쓰는 별칭의 사진(personas.avatar_url)을 보여 줍니다.
--   · 이 방 사람(link_sides)만 부를 수 있고, 이 방 사람들의 사진 경로만 돌려줍니다.
--   · 사진을 안 넣은 사람은 예전처럼 색 동그라미 + 첫 글자.
--   새 표 없음. 다시 돌려도 안전합니다. 맨 아래 'room faces ok'
-- =====================================================================
create or replace function public.room_faces(p_link_id uuid)
returns table(side_id uuid, avatar text)
language sql stable security definer set search_path = public as $$
  select s.id, p.avatar_url::text
    from link_sides s
    join personas p on p.id = s.persona_id
   where s.link_id = p_link_id
     and p.avatar_url is not null and p.avatar_url <> ''
     and exists (select 1 from link_sides me where me.link_id = p_link_id and me.account_id = auth.uid())
$$;
revoke all on function public.room_faces(uuid) from public, anon;
grant execute on function public.room_faces(uuid) to authenticated;

select 'room faces ok' as result;
