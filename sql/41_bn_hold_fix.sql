-- 부름번호: 번호를 남에게 넘겨 0개가 된 분이 새 번호를 살 수 없던 문제 (2026-11-29)
--   원인: bn_hold 는 "번호가 하나도 없으면 무료로 고르세요(use_free)" 라고 막고,
--         무료 고르기(bn_claim_free)는 "무료는 이미 썼어요(not_first)" 라고 막아 어느 쪽도 안 됐습니다.
--   고침: 무료를 이미 쓴 분은 번호가 0개여도 3,300원 새 번호를 살 수 있게(화면의 판단과 같게).
do $$
declare d text; d2 text;
begin
  d := pg_get_functiondef('public.bn_hold(text,text,text,uuid)'::regprocedure);
  d2 := replace(d,
    'if not exists (select 1 from burum_numbers where account_id = v_me) then',
    'if not exists (select 1 from burum_numbers where account_id = v_me)
       and not exists (select 1 from burum_number_free_used where account_id = v_me) then');
  if d2 = d then raise exception '바꿀 곳을 찾지 못했습니다 — 이미 고쳐졌거나 함수가 달라졌습니다'; end if;
  execute d2;
end $$;
select 'bn_hold fixed' as result,
       pg_get_functiondef('public.bn_hold(text,text,text,uuid)'::regprocedure) like '%burum_number_free_used%' as ok;
