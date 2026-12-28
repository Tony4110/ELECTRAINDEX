import { createClient, type SupabaseClient } from "@supabase/supabase-js";

let client: SupabaseClient | null = null;

/** Read-only client (anon / publishable key). The database only exposes published rows. */
/** Use cases: the table precomputed every hour (capability_overview_cache), or the live view until that table exists. */
export async function fromCaps<T = unknown>(q: (table: string) => PromiseLike<{ data: T | null; error: unknown }>): Promise<{ data: T | null; error: unknown }> {
  const r = await q("capability_overview_cache");
  return r.error ? q("v_capability_overview") : r;
}

export function db(): SupabaseClient | null {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !key) return null;
  if (!client) client = createClient(url, key, { auth: { persistSession: false } });
  return client;
}

export type McpServer = {
  id: string;
  slug: string;
  name: string;
  short_description: string | null;
  website: string | null;
  status: string;
  first_seen_at: string;
  last_seen_at: string;
  last_verified_at: string | null;
  version: string | null;
  remote: boolean | null;
  local: boolean | null;
  packages: string[] | null;
  repository_url: string | null;
  registry_status: string | null;
  registry_name: string | null;
  description?: string | null;
  docs_url?: string | null;
  mcp_setup_url?: string | null;
  price_note?: string | null;
  pricing_url?: string | null;
  remotes?: { type: string | null; url: string; headers?: { name: string; required: boolean; secret: boolean }[] | null }[] | null;
  package_list?: { registry: string | null; identifier: string; version: string | null; transport: string | null;
    env?: { name: string; required: boolean; secret: boolean }[] | null; required_args?: number | null; runtime_args?: number | null }[] | null;
};

export type LiveCheck = {
  slug: string;
  status: "online" | "auth_required" | "down" | "unconfirmed";
  last_result: string;
  http: number | null;
  protocol_version: string | null;
  server_name: string | null;
  server_version: string | null;
  tool_count: number | null;
  tools_more: boolean;
  tools: { name: string; description: string | null }[] | null;
  checked_at: string;
  last_online_at: string | null;
  status_changed_at: string;
  url: string;
};

export type SiteStats = {
  mcp_servers: number;
  agents: number;
  tasks: number;
  capabilities: number;
  active_sources: number;
  mapped_sources: number;
  signals_24h: number;
  last_update: string | null;
};

export type Signal = {
  id: string;
  detected_at: string;
  event_type: string;
  field: string | null;
  old_value: unknown;
  new_value: unknown;
  importance: number;
  entity_type: string;
  entity_slug: string;
  entity_name: string;
  source_name: string | null;
};

export type Task = {
  id: string;
  slug: string;
  name: string;
  category_slug: string | null;
  category: string | null;
  capabilities: { slug: string; name: string }[];
};

export type Capability = { id: string; slug: string; name: string; tasks_count: number; providers_count: number };

export async function getStats(): Promise<SiteStats | null> {
  const c = db();
  if (!c) return null;
  const { data } = await c.from("v_site_stats").select("*").single();
  return (data as SiteStats) ?? null;
}

export async function getSignals(limit = 20): Promise<Signal[]> {
  const c = db();
  if (!c) return [];
  const { data } = await c.from("v_signals").select("*").order("detected_at", { ascending: false }).limit(limit);
  return (data as Signal[]) ?? [];
}

export async function getTasks(): Promise<Task[]> {
  const c = db();
  if (!c) return [];
  const { data } = await c.from("v_tasks").select("*").order("category").order("name");
  return (data as Task[]) ?? [];
}

export type TaskRanking = {
  task_slug: string; task_name: string; provider_id: string; provider_type: string; provider_slug: string; provider_name: string;
  short_description: string | null; last_seen_at: string; version: string | null; remote: boolean | null; local: boolean | null;
  matched: number; n_req: number; coverage_pct: number; matched_capabilities: string[]; match_confidence: string;
  trust_level: "declared" | "verified" | "proven"; quality_score: number | null;
  from_usd_month: number | null; has_free: boolean; has_pricing: boolean; value_label: ValueLabel | null;
};

export type ValueLabel = "best" | "premium" | "free" | "fair";

export type AgentCard = {
  id: string; slug: string; name: string; short_description: string | null; website: string | null;
  last_verified_at: string | null; first_seen_at: string; company: string | null;
  themes: string[] | null; theme_slugs: string[] | null;
  api: boolean | null; mcp: boolean | null; open_source: boolean | null; free_trial: boolean | null; pricing_url: string | null;
  from_usd_month: number | null; has_free: boolean; pricing_verified: boolean;
  quality_score: number | null; score_confidence: string | null; methodology_version: string | null;
  score_components: Record<string, number> | null; score_missing: string[] | null;
};

export type AgentPrice = {
  agent_slug: string; plan_name: string; billing_model: string; amount: number | null; currency: string | null;
  interval: string | null; unit: string | null; is_trial: boolean; evidence_level: string; observed_at: string; last_confirmed_at: string;
};

export type ThemeRanking = {
  theme_slug: string; theme: string; provider_id: string; provider_type: string; provider_slug: string; provider_name: string;
  short_description: string | null; version: string | null; remote: boolean | null; local: boolean | null;
  trust_level: "declared" | "verified" | "proven"; quality_score: number | null; last_seen_at: string;
  coverage_score: number; tasks_fully_covered: number; tasks_touched: number; best_coverage: number; top_tasks: string[];
  from_usd_month: number | null; has_free: boolean; has_pricing: boolean; value_label: ValueLabel | null; listed_in_theme: boolean;
};

export type Theme = { theme_slug: string; theme: string; tasks: number; providers: number };

export async function getThemes(): Promise<Theme[]> {
  const c = db();
  if (!c) return [];
  const { data } = await c.from("v_theme_overview").select("*").order("theme");
  return (data as Theme[]) ?? [];
}

export const providerHref = (type: string, slug: string) => (type === "agent" ? `/agents/${slug}` : `/mcp/${slug}`);

export type CapabilityOverview = { capability_slug: string; capability: string; tools: number; hosted_tools: number; open_source_tools: number; agents: number };
export type CapabilityTool = {
  capability_slug: string; capability: string; tool_id: string; tool_slug: string; tool_name: string; short_description: string | null;
  keywords: string | null; name_match: boolean; breadth?: number | null; remote: boolean; local: boolean; has_source: boolean; last_seen_at: string;
};
/** Decision pages are indexed only when there are enough tools to choose from. */
export const MIN_TOOLS_FOR_INDEX = 5;
