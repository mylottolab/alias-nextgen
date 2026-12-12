-- =====================================================================
-- 부름 · 와파 · 누름 · 바로너 — 임시연락처 알림에서 바로 [답장] · [읽음] (2026-12-12) · 부름 Supabase SQL Editor 에서 Run
--
--   1회용 임시연락처로 상대가 글을 보내면, 주인 폰 위에 알림이 뜨고 그 자리에서 [읽음] [답장].
--   · temp_qr_targets()   alias-temp-push 가 부름 — 받는 폰이 주인 것인지 · 답장 되는 새 앱(qr1)인지 · 대화가 열려 있는지
--   · temp_quick_reply()  alias-quick-reply 가 부름 — 답장 저장(주인 글) · 읽음 표시
--   두 함수는 temp_push_key()(이미 있는 비밀값)를 아는 서버 함수만 부를 수 있습니다(quick_reply.sql 과 같은 방식).
--   답장 검사는 temp_owner_send 와 같습니다(카드가 살아 있고 · 대화가 열려 있고 · 글 4000자 이하).
--   새 표 없음. 다시 돌려도 안전합니다. 맨 아래 'temp quick reply ok'
-- =====================================================================
create or replace function public.temp_qr_targets(p_key text, p_thread uuid, p_tokens text[])
returns table(token text, caps text, can_reply boolean)
language plpgsql stable security definer set search_path = public as $$
declare t temp_threads; c temp_cards;
begin
  if p_key is null or p_key <> temp_push_key() then return; end if;
  select * into t from temp_threads where id = p_thread;
  if t.id is null then return; end if;
  select * into c from temp_cards where id = t.card_id;
  return query
    select d.push_token::text, coalesce(d.caps, '')::text, (temp_alive(c) and t.status = 'open')
      from devices d
     where d.account_id = c.owner_account_id and d.push_token = any(p_tokens);
end $$;
revoke all on function public.temp_qr_targets(text, uuid, text[]) from public, authenticated;
grant execute on function public.temp_qr_targets(text, uuid, text[]) to anon;

create or replace function public.temp_quick_reply(p_key text, p_thread uuid, p_action text, p_text text default null)
returns jsonb language plpgsql volatile security definer set search_path = public as $$
declare t temp_threads; c temp_cards; v_id bigint; b text := btrim(coalesce(p_text, ''));
begin
  if p_key is null or p_key <> temp_push_key() then return jsonb_build_object('ok', false, 'error', 'forbidden'); end if;
  select * into t from temp_threads where id = p_thread;
  if t.id is null then return jsonb_build_object('ok', false, 'error', 'not_found'); end if;
  select * into c from temp_cards where id = t.card_id;
  if p_action = 'read' then
    update temp_threads set owner_read_at = now() where id = t.id;
    return jsonb_build_object('ok', true, 'read', true);
  end if;
  if p_action <> 'reply' then return jsonb_build_object('ok', false, 'error', 'bad_action'); end if;
  if not temp_alive(c) or t.status <> 'open' then return jsonb_build_object('ok', false, 'error', 'temp_ended'); end if;
  if b = '' or length(b) > 4000 then return jsonb_build_object('ok', false, 'error', 'bad_body'); end if;
  insert into temp_messages (thread_id, sender, body) values (t.id, 'owner', b) returning id into v_id;
  update temp_threads set last_activity_at = now(), owner_read_at = now() where id = t.id;
  return jsonb_build_object('ok', true, 'id', v_id);
end $$;
revoke all on function public.temp_quick_reply(text, uuid, text, text) from public, authenticated;
grant execute on function public.temp_quick_reply(text, uuid, text, text) to anon;

select 'temp quick reply ok' as result;
