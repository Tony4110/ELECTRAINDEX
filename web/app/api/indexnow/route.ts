/**
 * IndexNow: tells Bing (and the engines that share IndexNow: Yandex, Seznam, Naver…) which pages are new or changed,
 * so they are crawled within hours instead of weeks. Bing also feeds ChatGPT search and Copilot.
 *   /api/indexnow?scope=all     → core pages, agents, apps, tasks, themes, research, the strongest MCP pages (max 10,000)
 *   /api/indexnow?scope=recent  → pages added or verified in the last 2 days (run daily by the database)
 * Only electraindex.com URLs can be sent (the key file proves ownership), so the route is safe to leave public.
 */
import { db } from "@/lib/db";
import { SITE } from "@/lib/site";

export const dynamic = "force-dynamic";
const KEY = "ef60c0e09094dedb95f1652220b59228";
const CORE = ["", "/mcp", "/payments", "/gateways", "/agents", "/apps", "/trending", "/research", "/research/state-of-the-agent-economy-december-2026",
  "/research/state-of-mcp-november-2026", "/mcp-reliability-index", "/tasks", "/themes", "/compare", "/pricing", "/verified", "/sources", "/new", "/pulse"];

export async function GET(req: Request) {
  const scope = new URL(req.url).searchParams.get("scope") === "all" ? "all" : "recent";
  const c = db();
  if (!c) return Response.json({ error: "no database" }, { status: 503 });
  const since = new Date(Date.now() - 2 * 86400000).toISOString();
  const urls = new Set<string>();
  const add = (p: string) => urls.add(SITE + p);

  if (scope === "all") {
    CORE.forEach(add);
    const [ag, ap, tk, th, mcp] = await Promise.all([
      c.from("v_agent_cards").select("slug").limit(2000),
      c.from("v_apps").select("slug").limit(2000),
      c.from("v_tasks").select("slug"),
      c.from("v_theme_overview").select("theme_slug"),
      Promise.resolve(null),
    ]);
    void mcp;
    // the database returns at most 1,000 rows per request: read the 8,000 strongest MCP pages in pages of 1,000
    for (let off = 0; off < 9000; off += 1000) {
      const { data, error } = await c.from("v_mcp_index").select("slug").eq("indexable", true).order("slug").range(off, off + 999);
      if (error) break;
      const rows = (data as { slug: string }[] | null) ?? [];
      rows.forEach((r) => add(`/mcp/${r.slug}`));
      if (rows.length < 1000) break;
    }
    ((ag.data as { slug: string }[] | null) ?? []).forEach((r) => add(`/agents/${r.slug}`));
    ((ap.data as { slug: string }[] | null) ?? []).forEach((r) => add(`/apps/${r.slug}`));
    ((tk.data as { slug: string }[] | null) ?? []).forEach((r) => add(`/tasks/${r.slug}`));
    ((th.data as { theme_slug: string }[] | null) ?? []).forEach((r) => add(`/themes/${r.theme_slug}`));
  } else {
    ["", "/trending", "/new", "/pulse", "/payments", "/gateways"].forEach(add);
    const [ag, ap, mcp] = await Promise.all([
      c.from("v_agent_cards").select("slug,last_verified_at").gte("last_verified_at", since).limit(500),
      c.from("v_apps").select("slug,last_verified_at").gte("last_verified_at", since).limit(500),
      c.from("v_mcp_index").select("slug,last_seen_at").eq("indexable", true).gte("last_seen_at", since).limit(5000),
    ]);
    ((ag.data as { slug: string }[] | null) ?? []).forEach((r) => add(`/agents/${r.slug}`));
    ((ap.data as { slug: string }[] | null) ?? []).forEach((r) => add(`/apps/${r.slug}`));
    ((mcp.data as { slug: string }[] | null) ?? []).forEach((r) => add(`/mcp/${r.slug}`));
  }

  const list = Array.from(urls).slice(0, 10000);
  const res = await fetch("https://api.indexnow.org/indexnow", {
    method: "POST",
    headers: { "Content-Type": "application/json; charset=utf-8" },
    body: JSON.stringify({ host: "electraindex.com", key: KEY, keyLocation: `${SITE}/${KEY}.txt`, urlList: list }),
  }).catch((e) => ({ status: 0, text: async () => String(e) }) as unknown as Response);
  const detail = res.status >= 400 ? (await res.text().catch(() => "")).slice(0, 300) : undefined;
  return Response.json({ scope, submitted: list.length, indexnow_status: res.status, detail, key_file: `${SITE}/${KEY}.txt` }, { headers: { "Cache-Control": "no-store" } });
}
