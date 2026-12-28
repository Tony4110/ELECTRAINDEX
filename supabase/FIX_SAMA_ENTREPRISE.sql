-- ELECTRA INDEX — FIX_SAMA_ENTREPRISE : publisher request of 23 Nov 2026 (Alex Titus Ndiaye, President, Sakane Tech SAS)
--  Page: https://electraindex.com/mcp/sama-entreprise
--  1. MCP pages can now show a price declared by the publisher (attributes pricing.note and pricing.url),
--     instead of "Not in the registry". Checked on sama-entreprise.com (28 Dec 2026): Starter 5,000 FCFA a month,
--     Pro 9,900, Business 14,900, Ultimate 39,900; publisher Sakane Tech, Dakar (Senegal).
--  2. Capabilities declared by the publisher: invoicing, bookkeeping, payments, e-commerce management (inventory, sales),
--     CRM (customers, suppliers), data analysis, report generation. Email automation removed (read-only server).
--  3. Link to the publisher MCP setup page.
-- Paste everything in Supabase > SQL Editor > Run. Re-runnable.

create or replace view v_mcp_servers as
select e.id, e.slug, e.name, e.short_description, e.website, e.status,
       e.first_seen_at, e.last_seen_at, e.last_verified_at,
       e.attributes->'version'->>'value'             as version,
       (e.attributes->'transport.remote'->'value')::text::boolean as remote,
       (e.attributes->'transport.local'->'value')::text::boolean  as local,
       e.attributes->'package.registries'->'value'   as packages,
       e.attributes->'repository.url'->>'value'      as repository_url,
       e.attributes->'registry.status'->>'value'     as registry_status,
       (select a.value from entity_aliases a where a.entity_id = e.id and a.alias_type = 'mcp_registry' limit 1) as registry_name,
       e.description,
       e.attributes->'mcp.remotes'->'value'          as remotes,
       e.attributes->'mcp.packages'->'value'         as package_list,
       e.attributes->'docs.url'->>'value'            as docs_url,
       e.attributes->'mcp.setup_url'->>'value'       as mcp_setup_url,
       e.attributes->'pricing.note'->>'value'        as price_note,
       e.attributes->'pricing.url'->>'value'         as pricing_url
from entities e
where e.type = 'mcp_server' and e.is_published;
grant select on v_mcp_servers to anon, authenticated;

update entities set attributes = attributes
  || jsonb_build_object('pricing.note', jsonb_build_object('value', 'Free to connect, needs a SAMA Entreprise account. Plans from 5,000 FCFA a month (about US$8.50), no setup fees', 'source', 'publisher', 'checked_at', current_date))
  || jsonb_build_object('pricing.url', jsonb_build_object('value', 'https://www.sama-entreprise.com', 'source', 'publisher', 'checked_at', current_date))
 where type = 'mcp_server' and slug = 'sama-entreprise';

select publisher_correction('mcp_server', 'sama-entreprise',
         array['email-automation'],
         array['invoicing', 'bookkeeping', 'payments', 'e-commerce-management', 'crm-integration', 'data-analysis', 'report-generation'],
         'https://www.sama-entreprise.com/assistant-ia-mcp', 'https://www.sama-entreprise.com/assistant-ia-mcp',
         'publisher request: read-only business data for African SMEs (invoices, stock, sales, customers, expenses, bank, mobile money)');

select e.slug, e.name, v.price_note, v.mcp_setup_url,
       (select string_agg(p.capability, ', ' order by p.capability) from v_provider_capabilities p
         where p.provider_slug = e.slug and p.provider_type = 'mcp_server') as capabilities
  from entities e join v_mcp_servers v on v.id = e.id
 where e.type = 'mcp_server' and e.slug = 'sama-entreprise';
