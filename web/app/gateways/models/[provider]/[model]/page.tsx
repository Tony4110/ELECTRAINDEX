import Link from "next/link";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { timeAgo } from "@/lib/format";
import { getModelPrices, mtok, prettyModel } from "@/lib/gateways";

export const revalidate = 1800;
type P = Promise<{ provider: string; model: string }>;
const keyOf = async (params: P) => { const { provider, model } = await params; return `${decodeURIComponent(provider)}/${decodeURIComponent(model)}`.toLowerCase(); };

export async function generateMetadata({ params }: { params: P }): Promise<Metadata> {
  const key = await keyOf(params);
  const rows = await getModelPrices(key);
  if (!rows.length) return { title: "Model not found" };
  const name = prettyModel(key, rows.find((r) => r.model_name)?.model_name);
  return {
    title: `${name} API price on every AI gateway`,
    description: `Compare the ${name} price per million tokens on ${rows.map((r) => r.gateway_name).join(", ")}. Read from each gateway public model list by Electra Index.`.slice(0, 300),
    alternates: { canonical: `/gateways/models/${key}` },
  };
}

export default async function ModelPricePage({ params }: { params: P }) {
  const key = await keyOf(params);
  const rows = await getModelPrices(key);
  if (!rows.length) notFound();
  const name = prettyModel(key, rows.find((r) => r.model_name)?.model_name);
  const best = rows[0];
  const updated = rows.map((r) => r.updated_at).sort().pop();

  return (
    <div className="wrap" style={{ paddingTop: 24, paddingBottom: 48 }}>
      <nav className="crumbs" aria-label="Breadcrumb"><Link href="/gateways">AI Gateways</Link><span>/</span><span>Model prices</span><span>/</span><span className="ink">{name}</span></nav>
      <h1 className="h1-md" style={{ marginTop: 6 }}>{name}: price on every AI gateway</h1>
      <p className="lede">The same model, called through {rows.length === 1 ? "one gateway" : `${rows.length} gateways`}. Prices in USD per million tokens, as each gateway publishes them in its model list{updated ? `, read ${timeAgo(updated)}` : ""}.</p>

      {rows.length > 1 && best ? (
        <p className="small" style={{ marginTop: 12 }}>Lowest combined price: <b>{best.gateway_name}</b>, {mtok(best.input_usd_mtok)} input / {mtok(best.output_usd_mtok)} output per million tokens.</p>
      ) : null}

      <div className="card table-wrap" style={{ marginTop: 16 }}>
        <table>
          <thead><tr><th>Gateway</th><th>Input / M tokens</th><th>Output / M tokens</th><th>Context</th><th>Model id</th></tr></thead>
          <tbody>
            {rows.map((r) => (
              <tr key={r.gateway_slug + r.model_id}>
                <td><Link href={`/gateways/${r.gateway_slug}`} className="strong ink">{r.gateway_name}</Link></td>
                <td className="mono">{mtok(r.input_usd_mtok)}</td>
                <td className="mono">{mtok(r.output_usd_mtok)}</td>
                <td className="mono small">{r.context_length ? `${Math.round(r.context_length / 1000)}k` : "—"}</td>
                <td className="mono small">{r.model_id}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <p className="small muted" style={{ marginTop: 12 }}>Gateways that show prices only after sign-in are not included. Prices can depend on context length, caching or volume discounts: check the gateway pricing page before you commit. <Link href="/gateways">All AI gateways and their live status →</Link></p>
    </div>
  );
}
