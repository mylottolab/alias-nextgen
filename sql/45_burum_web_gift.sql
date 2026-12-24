-- =====================================================================
-- 45 · 누름 · 바로너 · 안심 긴급 · AI 시간 — 웹 선물 · 대신 붙여 주기 (2026-12-24) — 부름 서버(azredlrnvsssfjytaotb)에서 한 번 Run
--
--   웹(burum.kr/burum_gift.html · 바로너도 같은 화면)에서 카드로 사서
--     「내 계정에」 · 「@아이디로 선물」 · 「선물 번호 · 링크」 · 🛠 「위브에 맡기기」 로 보냅니다.
--   상품: 누름(바로너) 라인 1개월 · 12개월 · 추가(음성 · 영상 · 보관) / 안심 긴급 1개월 · 12개월 / AI 시간 30분 · 60분
--   누름 상품은 「라인」에 붙으므로, 받는 분이 받을 때 자기 라인(만든 분 · 짝 모두)을 고릅니다.
--   (부름 대화 · 전화 이용권은 다음 단계 — 원래 결제 함수의 소스를 확인한 뒤)
--
--   ① _burum_web_item        상품 · 값 (누름 · 안심 긴급 값은 설정 표에서 읽음)
--   ② _burum_web_grant       한 사람(+라인)에게 넣기 — nureum_apply · sos_extend_for_user · interp_credit 를 그대로 씀
--   ③ burum_web_orders · burum_gifts · 준비 / 결제 뒤 / 결과 / 선물 보기 · 받기 · 내 라인 고르기
--   ④ admin_burum_gift_requests · admin_burum_gift_install   운영자
--   다시 돌려도 안전합니다. 맨 아래 'burum web gift ok' 가 나오면 끝.
-- =====================================================================
create extension if not exists pgcrypto;

-- ① 상품 ----------------------------------------------------------------
create or replace function public._burum_web_item(p_sku text)
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare n nureum_settings; s sos_settings;
begin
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

-- 그 사람이 쓰는(만든 분 · 짝) 살아 있는 누름 라인
create or replace function public._burum_lines_of(p_user uuid)
returns setof nureum_lines language sql stable security definer set search_path = public as $$
  select l.* from nureum_lines l
   where l.ended_at is null
     and (l.owner_id = p_user or exists (select 1 from link_sides ls where ls.link_id = l.link_id and ls.account_id = p_user))
   order by l.created_at
$$;

-- ② 넣기 -----------------------------------------------------------------
create table if not exists public.burum_gift_log (   -- 안심 긴급: 같은 주문 · 선물은 한 번만
  ref     text primary key,
  user_id uuid not null,
  sku     text not null,
  qty     int  not null,
  at      timestamptz not null default now()
);
alter table public.burum_gift_log enable row level security;
revoke all on public.burum_gift_log from anon, authenticated;
grant all on public.burum_gift_log to service_role;

create or replace function public._burum_web_grant(p_user uuid, p_sku text, p_qty int, p_ref text, p_line uuid)
returns jsonb language plpgsql security definer set search_path = public as $$
declare it jsonb := _burum_web_item(p_sku); v_line uuid := p_line; v_n int; r json; v_until timestamptz;
begin
  if it is null or p_user is null then return jsonb_build_object('ok', false, 'error', 'bad_args'); end if;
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

-- ③ 주문 · 선물 ----------------------------------------------------------
create table if not exists public.burum_web_orders (
  oid          text primary key,                    -- 이니시스 주문번호 (BRMW_…)
  view_key     text not null,
  buyer        uuid,
  email        text,
  sku          text not null,
  qty          int  not null,
  to_user      uuid,
  message      text,
  sender_name  text,
  req_memo     text,
  amount_krw   int  not null,
  site         text,                                -- 'burum' · 'baronu' (어디로 돌려보낼지)
  status       text not null default 'pending' check (status in ('pending', 'completed', 'failed')),
  result       jsonb,
  gift_code    text,
  created_at   timestamptz not null default now(),
  completed_at timestamptz,
  req_done_at  timestamptz
);
alter table public.burum_web_orders enable row level security;
revoke all on public.burum_web_orders from anon, authenticated;
grant all on public.burum_web_orders to service_role;

create table if not exists public.burum_gifts (
  code         text primary key,
  oid          text not null unique,
  sku          text not null,
  qty          int  not null,
  sender_name  text,
  message      text,
  status       text not null default 'paid' check (status in ('paid', 'redeemed', 'canceled')),
  redeemed_by  uuid,
  redeemed_at  timestamptz,
  installed_by text,
  created_at   timestamptz not null default now()
);
alter table public.burum_gifts enable row level security;
revoke all on public.burum_gifts from anon, authenticated;
grant all on public.burum_gifts to service_role;

create or replace function public._burum_code(n int) returns text language plpgsql volatile as $$
declare a text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; c text := ''; i int;
begin for i in 1..n loop c := c || substr(a, 1 + floor(random() * length(a))::int, 1); end loop; return c; end $$;

create or replace function public.burum_web_order_new(p_buyer uuid, p_email text, p_sku text, p_qty int, p_to text,
                                                      p_message text, p_sender text, p_memo text, p_site text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare it jsonb := _burum_web_item(p_sku); v_to uuid; v_oid text; v_key text; v_amount int;
begin
  if it is null then return jsonb_build_object('ok', false, 'error', 'bad_sku'); end if;
  if coalesce(p_qty, 0) < 1 or p_qty > (it->>'max')::int then return jsonb_build_object('ok', false, 'error', 'bad_qty'); end if;
  if p_buyer is null and coalesce(p_email, '') !~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' then return jsonb_build_object('ok', false, 'error', 'bad_email'); end if;
  v_amount := (it->>'price')::int * p_qty;
  if p_buyer is null and v_amount > 100000 then return jsonb_build_object('ok', false, 'error', 'guest_limit'); end if;
  if coalesce(trim(p_to), '') <> '' then
    v_to := _ppo_find_user(p_to);
    if v_to is null then return jsonb_build_object('ok', false, 'error', 'no_user'); end if;
    -- 누름 상품을 바로 보낼 때: 받는 분 라인이 딱 하나여야 바로 붙일 수 있음(아니면 선물 번호로)
    if it->>'kind' = 'line' and (select count(*) from _burum_lines_of(v_to)) <> 1 then
      return jsonb_build_object('ok', false, 'error', case when (select count(*) from _burum_lines_of(v_to)) = 0 then 'to_no_line' else 'to_many_lines' end); end if;
  end if;
  v_oid := 'BRMW_' || to_char(now(), 'YYMMDDHH24MISS') || '_' || _burum_code(6);
  v_key := _burum_code(16);
  insert into burum_web_orders(oid, view_key, buyer, email, sku, qty, to_user, message, sender_name, req_memo, amount_krw, site)
  values (v_oid, v_key, p_buyer, nullif(lower(trim(coalesce(p_email, ''))), ''), p_sku, p_qty, v_to,
          left(nullif(trim(coalesce(p_message, '')), ''), 200), left(nullif(trim(coalesce(p_sender, '')), ''), 30),
          left(nullif(trim(coalesce(p_memo, '')), ''), 300), v_amount, case when p_site = 'baronu' then 'baronu' else 'burum' end);
  return jsonb_build_object('ok', true, 'oid', v_oid, 'key', v_key, 'amount', v_amount,
                            'goodname', (it->>'name') || case when p_qty > 1 then ' × ' || p_qty else '' end);
end $$;

create or replace function public.burum_web_order_paid(p_oid text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare w burum_web_orders; r jsonb; v_code text;
begin
  select * into w from burum_web_orders where oid = p_oid for update;
  if w.oid is null then return jsonb_build_object('ok', false, 'error', 'no_order'); end if;
  if w.status = 'completed' then return coalesce(w.result, '{}'::jsonb) || jsonb_build_object('already', true); end if;
  if w.to_user is not null then
    r := _burum_web_grant(w.to_user, w.sku, w.qty, 'web:' || w.oid, null);
    if coalesce((r->>'ok')::boolean, false) then r := r || jsonb_build_object('applied', true); end if;
  end if;
  if r is null or not coalesce((r->>'ok')::boolean, false) then   -- 바로 못 붙였으면(라인이 바뀜 등) 선물 번호로 — 돈 받고 못 드리는 일 없게
    loop v_code := _burum_code(12); exit when not exists (select 1 from burum_gifts where code = v_code); end loop;
    insert into burum_gifts(code, oid, sku, qty, sender_name, message) values (v_code, w.oid, w.sku, w.qty, w.sender_name, w.message);
    r := jsonb_build_object('ok', true, 'gift', true, 'code', v_code, 'fallback', w.to_user is not null);
  end if;
  update burum_web_orders set status = 'completed', result = r, gift_code = v_code, completed_at = now() where oid = p_oid;
  return r;
end $$;

create or replace function public.burum_web_order_result(p_oid text, p_key text)
returns jsonb language sql stable security definer set search_path = public as $$
  select coalesce((select jsonb_build_object('ok', true, 'status', w.status, 'sku', w.sku, 'qty', w.qty, 'sender', w.sender_name, 'site', w.site,
                                             'asked', w.req_memo is not null, 'code', w.gift_code, 'applied', coalesce((w.result->>'applied')::boolean, false),
                                             'fallback', coalesce((w.result->>'fallback')::boolean, false), 'until', w.result->>'until', 'error', w.result->>'error')
                     from burum_web_orders w where w.oid = p_oid and w.view_key = p_key),
                  jsonb_build_object('ok', false, 'error', 'no_order'));
$$;

create or replace function public.burum_gift_peek(p_code text)
returns jsonb language sql stable security definer set search_path = public as $$
  select coalesce((select jsonb_build_object('ok', true, 'sku', g.sku, 'qty', g.qty, 'sender', g.sender_name, 'message', g.message,
                                             'status', g.status, 'got', coalesce(g.redeemed_by = auth.uid(), false), 'name', _burum_web_item(g.sku)->>'name')
                     from burum_gifts g where g.code = upper(regexp_replace(coalesce(p_code, ''), '[^0-9A-Za-z]', '', 'g'))),
                  jsonb_build_object('ok', false, 'error', 'no_gift'));
$$;

-- 받는 분 화면: 내 누름 라인 목록 (만든 분 · 짝)
create or replace function public.burum_gift_my_lines()
returns jsonb language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'owner', l.owner_id = auth.uid(), 'until', l.plan_until,
           'name', (select s.name from nureum_sides s where s.line_id = l.id and s.account_id = auth.uid() limit 1)) order by l.created_at), '[]'::jsonb)
    from _burum_lines_of(auth.uid()) l
$$;

create or replace function public._burum_gift_take(p_code text, p_user uuid, p_line uuid, p_by text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare g burum_gifts; r jsonb;
begin
  if p_user is null then return jsonb_build_object('ok', false, 'error', 'login'); end if;
  select * into g from burum_gifts where code = upper(regexp_replace(coalesce(p_code, ''), '[^0-9A-Za-z]', '', 'g')) for update;
  if g.code is null then return jsonb_build_object('ok', false, 'error', 'no_gift'); end if;
  if g.status = 'redeemed' then return jsonb_build_object('ok', false, 'error', 'used', 'got', g.redeemed_by = p_user); end if;
  if g.status <> 'paid' then return jsonb_build_object('ok', false, 'error', 'canceled'); end if;
  r := _burum_web_grant(p_user, g.sku, g.qty, 'gift:' || g.code, p_line);
  if not coalesce((r->>'ok')::boolean, false) then return r; end if;
  update burum_gifts set status = 'redeemed', redeemed_by = p_user, redeemed_at = now(), installed_by = p_by where code = g.code;
  if p_by = 'staff' then update burum_web_orders set req_done_at = now() where oid = g.oid; end if;
  return r || jsonb_build_object('gift', true, 'sku', g.sku);
end $$;
create or replace function public.burum_gift_redeem(p_code text, p_line uuid default null)
returns jsonb language sql security definer set search_path = public as $$ select _burum_gift_take(p_code, auth.uid(), p_line, 'self') $$;

-- ④ 운영자 --------------------------------------------------------------
create or replace function public.admin_burum_gift_requests()
returns jsonb language plpgsql stable security definer set search_path = public as $$
begin
  if not coalesce(weave_is_admin(), false) then raise exception 'not_admin'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('oid', w.oid, 'sku', w.sku, 'name', _burum_web_item(w.sku)->>'name', 'qty', w.qty, 'sender', w.sender_name,
           'memo', w.req_memo, 'email', w.email, 'created_at', w.created_at, 'status', w.status, 'code', w.gift_code, 'g_status', g.status, 'done_at', w.req_done_at)
           order by w.created_at desc)
    from burum_web_orders w left join burum_gifts g on g.code = w.gift_code
   where w.req_memo is not null and w.created_at > now() - interval '90 days'), '[]'::jsonb);
end $$;
create or replace function public.admin_burum_gift_install(p_code text, p_login text)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v uuid;
begin
  if not coalesce(weave_is_admin(), false) then raise exception 'not_admin'; end if;
  v := _ppo_find_user(p_login);
  if v is null then return jsonb_build_object('ok', false, 'error', 'no_user'); end if;
  return _burum_gift_take(p_code, v, null, 'staff');   -- 누름 상품은 받는 분 라인이 하나일 때 그 라인에
end $$;

-- 권한 -----------------------------------------------------------------
revoke all on function public._burum_web_item(text), public._burum_lines_of(uuid), public._burum_web_grant(uuid, text, int, text, uuid),
  public._burum_code(int), public._burum_gift_take(text, uuid, uuid, text),
  public.burum_web_order_new(uuid, text, text, int, text, text, text, text, text), public.burum_web_order_paid(text) from public, anon, authenticated;
grant execute on function public.burum_web_order_new(uuid, text, text, int, text, text, text, text, text), public.burum_web_order_paid(text) to service_role;
revoke all on function public.burum_web_order_result(text, text), public.burum_gift_peek(text) from public;
grant execute on function public.burum_web_order_result(text, text), public.burum_gift_peek(text) to anon, authenticated;
revoke all on function public.burum_gift_redeem(text, uuid), public.burum_gift_my_lines(), public.admin_burum_gift_requests(), public.admin_burum_gift_install(text, text) from public, anon;
grant execute on function public.burum_gift_redeem(text, uuid), public.burum_gift_my_lines(), public.admin_burum_gift_requests(), public.admin_burum_gift_install(text, text) to authenticated;

select 'burum web gift ok' as result, (select count(*) from public.burum_web_orders) as web_orders;
