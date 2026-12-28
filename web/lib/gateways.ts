/** AI Gateways (/gateways): one API key for many AI models. Data from the "gateway-check" robot (Supabase). */
import { db } from "@/lib/db";

export type Gateway = {
  id: string; slug: string; name: string; short_description: string | null; website: string | null; first_seen_at: string;
  company: string | null; country: string | null; base_url: string | null; models_url: string | null; protocols: string[] | null;
  pricing_note: string | null; pricing_url: string | null; docs_url: string | null; sources: string[] | null; checked_on: string | null;
  status: "online" | "key_required" | "down" | null; http_status: number | null; latency_ms: number | null; models_count: number | null; checked_at: string | null;
  checks_7d: number | null; up_7d: number | null; uptime_7d_pct: number | null; median_ms_24h: number | null; priced_models: number | null;
};
export type GatewayModel = { model_key: string; model_name: string | null; gateways: number; min_input: number | null; max_input: number | null; min_output: number | null; max_output: number | null; updated_at: string | null };
export type GatewayPrice = { model_key: string; model_id: string; model_name: string | null; gateway_slug: string; gateway_name: string; input_usd_mtok: number | null; output_usd_mtok: number | null; context_length: number | null; updated_at: string };
export type GatewayCheck = { slug: string; checked_at: string; status: "online" | "key_required" | "down"; latency_ms: number | null; models_count: number | null };

export const STATUS: Record<string, { label: string; tone: "pos" | "neg" | "" }> = {
  online: { label: "Online", tone: "pos" },
  key_required: { label: "Online · key required", tone: "pos" },
  down: { label: "Not responding", tone: "neg" },
};

/** USD per million tokens, short. */
export function mtok(v: number | null | undefined): string {
  if (v == null) return "—";
  const n = Number(v);
  if (n === 0) return "Free";
  if (n < 0.1) return `$${n.toFixed(3)}`;
  if (n < 10) return `$${n.toFixed(2)}`;
  return `$${n.toFixed(1)}`;
}

/** model_key "anthropic/claude-opus-5" <-> URL /gateways/models/anthropic/claude-opus-5 */
export const modelHref = (key: string) => `/gateways/models/${key}`;
export const prettyModel = (key: string, name?: string | null) => (name ? name.replace(/^[^:]+:\s*/, "") : key.split("/").slice(1).join("/"));

export async function getGateways(): Promise<Gateway[]> {
  const c = db();
  if (!c) return [];
  const { data } = await c.from("v_gateways").select("*");
  return ((data as Gateway[] | null) ?? []).sort((a, b) =>
    (b.status === "down" ? 0 : 1) - (a.status === "down" ? 0 : 1) || Number(b.uptime_7d_pct ?? 0) - Number(a.uptime_7d_pct ?? 0) || a.name.localeCompare(b.name));
}

export async function getGateway(slug: string) {
  const c = db();
  if (!c) return null;
  const [{ data: g }, { data: h }, { data: p }] = await Promise.all([
    c.from("v_gateways").select("*").eq("slug", slug).maybeSingle(),
    c.from("v_gateway_history").select("slug,checked_at,status,latency_ms,models_count").eq("slug", slug).order("checked_at", { ascending: true }).limit(100),
    c.from("v_gateway_prices").select("*").eq("gateway_slug", slug).order("model_key").limit(1000),
  ]);
  if (!g) return null;
  return { gateway: g as Gateway, history: (h as GatewayCheck[] | null) ?? [], prices: (p as GatewayPrice[] | null) ?? [] };
}

/** Models listed with a price on at least `min` gateways, most widely available first. */
export async function getComparableModels(min = 2, limit = 60): Promise<GatewayModel[]> {
  const c = db();
  if (!c) return [];
  const { data } = await c.from("v_gateway_models").select("*").gte("gateways", min).order("gateways", { ascending: false }).order("model_key").limit(limit);
  return (data as GatewayModel[] | null) ?? [];
}

export async function getModelPrices(key: string): Promise<GatewayPrice[]> {
  const c = db();
  if (!c) return [];
  const { data } = await c.from("v_gateway_prices").select("*").eq("model_key", key);
  return ((data as GatewayPrice[] | null) ?? []).sort((a, b) => Number(a.input_usd_mtok ?? 1e9) + Number(a.output_usd_mtok ?? 1e9) - (Number(b.input_usd_mtok ?? 1e9) + Number(b.output_usd_mtok ?? 1e9)));
}
