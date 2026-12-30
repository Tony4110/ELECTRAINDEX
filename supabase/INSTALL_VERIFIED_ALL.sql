-- ELECTRA INDEX — INSTALL_VERIFIED_ALL (30 Dec 2026): Electra Verified for every listed product
--  Before: only hosted MCP servers could become Electra Verified.
--  Now: every listed AI agent and AI app can too, free, on the same rule:
--    listed (it passed the 4 checks of electraindex.com/listing-standard) + our badge shown on its own website.
--  What Verified means for agents and apps: "verified and re-verified". The robot reads the badge page every week,
--  and once a month re-reads the website: publisher, country, public prices and privacy policy must still be there.
--  If something disappears, the publisher is warned and has 14 days to fix it, then Verified pauses (the listing stays).
--  Hosted MCP servers keep everything they had (tests every 12 hours, outage emails).
--  Also: the "listed" email offers Verified to agents and apps, the "rejected" email follows the listing standard,
--  and the pilot cap of 50 is lifted.
--  Nothing changes in scores or rankings.
-- Re-runnable. Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").

-- 0. no pilot cap any more
update verified_settings set cap = 100000 where id = 1;

alter table verified_subs add column if not exists criteria_checked_at    timestamptz;
alter table verified_subs add column if not exists criteria_missing       text;
alter table verified_subs add column if not exists criteria_missing_since timestamptz;

-- 1. the public page of any listed product, its badge code, and what Verified gives it
create or replace function verified_page(p_entity uuid) returns text language sql stable set search_path = public as $$
  select 'https://electraindex.com/' || case type when 'agent' then 'agents/' when 'app' then 'apps/' else 'mcp/' end || slug
    from entities where id = p_entity
$$;

create or replace function verified_snippet_for(p_entity uuid) returns text language sql stable set search_path = public as $$
  select '<a href="' || verified_page(e.id) || '" rel="nofollow"><img src="https://electraindex.com/api/badge/' ||
         case e.type when 'agent' then 'agent/' when 'app' then 'app/' else '' end || e.slug ||
         '/card" width="260" height="72" alt="Electra Verified"></a>' ||
         case when e.type = 'mcp_server' then chr(10) || 'or, in a README: [![Electra Index](https://electraindex.com/api/badge/' || e.slug || ')](' || verified_page(e.id) || ')' else '' end
    from entities e where e.id = p_entity
$$;

create or replace function verified_benefits(p_entity uuid) returns text language sql stable set search_path = public as $$
  select case when e.type = 'mcp_server' then
      '- ' || e.name || ' is tested every 12 hours (instead of about every 2 days);' || chr(10) ||
      '- you get an email when it stops answering and when it is back;' || chr(10) ||
      '- the badge shows its 30-day availability next to its live status.'
    else
      '- your page and your badge show "Electra Verified";' || chr(10) ||
      '- on the 1st of each month, a free competitive report: your price against your theme, new competitors, their price changes, visitors we sent you;' || chr(10) ||
      '- once a month we re-read your website (publisher, country, prices, privacy policy), so the mark always means verified and re-verified;' || chr(10) ||
      '- if something we check disappears, we tell you first and give you 14 days to fix it.'
    end
    from entities e where e.id = p_entity
$$;

-- 2. find the product from what the publisher types: its Electra Index page, its slug, its website or its MCP endpoint
create or replace function verified_resolve(p_ref text) returns uuid language plpgsql stable set search_path = public as $$
declare v text := lower(btrim(coalesce(p_ref, ''))); v_id uuid; v_slug text;
begin
  if v = '' then return null; end if;
  v_slug := substring(v from 'electraindex\.com/(?:agents|apps)/([a-z0-9-]+)');
  if v_slug is not null then
    select id into v_id from entities where type in ('agent','app') and is_published and slug = v_slug order by (type = 'agent') desc limit 1;
    if v_id is not null then return v_id; end if;
  end if;
  v_id := monitor_resolve(p_ref);                                   -- MCP page, MCP slug or endpoint
  if v_id is not null then return v_id; end if;
  select id into v_id from entities where type in ('agent','app') and is_published and slug = v order by (type = 'agent') desc limit 1;
  if v_id is not null then return v_id; end if;
  if v ~ '^https?://' or v ~ '^[a-z0-9.-]+\.[a-z]{2,}' then
    select e.id into v_id from entities e
     where e.type in ('agent','app','mcp_server') and e.is_published
       and host_of(coalesce(e.website, e.attributes->'website.url'->>'value')) = host_of(case when v ~ '^https?://' then v else 'https://' || v end)
     order by (e.type = 'agent') desc, (e.type = 'app') desc limit 1;
  end if;
  return v_id;
end $$;

-- 3. the badge or a link to the product page, for every kind of page
create or replace function verified_badge_found(p_html text, p_slug text) returns boolean language sql immutable as $$
  select coalesce(p_html, '') ~* ('electraindex\.com/(mcp|agents|apps|api/badge|api/badge/agent|api/badge/app)/' || p_slug || '([^a-z0-9-]|$)')
$$;

-- 4. request (website form): agents, apps and hosted MCP servers
create or replace function verified_request(p_ref text, p_email text, p_badge_url text, p_client text default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_id uuid; e entities; v_email text := lower(btrim(coalesce(p_email, ''))); v_url text := btrim(coalesce(p_badge_url, ''));
        v_hash text; v_sub verified_subs;
begin
  if v_email !~ '^[^@\s]+@[^@\s]+\.[a-z]{2,}$' then return jsonb_build_object('status', 'invalid_email'); end if;
  if v_url !~* '^https?://[^\s]+$' or length(v_url) > 500 then return jsonb_build_object('status', 'invalid_url'); end if;
  v_hash := md5(coalesce(nullif(p_client, ''), 'unknown') || ':' || current_date::text || ':electra-verified');
  if (select count(*) from verified_subs where client_hash = v_hash and created_at > now() - interval '1 day') >= 5
     or (select count(*) from verified_subs where email = v_email and created_at > now() - interval '1 day') >= 5 then
    return jsonb_build_object('status', 'rate_limited');
  end if;
  v_id := verified_resolve(p_ref);
  if v_id is null then return jsonb_build_object('status', 'not_found'); end if;
  select * into e from entities where id = v_id;
  if e.type = 'mcp_server' and live_check_url(v_id) is null then return jsonb_build_object('status', 'not_hosted', 'name', e.name, 'slug', e.slug); end if;
  if not verified_owner_page(v_id, v_url) then return jsonb_build_object('status', 'not_owner_page', 'name', e.name, 'slug', e.slug); end if;
  if exists (select 1 from verified_subs where entity_id = v_id and status in ('checking','active','grace','waitlist')) then
    return jsonb_build_object('status', 'already', 'name', e.name, 'slug', e.slug);
  end if;
  update verified_subs set status = 'removed', ended_at = now() where entity_id = v_id and status = 'unconfirmed';
  insert into verified_subs(entity_id, email, badge_url, fetch_url, client_hash)
  values (v_id, v_email, v_url, verified_fetch_url(v_url), v_hash) returning * into v_sub;
  perform verified_log(v_sub.id, 'requested', v_url);
  perform send_email('verified_confirm', v_email, 'Confirm Electra Verified for ' || e.name,
    'Hi,' || chr(10) || chr(10) ||
    'Someone (hopefully you) asked to make ' || e.name || ' Electra Verified, with the badge shown on:' || chr(10) || v_url || chr(10) || chr(10) ||
    'Press the button on this page to confirm, then we look for the badge:' || chr(10) ||
    'https://electraindex.com/verified/confirm?t=' || v_sub.confirm_token || chr(10) || chr(10) ||
    'If the badge is not there yet, add this code to that page:' || chr(10) || verified_snippet_for(e.id) || chr(10) || chr(10) ||
    'Not you? Ignore this email: nothing starts without the confirmation.' || verified_signature(), 300);
  return jsonb_build_object('status', 'confirm_sent', 'name', e.name, 'slug', e.slug);
end $$;
revoke execute on function verified_request(text, text, text, text) from public;
grant execute on function verified_request(text, text, text, text) to anon, authenticated;

create or replace function verified_signature() returns text language sql immutable as $$
  select chr(10) || '--' || chr(10) || 'Electra Index · the trust layer for the agent economy' || chr(10) ||
         'Electra Verified is free and never changes a score or a ranking: https://electraindex.com/verified' || chr(10) ||
         'Questions: contact@electraindex.com'
$$;

-- 5. the robot that reads badge pages: same lifecycle, wording for each kind of product
create or replace function verified_parse() returns jsonb
language plpgsql security definer set search_path = public, net as $$
declare r record; st verified_settings; v_found boolean; v_ok boolean; n int := 0; w record;
begin
  select * into st from verified_settings where id = 1;
  for r in
    select s.*, e.name, e.slug, e.type as etype, h.status_code, h.content, (h.id is null) as lost
      from verified_subs s
      join entities e on e.id = s.entity_id
      left join net._http_response h on h.id = s.request_id
     where s.request_id is not null
       and (h.id is not null or s.requested_at < now() - interval '1 hour')
  loop
    v_ok := not r.lost and r.status_code between 200 and 299;
    v_found := v_ok and verified_badge_found(left(r.content, 3000000), r.slug);
    update verified_subs set request_id = null where id = r.id;
    if not v_ok then
      perform verified_log(r.id, 'page_unreachable', coalesce(r.status_code::text, 'no answer'));
      if r.status = 'checking' then
        update verified_subs set attempts = attempts + 1 where id = r.id;
        if r.attempts + 1 >= 4 then
          update verified_subs set status = 'not_found', ended_at = now() where id = r.id;
          perform verified_log(r.id, 'not_found', 'page unreachable');
          perform send_email('verified_status', r.email, 'Electra Verified: we could not read ' || r.badge_url,
            'Hi,' || chr(10) || chr(10) || 'We tried 4 times to read the page where the badge of ' || r.name || ' should be, without an answer:' || chr(10) ||
            r.badge_url || chr(10) || chr(10) || 'You can ask again any time: https://electraindex.com/verified' || verified_signature(), 300);
        end if;
      end if;
      continue;
    end if;
    update verified_subs set last_check_at = now() where id = r.id;
    n := n + 1;
    if r.status = 'checking' then
      if v_found then
        update verified_subs set status = 'active', activated_at = now(), last_found_at = now(), attempts = 0 where id = r.id;
        perform verified_log(r.id, 'activated', null);
        perform send_email('verified_status', r.email, r.name || ' is now Electra Verified',
          'Hi,' || chr(10) || chr(10) || 'We found the Electra Index badge on ' || r.badge_url || '. Congratulations: ' || r.name || ' is now Electra Verified.' || chr(10) || chr(10) ||
          'As long as the badge stays there:' || chr(10) || verified_benefits(r.entity_id) || chr(10) || chr(10) ||
          'Your public page: ' || verified_page(r.entity_id) || chr(10) ||
          'We look for the badge once a week. If it disappears, we warn you and keep Verified for ' || st.grace_days || ' more days.' ||
          case when r.etype = 'mcp_server' then chr(10) || chr(10) || 'Want a check every 30 minutes and alerts within the hour? Monitoring Pro: https://electraindex.com/monitor' else '' end ||
          verified_signature(), 300);
      else
        update verified_subs set attempts = attempts + 1 where id = r.id;
        perform verified_log(r.id, 'badge_missing', 'attempt ' || (r.attempts + 1));
        if r.attempts + 1 >= 4 then
          update verified_subs set status = 'not_found', ended_at = now() where id = r.id;
          perform verified_log(r.id, 'not_found', null);
          perform send_email('verified_status', r.email, 'Electra Verified: no badge found for ' || r.name,
            'Hi,' || chr(10) || chr(10) || 'We looked 4 times for the badge of ' || r.name || ' on ' || r.badge_url || ' and did not find it.' || chr(10) ||
            'The page must contain a link or image pointing to ' || verified_page(r.entity_id) || ', for example:' || chr(10) ||
            verified_snippet_for(r.entity_id) || chr(10) || chr(10) || 'Once it is there, ask again: https://electraindex.com/verified' || verified_signature(), 300);
        end if;
      end if;
    elsif r.status = 'active' then
      if v_found then
        update verified_subs set last_found_at = now() where id = r.id;
      else
        update verified_subs set status = 'grace', grace_since = now() where id = r.id;
        perform verified_log(r.id, 'grace', null);
        perform send_email('verified_status', r.email, 'Electra Verified: the badge of ' || r.name || ' is no longer on your page',
          'Hi,' || chr(10) || chr(10) || 'Our weekly check did not find the Electra Index badge on ' || r.badge_url || '.' || chr(10) ||
          'Electra Verified continues for ' || st.grace_days || ' days. Put the badge back before then and nothing changes:' || chr(10) ||
          verified_snippet_for(r.entity_id) || verified_signature(), 300);
      end if;
    elsif r.status = 'grace' then
      if v_found then
        update verified_subs set status = 'active', grace_since = null, last_found_at = now() where id = r.id;
        perform verified_log(r.id, 'back_active', null);
      elsif r.grace_since < now() - make_interval(days => st.grace_days) then
        update verified_subs set status = 'paused', ended_at = now() where id = r.id;
        perform verified_log(r.id, 'paused', null);
        perform send_email('verified_status', r.email, 'Electra Verified has stopped for ' || r.name,
          'Hi,' || chr(10) || chr(10) || 'The badge has not been on ' || r.badge_url || ' for ' || st.grace_days || ' days, so Electra Verified has stopped for ' || r.name ||
          '. Its listing, its public page and its score are unchanged.' || chr(10) ||
          'You can come back any time: https://electraindex.com/verified' || verified_signature(), 300);
      end if;
    end if;
  end loop;

  for w in
    select id from verified_subs where status = 'waitlist' order by created_at
     limit greatest(st.cap - verified_active_count() - (select count(*)::int from verified_subs where status = 'checking'), 0)
  loop
    update verified_subs set status = 'checking', attempts = 0, requested_at = null where id = w.id;
    perform verified_log(w.id, 'from_waitlist', null);
  end loop;
  return jsonb_build_object('pages_read', n);
end $$;
revoke execute on function verified_parse() from public, anon, authenticated;

-- 6. monthly re-check of the 4 criteria for Verified agents and apps (done by the robot "submission-review", mode recheck)
create or replace function verified_recheck_queue(p_limit int default 5) returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('sub_id', x.id, 'name', x.name, 'kind', x.type, 'website', x.website, 'pricing_url', x.pricing_url)), '[]'::jsonb)
    from (select s.id, e.name, e.type, coalesce(e.website, e.attributes->'website.url'->>'value') as website, e.attributes->'pricing.url'->>'value' as pricing_url
            from verified_subs s join entities e on e.id = s.entity_id
           where s.status in ('active', 'grace') and e.type in ('agent', 'app')
             and (s.criteria_checked_at is null or s.criteria_checked_at < now() - interval '30 days')
             and coalesce(s.activated_at, s.created_at) < now() - interval '25 days'
           order by s.criteria_checked_at nulls first limit p_limit) x
$$;
revoke execute on function verified_recheck_queue(int) from public, anon, authenticated;

create or replace function verified_recheck_apply(p_sub uuid, p_facts jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare s verified_subs; e entities; v_missing text;
begin
  select * into s from verified_subs where id = p_sub;
  if s.id is null or s.status not in ('active', 'grace') then return jsonb_build_object('skipped', true); end if;
  select * into e from entities where id = s.entity_id;
  if coalesce(p_facts->>'confidence', 'low') = 'low' then          -- unreadable site: never held against the publisher
    update verified_subs set criteria_checked_at = now() - interval '23 days' where id = s.id;   -- tried again in about a week
    return jsonb_build_object('result', 'inconclusive');
  end if;
  select string_agg(m, ', ') into v_missing from unnest(array[
    case when coalesce(p_facts->>'publisher_kind', 'none') not in ('company','person') or coalesce(p_facts->>'country', '') = '' then 'the publisher and its country' end,
    case when not coalesce((p_facts->>'prices_public')::boolean, false) then 'public prices' end,
    case when coalesce(p_facts->>'privacy_url', '') = '' then 'a privacy policy' end,
    case when not coalesce((p_facts->>'live')::boolean, false) then 'a working product' end]) m where m is not null;

  if v_missing is null then
    update verified_subs set criteria_checked_at = now(), criteria_missing = null, criteria_missing_since = null where id = s.id;
    return jsonb_build_object('result', 'ok');
  end if;
  if s.criteria_missing_since is null then
    update verified_subs set criteria_checked_at = now() - interval '23 days', criteria_missing = v_missing, criteria_missing_since = now() where id = s.id;
    perform send_email('verified_status', s.email, 'Electra Verified: please check your website for ' || e.name,
      'Hi,' || chr(10) || chr(10) || 'During our monthly check of ' || e.name || ' we could not find on your website: ' || v_missing || '.' || chr(10) ||
      'These are part of our listing standard (https://electraindex.com/listing-standard). Please make them visible again within 14 days, ' ||
      'and Electra Verified continues as before. We will look again in about a week.' || chr(10) || chr(10) ||
      'If you think we missed it, just reply to this email.' || verified_signature(), 300);
    return jsonb_build_object('result', 'warned', 'missing', v_missing);
  end if;
  if s.criteria_missing_since < now() - interval '14 days' then
    update verified_subs set status = 'paused', ended_at = now(), criteria_checked_at = now(), criteria_missing = v_missing where id = s.id;
    perform verified_log(s.id, 'paused', 'criteria missing: ' || v_missing);
    perform send_email('verified_status', s.email, 'Electra Verified has paused for ' || e.name,
      'Hi,' || chr(10) || chr(10) || 'For 14 days we could not find on your website: ' || v_missing || '. Electra Verified has paused for ' || e.name ||
      '. Make them visible again and ask again at https://electraindex.com/verified: it takes one minute.' || verified_signature(), 300);
    return jsonb_build_object('result', 'paused', 'missing', v_missing);
  end if;
  update verified_subs set criteria_checked_at = now() - interval '23 days', criteria_missing = v_missing where id = s.id;
  return jsonb_build_object('result', 'still_missing', 'missing', v_missing);
end $$;
revoke execute on function verified_recheck_apply(uuid, jsonb) from public, anon, authenticated;

-- 7. public: is this agent or app Verified? (the page and the badge show the mark)
create or replace function verified_is_active(p_type text, p_slug text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from verified_subs s join entities e on e.id = s.entity_id
                  where e.type = p_type and e.slug = p_slug and e.is_published and s.status in ('active', 'grace'))
$$;
grant execute on function verified_is_active(text, text) to anon, authenticated;

-- 8. robot schedule: monthly criteria re-check, every 2 hours (a few products each time)
select cron.unschedule(jobid) from cron.job where jobname = 'electra-verified-recheck';
select cron.schedule('electra-verified-recheck', '41 */2 * * *', $job$
  select net.http_post(url := 'https://rqgnjavfbahderwxykox.supabase.co/functions/v1/submission-review?mode=recheck',
                       headers := '{"Content-Type": "application/json"}'::jsonb, body := '{}'::jsonb, timeout_milliseconds := 150000);
$job$);

-- Check
select (select cap from verified_settings where id = 1) as cap,
       verified_badge_found('<a href="https://electraindex.com/agents/demo-agent">', 'demo-agent') as agent_badge_detected,
       verified_badge_found('<img src="https://electraindex.com/api/badge/app/demo-app/card">', 'demo-app') as app_badge_detected;
