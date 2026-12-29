-- ELECTRA INDEX — PROCESS_SUBMISSIONS_32 : NENE Video MCP (MCP server, 29 Dec 2026)
--  Read on its official pages: remote MCP server mcp.nene.video/mcp, 5 tools, MIT, no key needed.
--  Prices public (one-time credit packs from USD 9.90), privacy policy published, publisher "Nene Media" (no country shown).
--  Our MCP pages come from the Official MCP Registry:
--   1. if the registry robot already lists it, the request is linked to its page ("listed" sends the listing email);
--   2. otherwise one polite email asks them to publish it in the registry and to show the country of Nene Media.
-- Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").

-- 1. linked to its MCP page when it is already indexed
with m as (
  select s.id as sid,
         (select e.id from entities e
           where e.type = 'mcp_server' and e.is_published
             and ((e.attributes->'mcp.remotes')::text ilike '%nene.video%'
                  or e.attributes->'website.url'->>'value' ilike '%nene.video%'
                  or e.name ilike '%nene-video%' or e.name ilike '%nene video%')
           order by e.last_seen_at desc limit 1) as eid
    from submissions s
   where s.status = 'new' and s.website ilike '%nene.video%'
)
update submissions s set status = 'listed', reviewed_at = now(), entity_id = m.eid
  from m where s.id = m.sid and m.eid is not null;

-- 2. not indexed yet: one email with the two steps
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'NENE Video MCP fits Electra Index: a live remote server, public prices and a privacy policy. Our MCP pages are built from the Official MCP Registry (registry.modelcontextprotocol.io), and your server is not published there yet. Two steps, then submit again: 1) publish your server.json in the Official MCP Registry; 2) add the country of Nene Media to your website footer or terms. Once the registry lists it, your page appears on Electra Index within a day, with live checks.'
 where status = 'new' and website ilike '%nene.video%';

-- Result
select s.name, s.status, coalesce('https://electraindex.com/mcp/' || e.slug, '') as page, left(coalesce(s.review_note, ''), 70) as reason
  from submissions s left join entities e on e.id = s.entity_id
 where s.website ilike '%nene.video%';
