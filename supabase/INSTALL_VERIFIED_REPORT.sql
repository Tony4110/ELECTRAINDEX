-- ELECTRA INDEX — INSTALL_VERIFIED_REPORT (30 Dec 2026): the monthly competitive report, free with the badge
--  Every Electra Verified AI agent and AI app receives, on the 1st of each month, one email built from our own data:
--    - its entry price compared with the other products of its theme (cheapest, median, its position);
--    - how many of them offer a free plan;
--    - the new products in its theme, and the price changes of its alternatives, in the last 30 days;
--    - the visitors Electra Index sent to its website, and the people who follow its page.
--  Facts only, from the index. Nothing in it changes a score or a ranking.
--  Run AFTER INSTALL_VERIFIED_ALL.sql. Re-runnable.
-- Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").

alter table verified_subs add column if not exists report_sent_at timestamptz;

-- monthly-equivalent entry price in USD (lowest paid plan, yearly plans divided by 12)
create or replace function report_entry_usd(p_entity uuid) returns numeric language sql stable set search_path = public as $$
  select round(min(case when cp.interval = 'year' then cp.amount / 12 else cp.amount end), 2)
    from v_current_prices cp
   where cp.entity_id = p_entity and cp.currency = 'USD' and cp.amount > 0 and cp.interval in ('month', 'year') and not coalesce(cp.is_trial, false)
$$;

create or replace function report_has_free(p_entity uuid) returns boolean language sql stable set search_path = public as $$
  select exists (select 1 from v_current_prices cp where cp.entity_id = p_entity and (cp.billing_model = 'free' or cp.amount = 0))
      or coalesce((select (attributes->'pricing.free_plan'->>'value')::boolean from entities where id = p_entity), false)
$$;

-- the products of the same theme (agents: same category; apps: same app theme)
create or replace function report_peers(p_entity uuid) returns table(id uuid, name text, slug text, first_seen_at timestamptz)
language sql stable set search_path = public as $$
  with me as (select e.id, e.type, e.attributes->'app.theme'->>'value' as app_theme from entities e where e.id = p_entity),
  cats as (select r.to_id from relations r, me where r.from_id = me.id and r.relation = 'in_category' and r.valid_to is null)
  select distinct e.id, e.name, e.slug, e.first_seen_at
    from entities e, me
   where e.is_published and e.id <> me.id and e.type = me.type
     and ((me.type = 'app' and e.attributes->'app.theme'->>'value' = me.app_theme)
       or (me.type = 'agent' and exists (select 1 from relations r where r.from_id = e.id and r.relation = 'in_category' and r.valid_to is null
                                           and r.to_id in (select to_id from cats))))
$$;

create or replace function verified_report_text(p_entity uuid) returns text
language plpgsql stable security definer set search_path = public as $$
declare
  e entities; v_page text := verified_page(p_entity); v_theme text; v_mine numeric; v_n int; v_priced int; v_cheaper int;
  v_min numeric; v_med numeric; v_free int; v_new text; v_changes text; v_clicks int; v_follow int; t text;
begin
  select * into e from entities where id = p_entity;
  if e.id is null then return null; end if;
  v_theme := case when e.type = 'app' then initcap(coalesce(e.attributes->'app.theme'->>'value', 'its theme'))
                  else coalesce((select string_agg(c.name, ' · ') from relations r join entities c on c.id = r.to_id
                                  where r.from_id = e.id and r.relation = 'in_category' and r.valid_to is null), 'its theme') end;
  v_mine := report_entry_usd(e.id);
  select count(*), count(report_entry_usd(p.id)), count(*) filter (where report_has_free(p.id)),
         min(report_entry_usd(p.id)), percentile_cont(0.5) within group (order by report_entry_usd(p.id)),
         count(*) filter (where report_entry_usd(p.id) < v_mine)
    into v_n, v_priced, v_free, v_min, v_med, v_cheaper
    from report_peers(e.id) p;

  select string_agg('- ' || p.name || ': https://electraindex.com/' || case e.type when 'agent' then 'agents/' else 'apps/' end || p.slug, chr(10))
    into v_new
    from (select * from report_peers(e.id) where first_seen_at > now() - interval '30 days' order by first_seen_at desc limit 5) p;

  select string_agg('- ' || p.name || ': ' || replace(ce.event_type, '_', ' ') || coalesce(' (' || ce.field || ')', '') ||
                    ', ' || to_char(ce.detected_at, 'DD Mon'), chr(10))
    into v_changes
    from (select * from change_events where detected_at > now() - interval '30 days'
            and event_type in ('price_increase', 'price_decrease', 'plan_added', 'plan_removed')
            and entity_id in (select id from report_peers(e.id)) order by detected_at desc limit 6) ce
    join entities p on p.id = ce.entity_id;

  select count(*) into v_clicks from outbound_clicks where entity_id = e.id and human and created_at > now() - interval '30 days';
  select count(*) into v_follow from page_followers where entity_id = e.id and unsubscribed_at is null;

  t := 'Hi,' || chr(10) || chr(10) ||
    'Here is the monthly report of ' || e.name || ' on Electra Index, free with Electra Verified. It is built from our own data: ' ||
    'the official pricing pages of the products in ' || v_theme || ', read and dated by our robots.' || chr(10) || chr(10) ||
    'YOUR PRICE IN ' || upper(v_theme) || chr(10) ||
    case when v_mine is null then '- We have no monthly USD price for ' || e.name || ' (free, usage-based or another currency).'
         else '- Your entry price: $' || v_mine || ' a month' end || chr(10) ||
    '- Products compared: ' || v_n || ' (' || v_priced || ' with a monthly USD price)' || chr(10) ||
    case when v_priced > 0 then '- Cheapest entry price: $' || v_min || ' a month · median: $' || round(v_med::numeric, 2) || ' a month' || chr(10) else '' end ||
    case when v_mine is not null and v_priced > 0 then '- ' || v_cheaper || ' of ' || v_priced || ' start cheaper than you' || chr(10) else '' end ||
    '- With a free plan: ' || v_free || ' of ' || v_n || case when report_has_free(e.id) then ' (you too)' else ' (not you)' end || chr(10) || chr(10) ||
    'NEW IN ' || upper(v_theme) || ' (30 days)' || chr(10) || coalesce(v_new, '- No new product.') || chr(10) || chr(10) ||
    'PRICE CHANGES OF YOUR ALTERNATIVES (30 days)' || chr(10) || coalesce(v_changes, '- None detected.') || chr(10) || chr(10) ||
    'YOUR PAGE' || chr(10) ||
    '- Visitors Electra Index sent to your website: ' || v_clicks || chr(10) ||
    '- People following your page: ' || v_follow || chr(10) ||
    '- Your page: ' || v_page || chr(10) || chr(10) ||
    'Prices wrong or out of date? Reply to this email with the link to your pricing page and we update it.' || chr(10) ||
    'This report comes with Electra Verified as long as our badge stays on your website.' || verified_signature();
  return t;
end $$;
revoke execute on function verified_report_text(uuid) from public, anon, authenticated;

-- send: once a month to every Verified agent and app (20 at a time, every hour, from the 1st)
create or replace function verified_report_send(p_batch int default 20) returns int
language plpgsql security definer set search_path = public as $$
declare r record; n int := 0; v_text text;
begin
  for r in
    select s.id, s.email, e.id as eid, e.name from verified_subs s join entities e on e.id = s.entity_id
     where s.status in ('active', 'grace') and e.type in ('agent', 'app')
       and (s.report_sent_at is null or s.report_sent_at < date_trunc('month', now()))
       and coalesce(s.activated_at, s.created_at) < now() - interval '3 days'
     order by s.report_sent_at nulls first limit p_batch
  loop
    v_text := verified_report_text(r.eid);
    continue when v_text is null;
    perform send_email('verified_report', r.email, r.name || ': your monthly report on Electra Index (' || to_char(now(), 'FMMonth YYYY') || ')', v_text, 300);
    update verified_subs set report_sent_at = now() where id = r.id;
    n := n + 1;
  end loop;
  return n;
end $$;
revoke execute on function verified_report_send(int) from public, anon, authenticated;

select cron.unschedule(jobid) from cron.job where jobname = 'electra-verified-report';
select cron.schedule('electra-verified-report', '20 8-20 1-3 * *', $job$ select verified_report_send(20); $job$);

-- Preview (nothing is sent): the report of one listed app or agent
select verified_report_text((select e.id from entities e where e.type = 'app' and e.is_published order by e.first_seen_at limit 1)) as preview;
