-- ELECTRA INDEX — PROCESS_SUBMISSIONS_35 : Abliterated Relay (29 Dec 2026)
--  As stated in the request itself: API relay selling an "uncensored" (abliterated) version of a DeepSeek model,
--  publisher and country not stated on the website, contact address on a throwaway domain.
--  Not listed: Electra Index is a trust brand and does not list services built to remove the safety limits of AI models,
--  and the publisher is unknown. Same rule as watermark and logo removers.
-- Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").

update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'Thank you for your request. Electra Index is a trust brand: we do not list services whose main feature is a model with its safety limits removed (an uncensored or abliterated model), and we only list products whose publisher, company or person and country, is shown on the website. Abliterated Relay meets neither point, so we cannot list it.'
 where status = 'new' and website ilike '%abliteratedrelay.com%';

select name, status, left(coalesce(review_note, ''), 70) as reason
  from submissions where website ilike '%abliteratedrelay.com%';
