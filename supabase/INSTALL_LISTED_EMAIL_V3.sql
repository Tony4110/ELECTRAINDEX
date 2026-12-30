-- ELECTRA INDEX — INSTALL_LISTED_EMAIL_V3 (30 Dec 2026)
--  The "is now listed" email now offers Electra Verified (free with the badge) to AI agents and AI apps too, not only to
--  hosted MCP servers. The "rejected" email lists the 4 checks of electraindex.com/listing-standard (no more "named team").
--  Who receives the emails, and when, is unchanged.
-- Paste everything in Supabase > SQL Editor > Run (if Supabase shows a warning, choose "Run without RLS"). Re-runnable.

create or replace function publisher_message(p_kind text, p_entity uuid, p_name text default null, p_offers boolean default false,
                                             p_unsub uuid default null)
returns jsonb language plpgsql stable set search_path = public as $$
declare
  e record; v_prof text; v_page text; v_url text; l record;
  v_subject text; v_body text; v_after2 text; v_box_title text; v_box_lines text[]; v_cta text; v_cta_url text; v_after text := '';
  t text; h text; li text; v_trust text; v_li_url text; v_pro_t text := ''; v_pro_h text := ''; v_bseg text; v_burl text; v_code text; v_md text; v_btxt text; v_ver_t text := ''; v_ver_h text := '';
  v_sig_t text := chr(10) || 'Best regards,' || chr(10) || chr(10) || 'Tony Nelson' || chr(10) || 'Electra Index, published by Dreamotion OÜ' || chr(10) || 'Estonia & Switzerland' || chr(10) || 'contact@electraindex.com';
begin
  if p_kind = 'rejected' then
    v_subject := 'Your listing request on Electra Index' || coalesce(': ' || p_name, '');
    v_body := 'Hi,' || chr(10) || chr(10) ||
      'Thank you for submitting ' || coalesce(p_name, 'your product') || ' to Electra Index. We studied your website and pricing page carefully.' || chr(10) || chr(10) ||
      'Unfortunately we cannot list it yet. Every product on Electra Index meets the same four checks, shown on its own website:' || chr(10) ||
      '1. A live product that people can use or buy today.' || chr(10) ||
      '2. An identified publisher: the company name and its country, or the name of the person behind the product and the country.' || chr(10) ||
      '3. Public prices (amount and currency), or a clear free plan.' || chr(10) ||
      '4. A privacy policy linked from the website.' || chr(10) ||
      'Our listing standard: https://electraindex.com/listing-standard' || chr(10) || chr(10) ||
      coalesce('What we found on your website: ' || (select s.review_note from submissions s
                  where s.status = 'rejected' and s.review_note is not null and s.name is not distinct from p_name
                  order by s.reviewed_at desc nulls last limit 1) || chr(10) || chr(10), '') ||
      'This is not a judgement on the quality of your work. As soon as your product meets these points, simply submit it again at https://electraindex.com/submit and we will review it with pleasure.' || chr(10);
    return jsonb_build_object('subject', v_subject, 'text', v_body || v_sig_t, 'html', email_html(v_body || v_sig_t));
  end if;

  select id, type, slug, name into e from entities where id = p_entity;
  if e.id is null then return null; end if;
  v_prof := publisher_profile(e.id);
  v_page := 'https://electraindex.com/' || case e.type when 'agent' then 'agents/' when 'app' then 'apps/' else 'mcp/' end || e.slug;
  v_bseg := case e.type when 'agent' then 'agent/' when 'app' then 'app/' else '' end;
  v_burl := v_page || '?utm_source=badge&utm_medium=email&utm_campaign=listing';
  v_code := '<a href="' || v_burl || '" rel="nofollow"><img src="https://electraindex.com/api/badge/' || v_bseg || e.slug || '/card" width="260" height="72" alt="Listed on Electra Index"></a>';
  v_md := '[![Listed on Electra Index](https://electraindex.com/api/badge/' || v_bseg || e.slug || ')](' || v_burl || ')';
  v_li_url := 'https://www.linkedin.com/sharing/share-offsite/?url=' || v_page;
  v_trust := case v_prof
               when 'mcp_hosted' then 'has been independently reviewed and is tested live by a third party'
               when 'mcp_other' then 'has been independently reviewed and is tracked by a third party'
               else 'has been independently reviewed and its prices are verified by a third party' end;

  v_subject := case p_kind when 'welcome' then 'Welcome to the Electra Index Publisher Program: your trust badge for ' || e.name
                            else e.name || ' is listed on Electra Index: your trust badge is ready' end;

  -- plain text: one message, one first step (the badge)
  t := 'Hi,' || chr(10) || chr(10) ||
    case p_kind when 'welcome' then 'Thank you for joining the Electra Index Publisher Program for ' || e.name || '.'
                else 'Good news: ' || e.name || ' is now listed on Electra Index, the independent index that developers and AI teams use to decide which AI agents and MCP servers they can trust.' end || chr(10) ||
    'Your page: ' || v_page || chr(10) || chr(10) ||
    'YOUR TRUST BADGE IS READY' || chr(10) ||
    'Electra Index never sells a listing or a rank. That is why our badge works as a trust mark: it tells your visitors that ' || e.name || ' ' || v_trust || '. ' ||
    'It gives buyers one more reason to choose you, at the moment they decide.' || chr(10) || chr(10) ||
    'Add it to your website footer (30 seconds):' || chr(10) || v_code || chr(10) || chr(10) ||
    case when e.type = 'mcp_server' then 'Or to your GitHub README:' || chr(10) || v_md || chr(10) || chr(10) else '' end ||
    'Preview and one-click copy: ' || v_page || '#share' || chr(10);
  if v_prof in ('agent', 'app') then
    t := t || chr(10) || 'FREE WITH THE BADGE: ELECTRA VERIFIED' || chr(10) ||
      'Once the badge is on your website, ' || e.name || ' can become Electra Verified: your page and your badge show the mark, and every month you get a free competitive report (your price against your theme, new competitors, their price changes, visitors we sent you). ' ||
      'Activate it in 1 minute: https://electraindex.com/verified?server=' || e.slug || chr(10);
  end if;
  if v_prof = 'mcp_hosted' then
    t := t || chr(10) || 'FREE WITH THE BADGE: ELECTRA VERIFIED' || chr(10) ||
      'While the badge stays on your site or README, we test ' || e.name || ' every 12 hours, email you if it stops answering, and the badge shows its live status and 30-day availability. ' ||
      'Activate it in 1 minute: https://electraindex.com/verified?server=' || e.slug || chr(10);
    v_pro_t := chr(10) || 'Need a check every 30 minutes? Monitoring Pro, $29.99 a year: https://electraindex.com/monitor?server=' || e.slug || chr(10);
    v_pro_h := '<p style="margin:18px 0 0;font-size:13px;color:#6b7570">Need a check every 30 minutes? <a href="https://electraindex.com/monitor?server=' || e.slug || '#start" style="color:#1F3FD1">Monitoring Pro, $29.99 a year</a></p>';
  end if;
  t := t || chr(10) || 'NO ACCESS TO YOUR WEBSITE?' || chr(10) || 'Share your listing on LinkedIn in one click: ' || v_li_url || chr(10) ||
    v_pro_t ||
    chr(10) || 'Something wrong or missing on your page? Just reply to this email.' || chr(10) ||
    case when p_unsub is not null then 'Stop these emails in one click: https://electraindex.com/unsubscribe?t=' || p_unsub || chr(10) else '' end ||
    v_sig_t;

  -- HTML
  h := '<div style="font-family:Arial,Helvetica,sans-serif;font-size:15px;line-height:1.55;color:#121816;max-width:580px">' ||
    '<p style="margin:0 0 12px">Hi,</p>' ||
    '<p style="margin:0 0 6px">' || case p_kind when 'welcome' then 'Thank you for joining the Electra Index Publisher Program for <b>' || html_esc(e.name) || '</b>.'
      else 'Good news: <b>' || html_esc(e.name) || '</b> is now listed on Electra Index, the independent index that developers and AI teams use to decide which AI agents and MCP servers they can trust.' end || '</p>' ||
    '<p style="margin:0 0 18px">Your page: <a href="' || v_page || '" style="color:#1F3FD1">' || v_page || '</a></p>' ||
    '<div style="margin:0 0 18px;padding:20px 22px;border-radius:14px;background:#EEF2FF;border:2px solid #1F3FD1">' ||
      '<p style="margin:0 0 6px;font-size:19px;font-weight:700;color:#1F3FD1">Your trust badge is ready</p>' ||
      '<p style="margin:0 0 14px">Electra Index never sells a listing or a rank. That is why our badge works as a trust mark: it tells your visitors that ' || html_esc(e.name) || ' ' || v_trust || '. It gives buyers one more reason to choose you, at the moment they decide.</p>' ||
      '<p style="margin:0 0 14px"><img src="https://electraindex.com/api/badge/' || v_bseg || e.slug || '/card" width="260" height="72" alt="Listed on Electra Index"></p>' ||
      '<a href="' || v_page || '#share" style="display:inline-block;padding:12px 20px;border-radius:10px;background:#1F3FD1;color:#fff;font-weight:700;text-decoration:none">Copy your badge in one click →</a>' ||
      '<p style="margin:14px 0 4px;font-size:13px;color:#4a5550">Or paste this code in your website footer (30 seconds):</p>' ||
      '<pre style="margin:0;padding:10px 12px;border-radius:8px;background:#fff;border:1px solid #c7d0f5;font:12px/1.45 monospace;white-space:pre-wrap;word-break:break-all">' || html_esc(v_code) || '</pre>' ||
      case when e.type = 'mcp_server' then '<p style="margin:10px 0 4px;font-size:13px;color:#4a5550">For your GitHub README:</p><pre style="margin:0;padding:10px 12px;border-radius:8px;background:#fff;border:1px solid #c7d0f5;font:12px/1.45 monospace;white-space:pre-wrap;word-break:break-all">' || html_esc(v_md) || '</pre>' else '' end ||
      case when v_prof in ('agent', 'app') then
        '<p style="margin:16px 0 4px;padding-top:14px;border-top:1px solid #c7d0f5;font-weight:700;color:#16753A">Free with the badge: Electra Verified</p>' ||
        '<p style="margin:0 0 10px">Once the badge is on your website, your page and your badge show <b>Electra Verified</b>, and on the 1st of each month you get a <b>free competitive report</b>: your price against your theme, new competitors, their price changes, and the visitors we sent you.</p>' ||
        '<a href="https://electraindex.com/verified?server=' || e.slug || '#start" style="display:inline-block;padding:10px 16px;border-radius:8px;background:#16753A;color:#fff;font-weight:700;text-decoration:none">Activate Electra Verified, free →</a>'
      else '' end ||
      case when v_prof = 'mcp_hosted' then
        '<p style="margin:16px 0 4px;padding-top:14px;border-top:1px solid #c7d0f5;font-weight:700;color:#16753A">Free with the badge: Electra Verified</p>' ||
        '<p style="margin:0 0 10px">While the badge stays on your site or README, we test ' || html_esc(e.name) || ' every 12 hours, email you if it stops answering, and the badge shows its live status and 30-day availability.</p>' ||
        '<a href="https://electraindex.com/verified?server=' || e.slug || '#start" style="display:inline-block;padding:10px 16px;border-radius:8px;background:#16753A;color:#fff;font-weight:700;text-decoration:none">Activate Electra Verified, free →</a>'
      else '' end ||
    '</div>' ||
    '<p style="margin:0 0 6px;font-weight:700">No access to your website?</p>' ||
    '<a href="' || v_li_url || '" style="display:inline-block;padding:10px 16px;border-radius:8px;background:#0A66C2;color:#fff;font-weight:700;text-decoration:none">Share your listing on LinkedIn →</a>' ||
    v_pro_h ||
    '<p style="margin:18px 0 0;font-size:14px">Something wrong or missing on your page? Just reply to this email.</p>' ||
    case when p_unsub is not null then '<p style="margin:6px 0 0;font-size:12px;color:#6b7570"><a href="https://electraindex.com/unsubscribe?t=' || p_unsub || '" style="color:#6b7570">Stop these emails</a></p>' else '' end ||
    '<p style="margin:18px 0 0">' || replace(html_esc(v_sig_t), chr(10), '<br>') || '</p></div>';

  return jsonb_build_object('subject', v_subject, 'text', t, 'html', h, 'profile', v_prof,
                            'offer', case when v_prof = 'mcp_hosted' then 'Monitoring Pro (one line)' end);
end $$;
revoke execute on function publisher_message(text, uuid, text, boolean, uuid) from public, anon, authenticated;

-- Preview (no email is sent): the last listed product
select publisher_message('listed', (select entity_id from submissions where status = 'listed' and entity_id is not null order by reviewed_at desc nulls last limit 1))->>'text' as preview;
