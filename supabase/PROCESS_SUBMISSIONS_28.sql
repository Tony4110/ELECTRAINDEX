-- ELECTRA INDEX — PROCESS_SUBMISSIONS_28 : "List your agent" request — Custom Song Gift (AI app)
--  Listed in AI apps (/apps), theme Creativity: photo, art, music — not an agent, so it never enters the agent rankings.
--  Researched on its official pages, 28 Dec 2026:
--   * Turns a story, names and memories into a personalized AI song: free lyrics (edit and redraft), 30-second preview,
--     then the full MP3 and a shareable gift page.
--   * Prices (USD, one-time packs): One Song $9.90, Three Songs $25.90, Family Pack (8 songs) $59.90.
--     Memberships are mentioned without prices: not recorded.
--   * Privacy policy published (customsonggift.org/privacy-policy). Stripe checkout.
--   * Publisher: "Custom Song Gift Ltd." as declared in the listing form; the website shows no legal name or country.
--  When it becomes "listed", the publisher email leaves automatically.
-- Paste everything in Supabase > SQL Editor > Run. Re-runnable.

select ingest_apps('[{"name": "Custom Song Gift", "company": "Custom Song Gift Ltd.", "website": "https://customsonggift.org",
  "pricing_url": "https://customsonggift.org/pricing", "privacy_url": "https://customsonggift.org/privacy-policy", "theme": "creativity", "platforms": ["web"],
  "short_description": "Turns a story, names and shared memories into a personalized AI song to give as a gift. Lyrics and a 30-second preview are free; the full MP3 and a shareable gift page are paid.",
  "free_plan": false,
  "plans": [
    {"plan": "One Song", "billing_model": "one_time", "amount": 9.90, "currency": "USD", "unit": "1 song", "is_trial": false},
    {"plan": "Three Songs", "billing_model": "one_time", "amount": 25.90, "currency": "USD", "unit": "3 songs", "is_trial": false},
    {"plan": "Family Pack", "billing_model": "one_time", "amount": 59.90, "currency": "USD", "unit": "8 songs", "is_trial": false}],
  "checked_at": "2026-12-28", "pricing_verified": true}]'::jsonb);

select i18n_set('app', (select e.slug from entities e where e.type = 'app' and e.website ilike '%customsonggift.org%' order by e.first_seen_at desc limit 1), 'fr', 'short_description',
  'Transforme une histoire, des prénoms et des souvenirs communs en chanson IA personnalisée à offrir. Les paroles et un extrait de 30 secondes sont gratuits ; le MP3 complet et la page cadeau à partager sont payants.',
  'Turns a story, names and shared memories into a personalized AI song to give as a gift. Lyrics and a 30-second preview are free; the full MP3 and a shareable gift page are paid.');

update submissions s set status = 'listed', reviewed_at = now(),
       entity_id = (select e.id from entities e where e.type = 'app' and e.website ilike '%customsonggift.org%' order by e.first_seen_at desc limit 1)
 where s.status in ('new', 'duplicate') and s.website ilike '%customsonggift.org%';

select s.name, s.status, e.slug as page, 'https://electraindex.com/apps/' || e.slug as url, e.is_published
  from submissions s left join entities e on e.id = s.entity_id
 where s.website ilike '%customsonggift.org%';
