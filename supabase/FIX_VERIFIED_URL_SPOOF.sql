-- ELECTRA INDEX — FIX_VERIFIED_URL_SPOOF (28 Dec 2026) — security fix for Electra Verified
--  Found in the review of 28 Dec: 2 of the 4 "active" Verified servers never showed our badge.
--  Their "badge page" used a URL trick: http://their-domain:80@OUR-DATABASE-HOST/rest/v1/...
--  Our ownership check read "their-domain" (the part before "@"), but a browser or robot connects to the host AFTER "@":
--  our own public database API, asked to echo the text "electraindex.com/mcp/<slug>". So the robot "found" the badge.
--  Fix:
--   1. a badge URL containing "@" (or a backslash) in its address part is refused, before and after this file;
--   2. our own hosts (electraindex.com, our database host) can never be a badge page;
--   3. the 2 spoofed enrolments are removed now (their badge disappears from their pages within the hour, no email).
-- Paste everything in Supabase > SQL Editor > Run. Re-runnable.

-- 1. the host of a URL, or nothing when the address part hides another host ("user@host", backslash, spaces)
create or replace function verified_host(p_url text) returns text language sql immutable as $$
  select case
    when substring(coalesce(p_url, '') from '^https?://([^/?#]*)') ~ '[@\\[:space:]]' then null
    else nullif(regexp_replace(lower(substring(coalesce(p_url, '') from '^https?://([^/?#:]+)')), '^www\.', ''), '')
  end
$$;

-- 2. our own hosts are never a publisher page (checked first, then the existing ownership rules)
create or replace function verified_owner_page(p_entity uuid, p_badge_url text) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare e entities; v_host text := verified_host(p_badge_url); v_repo text;
begin
  select * into e from entities where id = p_entity;
  if v_host is null then return false; end if;
  if v_host in ('electraindex.com', 'rqgnjavfbahderwxykox.supabase.co') or v_host like '%.electraindex.com' then return false; end if;
  if v_host in ('github.com', 'raw.githubusercontent.com') then
    v_repo := lower(substring(coalesce(e.attributes->'repository.url'->>'value', '') from '(?i)github\.com/([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)'));
    return v_repo is not null
       and lower(substring(p_badge_url from '(?i)github(?:usercontent)?\.com/([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)')) = regexp_replace(v_repo, '\.git$', '');
  end if;
  if v_host = verified_host(live_check_url(p_entity)) then return true; end if;
  return exists (
    select 1 from unnest(array[verified_host(e.website), verified_host(e.attributes->'website.url'->>'value')]) w(h)
     where w.h is not null
       and (w.h = v_host
            or (verified_base_domain(w.h) = verified_base_domain(v_host) and not verified_shared_domain(verified_base_domain(v_host)))));
end $$;
revoke execute on function verified_owner_page(uuid, text) from public, anon, authenticated;

-- 3. remove every enrolment whose badge page fails the new rules (spoofed address or our own host)
with bad as (
  select s.id from verified_subs s
   where s.status in ('unconfirmed', 'checking', 'active', 'grace', 'waitlist')
     and (verified_host(s.badge_url) is null or verified_host(s.fetch_url) is null
          or verified_host(s.fetch_url) in ('electraindex.com', 'rqgnjavfbahderwxykox.supabase.co'))
)
update verified_subs s set status = 'removed', ended_at = now()
  from bad where s.id = bad.id;

insert into verified_events (sub_id, event, detail)
select id, 'removed', 'badge URL hides another host (security fix 28 Dec 2026)'
  from verified_subs where status = 'removed' and ended_at > now() - interval '2 minutes'
   and (verified_host(badge_url) is null or verified_host(fetch_url) is null);

-- Result: who is still Verified, and where the badge is read
select e.name, s.status, s.badge_url, to_char(s.last_found_at, 'DD Mon') as last_found
  from verified_subs s join entities e on e.id = s.entity_id
 where s.status in ('active', 'grace', 'waitlist', 'checking')
 order by s.status, e.name;
