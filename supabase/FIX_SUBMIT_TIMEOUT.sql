-- ELECTRA INDEX — FIX_SUBMIT_TIMEOUT (30 Nov 2026)
-- The "List your agent" form failed since ~22 Nov with "57014 canceling statement due to statement timeout".
-- Cause: on each new request, submissions_triage() looks for an existing product with the same domain by
-- scanning every published entity (64,000+ MCP servers now). Past a size, that exceeds the 3-second limit of
-- the public role, and the whole request is refused.
-- Fix: an index on the same domain expression, so the lookup takes a few milliseconds. Nothing else changes.
-- Paste in Supabase > SQL Editor > Run. Re-runnable.

create index if not exists idx_entities_host_published
  on entities (host_of(coalesce(website, attributes->'website.url'->>'value')))
  where is_published and type in ('agent','mcp_server','app');

analyze entities;

-- Check: the lookup should now take a few milliseconds ("Index Scan using idx_entities_host_published").
explain analyze
select e.id from entities e
 where e.type in ('agent','mcp_server','app') and e.is_published
   and host_of(coalesce(e.website, e.attributes->'website.url'->>'value')) = host_of('https://www.bitpont.com/')
 limit 1;
