-- ELECTRA INDEX — PROCESS_SUBMISSIONS_37 : 伍六七API (vooqi.xyz, 30 Dec 2026)
--  As stated in the request: model API relay (Claude, GPT, Gemini...), which belongs to our AI Gateways section.
--  Publisher given only as an operator display name, country given as "product development location", contact on qq.com.
--  A display name is not an identified publisher: one polite email asks for the company or person and the country,
--  shown on the website. They can submit again.
-- Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS").

update submissions set status = 'rejected', reviewed_at = now(),
  review_note = 'Thank you for your request. A model API service like yours belongs to our AI Gateways section (electraindex.com/gateways). Before we can review it, readers must be able to identify who operates it: an operator display name is not enough. Show on your website the legal company name and its country, or the full name of the person who runs the service and the country, together with your terms and privacy policy, then submit again and we will review it.'
 where status = 'new' and website ilike '%vooqi.xyz%';

select name, status, left(coalesce(review_note, ''), 70) as reason
  from submissions where website ilike '%vooqi.xyz%';
