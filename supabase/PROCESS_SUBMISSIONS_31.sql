-- ELECTRA INDEX — PROCESS_SUBMISSIONS_31 : all remaining "List your agent" requests up to 28 Dec 2026 (batch 2 of 2)
--  Each official website read on 28-29 Dec 2026. Rules: live product, public prices, identified publisher (company or person + country),
--  privacy policy, and our trust rules (no watermark/logo removers, no product named after another company model).
--  LISTED (3): Andy by The Artificial Organisation (agent), VamiRedteam (agent), HappyWan (app).
--  KEPT WAITING: VamiGuard (privacy extension for AI users, EUR 1.25/user/month): no AI-apps theme fits it yet, it stays "new".
--  ASKED TO SHOW THEIR PUBLISHER (9, polite email, they can submit again): dusk bot, AgentReel, Translator Max, Loras AI, Kerox,
--    Add Person Photo, RemakeReel, Virtual Influ (+ public prices for Loras AI).
--  ASKED TO PUBLISH PRICES (4): VamiReverse, VamiBlue, Novastart, Gemora.
--  NOT LAUNCHED YET: Switchfrog (early access, no prices).  NOT LISTED: TextRemover.video (removes logos from videos).
--  Duplicates of the same website are closed first without email, so each publisher receives one email only.
-- Paste everything in Supabase > SQL Editor > Run. Re-runnable (only rows still "new" change).

-- 0. one request per website: older duplicates closed without email
update submissions s set status = 'duplicate', reviewed_at = now(), review_note = 'same website submitted again'
 where s.status = 'new'
   and exists (select 1 from submissions t where t.status = 'new' and t.id <> s.id
                and lower(regexp_replace(t.website, '^https?://(www\.)?|/.*$', '', 'g')) = lower(regexp_replace(s.website, '^https?://(www\.)?|/.*$', '', 'g'))
                and t.created_at > s.created_at);

-- 1. LISTED — agents
select ingest_agents('[
 {"name": "Andy by The Artificial Organisation", "company": "The Artificial Organisation", "country": "Australia", "website": "https://www.theartificialorganisation.com",
  "theme": "Business Operations",
  "short_description": "Business operating system for small teams (CRM, quotes, tasks, databases, stock) with Andy, a proactive AI assistant that spots what needs doing, updates records, follows up leads and drafts emails.",
  "capabilities": ["CRM Integration", "Task Automation", "Email Automation", "Lead Qualification", "Workflow Automation"],
  "pricing_url": "https://www.theartificialorganisation.com", "privacy_url": "https://www.theartificialorganisation.com/privacy", "pricing_verified": true, "checked_at": "2026-12-29",
  "plans": [
    {"plan": "Lite", "billing_model": "subscription", "amount": 120, "currency": "AUD", "interval": "month", "unit": "per person, plus GST", "is_trial": false},
    {"plan": "Standard", "billing_model": "subscription", "amount": 200, "currency": "AUD", "interval": "month", "unit": "per person, plus GST", "is_trial": false},
    {"plan": "Business", "billing_model": "subscription", "amount": 350, "currency": "AUD", "interval": "month", "unit": "first person, then AUD 200 per extra person, plus GST", "is_trial": false}],
  "free_plan": false, "free_trial": "limited-access trial", "api": null, "mcp": null, "open_source": false, "github_repo": null,
  "notes": "Listing request. Official site read 2026-12-29: Lite AUD 120, Standard AUD 200, Business AUD 350 first person then AUD 200 each, per month plus GST; limited-access trial; address in Canterbury NSW, Australia."},
 {"name": "VamiRedteam", "company": "VamiSec GmbH", "country": "Germany", "website": "https://vamiredteam.com",
  "theme": "Coding",
  "short_description": "AI penetration testing for authorized security assessments: three supervised AI agents test your applications, a person approves each step, and every finding comes with evidence and an audit-ready report. Hosted in Germany or on-premises.",
  "capabilities": ["Security Scanning", "Report Generation", "Workflow Orchestration"],
  "pricing_url": "https://vamiredteam.com/pricing", "privacy_url": "https://vamisec.com/en/datenschutz", "pricing_verified": true, "checked_at": "2026-12-29",
  "plans": [
    {"plan": "Licence up to 50 employees", "billing_model": "subscription", "amount": 4990, "currency": "EUR", "interval": "year", "unit": "net, one organisation", "is_trial": false},
    {"plan": "Licence up to 250 employees", "billing_model": "subscription", "amount": 9990, "currency": "EUR", "interval": "year", "unit": "net", "is_trial": false},
    {"plan": "Licence up to 1,000 employees", "billing_model": "subscription", "amount": 29990, "currency": "EUR", "interval": "year", "unit": "net; Enterprise from EUR 30,000 a year above 1,000 employees", "is_trial": false}],
  "free_plan": false, "free_trial": "free one-month pilot on up to three targets", "api": null, "mcp": null, "open_source": false, "github_repo": null,
  "notes": "Listing request. Official site read 2026-12-29: VamiSec GmbH, Bonner Strasse 108, 53757 Sankt Augustin, Germany. Annual licence EUR 4,990 (up to 50 employees), 9,990 (250), 29,990 (1,000), Enterprise from EUR 30,000; managed option +20%; free one-month pilot."}
]'::jsonb);
select refresh_rankings();

-- 2. LISTED — AI apps
select ingest_apps('[
 {"name": "HappyWan", "company": "Sigmify LLC", "country": "United States", "website": "https://happywanapp.com",
  "pricing_url": "https://happywanapp.com", "privacy_url": "https://happywanapp.com/privacy", "theme": "creativity", "platforms": ["web"],
  "short_description": "AI video generator in the browser: turn a text, a photo or keyframes into an MP4 clip. Independent app, not affiliated with Alibaba or ByteDance.",
  "free_plan": false,
  "plans": [{"plan": "Starter", "billing_model": "subscription", "amount": 15, "currency": "USD", "interval": "month", "unit": "credits per second of video, by resolution", "is_trial": false}],
  "checked_at": "2026-12-29", "pricing_verified": true}
]'::jsonb);

update submissions s set status = 'listed', reviewed_at = now(),
       entity_id = (select e.id from entities e where e.type in ('agent', 'app') and e.is_published
                      and lower(regexp_replace(e.website, '^https?://(www\.)?|/.*$', '', 'g')) = lower(regexp_replace(s.website, '^https?://(www\.)?|/.*$', '', 'g'))
                    order by e.first_seen_at desc limit 1)
 where s.status = 'new' and (s.website ilike '%theartificialorganisation.com%' or s.website ilike '%vamiredteam.com%'
                          or s.website ilike '%happywanapp.com%');

-- 3. ASKED TO SHOW THEIR PUBLISHER (the website footer shows only the product name)
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = name || ' meets our other criteria, but your website shows no publisher: the footer gives only the product name. Add your company name and country, or the name of the person behind it, to your website (footer, about, terms or legal notice), then submit again and we will review it right away.'
 where status = 'new' and (website ilike '%dusk.bot%' or website ilike '%agentreel.ai%' or website ilike '%translatormax.com%'
                        or website ilike '%addpersonphoto.com%' or website ilike '%remakereel.com%' or website ilike '%virtualinflu.ai%');

update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'Loras AI shows credit costs per task, but no public plan prices and no publisher: the footer gives only the product name. Publish your prices (currency and amount) and add your company name and country, or the name of the person behind it, then submit again and we will review it.'
 where status = 'new' and website ilike '%loras.im%';

update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'Kerox is an AI model API platform with public pay-as-you-go prices, which fits our new AI Gateways section (electraindex.com/gateways). The only missing point is the publisher: the footer gives only the product name. Add your company name and country to your website, then submit again and we will review it for that section.'
 where status = 'new' and website ilike '%kerox.ai%';

-- 4. ASKED TO PUBLISH PRICES (a pricing page exists but shows no amounts)
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = name || ' has an identified publisher and a privacy policy, but we found no public prices (amount and currency) on your website. Electra Index compares products on facts readers can check, so we only list products with public prices. Publish them, or a clear free plan, then submit again and we will review it.'
 where status = 'new' and (website ilike '%vamireverse.com%' or website ilike '%vamiblue.com%' or website ilike '%novastart.com%' or website ilike '%gemora.app%');

-- 5. NOT LAUNCHED YET
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'Switchfrog is still in early access, with pricing being set with beta customers, and your website shows no publisher. We list products that people can buy or use today. Once Switchfrog has public prices and shows the company behind it, submit again and we will review it.'
 where status = 'new' and website ilike '%switchfrog.com%';

-- 6. NOT LISTED: removes logos from videos (same rule as watermark removers)
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'TextRemover.video presents the removal of logos from videos as a feature, and your website shows no publisher. Electra Index is a trust brand and does not list tools that remove logos or watermarks, because they are mostly used on content owned by others. If you drop the logo removal, add a rule that users must own the content, and show the company behind it, submit again and we will review it.'
 where status = 'new' and website ilike '%textremover.video%';

-- Result: what each request became, and what is still waiting
select s.name, s.status, coalesce('https://electraindex.com/' || case e.type when 'agent' then 'agents/' else 'apps/' end || e.slug, '') as page,
       left(coalesce(s.review_note, ''), 70) as reason
  from submissions s left join entities e on e.id = s.entity_id
 where s.reviewed_at > now() - interval '10 minutes' or s.status = 'new'
 order by s.status, s.name;
