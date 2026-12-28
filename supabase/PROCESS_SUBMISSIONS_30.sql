-- ELECTRA INDEX — PROCESS_SUBMISSIONS_30 : backlog of "List your agent" requests (5 to 28 Dec 2026), batch 1 of 2
--  Clear cases only. The other requests (RouteMux, OneHop, Andy, Gemora, Switchfrog, Gimini, Add Person Photo, AgentReel,
--  Translator Max, Kerox, Loras AI, Vami x4, Novastart, Atlas Cloud, RemakeReel, HappyWan, dusk bot) stay "new" for batch 2.
--  Not touched: Custom Song Gift (PROCESS_SUBMISSIONS_28), Virtual Influ and TextRemover.video (waiting for the publisher).
--  A "rejected" status sends the standard polite email with the reason below; "duplicate" without a page sends nothing.
-- Paste everything in Supabase > SQL Editor > Run. Re-runnable (only rows still "new" change).

-- 1. Test entries on example domains: closed silently, no email
update submissions set status = 'duplicate', reviewed_at = now(), review_note = 'test entry on an example domain, closed without email'
 where status = 'new' and (website ilike '%example.com%' or website ilike '%example.org%');

-- 2. Outside our scope: not an AI agent, an MCP server or an AI app (one email each, with the reason)
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = name || ' does not match what Electra Index lists: AI agents that carry out tasks, MCP servers, and AI apps for the public. Calculators, games, quizzes, status checkers, prompt or information websites and general web utilities are outside our scope, even when they use AI. If you publish an MCP server, add it to the Official MCP Registry and it will be listed and tested automatically.'
 where status = 'new' and (
       website ilike '%screensizechecker.com%' or website ilike '%freedomcalcs.com%' or website ilike '%arrowsgamesgo.com%'
    or website ilike '%7deadlysinstest.live%' or website ilike '%poe2pricecheck.com%' or website ilike '%isdownnow.com%'
    or website ilike '%howdoaiagentswork.com%' or website ilike '%aiportraitprompts.com%' or website ilike '%jsonl.co%');

-- 3. Watermark removers: same rule as Object Remover
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = name || ' presents watermark removal as its main feature. Electra Index is a trust brand and does not list tools whose purpose is to remove watermarks, because they are mostly used on content owned by others.'
 where status = 'new' and (website ilike '%geminiwatermarkremover.link%' or website ilike '%sora2watermarkremover.net%');

-- 4. Unofficial websites named after another company product (Google Nano Banana, OpenAI GPT Image)
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = name || ' uses the name of a model made by another company (Google or OpenAI) without being its official website. To avoid any confusion for our readers, Electra Index only lists products under their own brand. If you rename the product under your own brand and show the company behind it, submit again and we will review it.'
 where status = 'new' and (website ilike '%nanobanana.org%' or website ilike '%gpt-image2.net%');

-- 5. MCP servers (Polycool, pixzoo, Bitpont): our MCP index comes from the Official MCP Registry.
--    Linked to their page when the registry robot already lists them (status "listed" sends the listing email);
--    otherwise they stay "new" until they publish there.
with m as (
  select s.id as sid,
         (select e.id from entities e
           where e.type = 'mcp_server' and e.is_published
             and ((s.website ilike '%polycoolapp.com%' and ((e.attributes->'mcp.remotes')::text ilike '%polycoolapp.com%' or e.attributes->'website.url'->>'value' ilike '%polycoolapp.com%' or e.name ilike '%polycool%'))
               or (s.website ilike '%pixzoo.ai%'      and ((e.attributes->'mcp.remotes')::text ilike '%pixzoo.ai%'      or e.attributes->'website.url'->>'value' ilike '%pixzoo.ai%'      or e.name ilike '%pixzoo%'))
               or (s.website ilike '%bitpont.com%'    and ((e.attributes->'mcp.remotes')::text ilike '%bitpont.com%'    or e.attributes->'website.url'->>'value' ilike '%bitpont.com%'    or e.name ilike '%bitpont%')))
           order by e.last_seen_at desc limit 1) as eid
    from submissions s
   where s.status = 'new' and (s.website ilike '%polycoolapp.com%' or s.website ilike '%pixzoo.ai%' or s.website ilike '%bitpont.com%')
)
update submissions s set status = 'listed', reviewed_at = now(), entity_id = m.eid
  from m where s.id = m.sid and m.eid is not null;

-- Result: what changed, and what is still waiting
select s.name, s.status, coalesce('https://electraindex.com/mcp/' || e.slug, '') as page, left(coalesce(s.review_note, ''), 60) as reason
  from submissions s left join entities e on e.id = s.entity_id
 where s.reviewed_at > now() - interval '10 minutes' or s.status = 'new'
 order by s.status, s.created_at;
