-- ELECTRA INDEX — CHECK_OUTREACH_3 : is the daily email to new MCP publishers still going out?
-- Read-only. Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").
-- One table: emails sent per day (last 10 days), the last runs of the 3 daily robots, and the waiting queue.

select * from (
  select 1 as part, to_char(d::date, 'YYYY-MM-DD') as what,
         'emails sent that day' as detail,
         (select count(*) from outreach_mcp o where o.sent_at::date = d::date)::text as value
    from generate_series(current_date - 9, current_date, interval '1 day') d
  union all
  select 2, j.jobname,
         'last run ' || to_char(max(r.start_time), 'YYYY-MM-DD HH24:MI') || ' UTC',
         coalesce((array_agg(r.status || coalesce(': ' || left(r.return_message, 60), '') order by r.start_time desc))[1], 'never ran')
    from cron.job j left join cron.job_run_details r on r.jobid = j.jobid
   where j.jobname in ('electra-outreach-pick', 'electra-outreach-parse', 'electra-outreach-send')
   group by j.jobname
  union all
  select 3, 'queue: ' || status, 'servers in this state', count(*)::text
    from outreach_mcp group by status
) t
order by part, what;
