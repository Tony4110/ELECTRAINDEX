-- ELECTRA INDEX — PROCESS_SUBMISSIONS_33 : RecallBase (29 Dec 2026)
--  Read on its official pages: AI chat archive (browser extension + open-source CLI), public prices
--  (Free; Pro USD 39 per year or USD 6.80 per month), privacy policy published.
--  Missing: the publisher. The footer says only "RecallBase", with no company, person or country.
--  One polite email asks them to show it; they can submit again.
-- Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").

update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'RecallBase meets our other criteria: a live product, public prices and a privacy policy. The one missing point is the publisher: your website names no company, person or country (the footer says only RecallBase). Electra Index lists products whose publisher readers can identify. Add your company name and country, or the name of the person behind RecallBase and the country, to your website footer or terms, then submit again and we will review it.'
 where status = 'new' and website ilike '%recallbase.net%';

select name, status, left(coalesce(review_note, ''), 70) as reason
  from submissions where website ilike '%recallbase.net%';
