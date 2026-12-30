-- ELECTRA INDEX — HEALTH_CHECK_3 (30 Dec 2026): quick check of every robot and of what they produced, last 24 hours.
-- READ ONLY: changes nothing. Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").
-- Look first at the column "ok": every line should say OK. A line marked CHECK is explained in "value".

with jobs as (
  select j.jobname, j.active, j.schedule,
         max(d.start_time) as last_run,
         count(*) filter (where d.start_time > now() - interval '24 hours') as runs_24h,
         count(*) filter (where d.start_time > now() - interval '24 hours' and d.status <> 'succeeded') as failed_24h,
         left((array_agg(d.return_message order by d.start_time desc) filter (where d.status <> 'succeeded' and d.start_time > now() - interval '24 hours'))[1], 100) as last_error
    from cron.job j left join cron.job_run_details d on d.jobid = j.jobid
   group by j.jobname, j.active, j.schedule
)
select * from (
  -- 1) every robot: ran recently and without error?
  select 1 as ord, jobname as item,
         case when not active then 'CHECK'
              when failed_24h > 0 then 'CHECK'
              when last_run is null and jobname not like 'electra-verified-report' and jobname not like 'electra-auto-review%' and jobname not like 'electra-verified-recheck' then 'CHECK'
              when last_run < now() - interval '8 days' then 'CHECK'
              else 'OK' end as ok,
         case when not active then 'switched OFF'
              when last_run is null then 'never ran yet (' || schedule || ')'
              else 'last ' || to_char(last_run, 'DD Mon HH24:MI') || ' UTC · ' || runs_24h || ' runs, ' || failed_24h || ' failed (24h)'
                   || coalesce(' · error: ' || last_error, '') end as value
    from jobs

  -- 2) what they produced in the last 24 hours
  union all select 2, 'MCP live checks (24h)', case when count(*) > 0 then 'OK' else 'CHECK' end,
         count(*) || ' checks · last ' || coalesce(to_char(max(dispatched_at), 'DD Mon HH24:MI'), 'none')
    from mcp_live_checks where dispatched_at > now() - interval '24 hours'
  union all select 2, 'MCP registry reading (24h)', case when count(*) > 0 then 'OK' else 'CHECK' end,
         count(*) || ' runs · ' || coalesce(sum(items_new), 0) || ' new · ' || coalesce(sum(items_changed), 0) || ' changed · ' || coalesce(sum(errors), 0) || ' errors'
    from crawl_runs where started_at > now() - interval '24 hours'
  union all select 2, 'MCP tools robot: timeout fix installed', case when to_regclass('public.mcp_tools_cursor') is not null then 'OK' else 'CHECK' end,
         case when to_regclass('public.mcp_tools_cursor') is not null then 'yes (works in slices)' else 'no: FIX_MCP_TOOLS_TIMEOUT.sql was not run' end
  union all select 2, 'Price page checks (24h)', case when count(*) > 0 then 'OK' else 'CHECK' end,
         count(*) || ' checks' from price_watch_checks where dispatched_at > now() - interval '24 hours'
  union all select 2, 'Usage signals GitHub / npm', case when max(observed_at) > now() - interval '2 days' then 'OK' else 'CHECK' end,
         'last data point ' || coalesce(to_char(max(observed_at), 'DD Mon HH24:MI'), 'none') from metric_points
  union all select 2, 'AI Gateways checks (24h)', case when count(*) > 0 then 'OK' else 'CHECK' end,
         count(*) || ' checks · ' || count(*) filter (where status = 'online') || ' online' from gateway_checks where checked_at > now() - interval '24 hours'
  union all select 2, 'Verified badge pages', 'OK',
         coalesce(string_agg(status || ' ' || n, ' · ' order by n desc), 'none')
    from (select status, count(*) n from verified_subs group by status) v
  union all select 2, 'Daily email to new MCP publishers (24h)', case when count(*) > 0 then 'OK' else 'CHECK' end,
         count(*) || ' sent · ' || (select count(*) from outreach_mcp where status = 'ready') || ' waiting'
    from outreach_mcp where sent_at > now() - interval '24 hours'
  union all select 2, 'Emails (24h)', case when count(*) filter (where skipped is not null and skipped <> 'hourly limit') = 0 then 'OK' else 'CHECK' end,
         count(*) filter (where skipped is null) || ' sent · ' || count(*) filter (where skipped is not null) || ' skipped'
      || coalesce(' · last skip reason: ' || (array_agg(skipped order by created_at desc) filter (where skipped is not null))[1], '')
    from notify_log where created_at > now() - interval '24 hours'
  union all select 2, 'Listing requests', 'OK',
         (select count(*) from submissions where status = 'new') || ' waiting · '
      || (select count(*) from submissions where created_at > now() - interval '24 hours') || ' received (24h)'
  union all select 2, 'Listing robot (auto review)', case when exists (select 1 from submission_reviews where created_at > now() - interval '24 hours') then 'OK' else 'CHECK' end,
         coalesce((select string_agg(coalesce(decision, 'error') || ' ' || n, ' · ') from (select decision, count(*) n from submission_reviews group by decision) r), 'nothing reviewed yet: needs the ANTHROPIC_API_KEY secret')
      || coalesce(' · last error: ' || (select left(error, 80) from submission_reviews where error is not null order by created_at desc limit 1), '')
  union all select 2, 'Published totals', 'OK',
         (select count(*) from entities where type = 'agent' and is_published) || ' agents · '
      || (select count(*) from entities where type = 'app' and is_published) || ' apps · '
      || (select count(*) from entities where type = 'mcp_server' and is_published) || ' MCP servers · '
      || (select count(*) from entities where type = 'gateway' and is_published) || ' gateways'
) r
order by ord, ok, item;
