-- =====================================================================
-- 46 · 부름 대화 · 전화 이용권(3 · 6 · 12개월)도 웹 선물로 (2026-12-24) — 부름 서버에서 45 다음에 한 번 Run
--
--   45 의 웹 선물 장치(burum_gift.html · 함수 burum-web-pay)에 부름 이용권을 더합니다.
--   값은 부름 요금표(alias_pricing_plans · 보통 등급 · 판매 중)에서 읽고,
--   넣기는 원래 웹 결제(alias-plan-inicis-return)와 똑같이 extend_plan_for_user(받는 분, 개월) 를 씁니다.
--   45 의 두 함수(_burum_web_item · _burum_web_grant)를 「이용권」 한 갈래만 더해 다시 만듭니다. 나머지는 그대로.
--   다시 돌려도 안전합니다. 맨 아래 'burum pass gift ok' 가 나오면 끝.
-- =====================================================================
do $$ begin
  if to_regprocedure('public._burum_web_grant(uuid, text, integer, text, uuid)') is null then
    raise exception '45_burum_web_gift.sql 을 먼저 Run 해 주세요.'; end if;
  if to_regprocedure('public.extend_plan_for_user(uuid, integer)') is null then
    raise exception '멈춤: extend_plan_for_user(uuid, int) 가 없습니다. 부름 서버가 맞는지 확인해 주세요.'; end if;
end $$;

create or replace function public._burum_web_item(p_sku text)
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare n nureum_settings; s sos_settings; v_m int; v_p int;
begin
  -- 46: 부름 대화 · 전화 이용권 (burum_pass_3m · 6m · 12m)
  if p_sku ~ '^burum_pass_(3|6|12)m$' then
    v_m := substring(p_sku from 'burum_pass_(\d+)m')::int;
    select price_krw into v_p from alias_pricing_plans where tier = 'standard' and is_active and duration_months = v_m limit 1;
    if v_p is null then return null; end if;
    return jsonb_build_object('kind', 'plan', 'months', v_m, 'price', v_p, 'max', 1, 'name', '부름 대화 · 전화 이용권 ' || v_m || '개월');
  end if;
  select * into n from nureum_settings where id = 1;
  select * into s from sos_settings where id = 1;
  return case p_sku
    when 'nureum_1m'      then jsonb_build_object('kind', 'line', 'nk', '1m', 'price', n.price_1m, 'max', 12, 'name', '누름 라인 1개월권')
    when 'nureum_12m'     then jsonb_build_object('kind', 'line', 'nk', '12m', 'price', n.price_12m, 'max', 2, 'name', '누름 라인 12개월권')
    when 'nureum_voice'   then jsonb_build_object('kind', 'line', 'nk', 'voice', 'price', n.extra_price, 'max', 10, 'name', '누름 음성 +' || n.extra_voice_min || '분')
    when 'nureum_video'   then jsonb_build_object('kind', 'line', 'nk', 'video', 'price', n.extra_price, 'max', 10, 'name', '누름 영상 +' || n.extra_video_min || '분')
    when 'nureum_storage' then jsonb_build_object('kind', 'line', 'nk', 'storage', 'price', n.extra_price, 'max', 10, 'name', '누름 보관 +1GB')
    when 'sos_1m'         then jsonb_build_object('kind', 'sos', 'months', 1, 'price', s.price_1m, 'max', 12, 'name', '안심 긴급 1개월')
    when 'sos_12m'        then jsonb_build_object('kind', 'sos', 'months', 12, 'price', s.price_12m, 'max', 2, 'name', '안심 긴급 12개월')
    when 'interp_30'      then jsonb_build_object('kind', 'interp', 'sec', 1800, 'price', 6600, 'max', 10, 'name', 'AI 시간 30분')
    when 'interp_60'      then jsonb_build_object('kind', 'interp', 'sec', 3600, 'price', 12100, 'max', 10, 'name', 'AI 시간 60분')
    else null end;
end $$;

create or replace function public._burum_web_grant(p_user uuid, p_sku text, p_qty int, p_ref text, p_line uuid)
returns jsonb language plpgsql security definer set search_path = public as $$
declare it jsonb := _burum_web_item(p_sku); v_line uuid := p_line; v_n int; r json; v_until timestamptz;
begin
  if it is null or p_user is null then return jsonb_build_object('ok', false, 'error', 'bad_args'); end if;
  if it->>'kind' = 'plan' then   -- 46: 부름 이용권 — 원래 웹 결제와 같은 함수로
    begin
      insert into burum_gift_log(ref, user_id, sku, qty) values (p_ref, p_user, p_sku, p_qty);
    exception when unique_violation then
      return jsonb_build_object('ok', true, 'dup', true, 'kind', 'plan');
    end;
    perform extend_plan_for_user(p_user, (it->>'months')::int);
    return jsonb_build_object('ok', true, 'kind', 'plan', 'months', (it->>'months')::int);
  end if;
  if it->>'kind' = 'line' then
    if v_line is null then   -- 고르지 않았으면 라인이 하나일 때만
      select count(*) into v_n from _burum_lines_of(p_user);
      if v_n = 0 then return jsonb_build_object('ok', false, 'error', 'no_line'); end if;
      if v_n > 1 then return jsonb_build_object('ok', false, 'error', 'pick_line'); end if;
      select id into v_line from _burum_lines_of(p_user) limit 1;
    elsif not exists (select 1 from _burum_lines_of(p_user) x where x.id = v_line) then
      return jsonb_build_object('ok', false, 'error', 'not_my_line');
    end if;
    r := nureum_apply(v_line, it->>'nk', p_qty, (it->>'price')::int * p_qty, p_ref, 'web_gift', p_user);
    if not coalesce((r->>'ok')::boolean, false) then return r::jsonb; end if;
    return jsonb_build_object('ok', true, 'kind', 'line', 'line', v_line, 'until', r->>'plan_until', 'dup', coalesce((r->>'dup')::boolean, false));
  elsif it->>'kind' = 'sos' then
    begin
      insert into burum_gift_log(ref, user_id, sku, qty) values (p_ref, p_user, p_sku, p_qty);
    exception when unique_violation then
      return jsonb_build_object('ok', true, 'dup', true, 'kind', 'sos');
    end;
    v_until := sos_extend_for_user(p_user, (it->>'months')::int * p_qty);
    return jsonb_build_object('ok', true, 'kind', 'sos', 'until', v_until);
  else
    return interp_credit(p_user, (it->>'sec')::int * p_qty, 'gift', p_ref, '웹 선물 ' || p_sku) || jsonb_build_object('kind', 'interp');
  end if;
end $$;

revoke all on function public._burum_web_item(text), public._burum_web_grant(uuid, text, int, text, uuid) from public, anon, authenticated;

select 'burum pass gift ok' as result,
       (select string_agg(duration_months || '개월 ' || price_krw || '원', ' · ' order by duration_months)
          from public.alias_pricing_plans where tier = 'standard' and is_active) as prices;
