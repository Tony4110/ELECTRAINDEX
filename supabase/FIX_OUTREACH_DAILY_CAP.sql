-- ELECTRA INDEX — FIX_OUTREACH_DAILY_CAP : the daily email to new MCP publishers now leaves EVERY day, not one day in two.
-- Cause: the robot runs at 08:00 and counted the emails of the last 24 hours. Yesterday's 20 emails, sent a few seconds
--   after 08:00, were still inside that window, so the robot believed the daily quota was already used and sent nothing.
-- Fix: the quota now counts the last 20 hours. Still 20 emails per day at most. Nothing else changes.
-- Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").

create or replace function outreach_send(p_cap int default 20) returns int
language plpgsql security definer set search_path = public, net, vault as $$
declare r record; m jsonb; v_key text; rid bigint; n int := 0; v_done int;
begin
  select count(*) into v_done from notify_log
   where kind = 'outreach_new_mcp' and created_at > now() - interval '20 hours' and skipped is null;
  if v_done >= p_cap then return 0; end if;
  begin
    select decrypted_secret into v_key from vault.decrypted_secrets where name = 'resend_api_key' limit 1;
  exception when others then v_key := null;
  end;
  if coalesce(v_key, '') = '' then return 0; end if;

  for r in select o.* from outreach_mcp o where o.status = 'ready' order by o.created_at limit (p_cap - v_done) loop
    if exists (select 1 from outreach_suppress s where s.value in (lower(r.contact_email), r.domain))
       or exists (select 1 from page_followers f where lower(f.email) = lower(r.contact_email) and f.unsubscribed_at is not null) then
      update outreach_mcp set status = 'unsubscribed' where entity_id = r.entity_id; continue;
    end if;
    if exists (select 1 from notify_log nl where lower(nl.recipient) = lower(r.contact_email) and nl.skipped is null) then
      update outreach_mcp set status = 'skipped', skip_reason = 'already received an Electra Index email' where entity_id = r.entity_id; continue;
    end if;
    if exists (select 1 from submissions s where lower(s.contact_email) = lower(r.contact_email)) then
      update outreach_mcp set status = 'skipped', skip_reason = 'submitted a listing request' where entity_id = r.entity_id; continue;
    end if;
    m := outreach_message(r.entity_id, r.unsub_token);
    if m is null then
      update outreach_mcp set status = 'skipped', skip_reason = 'server page not found' where entity_id = r.entity_id; continue;
    end if;
    select net.http_post(
      url     := 'https://api.resend.com/emails',
      headers := jsonb_build_object('Authorization', 'Bearer ' || v_key, 'Content-Type', 'application/json'),
      body    := jsonb_build_object('from', 'Tony Nelson, Electra Index <notifications@electraindex.com>',
                                    'to', jsonb_build_array(r.contact_email), 'reply_to', 'contact@electraindex.com',
                                    'subject', left(m->>'subject', 200), 'text', m->>'text', 'html', m->>'html',
                                    'headers', jsonb_build_object(
                                      'List-Unsubscribe', '<https://electraindex.com/api/unsubscribe?t=' || r.unsub_token || '>, <mailto:contact@electraindex.com?subject=unsubscribe>',
                                      'List-Unsubscribe-Post', 'List-Unsubscribe=One-Click')),
      timeout_milliseconds := 10000) into rid;
    insert into notify_log(kind, subject, recipient, request_id, entity_id)
    values ('outreach_new_mcp', m->>'subject', r.contact_email, rid, r.entity_id);
    update outreach_mcp set status = 'sent', sent_at = now() where entity_id = r.entity_id;
    n := n + 1;
  end loop;
  return n;
end $$;
revoke execute on function outreach_send(int) from public, anon, authenticated;

-- Check: should say 20 hours
select case when prosrc like '%20 hours%' then 'fixed: quota counts the last 20 hours' else 'NOT fixed' end as result
  from pg_proc where proname = 'outreach_send';
