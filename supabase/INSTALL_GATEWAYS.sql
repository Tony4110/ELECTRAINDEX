-- ELECTRA INDEX — INSTALL_GATEWAYS (28 Dec 2026): new section "AI Gateways" (/gateways)
--  AI gateways give developers one API key for many AI models (OpenRouter, Vercel AI Gateway, Requesty, OneHop, RouteMux, Atlas Cloud).
--  What this file creates:
--   * entity type "gateway" + 6 gateway pages, each with its publisher facts (company, country, base URL, pricing model);
--   * gateway_checks: our robot calls each gateway public models endpoint every 30 minutes (status, latency, number of models);
--   * gateway_model_prices: per-model prices when the gateway publishes them (USD per million tokens), refreshed every 6 hours;
--   * views for the site (v_gateways, v_gateway_history, v_gateway_prices, v_gateway_models) and 2 cron jobs.
--  The robot is the Edge Function "gateway-check" (file supabase/functions/gateway-check/index.ts), deployed with Verify JWT OFF.
--  Also links the 3 listing requests (RouteMux, OneHop, Atlas Cloud) to their new pages, status "accepted" (no automatic email).
-- Paste everything in Supabase > SQL Editor > Run. Re-runnable.

insert into entity_types(code, label, plural, url_prefix, is_listing, sort_order)
values ('gateway', 'AI gateway', 'AI gateways', '/gateways', true, 25)
on conflict (code) do nothing;

create table if not exists gateway_profiles (
  entity_id    uuid primary key references entities(id) on delete cascade,
  company      text,
  country      text,
  base_url     text,
  models_url   text,
  protocols    text[] not null default '{}',
  pricing_note text,
  pricing_url  text,
  docs_url     text,
  sources      text[] not null default '{}',
  checked_on   date not null default current_date
);

create table if not exists gateway_checks (
  id           bigserial primary key,
  entity_id    uuid not null references entities(id) on delete cascade,
  checked_at   timestamptz not null default now(),
  status       text not null check (status in ('online', 'key_required', 'down')),
  http_status  int,
  latency_ms   int,
  models_count int,
  note         text
);
create index if not exists idx_gateway_checks_entity on gateway_checks(entity_id, checked_at desc);

create table if not exists gateway_model_prices (
  entity_id       uuid not null references entities(id) on delete cascade,
  model_id        text not null,
  model_key       text not null,
  model_name      text,
  input_usd_mtok  numeric,
  output_usd_mtok numeric,
  context_length  int,
  updated_at      timestamptz not null default now(),
  primary key (entity_id, model_id)
);
create index if not exists idx_gateway_prices_key on gateway_model_prices(model_key);

alter table gateway_profiles enable row level security;
alter table gateway_checks enable row level security;
alter table gateway_model_prices enable row level security;

-- ------------------------------------------------------------------ the 6 gateways (facts read on their official pages, 28 Dec 2026)
create or replace function upsert_gateway(p_slug text, p_name text, p_short text, p_website text, p_company text, p_country text,
                                          p_base text, p_models text, p_protocols text[], p_pricing_note text, p_pricing_url text,
                                          p_docs text, p_sources text[])
returns uuid language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  insert into entities (type, slug, name, short_description, website, status, is_published, confidence, last_verified_at)
  values ('gateway', p_slug, p_name, p_short, p_website, 'active', true, 'medium', now())
  on conflict (type, slug) do update set name = excluded.name, short_description = excluded.short_description,
         website = excluded.website, is_published = true, updated_at = now()
  returning id into v_id;
  insert into gateway_profiles (entity_id, company, country, base_url, models_url, protocols, pricing_note, pricing_url, docs_url, sources, checked_on)
  values (v_id, p_company, p_country, p_base, p_models, p_protocols, p_pricing_note, p_pricing_url, p_docs, p_sources, current_date)
  on conflict (entity_id) do update set company = excluded.company, country = excluded.country, base_url = excluded.base_url,
         models_url = excluded.models_url, protocols = excluded.protocols, pricing_note = excluded.pricing_note,
         pricing_url = excluded.pricing_url, docs_url = excluded.docs_url, sources = excluded.sources, checked_on = current_date;
  return v_id;
end $$;
revoke execute on function upsert_gateway(text, text, text, text, text, text, text, text, text[], text, text, text, text[]) from public, anon, authenticated;

select upsert_gateway('openrouter', 'OpenRouter',
  'One API key for hundreds of AI models from many providers, with a public model catalogue and a per-token price for each model.',
  'https://openrouter.ai', 'OpenRouter, Inc.', null,
  'https://openrouter.ai/api/v1', 'https://openrouter.ai/api/v1/models', array['OpenAI'],
  'Pay per token at the price listed for each model in its public catalogue.', 'https://openrouter.ai/models', 'https://openrouter.ai/docs',
  array['https://openrouter.ai/docs/api/reference/models']);

select upsert_gateway('vercel-ai-gateway', 'Vercel AI Gateway',
  'Hosted gateway from Vercel: one endpoint for hundreds of text, image, video and audio models, with no markup on provider token prices.',
  'https://vercel.com/ai-gateway', 'Vercel Inc.', null,
  'https://ai-gateway.vercel.sh/v1', 'https://ai-gateway.vercel.sh/v1/models', array['OpenAI', 'Anthropic', 'AI SDK'],
  'No markup on provider token prices, including with your own keys (BYOK), according to Vercel documentation.', 'https://vercel.com/docs/ai-gateway/pricing', 'https://vercel.com/docs/ai-gateway',
  array['https://vercel.com/docs/ai-gateway', 'https://vercel.com/docs/ai-gateway/models-and-providers']);

select upsert_gateway('requesty', 'Requesty',
  'AI gateway and LLM router: routing and failover, spend limits, governance and observability, with an EU endpoint in Frankfurt.',
  'https://www.requesty.ai', 'Requesty', null,
  'https://router.requesty.ai/v1', 'https://router.requesty.ai/v1/models', array['OpenAI', 'Anthropic'],
  'Pay-as-you-go with a markup on upstream model spend (5% as reported in September 2026); enterprise plans on quote.', 'https://www.requesty.ai/pricing', 'https://docs.requesty.ai',
  array['https://www.requesty.ai/index.md', 'https://docs.requesty.ai/llms.txt']);

select upsert_gateway('onehop', 'OneHop',
  'AI gateway for LLM, image and video models through one API key, with multi-layer redundancy and prepaid pay-as-you-go billing.',
  'https://onehop.ai', 'DEEPQUEST PTE. LTD.', 'Singapore',
  'https://api.onehop.ai/v1', 'https://api.onehop.ai/v1/models', array['OpenAI', 'Anthropic', 'Vertex'],
  'Prepaid pay-as-you-go with a refundable balance; live per-model rates on its pricing page.', 'https://onehop.ai/pricing', 'https://onehop.ai/docs',
  array['https://onehop.ai', 'https://www.everydev.ai/tools/onehop']);

select upsert_gateway('routemux', 'RouteMux',
  'Hosted AI gateway for models from OpenAI, Anthropic, Google, xAI, DeepSeek, Qwen and more, compatible with the OpenAI, Anthropic and Google Vertex protocols.',
  'https://routemux.com', null, null,
  'https://api.routemux.com/v1', 'https://api.routemux.com/v1/models', array['OpenAI', 'Anthropic', 'Vertex'],
  'Prepaid usage billing; failed requests and timeouts are not charged.', null, 'https://routemux.com/docs',
  array['https://routemux.com', 'https://www.everydev.ai/tools/routemux']);

select upsert_gateway('atlas-cloud', 'Atlas Cloud',
  'AI inference platform with one OpenAI-compatible API for 400+ text, image, video and audio models, plus an MCP server.',
  'https://www.atlascloud.ai', 'Atlas Cloud', 'United States',
  'https://api.atlascloud.ai/v1', 'https://api.atlascloud.ai/v1/models', array['OpenAI'],
  'Pay-as-you-go per token or per output, no minimums; volume discounts available.', 'https://www.atlascloud.ai/docs/models/price.md', 'https://www.atlascloud.ai/docs',
  array['https://www.atlascloud.ai/docs/llms.txt', 'https://atlascloud.ai/docs/models/llm']);

-- ------------------------------------------------------------------ robot entry points (called by the Edge Function with the service key)
create or replace function gateway_targets() returns table (slug text, models_url text)
language sql stable security definer set search_path = public as $$
  select e.slug, p.models_url from entities e join gateway_profiles p on p.entity_id = e.id
   where e.type = 'gateway' and e.is_published and p.models_url is not null order by e.slug;
$$;
revoke execute on function gateway_targets() from public, anon, authenticated;

create or replace function ingest_gateway_check(p_slug text, p_status text, p_http int, p_ms int, p_models int, p_note text, p_prices jsonb default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare v_id uuid; n_prices int := 0;
begin
  select id into v_id from entities where type = 'gateway' and slug = p_slug;
  if v_id is null then raise exception 'unknown gateway %', p_slug; end if;
  insert into gateway_checks (entity_id, status, http_status, latency_ms, models_count, note)
  values (v_id, p_status, p_http, p_ms, p_models, left(p_note, 300));
  update entities set last_seen_at = now(),
         last_verified_at = case when p_status <> 'down' then now() else last_verified_at end
   where id = v_id;

  if p_prices is not null and jsonb_typeof(p_prices) = 'array' and jsonb_array_length(p_prices) > 0 then
    insert into gateway_model_prices (entity_id, model_id, model_key, model_name, input_usd_mtok, output_usd_mtok, context_length, updated_at)
    select v_id, x.model_id, x.model_key, x.model_name, x.input_usd_mtok, x.output_usd_mtok, x.context_length, now()
      from jsonb_to_recordset(p_prices) as x(model_id text, model_key text, model_name text, input_usd_mtok numeric, output_usd_mtok numeric, context_length int)
     where x.model_id is not null and x.model_key is not null
    on conflict (entity_id, model_id) do update set model_key = excluded.model_key, model_name = excluded.model_name,
           input_usd_mtok = excluded.input_usd_mtok, output_usd_mtok = excluded.output_usd_mtok,
           context_length = excluded.context_length, updated_at = now();
    get diagnostics n_prices = row_count;
    -- models the gateway no longer lists
    delete from gateway_model_prices m where m.entity_id = v_id
       and not exists (select 1 from jsonb_array_elements(p_prices) j where j->>'model_id' = m.model_id);
  end if;

  delete from gateway_checks where entity_id = v_id and checked_at < now() - interval '120 days';
  return jsonb_build_object('gateway', p_slug, 'status', p_status, 'prices', n_prices);
end $$;
revoke execute on function ingest_gateway_check(text, text, int, int, int, text, jsonb) from public, anon, authenticated;

-- ------------------------------------------------------------------ read models for the site
create or replace view v_gateways as
select e.id, e.slug, e.name, e.short_description, e.website, e.first_seen_at,
       p.company, p.country, p.base_url, p.models_url, p.protocols, p.pricing_note, p.pricing_url, p.docs_url, p.sources, p.checked_on,
       l.status, l.http_status, l.latency_ms, l.models_count, l.checked_at,
       s.checks_7d, s.up_7d,
       case when s.checks_7d > 0 then round(100.0 * s.up_7d / s.checks_7d, 1) end as uptime_7d_pct,
       s.median_ms_24h,
       (select count(*) from gateway_model_prices m where m.entity_id = e.id) as priced_models
  from entities e
  join gateway_profiles p on p.entity_id = e.id
  left join lateral (select c.status, c.http_status, c.latency_ms, c.models_count, c.checked_at
                       from gateway_checks c where c.entity_id = e.id order by c.checked_at desc limit 1) l on true
  left join lateral (select count(*) as checks_7d,
                            count(*) filter (where c.status <> 'down') as up_7d,
                            round((percentile_cont(0.5) within group (order by c.latency_ms)
                                    filter (where c.checked_at > now() - interval '24 hours' and c.status <> 'down'))::numeric) as median_ms_24h
                       from gateway_checks c where c.entity_id = e.id and c.checked_at > now() - interval '7 days') s on true
 where e.type = 'gateway' and e.is_published;

create or replace view v_gateway_history as
select e.slug, c.checked_at, c.status, c.latency_ms, c.models_count
  from gateway_checks c join entities e on e.id = c.entity_id
 where e.type = 'gateway' and e.is_published and c.checked_at > now() - interval '48 hours';

create or replace view v_gateway_prices as
select m.model_key, m.model_id, m.model_name, e.slug as gateway_slug, e.name as gateway_name,
       m.input_usd_mtok, m.output_usd_mtok, m.context_length, m.updated_at
  from gateway_model_prices m join entities e on e.id = m.entity_id
 where e.type = 'gateway' and e.is_published;

create or replace view v_gateway_models as
select m.model_key,
       (array_agg(m.model_name order by length(coalesce(m.model_name, '')) desc))[1] as model_name,
       count(distinct m.entity_id) as gateways,
       min(m.input_usd_mtok) filter (where m.input_usd_mtok is not null) as min_input,
       max(m.input_usd_mtok) as max_input,
       min(m.output_usd_mtok) filter (where m.output_usd_mtok is not null) as min_output,
       max(m.output_usd_mtok) as max_output,
       max(m.updated_at) as updated_at
  from gateway_model_prices m join entities e on e.id = m.entity_id
 where e.type = 'gateway' and e.is_published
 group by m.model_key;

grant select on v_gateways, v_gateway_history, v_gateway_prices, v_gateway_models to anon, authenticated;

-- ------------------------------------------------------------------ the 3 listing requests now have a page (no automatic email)
update submissions s set status = 'accepted', reviewed_at = now(),
       entity_id = (select e.id from entities e where e.type = 'gateway' and e.slug = case
                      when s.website ilike '%routemux.com%' then 'routemux'
                      when s.website ilike '%onehop.ai%' then 'onehop'
                      else 'atlas-cloud' end),
       review_note = 'listed in the new AI Gateways section'
 where s.status = 'new' and (s.website ilike '%routemux.com%' or s.website ilike '%onehop.ai%' or s.website ilike '%atlascloud.ai%');

-- ------------------------------------------------------------------ cron: availability every 30 min, prices every 6 hours
select cron.unschedule(jobid) from cron.job where jobname in ('electra-gateway-check', 'electra-gateway-prices');
select cron.schedule('electra-gateway-check', '*/30 * * * *', $job$
  select net.http_post(url := 'https://rqgnjavfbahderwxykox.supabase.co/functions/v1/gateway-check',
                       headers := '{"Content-Type":"application/json"}'::jsonb, body := '{}'::jsonb, timeout_milliseconds := 90000);
$job$);
select cron.schedule('electra-gateway-prices', '7 */6 * * *', $job$
  select net.http_post(url := 'https://rqgnjavfbahderwxykox.supabase.co/functions/v1/gateway-check?mode=prices',
                       headers := '{"Content-Type":"application/json"}'::jsonb, body := '{}'::jsonb, timeout_milliseconds := 120000);
$job$);

-- Result: the 6 gateways (status appears after the first robot run)
select slug, name, company, country, base_url, status, priced_models from v_gateways order by name;
