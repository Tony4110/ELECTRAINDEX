-- ELECTRA INDEX — PROCESS_SUBMISSIONS_34 : VoiceTestLab (29 Dec 2026)
--  Read on its official pages: free in-browser vocal range test, paid AI voice packs (one-time, USD 3.49 to 24.90),
--  privacy policy published. Missing: the publisher. The form says "VoiceTestLab Team, United States", but the website
--  footer gives only the product name, with no company or person.
--  One polite email asks them to show it; they can submit again.
-- Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").

update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'VoiceTestLab meets our other criteria: a live product, public prices and a privacy policy. The one missing point is the publisher: your website footer says only VoiceTestLab, with no company or person behind it. Electra Index lists products whose publisher readers can identify on the website itself. Add your company name and country (United States), or the name of the person behind VoiceTestLab, to your footer, About page or terms, then submit again and we will review it.'
 where status = 'new' and website ilike '%voicetestlab.com%';

select name, status, left(coalesce(review_note, ''), 70) as reason
  from submissions where website ilike '%voicetestlab.com%';
