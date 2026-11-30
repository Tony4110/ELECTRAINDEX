-- ELECTRA INDEX — INSTALL_OUTREACH_EMAIL_V2 (1 Dec 2026)
--  The one-time email to the publishers of new MCP servers from the Official MCP Registry,
--  aligned on the new "listed" email: the trust badge first, then Electra Verified, a LinkedIn button,
--  one discreet line for Monitoring Pro. Who receives it, and when, is unchanged (one email, never again).
-- Paste everything in Supabase > SQL Editor > Run. Nothing is sent by this file. Re-runnable.

create or replace function outreach_message(p_entity uuid, p_unsub uuid) returns jsonb
language plpgsql stable set search_path = public as $$
declare e record; l record; v_page text; v_burl text; v_url text; v_live text; v_total text;
        v_code text; v_md text; v_li text; t text; h text; v_subject text; v_sig text;
begin
  select id, slug, name into e from entities where id = p_entity;
  if e.id is null then return null; end if;
  select * into l from mcp_live_status where entity_id = e.id;
  v_page := 'https://electraindex.com/mcp/' || e.slug;
  v_burl := v_page || '?utm_source=badge&utm_medium=email&utm_campaign=new_server';
  v_url  := live_check_url(e.id);
  v_live := case when l.status = 'online' then 'online' || coalesce(', ' || l.tool_count || ' tools listed', '')
                 when l.status = 'auth_required' then 'reachable, asks for a key (normal for a private or paid server)'
                 else 'checked' end;
  select to_char((count(*) / 1000) * 1000, 'FM999,999') into v_total from entities where type = 'mcp_server' and is_published;
  v_code := '<a href="' || v_burl || '" rel="nofollow"><img src="https://electraindex.com/api/badge/' || e.slug || '/card" width="260" height="72" alt="Listed on Electra Index"></a>';
  v_md := '[![Listed on Electra Index](https://electraindex.com/api/badge/' || e.slug || ')](' || v_burl || ')';
  v_li := 'https://www.linkedin.com/sharing/share-offsite/?url=' || v_page;
  v_sig := 'Best regards,' || chr(10) || chr(10) || 'Tony Nelson' || chr(10) || 'Electra Index, published by Dreamotion OÜ' || chr(10) || 'Estonia & Switzerland' || chr(10) || 'contact@electraindex.com';
  v_subject := e.name || ' is listed on Electra Index: your trust badge is ready';

  t := 'Hi ' || e.name || ' team,' || chr(10) || chr(10) ||
    'Good news: ' || e.name || ' is now listed on Electra Index, the independent index that developers and AI teams use to decide which of more than ' || v_total || ' MCP servers they can trust.' || chr(10) ||
    'Your page: ' || v_page || chr(10) ||
    'We test it, we do not just list it: our robot connects to ' || coalesce(v_url, 'your endpoint') || ' the way an AI assistant would. Last result: ' || v_live || '.' || chr(10) || chr(10) ||
    'YOUR TRUST BADGE IS READY' || chr(10) ||
    'Electra Index never sells a listing or a rank. That is why our badge works as a trust mark: it tells your visitors that ' || e.name || ' has been independently reviewed and is tested live by a third party. It gives developers one more reason to choose you, at the moment they decide.' || chr(10) || chr(10) ||
    'Add it to your website footer (30 seconds):' || chr(10) || v_code || chr(10) || chr(10) ||
    'Or to your GitHub README:' || chr(10) || v_md || chr(10) || chr(10) ||
    'Preview and one-click copy: ' || v_page || '#share' || chr(10) || chr(10) ||
    'FREE WITH THE BADGE: ELECTRA VERIFIED' || chr(10) ||
    'While the badge stays on your site or README, we test ' || e.name || ' every 12 hours, email you if it stops answering, and the badge shows its live status and 30-day availability. Activate it in 1 minute: https://electraindex.com/verified?server=' || e.slug || chr(10) || chr(10) ||
    'NO ACCESS TO YOUR WEBSITE?' || chr(10) || 'Share your listing on LinkedIn in one click: ' || v_li || chr(10) || chr(10) ||
    'Need a check every 30 minutes? Monitoring Pro, $29.99 a year: https://electraindex.com/monitor?server=' || e.slug || chr(10) || chr(10) ||
    v_sig || chr(10) || chr(10) ||
    'You are receiving this one-time email because ' || e.name || ' is published in the Official MCP Registry and your address is listed on your website. We will not email you again. Unsubscribe: https://electraindex.com/unsubscribe?t=' || p_unsub || chr(10);

  h := '<div style="font-family:Arial,Helvetica,sans-serif;font-size:15px;line-height:1.55;color:#121816;max-width:580px">' ||
    '<p style="margin:0 0 12px">Hi ' || html_esc(e.name) || ' team,</p>' ||
    '<p style="margin:0 0 6px">Good news: <b>' || html_esc(e.name) || '</b> is now listed on Electra Index, the independent index that developers and AI teams use to decide which of more than ' || v_total || ' MCP servers they can trust.</p>' ||
    '<p style="margin:0 0 6px">Your page: <a href="' || v_page || '" style="color:#1F3FD1">' || v_page || '</a></p>' ||
    '<p style="margin:0 0 18px;font-size:14px;color:#4a5550">We test it, we do not just list it: our robot connects to your endpoint the way an AI assistant would. Last result: <b>' || html_esc(v_live) || '</b>.</p>' ||
    '<div style="margin:0 0 18px;padding:20px 22px;border-radius:14px;background:#EEF2FF;border:2px solid #1F3FD1">' ||
      '<p style="margin:0 0 6px;font-size:19px;font-weight:700;color:#1F3FD1">Your trust badge is ready</p>' ||
      '<p style="margin:0 0 14px">Electra Index never sells a listing or a rank. That is why our badge works as a trust mark: it tells your visitors that ' || html_esc(e.name) || ' has been independently reviewed and is tested live by a third party. It gives developers one more reason to choose you, at the moment they decide.</p>' ||
      '<p style="margin:0 0 14px"><img src="https://electraindex.com/api/badge/' || e.slug || '/card" width="260" height="72" alt="Listed on Electra Index"></p>' ||
      '<a href="' || v_page || '#share" style="display:inline-block;padding:12px 20px;border-radius:10px;background:#1F3FD1;color:#fff;font-weight:700;text-decoration:none">Copy your badge in one click →</a>' ||
      '<p style="margin:14px 0 4px;font-size:13px;color:#4a5550">Or paste this code in your website footer (30 seconds):</p>' ||
      '<pre style="margin:0;padding:10px 12px;border-radius:8px;background:#fff;border:1px solid #c7d0f5;font:12px/1.45 monospace;white-space:pre-wrap;word-break:break-all">' || html_esc(v_code) || '</pre>' ||
      '<p style="margin:10px 0 4px;font-size:13px;color:#4a5550">For your GitHub README:</p>' ||
      '<pre style="margin:0;padding:10px 12px;border-radius:8px;background:#fff;border:1px solid #c7d0f5;font:12px/1.45 monospace;white-space:pre-wrap;word-break:break-all">' || html_esc(v_md) || '</pre>' ||
      '<p style="margin:16px 0 4px;padding-top:14px;border-top:1px solid #c7d0f5;font-weight:700;color:#16753A">Free with the badge: Electra Verified</p>' ||
      '<p style="margin:0 0 10px">While the badge stays on your site or README, we test ' || html_esc(e.name) || ' every 12 hours, email you if it stops answering, and the badge shows its live status and 30-day availability.</p>' ||
      '<a href="https://electraindex.com/verified?server=' || e.slug || '#start" style="display:inline-block;padding:10px 16px;border-radius:8px;background:#16753A;color:#fff;font-weight:700;text-decoration:none">Activate Electra Verified, free →</a>' ||
    '</div>' ||
    '<p style="margin:0 0 6px;font-weight:700">No access to your website?</p>' ||
    '<a href="' || v_li || '" style="display:inline-block;padding:10px 16px;border-radius:8px;background:#0A66C2;color:#fff;font-weight:700;text-decoration:none">Share your listing on LinkedIn →</a>' ||
    '<p style="margin:18px 0 0;font-size:13px;color:#6b7570">Need a check every 30 minutes? <a href="https://electraindex.com/monitor?server=' || e.slug || '#start" style="color:#1F3FD1">Monitoring Pro, $29.99 a year</a></p>' ||
    '<p style="margin:18px 0 0">' || replace(html_esc(v_sig), chr(10), '<br>') || '</p>' ||
    '<p style="margin:18px 0 0;font-size:12px;color:#6b7570">You are receiving this one-time email because ' || html_esc(e.name) || ' is published in the Official MCP Registry and your address is listed on your website. We will not email you again. <a href="https://electraindex.com/unsubscribe?t=' || p_unsub || '" style="color:#6b7570">Unsubscribe</a></p>' ||
    '</div>';
  return jsonb_build_object('subject', v_subject, 'text', t, 'html', h);
end $$;
revoke execute on function outreach_message(uuid, uuid) from public, anon, authenticated;

-- Preview (nothing is sent): a hosted MCP server
select outreach_message((select entity_id from mcp_live_status where status = 'online' limit 1), gen_random_uuid())->>'text' as preview;
