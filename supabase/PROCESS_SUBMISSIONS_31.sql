-- ELECTRA INDEX — PROCESS_SUBMISSIONS_31 v2 (same content, safer run)
-- Each step runs on its own: if one step fails, the others still run, and the table shown at the end says which step failed and why.
-- Paste everything in Supabase > SQL Editor > Run.

create temp table if not exists step_log (n serial, step text, result text);
truncate step_log;

do $s7$ begin
update submissions s set status = 'duplicate', reviewed_at = now(), review_note = 'same website submitted again'
 where s.status = 'new'
   and exists (select 1 from submissions t where t.status = 'new' and t.id <> s.id
                and lower(regexp_replace(t.website, '^https?://(www\.)?|/.*$', '', 'g')) = lower(regexp_replace(s.website, '^https?://(www\.)?|/.*$', '', 'g'))
                and t.created_at > s.created_at);
 insert into step_log(step,result) values ('0 duplicates closed','ok');
exception when others then insert into step_log(step,result) values ('0 duplicates closed','FAILED: '||sqlerrm);
end $s7$;

do $s8$ begin
perform ingest_agents('[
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
 insert into step_log(step,result) values ('1a agents Andy + VamiRedteam','ok');
exception when others then insert into step_log(step,result) values ('1a agents Andy + VamiRedteam','FAILED: '||sqlerrm);
end $s8$;

do $s9$ begin
perform refresh_rankings();
 insert into step_log(step,result) values ('1b refresh rankings','ok');
exception when others then insert into step_log(step,result) values ('1b refresh rankings','FAILED: '||sqlerrm);
end $s9$;

do $s10$ begin
perform ingest_apps('[
 {"name": "HappyWan", "company": "Sigmify LLC", "country": "United States", "website": "https://happywanapp.com",
  "pricing_url": "https://happywanapp.com", "privacy_url": "https://happywanapp.com/privacy", "theme": "creativity", "platforms": ["web"],
  "short_description": "AI video generator in the browser: turn a text, a photo or keyframes into an MP4 clip. Independent app, not affiliated with Alibaba or ByteDance.",
  "free_plan": false,
  "plans": [{"plan": "Starter", "billing_model": "subscription", "amount": 15, "currency": "USD", "interval": "month", "unit": "credits per second of video, by resolution", "is_trial": false}],
  "checked_at": "2026-12-29", "pricing_verified": true}
]'::jsonb);
 insert into step_log(step,result) values ('2 app HappyWan','ok');
exception when others then insert into step_log(step,result) values ('2 app HappyWan','FAILED: '||sqlerrm);
end $s10$;

do $s11$ begin
update submissions s set status = 'listed', reviewed_at = now(),
       entity_id = (select e.id from entities e where e.type in ('agent', 'app') and e.is_published
                      and lower(regexp_replace(e.website, '^https?://(www\.)?|/.*$', '', 'g')) = lower(regexp_replace(s.website, '^https?://(www\.)?|/.*$', '', 'g'))
                    order by e.first_seen_at desc limit 1)
 where s.status = 'new' and (s.website ilike '%theartificialorganisation.com%' or s.website ilike '%vamiredteam.com%'
                          or s.website ilike '%happywanapp.com%');
 insert into step_log(step,result) values ('2b mark listed','ok');
exception when others then insert into step_log(step,result) values ('2b mark listed','FAILED: '||sqlerrm);
end $s11$;

do $s12$ begin
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = name || ' meets our other criteria, but your website shows no publisher: the footer gives only the product name. Add your company name and country, or the name of the person behind it, to your website (footer, about, terms or legal notice), then submit again and we will review it right away.'
 where status = 'new' and (website ilike '%dusk.bot%' or website ilike '%agentreel.ai%' or website ilike '%translatormax.com%'
                        or website ilike '%addpersonphoto.com%' or website ilike '%remakereel.com%' or website ilike '%virtualinflu.ai%');
 insert into step_log(step,result) values ('3a publisher emails (6)','ok');
exception when others then insert into step_log(step,result) values ('3a publisher emails (6)','FAILED: '||sqlerrm);
end $s12$;

do $s13$ begin
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'Loras AI shows credit costs per task, but no public plan prices and no publisher: the footer gives only the product name. Publish your prices (currency and amount) and add your company name and country, or the name of the person behind it, then submit again and we will review it.'
 where status = 'new' and website ilike '%loras.im%';
 insert into step_log(step,result) values ('3b Loras AI','ok');
exception when others then insert into step_log(step,result) values ('3b Loras AI','FAILED: '||sqlerrm);
end $s13$;

do $s14$ begin
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'Kerox is an AI model API platform with public pay-as-you-go prices, which fits our new AI Gateways section (electraindex.com/gateways). The only missing point is the publisher: the footer gives only the product name. Add your company name and country to your website, then submit again and we will review it for that section.'
 where status = 'new' and website ilike '%kerox.ai%';
 insert into step_log(step,result) values ('3c Kerox','ok');
exception when others then insert into step_log(step,result) values ('3c Kerox','FAILED: '||sqlerrm);
end $s14$;

do $s15$ begin
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = name || ' has an identified publisher and a privacy policy, but we found no public prices (amount and currency) on your website. Electra Index compares products on facts readers can check, so we only list products with public prices. Publish them, or a clear free plan, then submit again and we will review it.'
 where status = 'new' and (website ilike '%vamireverse.com%' or website ilike '%vamiblue.com%' or website ilike '%novastart.com%' or website ilike '%gemora.app%');
 insert into step_log(step,result) values ('4 prices emails (4)','ok');
exception when others then insert into step_log(step,result) values ('4 prices emails (4)','FAILED: '||sqlerrm);
end $s15$;

do $s16$ begin
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'Switchfrog is still in early access, with pricing being set with beta customers, and your website shows no publisher. We list products that people can buy or use today. Once Switchfrog has public prices and shows the company behind it, submit again and we will review it.'
 where status = 'new' and website ilike '%switchfrog.com%';
 insert into step_log(step,result) values ('5 Switchfrog','ok');
exception when others then insert into step_log(step,result) values ('5 Switchfrog','FAILED: '||sqlerrm);
end $s16$;

do $s17$ begin
update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'TextRemover.video presents the removal of logos from videos as a feature, and your website shows no publisher. Electra Index is a trust brand and does not list tools that remove logos or watermarks, because they are mostly used on content owned by others. If you drop the logo removal, add a rule that users must own the content, and show the company behind it, submit again and we will review it.'
 where status = 'new' and website ilike '%textremover.video%';
 insert into step_log(step,result) values ('6 TextRemover','ok');
exception when others then insert into step_log(step,result) values ('6 TextRemover','FAILED: '||sqlerrm);
end $s17$;

-- what each request became
select s.name, s.status, coalesce('https://electraindex.com/' || case e.type when 'agent' then 'agents/' else 'apps/' end || e.slug, '') as page,
       left(coalesce(s.review_note, ''), 70) as reason
  from submissions s left join entities e on e.id = s.entity_id
 where s.reviewed_at > now() - interval '10 minutes' or s.status = 'new'
 order by s.status, s.name;

-- LAST TABLE (the one Supabase shows): each step, ok or FAILED with the reason
select step, result from step_log order by n;
