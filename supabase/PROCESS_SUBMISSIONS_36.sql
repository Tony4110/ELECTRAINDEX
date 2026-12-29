-- ELECTRA INDEX — PROCESS_SUBMISSIONS_36 : AllRatesToday MCP Server (29 Dec 2026)
--  Read on its official pages: hosted MCP server (allratestoday.com/api/mcp) + npm package, listed in the Official MCP Registry.
--  Public prices in EUR (Free; Small 4.99/month to Business 239/month), privacy policy, publisher AllRatesToday,
--  Luton, United Kingdom (founder named on the MCP page). Meets every criterion.
--  Our MCP pages come from the registry: the request is linked to its page ("listed" sends the listing email,
--  with the free Electra Verified offer since it is a hosted server).
--  If our robot has not picked it up yet, the request stays "new" and the result line says so.
-- Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").

with m as (
  select s.id as sid,
         (select e.id from entities e
           where e.type = 'mcp_server' and e.is_published
             and ((e.attributes->'mcp.remotes')::text ilike '%allratestoday.com%'
                  or e.attributes->'website.url'->>'value' ilike '%allratestoday.com%'
                  or e.name ilike '%allratestoday%')
           order by e.last_seen_at desc limit 1) as eid
    from submissions s
   where s.status = 'new' and s.website ilike '%allratestoday.com%'
)
update submissions s set status = 'listed', reviewed_at = now(), entity_id = m.eid
  from m where s.id = m.sid and m.eid is not null;

select s.name, s.status,
       coalesce('https://electraindex.com/mcp/' || e.slug, 'not indexed yet: stays new, I will link it later') as page
  from submissions s left join entities e on e.id = s.entity_id
 where s.website ilike '%allratestoday.com%';
