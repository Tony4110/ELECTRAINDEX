-- ELECTRA INDEX — INSTALL_MCP_INDEX_FOCUS (3 Dec 2026): show Google only our strongest MCP pages
--  Why: Google knows 31,300 pages but indexed 4,900; 22,104 are "discovered, not indexed" (never even read).
--  A two-month-old site gets a small crawl budget: offering ~30,000 MCP pages dilutes it.
--  New rule: at most 8,000 MCP pages are "indexable" (sitemap + allowed in Google), the strongest first:
--   online and answering, at least 3 tools, a real description (80+ characters); ranked by real usage
--   (GitHub stars, npm downloads), then number of tools, then freshness.
--  All other MCP pages stay on the site and keep their links, with "noindex" (no change for visitors).
--  Agents, apps, tasks, themes, comparisons and research pages are not affected.
--  Also schedules IndexNow (Bing, ChatGPT search, Copilot…): daily list of new and updated pages.
-- Paste everything in Supabase > SQL Editor > Run. Re-runnable. To go back: run INSTALL_MCP_INDEX_FAST.sql.

create or replace function refresh_mcp_index() returns integer
language plpgsql security definer set search_path = public as $$
declare n integer;
begin
  delete from mcp_index where slug is not null;
  insert into mcp_index (slug, last_seen_at, indexable)
  with base as (
    select e.slug, e.last_seen_at,
           coalesce(s.status = 'online', false) and coalesce(s.tool_count, 0) >= 3
             and length(trim(coalesce(e.description, e.short_description, ''))) >= 80 as strong,
           coalesce((select max(m.value) from metric_points m where m.entity_id = e.id and m.metric = 'github_stars'), 0) as stars,
           coalesce((select sum(m.value) from metric_points m where m.entity_id = e.id and m.metric = 'npm_downloads_day'
                       and m.observed_at > now() - interval '30 days'), 0) as downloads,
           coalesce(s.tool_count, 0) as tools
      from entities e
      left join mcp_live_status s on s.entity_id = e.id
     where e.type = 'mcp_server' and e.is_published and e.slug is not null
  ),
  ranked as (
    select b.*, case when b.strong then row_number() over (partition by b.strong order by (b.stars > 0 or b.downloads > 0) desc,
                                                               b.stars desc, b.downloads desc, b.tools desc, b.last_seen_at desc nulls last) end as rk
      from base b
  )
  select slug, last_seen_at, coalesce(rk <= 8000, false) from ranked
  on conflict (slug) do nothing;
  get diagnostics n = row_count;
  return n;
end $$;
revoke execute on function refresh_mcp_index() from public, anon, authenticated;

select refresh_mcp_index();

-- IndexNow, every day at 05:20 UTC: the pages added or updated in the last 2 days
select cron.unschedule(jobid) from cron.job where jobname = 'electra-indexnow';
select cron.schedule('electra-indexnow', '20 5 * * *', $job$
  select net.http_get(url := 'https://electraindex.com/api/indexnow?scope=recent', timeout_milliseconds := 60000);
$job$);

-- Result: how many MCP pages are now offered to Google (should be at most 8,000)
select indexable, count(*) as pages from v_mcp_index group by indexable order by indexable desc;
