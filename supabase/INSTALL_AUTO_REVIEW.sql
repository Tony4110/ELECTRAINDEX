-- ELECTRA INDEX — INSTALL_AUTO_REVIEW : automatic review of "List your agent" requests (mixed mode)
--
-- How it works
--  * Every 20 minutes the robot "submission-review" (Edge Function) takes the new requests, reads the official website
--    (home, pricing, privacy, terms, about pages) and asks Claude to extract the FACTS only: what the product is,
--    whether it is live, who publishes it and from which country, the public prices, the privacy policy, and warning signs.
--  * The DECISION is made here, in SQL, with our fixed rules (never by the model):
--      - all criteria met, AI app or AI agent, no warning sign   -> listed automatically (publisher email leaves)
--      - publisher, country, prices or privacy policy missing    -> polite email asking for the missing point
--      - not launched, not an AI product, MCP server not in the registry -> polite email
--      - biometric identification (1:N face or voice search, "who is this person") -> waits for Tony, refusal proposed
--      - any warning sign (watermark or logo removal, uncensored model, product named after another company model,
--        deceptive, adult, companion, gambling, ethics doubt), AI gateway, or unsure facts -> waits for Tony
--  * Every evening (19:50 UTC) Tony receives one email: what was done that day, and the requests that wait for him,
--    each with a link to a page where one click decides (list, ask publisher, ask prices, refuse, ignore).
--
-- Re-runnable. Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").
-- Then deploy the Edge Function and add the ANTHROPIC_API_KEY secret (steps in the chat).

-- 1. one row per robot review
create table if not exists submission_reviews (
  submission_id uuid primary key references submissions(id) on delete cascade,
  created_at    timestamptz not null default now(),
  facts         jsonb,
  decision      text,          -- listed | ask_publisher | ask_prices | ask_privacy | not_launched | out_of_scope | mcp_registry | duplicate | human
  proposal      text,          -- for "human": what the robot suggests
  reason        text,          -- short reason, shown in the evening email
  entity_id     uuid references entities(id),
  token         uuid not null unique default gen_random_uuid(),
  human_action  text,
  human_at      timestamptz,
  error         text,
  attempts      int not null default 0
);
alter table submission_reviews enable row level security;   -- private: only the robot and SQL functions use it

-- 2. what the robot must review now (+ the vocabulary it may use)
create or replace function auto_review_queue(p_limit int default 5) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'items', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'name', s.name, 'kind', s.kind, 'website', s.website,
                                        'pricing_url', s.pricing_url, 'theme', s.theme, 'description', s.description) order by s.created_at)
                        from (select s.* from submissions s
                               where s.status = 'new' and s.created_at > now() - interval '30 days'
                                 and not exists (select 1 from submission_reviews r where r.submission_id = s.id
                                                  and (r.decision is not null or r.attempts >= 3))
                               order by s.created_at limit p_limit) s), '[]'::jsonb),
    'app_themes', '["coaching","wellbeing","learning","creativity","accessibility","entertainment","design"]'::jsonb,
    'agent_themes', coalesce((select jsonb_agg(name order by name) from entities where type = 'category' and is_published), '[]'::jsonb),
    'capabilities', coalesce((select jsonb_agg(name order by name) from entities where type = 'capability' and is_published), '[]'::jsonb))
$$;
revoke execute on function auto_review_queue(int) from public, anon, authenticated;

-- 3. the email text for each case (English, the language of the form)
create or replace function auto_review_note(p_case text, p_name text, p_facts jsonb default '{}'::jsonb) returns text
language sql immutable as $$
  select p_name || ' ' || case p_case
    when 'ask_publisher' then 'meets several of our criteria, but your website does not show who publishes it. Electra Index only lists products whose publisher readers can identify on the website itself: add your company name and country, or the name of the person behind the product and the country, to your footer, About page or terms, then submit again and we will review it.'
    when 'ask_prices' then 'has an identified publisher, but we found no public prices (amount and currency) on your website. Electra Index compares products on facts readers can check, so we only list products with public prices. Publish them, or a clear free plan, then submit again and we will review it.'
    when 'ask_privacy' then 'has an identified publisher and public prices, but we found no privacy policy on your website. Publish one and link it from your footer, then submit again and we will review it.'
    when 'not_launched' then 'does not look available to the public yet (waitlist, early access or no working product). We list products that people can buy or use today. Once it is launched with public prices, submit it again and we will review it.'
    when 'out_of_scope' then 'is outside the scope of Electra Index, which covers AI agents, AI apps, MCP servers and AI gateways. Thank you for thinking of us.'
    when 'mcp_registry' then 'is an MCP server. Our MCP pages are built from the Official MCP Registry (registry.modelcontextprotocol.io), with live checks, and your server is not published there yet. Publish your server.json in the registry: your page then appears on Electra Index within a day, with no need to submit again.'
    when 'refuse' then 'cannot be listed. Electra Index is a trust brand: we do not list ' || coalesce(nullif(p_facts->>'refuse_reason', ''), 'products that go against our listing standard') || '.'
    else 'was reviewed.' end
$$;

-- 4. apply one review: the robot sends the facts, the rules decide
create or replace function auto_review_apply(p_submission uuid, p_facts jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  s submissions; f jsonb := coalesce(p_facts, '{}'::jsonb); fl jsonb := coalesce(p_facts->'flags', '{}'::jsonb);
  v_kind text := f->>'kind'; v_decision text; v_proposal text; v_reason text; v_eid uuid; v_dup uuid;
  v_flag text; v_slug text; v_res jsonb; v_payload jsonb;
begin
  select * into s from submissions where id = p_submission;
  if s.id is null or s.status <> 'new' then return jsonb_build_object('skipped', 'not new'); end if;

  -- already on Electra Index under the same website -> duplicate (the triage email tells them where)
  select e.id into v_dup from entities e
   where e.type in ('agent','mcp_server','app','gateway') and e.is_published and host_of(coalesce(e.website, e.attributes->'website.url'->>'value')) = host_of(s.website)
   order by e.first_seen_at limit 1;

  select string_agg(k, ', ') into v_flag from jsonb_each(fl) x(k, v) where v = 'true'::jsonb;
  if coalesce(f->>'other_concern', '') <> '' then v_flag := concat_ws(', ', v_flag, 'other: ' || (f->>'other_concern')); end if;

  if v_dup is not null then
    v_decision := 'duplicate'; v_reason := 'already listed under the same website';
  -- biometric identification (1:N): a face or voice search that answers "who is this person". Sent to a human rather
  -- than refused outright, so that a false positive never emails a rejection to a legitimate verification product.
  elsif coalesce((fl->>'biometric_identification')::boolean, false)
        and f->>'biometric_function' = 'one_to_many'
        and coalesce(f->>'confidence', 'low') = 'high' then
    v_decision := 'human'; v_proposal := 'refuse';
    v_reason := 'biometric identification (1:N): ' || coalesce(f->>'biometric_evidence', 'see facts');
  elsif v_flag is not null then
    v_decision := 'human'; v_proposal := 'refuse'; v_reason := 'warning signs: ' || v_flag;
  elsif v_kind = 'gateway' then
    v_decision := 'human'; v_proposal := case when f->>'publisher_kind' in ('company','person') and coalesce(f->>'country','') <> '' and (f->>'prices_public')::boolean then 'list' else 'ask_publisher' end;
    v_reason := 'AI gateway: added by hand to the Gateways section';
  elsif coalesce(f->>'confidence', 'low') = 'low' or v_kind is null or v_kind = 'unclear' then
    v_decision := 'human'; v_proposal := 'ignore'; v_reason := 'the robot could not read the website with confidence';
  elsif v_kind = 'not_ai' then
    v_decision := 'out_of_scope'; v_reason := 'not an AI product';
  elsif v_kind = 'mcp_server' then
    v_decision := 'mcp_registry'; v_reason := 'MCP server not in the Official MCP Registry';
  elsif not coalesce((f->>'live')::boolean, false) or not coalesce((f->>'launched_publicly')::boolean, false) then
    v_decision := 'not_launched'; v_reason := 'not live or not launched';
  elsif coalesce(f->>'publisher_kind', 'none') not in ('company','person') or coalesce(f->>'publisher_name', '') = '' or coalesce(f->>'country', '') = '' then
    v_decision := 'ask_publisher'; v_reason := 'publisher or country not shown on the website';
  elsif not coalesce((f->>'prices_public')::boolean, false) then
    v_decision := 'ask_prices'; v_reason := 'no public prices';
  elsif coalesce(f->>'privacy_url', '') = '' then
    v_decision := 'ask_privacy'; v_reason := 'no privacy policy';
  elsif v_kind = 'app' and coalesce(f->>'app_theme', '') in ('coaching','wellbeing','learning','creativity','accessibility','entertainment','design') then
    v_decision := 'listed'; v_reason := 'all criteria met (AI app, theme ' || (f->>'app_theme') || ')';
  elsif v_kind = 'agent' and jsonb_array_length(coalesce(f->'agent_themes', '[]'::jsonb)) > 0 then
    v_decision := 'listed'; v_reason := 'all criteria met (AI agent)';
  else
    v_decision := 'human'; v_proposal := 'list'; v_reason := 'all criteria met, but no theme fits';
  end if;

  if v_decision = 'listed' then
    begin
      v_eid := auto_review_ingest(s, f);
      if v_eid is null then raise exception 'ingest returned nothing'; end if;
    exception when others then
      v_decision := 'human'; v_proposal := 'list'; v_reason := 'all criteria met, but the listing failed: ' || left(sqlerrm, 120); v_eid := null;
    end;
  end if;

  insert into submission_reviews(submission_id, facts, decision, proposal, reason, entity_id, attempts)
  values (s.id, f, v_decision, v_proposal, v_reason, coalesce(v_eid, v_dup), 1)
  on conflict (submission_id) do update set facts = excluded.facts, decision = excluded.decision, proposal = excluded.proposal,
    reason = excluded.reason, entity_id = excluded.entity_id, error = null, attempts = submission_reviews.attempts + 1;

  if v_decision = 'listed' then
    update submissions set status = 'listed', reviewed_at = now(), entity_id = v_eid where id = s.id;
  elsif v_decision = 'duplicate' then
    update submissions set status = 'duplicate', reviewed_at = now(), entity_id = v_dup where id = s.id;
  elsif v_decision <> 'human' then
    update submissions set status = 'rejected', reviewed_at = now(), review_note = auto_review_note(v_decision, s.name, f) where id = s.id;
  end if;
  return jsonb_build_object('decision', v_decision, 'proposal', v_proposal, 'reason', v_reason);
end $$;
revoke execute on function auto_review_apply(uuid, jsonb) from public, anon, authenticated;

-- 4b. listing itself: the same ingest functions we use by hand
create or replace function auto_review_ingest(s submissions, f jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_eid uuid; v_payload jsonb; v_res jsonb; v_slug text;
begin
  v_payload := jsonb_strip_nulls(jsonb_build_object(
    'name', coalesce(nullif(f->>'product_name', ''), s.name), 'company', f->>'publisher_name', 'country', f->>'country',
    'website', coalesce(nullif(f->>'website', ''), s.website), 'pricing_url', coalesce(nullif(f->>'pricing_url', ''), s.pricing_url),
    'privacy_url', f->>'privacy_url', 'short_description', left(f->>'short_description', 300),
    'free_plan', f->'free_plan', 'plans', coalesce(f->'plans', '[]'::jsonb), 'pricing_verified', true,
    'checked_at', to_char(now(), 'YYYY-MM-DD')));
  if f->>'kind' = 'app' then
    v_eid := ingest_app(v_payload || jsonb_build_object('theme', f->>'app_theme', 'platforms', coalesce(f->'platforms', '["web"]'::jsonb)));
    select slug into v_slug from entities where id = v_eid;
    if coalesce(f->>'short_description_fr', '') <> '' and v_slug is not null then
      begin perform i18n_set('app', v_slug, 'fr', 'short_description', f->>'short_description_fr', f->>'short_description');
      exception when others then null; end;
    end if;
  else
    v_res := ingest_agents(jsonb_build_array(v_payload || jsonb_build_object(
               'theme', f->'agent_themes'->>0, 'themes', f->'agent_themes', 'capabilities', coalesce(f->'capabilities', '[]'::jsonb),
               'api', f->'api', 'mcp', f->'mcp', 'aliases', jsonb_build_array(jsonb_build_object('type', 'domain', 'value', coalesce(nullif(f->>'website', ''), s.website))))));
    -- ingest_agents returns errors as a COUNT, with the messages in error_samples: counting it as an array raised
    -- "cannot get array length of a scalar" on every agent listing, which blocked them all silently.
    if coalesce((v_res->>'errors')::int, 0) > 0 then
      raise exception '%', coalesce(v_res->'error_samples'->0->>'error', 'ingest_agents reported an error');
    end if;
    select e.id, e.slug into v_eid, v_slug from entities e
     where e.type = 'agent' and e.is_published and host_of(coalesce(e.website, e.attributes->'website.url'->>'value')) = host_of(coalesce(nullif(f->>'website', ''), s.website))
     order by e.first_seen_at desc limit 1;
    if coalesce(f->>'short_description_fr', '') <> '' and v_slug is not null then
      begin perform i18n_set('agent', v_slug, 'fr', 'short_description', f->>'short_description_fr', f->>'short_description');
      exception when others then null; end;
    end if;
    begin perform refresh_rankings(); exception when others then null; end;
  end if;
  return v_eid;
end $$;
revoke execute on function auto_review_ingest(submissions, jsonb) from public, anon, authenticated;

-- 4c. the robot could not read the site: noted, retried up to 3 times, then left for Tony
create or replace function auto_review_error(p_submission uuid, p_error text) returns void
language sql security definer set search_path = public as $$
  insert into submission_reviews(submission_id, error, attempts) values (p_submission, left(p_error, 500), 1)
  on conflict (submission_id) do update set error = excluded.error, attempts = submission_reviews.attempts + 1;
$$;
revoke execute on function auto_review_error(uuid, text) from public, anon, authenticated;

-- 5. Tony's one-click page (electraindex.com/review?t=...) — the token is the only key, used once
create or replace function auto_review_get(p_token uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('name', s.name, 'website', s.website, 'status', s.status, 'decision', r.decision, 'proposal', r.proposal,
                            'reason', r.reason, 'summary', r.facts->>'summary_fr', 'publisher', r.facts->>'publisher_name',
                            'country', r.facts->>'country', 'kind', r.facts->>'kind', 'done', r.human_action)
    from submission_reviews r join submissions s on s.id = r.submission_id
   where r.token = p_token
$$;
grant execute on function auto_review_get(uuid) to anon, authenticated;

create or replace function auto_review_human(p_token uuid, p_action text, p_reason text default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare r record; s submissions; v_eid uuid;
begin
  select * into r from submission_reviews where token = p_token;
  if r.submission_id is null then return jsonb_build_object('ok', false, 'message', 'Unknown link.'); end if;
  if r.human_action is not null then return jsonb_build_object('ok', false, 'message', 'Already decided: ' || r.human_action); end if;
  select * into s from submissions where id = r.submission_id;
  if s.status <> 'new' then return jsonb_build_object('ok', false, 'message', 'This request is no longer waiting (' || s.status || ').'); end if;

  if p_action = 'list' then
    if r.facts->>'kind' = 'gateway' then
      update submissions set status = 'accepted', reviewed_at = now() where id = s.id;   -- added by hand to /gateways, no email yet
    else
      begin v_eid := auto_review_ingest(s, r.facts);
      exception when others then return jsonb_build_object('ok', false, 'message', 'Listing failed: ' || left(sqlerrm, 200) || '. Send it to Claude.'); end;
      if v_eid is null then return jsonb_build_object('ok', false, 'message', 'Listing failed (no theme). Send it to Claude.'); end if;
      update submissions set status = 'listed', reviewed_at = now(), entity_id = v_eid where id = s.id;
    end if;
  elsif p_action in ('ask_publisher', 'ask_prices', 'ask_privacy', 'not_launched', 'out_of_scope', 'mcp_registry') then
    update submissions set status = 'rejected', reviewed_at = now(), review_note = auto_review_note(p_action, s.name, r.facts) where id = s.id;
  elsif p_action = 'refuse' then
    update submissions set status = 'rejected', reviewed_at = now(),
           review_note = auto_review_note('refuse', s.name, r.facts || jsonb_build_object('refuse_reason', coalesce(nullif(p_reason, ''), r.facts->>'refuse_reason'))) where id = s.id;
  elsif p_action = 'ignore' then
    update submissions set status = 'duplicate', reviewed_at = now(), review_note = 'closed without email' where id = s.id;   -- duplicate without entity sends no email
  else
    return jsonb_build_object('ok', false, 'message', 'Unknown action.');
  end if;
  update submission_reviews set human_action = p_action, human_at = now(), entity_id = coalesce(v_eid, entity_id) where submission_id = s.id;
  return jsonb_build_object('ok', true, 'message', 'Done: ' || p_action || ' for ' || s.name || '.');
end $$;
grant execute on function auto_review_human(uuid, text, text) to anon, authenticated;

-- 6. the evening email to Tony (only when something happened or waits)
create or replace function auto_review_digest() returns void
language plpgsql security definer set search_path = public as $$
declare v_auto text; v_wait text; v_n_auto int; v_n_wait int;
begin
  select count(*), string_agg('- ' || s.name || ' (' || host_of(s.website) || '): ' ||
           case r.decision when 'listed' then 'LISTED ' || coalesce('https://electraindex.com/' || case e.type when 'agent' then 'agents/' else 'apps/' end || e.slug, '')
                           when 'duplicate' then 'already listed' else 'email sent, ' || r.reason end, E'\n' order by r.created_at)
    into v_n_auto, v_auto
    from submission_reviews r join submissions s on s.id = r.submission_id left join entities e on e.id = r.entity_id
   where r.decision is not null and r.decision <> 'human' and r.created_at > now() - interval '24 hours';

  select count(*), string_agg('- ' || s.name || ' (' || host_of(s.website) || ')' || E'\n  ' || coalesce(r.facts->>'summary_fr', '') ||
           E'\n  Robot: ' || r.reason || '. Proposal: ' || coalesce(r.proposal, '-') ||
           E'\n  Decide: https://electraindex.com/review?t=' || r.token, E'\n\n' order by r.created_at)
    into v_n_wait, v_wait
    from submission_reviews r join submissions s on s.id = r.submission_id
   where r.decision = 'human' and r.human_action is null and s.status = 'new';

  if coalesce(v_n_auto, 0) = 0 and coalesce(v_n_wait, 0) = 0 then return; end if;
  perform notify_email('auto_review_digest',
    'Electra Index listings: ' || coalesce(v_n_auto, 0) || ' handled, ' || coalesce(v_n_wait, 0) || ' waiting for you',
    'Listing requests, last 24 hours' || E'\n\n' ||
    'WAITING FOR YOU (' || coalesce(v_n_wait, 0) || ')' || E'\n' || coalesce(v_wait, 'nothing') || E'\n\n' ||
    'HANDLED BY THE ROBOT (' || coalesce(v_n_auto, 0) || ')' || E'\n' || coalesce(v_auto, 'nothing') || E'\n\n' ||
    'Each email to a publisher follows electraindex.com/listing-standard.');
end $$;
revoke execute on function auto_review_digest() from public, anon, authenticated;

-- 7. schedules: the robot every 20 minutes, the evening email at 19:50 UTC (20:50 in Switzerland)
select cron.unschedule(jobid) from cron.job where jobname in ('electra-auto-review', 'electra-auto-review-digest');
select cron.schedule('electra-auto-review', '*/20 * * * *', $job$
  select net.http_post(url := 'https://rqgnjavfbahderwxykox.supabase.co/functions/v1/submission-review',
                       headers := '{"Content-Type": "application/json"}'::jsonb, body := '{}'::jsonb, timeout_milliseconds := 150000);
$job$);
select cron.schedule('electra-auto-review-digest', '50 19 * * *', $job$ select auto_review_digest(); $job$);

-- Check
select jobname, schedule from cron.job where jobname like 'electra-auto-review%' order by jobname;
