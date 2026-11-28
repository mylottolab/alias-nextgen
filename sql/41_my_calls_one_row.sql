-- =====================================================================
-- 통화기록 한 통화 = 한 줄 (2026-11-29) — 부름 서버에서 한 번 Run
--   같은 두 사람 사이에 대화방(별칭 연결)이 여러 개면, 한 통화가 방 수만큼 되풀이돼 보였습니다.
--   이제 통화마다 "내 쪽" 한 줄, "상대 쪽" 한 줄만 골라 붙입니다(건 쪽이 있으면 그쪽을 먼저).
--   돌려주는 칸은 그대로라 앱 화면은 손댈 필요 없습니다. 다시 돌려도 안전합니다.
-- =====================================================================
create or replace function public.my_calls(p_limit integer default 100)
 returns table(call_id uuid, link_id uuid, call_type text, mode text, outgoing boolean, ended_reason text,
               duration_seconds integer, my_face text, peer_label text, peer_display text, left_message text,
               created_at timestamp with time zone, peer_avatar text)
 language sql stable security definer set search_path to 'public'
as $function$
  select
    c.id, c.link_id, c.call_type, c.mode,
    (c.caller_side_id = me.id),
    c.ended_reason, c.duration_seconds,
    mp.display_name, me.peer_label, pp.display_name,
    c.left_message, c.created_at,
    pp.avatar_url
  from public.calls c
  join lateral (
    select ls.id, ls.persona_id, ls.peer_label, ls.account_id
      from public.link_sides ls
     where ls.link_id = c.link_id and ls.account_id = auth.uid()
     order by (ls.id = c.caller_side_id) desc, ls.id
     limit 1
  ) me on true
  join public.personas mp on mp.id = me.persona_id
  left join lateral (
    select ls.persona_id
      from public.link_sides ls
     where ls.link_id = c.link_id and ls.account_id <> me.account_id
     order by (ls.id = c.caller_side_id) desc, ls.id
     limit 1
  ) peer on true
  left join public.personas pp on pp.id = peer.persona_id
  where c.link_id in (select s.link_id from public.link_sides s where s.account_id = auth.uid())
  order by c.created_at desc
  limit p_limit;
$function$;

select 'my_calls ok' as result,
       (select count(*) from pg_proc where proname = 'my_calls') as functions;
