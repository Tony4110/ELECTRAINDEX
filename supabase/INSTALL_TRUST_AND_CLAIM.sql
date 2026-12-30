-- ELECTRA INDEX — INSTALL_TRUST_AND_CLAIM (30 Dec 2026)
--  1. "What Electra checked": every agent and app page shows, point by point, what we verified and when
--     (publisher, country, prices, privacy policy, Electra Verified, claimed by its publisher).
--  2. Claim your listing (like a Google Business profile): a publisher proves the product is theirs with an email
--     on the product's own domain (or the email of its Electra Verified badge), then proposes corrections:
--     description, pricing page, privacy policy, documentation. Nothing goes live without review:
--     the proposals arrive in Tony's evening email, one click to approve or reject.
--     "Claimed" (owner confirmed) and "Electra Verified" (criteria checked by us) stay two separate marks.
--  3. The evening email adds the badge indicators: eligible products, badges shown, still shown after 30 days,
--     acceptance rate of listing requests, claimed listings.
--  Nothing changes in scores or rankings.
--  Run after INSTALL_AUTO_REVIEW.sql and INSTALL_VERIFIED_ALL.sql. Re-runnable.
-- Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").

-- ---------------------------------------------------------------------------------------------
-- 1. Claims and proposed edits (private tables)
-- ---------------------------------------------------------------------------------------------
create table if not exists listing_claims (
  id            uuid primary key default gen_random_uuid(),
  created_at    timestamptz not null default now(),
  entity_id     uuid not null references entities(id) on delete cascade,
  email         text not null,
  method        text not null check (method in ('domain_email', 'verified_email')),
  status        text not null default 'pending' check (status in ('pending', 'confirmed', 'revoked')),
  confirm_token uuid not null unique default gen_random_uuid(),
  manage_token  uuid not null unique default gen_random_uuid(),
  confirmed_at  timestamptz,
  client_hash   text
);
create index if not exists idx_claims_entity on listing_claims(entity_id, status);
alter table listing_claims enable row level security;

create table if not exists listing_edits (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz not null default now(),
  claim_id    uuid not null references listing_claims(id) on delete cascade,
  entity_id   uuid not null references entities(id) on delete cascade,
  field       text not null check (field in ('short_description', 'pricing_url', 'privacy_url', 'docs_url')),
  old_value   text,
  new_value   text not null,
  status      text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  token       uuid not null unique default gen_random_uuid(),
  decided_at  timestamptz
);
create index if not exists idx_edits_status on listing_edits(status, created_at);
alter table listing_edits enable row level security;

-- the page of a listed agent or app
create or replace function listing_entity(p_type text, p_slug text) returns uuid language sql stable set search_path = public as $$
  select id from entities where type = p_type and slug = p_slug and is_published and p_type in ('agent', 'app') limit 1
$$;

create or replace function listing_privacy_url(p_entity uuid) returns text language sql stable set search_path = public as $$
  select coalesce(attributes->'app.privacy_url'->>'value', attributes->'privacy.url'->>'value') from entities where id = p_entity
$$;

-- ---------------------------------------------------------------------------------------------
-- 2. Public: what Electra checked on this page
-- ---------------------------------------------------------------------------------------------
create or replace function trust_checks(p_type text, p_slug text) returns jsonb
language sql stable security definer set search_path = public as $$
  with e as (select * from entities where id = listing_entity(p_type, p_slug)),
  co as (select c.name, c.attributes->'provider.country'->>'value' as country
           from relations r join entities c on c.id = r.to_id, e
          where r.from_id = e.id and r.relation = 'made_by' and r.valid_to is null limit 1)
  select case when e.id is null then null else jsonb_build_object(
    'publisher', (select name from co),
    'country', coalesce(e.attributes->'provider.country'->>'value', (select country from co)),
    'prices', (select count(*) from v_current_prices cp where cp.entity_id = e.id),
    'prices_checked_at', e.last_verified_at,
    'pricing_url', e.attributes->'pricing.url'->>'value',
    'privacy_url', listing_privacy_url(e.id),
    'listed_since', e.first_seen_at,
    'verified', exists (select 1 from verified_subs s where s.entity_id = e.id and s.status in ('active', 'grace')),
    'verified_since', (select min(s.activated_at) from verified_subs s where s.entity_id = e.id and s.status in ('active', 'grace')),
    'rechecked_at', (select max(s.criteria_checked_at) from verified_subs s where s.entity_id = e.id and s.status in ('active', 'grace')),
    'claimed', exists (select 1 from listing_claims c where c.entity_id = e.id and c.status = 'confirmed')) end
  from (select 1) one left join e on true
$$;
grant execute on function trust_checks(text, text) to anon, authenticated;

-- ---------------------------------------------------------------------------------------------
-- 3. Claim: request (website form) -> confirm (button in email) -> manage (propose corrections)
-- ---------------------------------------------------------------------------------------------
create or replace function claim_request(p_ref text, p_email text, p_client text default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_id uuid; e entities; v_email text := lower(btrim(coalesce(p_email, ''))); v_hash text; v_method text;
        v_edom text; v_pdom text; c listing_claims;
begin
  if v_email !~ '^[^@\s]+@[^@\s]+\.[a-z]{2,}$' then return jsonb_build_object('status', 'invalid_email'); end if;
  v_hash := md5(coalesce(nullif(p_client, ''), 'unknown') || ':' || current_date::text || ':electra-claim');
  if (select count(*) from listing_claims where (client_hash = v_hash or email = v_email) and created_at > now() - interval '1 day') >= 5 then
    return jsonb_build_object('status', 'rate_limited');
  end if;
  v_id := verified_resolve(p_ref);
  select * into e from entities where id = v_id;
  if e.id is null or e.type not in ('agent', 'app') then return jsonb_build_object('status', 'not_found'); end if;
  if exists (select 1 from listing_claims where entity_id = e.id and status = 'confirmed') then
    return jsonb_build_object('status', 'already', 'name', e.name);
  end if;
  -- proof: an email on the product's own domain, or the email that activated its Electra Verified badge
  v_edom := verified_base_domain(split_part(v_email, '@', 2));
  v_pdom := verified_base_domain(verified_host(coalesce(e.website, e.attributes->'website.url'->>'value')));
  if v_edom is not null and v_edom = v_pdom and not verified_shared_domain(v_pdom) then v_method := 'domain_email';
  elsif exists (select 1 from verified_subs s where s.entity_id = e.id and s.status in ('active', 'grace') and lower(s.email) = v_email) then v_method := 'verified_email';
  else return jsonb_build_object('status', 'wrong_domain', 'name', e.name, 'domain', v_pdom);
  end if;
  update listing_claims set status = 'revoked' where entity_id = e.id and status = 'pending' and email = v_email;
  insert into listing_claims(entity_id, email, method, client_hash) values (e.id, v_email, v_method, v_hash) returning * into c;
  perform send_email('claim_confirm', v_email, 'Confirm that you manage ' || e.name || ' on Electra Index',
    'Hi,' || chr(10) || chr(10) ||
    'Someone (hopefully you) asked to claim the Electra Index page of ' || e.name || ':' || chr(10) || verified_page(e.id) || chr(10) || chr(10) ||
    'Press the button on this page to confirm:' || chr(10) || 'https://electraindex.com/claim/confirm?t=' || c.confirm_token || chr(10) || chr(10) ||
    'Once confirmed, you can propose corrections to your page (description, pricing page, privacy policy, documentation). ' ||
    'We review each one before it goes live, and your page shows "Claimed by its publisher".' || chr(10) ||
    'Claiming never changes a score or a ranking.' || chr(10) || chr(10) ||
    'Not you? Ignore this email: nothing happens without the confirmation.' || verified_signature(), 300);
  return jsonb_build_object('status', 'confirm_sent', 'name', e.name);
end $$;
grant execute on function claim_request(text, text, text) to anon, authenticated;

create or replace function claim_confirm(p_token uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare c listing_claims; e entities;
begin
  select * into c from listing_claims where confirm_token = p_token;
  if c.id is null or c.status = 'revoked' or (c.status = 'pending' and c.created_at < now() - interval '3 days') then return null; end if;
  select * into e from entities where id = c.entity_id;
  if c.status = 'pending' then
    if exists (select 1 from listing_claims where entity_id = c.entity_id and status = 'confirmed' and id <> c.id) then return null; end if;
    update listing_claims set status = 'confirmed', confirmed_at = now() where id = c.id;
    perform send_email('claim_confirm', c.email, 'You now manage ' || e.name || ' on Electra Index',
      'Hi,' || chr(10) || chr(10) || 'Your claim is confirmed: the page of ' || e.name || ' now shows "Claimed by its publisher".' || chr(10) || chr(10) ||
      'Keep this private link: it lets you propose corrections at any time.' || chr(10) ||
      'https://electraindex.com/claim/manage?t=' || c.manage_token || chr(10) || chr(10) ||
      'Not Electra Verified yet? Show our badge on your website and get the Verified mark and a free monthly market report: https://electraindex.com/verified?server=' || e.slug ||
      verified_signature(), 300);
  end if;
  return jsonb_build_object('name', e.name, 'manage', c.manage_token);
end $$;
grant execute on function claim_confirm(uuid) to anon, authenticated;

create or replace function claim_get(p_manage uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('name', e.name, 'type', e.type, 'slug', e.slug, 'page', verified_page(e.id),
    'short_description', e.short_description, 'pricing_url', e.attributes->'pricing.url'->>'value',
    'privacy_url', listing_privacy_url(e.id), 'docs_url', e.attributes->'docs.url'->>'value',
    'pending', coalesce((select jsonb_agg(jsonb_build_object('field', x.field, 'value', x.new_value, 'at', x.created_at) order by x.created_at)
                           from listing_edits x where x.claim_id = c.id and x.status = 'pending'), '[]'::jsonb))
    from listing_claims c join entities e on e.id = c.entity_id
   where c.manage_token = p_manage and c.status = 'confirmed'
$$;
grant execute on function claim_get(uuid) to anon, authenticated;

create or replace function claim_propose(p_manage uuid, p_field text, p_value text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare c listing_claims; e entities; v text := btrim(coalesce(p_value, '')); v_old text;
begin
  select * into c from listing_claims where manage_token = p_manage and status = 'confirmed';
  if c.id is null then return jsonb_build_object('status', 'invalid'); end if;
  if p_field not in ('short_description', 'pricing_url', 'privacy_url', 'docs_url') then return jsonb_build_object('status', 'invalid'); end if;
  if v = '' then return jsonb_build_object('status', 'empty'); end if;
  if p_field = 'short_description' and (length(v) < 20 or length(v) > 300) then return jsonb_build_object('status', 'length'); end if;
  if p_field <> 'short_description' and (v !~* '^https://[^\s]+$' or length(v) > 300) then return jsonb_build_object('status', 'url'); end if;
  if (select count(*) from listing_edits where claim_id = c.id and created_at > now() - interval '1 day') >= 10 then return jsonb_build_object('status', 'rate_limited'); end if;
  select * into e from entities where id = c.entity_id;
  v_old := case p_field when 'short_description' then e.short_description when 'pricing_url' then e.attributes->'pricing.url'->>'value'
                        when 'privacy_url' then listing_privacy_url(e.id) else e.attributes->'docs.url'->>'value' end;
  if v_old is not distinct from v then return jsonb_build_object('status', 'same'); end if;
  update listing_edits set status = 'rejected', decided_at = now() where claim_id = c.id and field = p_field and status = 'pending';   -- the newest proposal replaces the previous one
  insert into listing_edits(claim_id, entity_id, field, old_value, new_value) values (c.id, e.id, p_field, v_old, v);
  return jsonb_build_object('status', 'proposed');
end $$;
grant execute on function claim_propose(uuid, text, text) to anon, authenticated;

-- Tony's one-click page for a proposed correction (electraindex.com/review/edit?t=...)
create or replace function claim_edit_get(p_token uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('name', e.name, 'page', verified_page(e.id), 'field', x.field, 'old', x.old_value, 'new', x.new_value,
                            'status', x.status, 'by', c.email, 'method', c.method)
    from listing_edits x join listing_claims c on c.id = x.claim_id join entities e on e.id = x.entity_id
   where x.token = p_token
$$;
grant execute on function claim_edit_get(uuid) to anon, authenticated;

create or replace function claim_edit_decide(p_token uuid, p_approve boolean) returns jsonb
language plpgsql security definer set search_path = public as $$
declare x listing_edits; e entities; c listing_claims;
begin
  select * into x from listing_edits where token = p_token;
  if x.id is null then return jsonb_build_object('ok', false, 'message', 'Unknown link.'); end if;
  if x.status <> 'pending' then return jsonb_build_object('ok', false, 'message', 'Already decided: ' || x.status); end if;
  select * into e from entities where id = x.entity_id;
  select * into c from listing_claims where id = x.claim_id;
  if p_approve then
    if x.field = 'short_description' then update entities set short_description = x.new_value where id = e.id;
    elsif x.field = 'pricing_url' then perform obs_if(e.id, 'pricing.url', to_jsonb(x.new_value), 'declared', 'SRC-049', x.new_value);
    elsif x.field = 'privacy_url' then perform obs_if(e.id, case when e.type = 'app' then 'app.privacy_url' else 'privacy.url' end, to_jsonb(x.new_value), 'declared', 'SRC-049', x.new_value);
    elsif x.field = 'docs_url' then perform obs_if(e.id, 'docs.url', to_jsonb(x.new_value), 'declared', 'SRC-049', x.new_value);
    end if;
  end if;
  update listing_edits set status = case when p_approve then 'approved' else 'rejected' end, decided_at = now() where id = x.id;
  perform send_email('claim_edit', c.email, e.name || ': your correction on Electra Index was ' || case when p_approve then 'published' else 'not published' end,
    'Hi,' || chr(10) || chr(10) || 'Your proposed ' || replace(x.field, '_', ' ') || ' for ' || e.name || ' was ' ||
    case when p_approve then 'reviewed and published: ' || verified_page(e.id)
         else 'reviewed and not published. Each correction must match what your official website shows. Reply to this email if you want to know more.' end ||
    chr(10) || chr(10) || 'Manage your page: https://electraindex.com/claim/manage?t=' || c.manage_token || verified_signature(), 300);
  return jsonb_build_object('ok', true, 'message', case when p_approve then 'Published.' else 'Rejected.' end);
end $$;
grant execute on function claim_edit_decide(uuid, boolean) to anon, authenticated;

-- ---------------------------------------------------------------------------------------------
-- 4. The evening email: listings, proposed corrections, and the badge indicators
-- ---------------------------------------------------------------------------------------------
create or replace function badge_kpis() returns text language sql stable security definer set search_path = public as $$
  select 'BADGE INDICATORS' || chr(10) ||
    '- Eligible products (listed agents, apps, hosted MCP servers): ' ||
      ((select count(*) from entities where type in ('agent', 'app') and is_published) +
       (select count(*) from entities e where e.type = 'mcp_server' and e.is_published and live_check_url(e.id) is not null)) || chr(10) ||
    '- Badges shown now (Electra Verified active): ' || (select count(*) from verified_subs where status in ('active', 'grace')) ||
      ' (agents and apps: ' || (select count(*) from verified_subs s join entities e on e.id = s.entity_id where s.status in ('active', 'grace') and e.type in ('agent', 'app')) || ')' || chr(10) ||
    '- Still shown 30 days after activation: ' || (select count(*) from verified_subs where status in ('active', 'grace') and activated_at < now() - interval '30 days') ||
      ' of ' || (select count(*) from verified_subs where activated_at < now() - interval '30 days') || chr(10) ||
    '- Listings claimed by their publisher: ' || (select count(*) from listing_claims where status = 'confirmed') || chr(10) ||
    '- Listing requests, last 30 days: ' || (select count(*) from submissions where created_at > now() - interval '30 days') || ' received, ' ||
      (select count(*) from submissions where created_at > now() - interval '30 days' and status in ('listed', 'duplicate') and entity_id is not null) || ' listed, acceptance ' ||
      coalesce((select round(100.0 * count(*) filter (where status in ('listed')) / nullif(count(*) filter (where status in ('listed', 'rejected')), 0))::text
                  from submissions where created_at > now() - interval '30 days'), '-') || ' %'
$$;
revoke execute on function badge_kpis() from public, anon, authenticated;

create or replace function auto_review_digest() returns void
language plpgsql security definer set search_path = public as $$
declare v_auto text; v_wait text; v_edits text; v_n_auto int; v_n_wait int; v_n_edits int;
begin
  select count(*), string_agg('- ' || s.name || ' (' || host_of(s.website) || '): ' ||
           case r.decision when 'listed' then 'LISTED ' || coalesce('https://electraindex.com/' || case e.type when 'agent' then 'agents/' else 'apps/' end || e.slug, '')
                           when 'duplicate' then 'already listed' else 'email sent, ' || r.reason end, E'\n' order by r.created_at)
    into v_n_auto, v_auto
    from submission_reviews r join submissions s on s.id = r.submission_id left join entities e on e.id = r.entity_id
   where r.decision is not null and r.decision <> 'human' and r.created_at > now() - interval '24 hours';

  select count(*), string_agg('- ' || s.name || ' (' || host_of(s.website) || ')' || E'\n  ' || coalesce(r.facts->>'summary_fr', '') ||
           E'\n  Robot: ' || r.reason || '. Proposal: ' || coalesce(r.proposal, '-') ||
           E'\n  Decide: https://electraindex.com/review?t=' || r.token, E'\n\n' order by r.created_at)
    into v_n_wait, v_wait
    from submission_reviews r join submissions s on s.id = r.submission_id
   where r.decision = 'human' and r.human_action is null and s.status = 'new';

  select count(*), string_agg('- ' || e.name || ': ' || replace(x.field, '_', ' ') || E'\n  New: ' || left(x.new_value, 300) ||
           E'\n  Decide: https://electraindex.com/review/edit?t=' || x.token, E'\n\n' order by x.created_at)
    into v_n_edits, v_edits
    from listing_edits x join entities e on e.id = x.entity_id where x.status = 'pending';

  if coalesce(v_n_auto, 0) = 0 and coalesce(v_n_wait, 0) = 0 and coalesce(v_n_edits, 0) = 0 then return; end if;
  perform notify_email('auto_review_digest',
    'Electra Index: ' || coalesce(v_n_auto, 0) || ' handled, ' || (coalesce(v_n_wait, 0) + coalesce(v_n_edits, 0)) || ' waiting for you',
    'Listing requests and publisher corrections, last 24 hours' || E'\n\n' ||
    'WAITING FOR YOU (' || coalesce(v_n_wait, 0) || ')' || E'\n' || coalesce(v_wait, 'nothing') || E'\n\n' ||
    'CORRECTIONS PROPOSED BY PUBLISHERS (' || coalesce(v_n_edits, 0) || ')' || E'\n' || coalesce(v_edits, 'nothing') || E'\n\n' ||
    'HANDLED BY THE ROBOT (' || coalesce(v_n_auto, 0) || ')' || E'\n' || coalesce(v_auto, 'nothing') || E'\n\n' ||
    badge_kpis());
end $$;
revoke execute on function auto_review_digest() from public, anon, authenticated;

-- Check: what a page shows, and today's indicators
select trust_checks('app', (select slug from entities where type = 'app' and is_published order by first_seen_at limit 1)) as app_page_checks,
       badge_kpis() as indicators;
