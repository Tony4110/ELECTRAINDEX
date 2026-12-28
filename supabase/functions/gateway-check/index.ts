// Electra Index — Robot "gateway-check" (AI Gateways section, /gateways)
// Supabase Edge Function (Deno), one file. Deploy with Verify JWT OFF (the cron calls it without a key).
//
// Each call:
//   1. reads the list of gateways (gateway_targets)
//   2. calls each gateway public "models" endpoint once, like a developer would (GET, 15 s timeout)
//      - 2xx           -> online       (we count the models it lists)
//      - 401 / 403     -> key_required (the gateway answers, it only asks for a key)
//      - anything else -> down
//   3. with ?mode=prices, also reads the per-model prices when the gateway publishes them, normalised to USD per million tokens
// It never writes tables directly: everything goes through ingest_gateway_check() in SQL.
// Public endpoints only, no API key, no request that costs the gateway anything.
//
// Test by hand:  …/functions/v1/gateway-check            (availability)
//                …/functions/v1/gateway-check?mode=prices (availability + prices)

const TIMEOUT_MS = 15_000;
const USER_AGENT = "ElectraIndexBot/1.0 (+https://electraindex.com/sources)";

type Env = { url: string; key: string };
type Price = { model_id: string; model_key: string; model_name: string | null; input_usd_mtok: number | null; output_usd_mtok: number | null; context_length: number | null };

function serviceKey(get: (k: string) => string | undefined): string {
  const direct = get("SUPABASE_SERVICE_ROLE_KEY") || get("SUPABASE_SECRET_KEY");
  if (direct) return direct;
  const many = get("SUPABASE_SECRET_KEYS");
  if (many) { try { const v = Object.values(JSON.parse(many))[0]; if (typeof v === "string") return v; } catch { /* ignore */ } }
  throw new Error("No service key available in the function environment");
}

async function rpc(env: Env, fn: string, args: Record<string, unknown>): Promise<unknown> {
  const headers: Record<string, string> = { "Content-Type": "application/json", apikey: env.key };
  if (!env.key.startsWith("sb_")) headers.Authorization = `Bearer ${env.key}`;
  const res = await fetch(`${env.url}/rest/v1/rpc/${fn}`, { method: "POST", headers, body: JSON.stringify(args) });
  const text = await res.text();
  if (!res.ok) throw new Error(`rpc ${fn} ${res.status}: ${text.slice(0, 300)}`);
  return text ? JSON.parse(text) : null;
}

// ---------------------------------------------------------------- model names: one key for the same model on every gateway
const PROVIDER_ALIAS: Record<string, string> = {
  "x-ai": "xai", "meta-llama": "meta", "mistralai": "mistral", "deepseek-ai": "deepseek", "moonshotai": "moonshot",
  "z-ai": "zai", "zhipuai": "zai", "vertex": "google", "vertex_ai": "google", "gemini": "google", "cf": "", "workers-ai": "", "together": "", "fireworks": "", "qwen": "qwen", "alibaba": "qwen", "google": "google", "anthropic": "anthropic", "openai": "openai",
};
const GUESS: [RegExp, string][] = [
  [/^(gpt|o\d|chatgpt|dall-e|whisper|text-embedding)/, "openai"], [/^claude/, "anthropic"], [/^gemini|^gemma|^imagen|^veo/, "google"],
  [/^grok/, "xai"], [/^deepseek/, "deepseek"], [/^qwen/, "qwen"], [/^llama/, "meta"], [/^(mistral|mixtral|codestral|magistral|devstral)/, "mistral"],
  [/^kimi/, "moonshot"], [/^glm/, "zai"], [/^minimax/, "minimax"],
];

export function modelKey(id: string): string {
  let s = id.trim().toLowerCase().replace(/^~/, "").replace(/:.*$/, "");
  let provider = "";
  if (s.includes("/")) {
    const parts = s.split("/");
    provider = parts[0].replace(/^@/, "");
    s = parts.slice(1).join("-");
  }
  provider = provider in PROVIDER_ALIAS ? PROVIDER_ALIAS[provider] : provider;
  if (!provider && s.includes("-")) { const first = s.split("-")[0]; if (first in PROVIDER_ALIAS || ["meta", "mistral", "qwen", "deepseek"].includes(first)) { provider = PROVIDER_ALIAS[first] || first; s = s.slice(first.length + 1); } }
  if (!provider) provider = GUESS.find(([re]) => re.test(s))?.[1] ?? "other";
  s = s.replace(/[._\s]+/g, "-").replace(/-(20\d{6}|\d{4}-\d{2}-\d{2})$/, "").replace(/-+/g, "-");
  return `${provider}/${s}`;
}

// prices come per token (OpenRouter, Vercel) or already per million tokens: values above 0.01 are read as per million
function perMillion(v: unknown): number | null {
  if (v == null || v === "") return null;
  const n = Number(v);
  if (!Number.isFinite(n) || n < 0) return null;
  const m = n > 0.01 ? n : n * 1_000_000;
  return m > 1000 ? null : Math.round(m * 10_000) / 10_000;
}

// deno-lint-ignore no-explicit-any
function parseModels(json: any): { count: number; prices: Price[] } {
  // deno-lint-ignore no-explicit-any
  const list: any[] = Array.isArray(json?.data) ? json.data : Array.isArray(json?.models) ? json.models : Array.isArray(json) ? json : [];
  const prices: Price[] = [];
  const seen = new Set<string>();
  for (const m of list) {
    const id = typeof m === "string" ? m : (m?.id ?? m?.model ?? m?.name);
    if (typeof id !== "string" || !id || seen.has(id)) continue;
    seen.add(id);
    if (id.includes(":")) continue; // rate-limited or special variants (":free", ":beta"…) would distort the comparison
    const p = m?.pricing ?? m?.price ?? {};
    const input = perMillion(p?.prompt ?? p?.input ?? p?.input_token ?? m?.input_price ?? m?.input_cost_per_token);
    const output = perMillion(p?.completion ?? p?.output ?? p?.output_token ?? m?.output_price ?? m?.output_cost_per_token);
    if (input == null && output == null) continue; // only models with a published token price
    const ctx = Number(m?.context_length ?? m?.context_window ?? m?.max_context_length);
    prices.push({
      model_id: id, model_key: modelKey(id),
      model_name: typeof m?.name === "string" && m.name !== id ? m.name.slice(0, 120) : null,
      input_usd_mtok: input, output_usd_mtok: output,
      context_length: Number.isFinite(ctx) && ctx > 0 ? Math.round(ctx) : null,
    });
  }
  return { count: list.length, prices };
}

async function checkOne(env: Env, slug: string, url: string, withPrices: boolean) {
  const t0 = Date.now();
  let status = "down", http: number | null = null, models: number | null = null, note: string | null = null;
  let prices: Price[] | null = null;
  try {
    const res = await fetch(url, { headers: { Accept: "application/json", "User-Agent": USER_AGENT }, signal: AbortSignal.timeout(TIMEOUT_MS) });
    http = res.status;
    const body = await res.text();
    if (res.ok) {
      status = "online";
      try {
        const parsed = parseModels(JSON.parse(body));
        models = parsed.count;
        if (withPrices && parsed.prices.length) prices = parsed.prices;
      } catch { note = "answered, but not with a JSON model list"; }
    } else if (res.status === 401 || res.status === 403) {
      status = "key_required";
    } else {
      note = `HTTP ${res.status}`;
    }
  } catch (e) {
    note = e instanceof Error ? (e.name === "TimeoutError" ? "timeout" : e.message.slice(0, 200)) : String(e);
  }
  const ms = Date.now() - t0;
  return await rpc(env, "ingest_gateway_check", {
    p_slug: slug, p_status: status, p_http: http, p_ms: status === "down" ? null : ms, p_models: models, p_note: note, p_prices: prices,
  });
}

// ---------------------------------------------------------------- entry point
// deno-lint-ignore no-explicit-any
const D = (globalThis as any).Deno;
if (D) {
  D.serve(async (req: Request) => {
    const get = (k: string): string | undefined => D.env.get(k);
    const secret = get("CRON_SECRET");
    if (secret && req.headers.get("x-cron-secret") !== secret) return new Response("forbidden", { status: 403 });
    const withPrices = new URL(req.url).searchParams.get("mode") === "prices";
    const env: Env = { url: get("SUPABASE_URL")!, key: serviceKey(get) };
    const t0 = Date.now();
    try {
      const targets = (await rpc(env, "gateway_targets", {}) ?? []) as { slug: string; models_url: string }[];
      const results = await Promise.all(targets.map((t) => checkOne(env, t.slug, t.models_url, withPrices).catch((e) => ({ gateway: t.slug, error: String(e) }))));
      return Response.json({ mode: withPrices ? "prices" : "check", results, ms: Date.now() - t0 });
    } catch (e) {
      return Response.json({ error: e instanceof Error ? e.message : String(e) }, { status: 500 });
    }
  });
}
