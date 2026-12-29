-- ELECTRA INDEX — CHECK_VERIFIED_INVITE : who could receive a one-time "free Electra Verified" email? (read-only, sends nothing)
-- Hosted MCP servers only. Electra Verified (free with the badge) started on 25 Nov 2026: emails sent before that date
-- did not mention it. Publishers already Verified, unsubscribed or blocked are left out.
-- Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").

with v as (select distinct entity_id from verified_subs where status in ('unconfirmed', 'checking', 'active', 'grace', 'waitlist')),
sub as (
  select s.entity_id, lower(s.contact_email) as email, s.reviewed_at
    from submissions s
   where s.status in ('listed', 'duplicate') and s.entity_id is not null
     and publisher_profile(s.entity_id) = 'mcp_hosted'
     and s.entity_id not in (select entity_id from v)
     and not exists (select 1 from outreach_suppress x where x.value = lower(s.contact_email))
),
outr as (
  select o.entity_id, lower(o.contact_email) as email, o.sent_at
    from outreach_mcp o
   where o.status = 'sent' and o.entity_id not in (select entity_id from v)
     and not exists (select 1 from outreach_suppress x where x.value in (lower(o.contact_email), o.domain))
)
select 'A. submitted via the form, answered BEFORE 25 Nov (never heard of Verified)' as grp,
       count(distinct email) as publishers from sub where reviewed_at < '2026-11-25'
union all
select 'B. submitted via the form, answered SINCE 25 Nov (already offered Verified)', count(distinct email) from sub where reviewed_at >= '2026-11-25'
union all
select 'C. daily email received BEFORE 25 Nov (never heard of Verified)', count(distinct email) from outr where sent_at < '2026-11-25'
union all
select 'D. daily email received SINCE 25 Nov (already offered Verified)', count(distinct email) from outr where sent_at >= '2026-11-25'
union all
select 'Already Verified or in progress (left out)', count(*) from v;
