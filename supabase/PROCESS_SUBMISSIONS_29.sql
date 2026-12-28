-- ELECTRA INDEX — PROCESS_SUBMISSIONS_29 : "List your agent" request — Hairtryout (AI app)
--  Listed in AI apps (/apps), theme Creativity: photo, art, music — not an agent, so it never enters the agent rankings.
--  Researched on its official pages, 28 Dec 2026:
--   * Try a hairstyle or hair color on your own selfie before a haircut; free face-shape check and style suggestions.
--   * Web only (any browser, phones included), Google sign-in for photo try-ons.
--   * Prices (USD, one-time credit packs, credits valid 180 days): Starter $4.99 for 40 credits, Salon $11.99 for 150 credits.
--     Free: face-shape check without account, 1 welcome credit and 1 free try-on a day while the daily allowance lasts.
--   * Publisher: COD Co. Ltd. (on the website); Japan as declared in the listing form. Privacy policy published.
--  When it becomes "listed", the publisher email leaves automatically.
-- Paste everything in Supabase > SQL Editor > Run. Re-runnable.

select ingest_apps('[{"name": "Hairtryout", "company": "COD Co. Ltd.", "country": "Japan", "website": "https://hairtryout.app",
  "pricing_url": "https://hairtryout.app/pricing", "privacy_url": "https://hairtryout.app/privacy", "theme": "creativity", "platforms": ["web"],
  "short_description": "Try a new haircut or hair color on your own selfie before going to the salon. A free face-shape check suggests which styles to try first.",
  "free_plan": true,
  "plans": [
    {"plan": "Free", "billing_model": "free", "amount": 0, "currency": "USD", "unit": "face-shape check, 1 welcome credit, 1 free try-on a day while the daily allowance lasts", "is_trial": false},
    {"plan": "Starter", "billing_model": "one_time", "amount": 4.99, "currency": "USD", "unit": "40 credits, valid 180 days", "is_trial": false},
    {"plan": "Salon", "billing_model": "one_time", "amount": 11.99, "currency": "USD", "unit": "150 credits, valid 180 days", "is_trial": false}],
  "checked_at": "2026-12-28", "pricing_verified": true}]'::jsonb);

select i18n_set('app', (select e.slug from entities e where e.type = 'app' and e.website ilike '%hairtryout.app%' order by e.first_seen_at desc limit 1), 'fr', 'short_description',
  'Essayez une nouvelle coupe ou couleur de cheveux sur votre propre selfie avant de passer chez le coiffeur. Une analyse gratuite de la forme du visage suggère les styles à tester en premier.',
  'Try a new haircut or hair color on your own selfie before going to the salon. A free face-shape check suggests which styles to try first.');

update submissions s set status = 'listed', reviewed_at = now(),
       entity_id = (select e.id from entities e where e.type = 'app' and e.website ilike '%hairtryout.app%' order by e.first_seen_at desc limit 1)
 where s.status in ('new', 'duplicate') and s.website ilike '%hairtryout.app%';

select s.name, s.status, e.slug as page, 'https://electraindex.com/apps/' || e.slug as url, e.is_published
  from submissions s left join entities e on e.id = s.entity_id
 where s.website ilike '%hairtryout.app%';
