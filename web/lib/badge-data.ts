import { db } from "@/lib/db";

/** What the agent badge says: short value for the README shield, line for the website card. */
export async function agentBadge(slug: string) {
  let value = "listed", color = "#1F3FD1", line = "Independent listing";
  const c = db();
  if (c && /^[a-z0-9-]{1,200}$/.test(slug)) {
    const { data } = await c.from("v_agent_cards").select("quality_score").eq("slug", slug).maybeSingle();
    const a = data as { quality_score: number | null } | null;
    if (!a) { value = "not listed"; color = "#8A8F8C"; line = "Not listed"; }
    else if (a.quality_score != null && a.quality_score >= 50) {   // a low score stays on the page, not on the badge
      value = `listed · Agent Score ${Math.round(a.quality_score)}`; line = `Agent Score ${Math.round(a.quality_score)}/100`;
    }
    if (a && (await c.rpc("verified_is_active", { p_type: "agent", p_slug: slug })).data === true) { value = value.replace(/^listed/, "verified"); color = "#16753A"; line = "Electra Verified · " + line; }
  }
  return { value, color, line };
}

/** What the AI app badge says: listed or not (apps have no score). */
export async function appBadge(slug: string) {
  let value = "listed", color = "#1F3FD1", line = "Listed AI app";
  const c = db();
  if (c && /^[a-z0-9-]{1,200}$/.test(slug)) {
    const { data, error } = await c.from("v_apps").select("slug").eq("slug", slug).maybeSingle();
    if (!error && !data) { value = "not listed"; color = "#8A8F8C"; line = "Not listed"; }
    else if (data && (await c.rpc("verified_is_active", { p_type: "app", p_slug: slug })).data === true) { value = "verified"; color = "#16753A"; line = "Electra Verified"; }
  }
  return { value, color, line };
}

/** What the MCP server badge says: result of the live check. Verified and Monitoring Pro servers also show
 *  their 30-day availability (shared calculation, from 10 checks). Never green after a failed check. */
export async function mcpBadge(slug: string) {
  let value = "not checked", color = "#8A8F8C", sub = "MCP server · tested live", verified = false;
  const c = db();
  if (c && /^[a-z0-9-]{1,200}$/.test(slug)) {
    const { data } = await c.rpc("monitor_badge", { p_slug: slug });
    const b = data as { status?: string; pro?: boolean; verified?: boolean; rate30?: number | null } | null;
    if (!b) { value = "not listed"; }
    else {
      verified = !!b.verified;
      if (b.status === "online" || b.status === "auth_required") {
        value = b.status === "online" ? "online" : "reachable";
        if ((b.pro || b.verified) && b.rate30 != null) value += ` · ${b.rate30}% 30d`;
        color = "#1E8E5A";
      } else if (b.status === "down") { value = "not responding"; color = "#C2410C"; }
      else if (b.status === "unconfirmed") { value = "checking"; color = "#B7791F"; }
      else { value = "listed"; color = "#1F3FD1"; }   // listed, not hosted / not checked live (e.g. runs locally)
      if (b.pro) sub = "MCP server · tested every 30 min";
      else if (b.verified) sub = "Electra Verified · tested every 12 h";
    }
  }
  return { value: verified ? `verified · ${value}` : value, color, line: value.charAt(0).toUpperCase() + value.slice(1), sub };
}

export const svgHeaders = (maxAge: number) => ({ "Content-Type": "image/svg+xml; charset=utf-8", "Cache-Control": `public, max-age=${maxAge}, s-maxage=${maxAge}` });
