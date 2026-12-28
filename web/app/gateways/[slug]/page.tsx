import Link from "next/link";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Logo } from "@/components/rank";
import { shortDate, timeAgo } from "@/lib/format";
import { getGateway, STATUS, mtok, modelHref, prettyModel } from "@/lib/gateways";

export const revalidate = 600;
type P = Promise<{ slug: string }>;

export async function generateMetadata({ params }: { params: P }): Promise<Metadata> {
  const { slug } = await params;
  const r = await getGateway(slug);
  if (!r) return { title: "AI gateway not found" };
  const g = r.gateway;
  return {
    title: `${g.name} — AI gateway status, uptime and model prices`,
    description: `${g.name}: is it up, how fast does it answer, and what does each model cost? Tested live every 30 minutes by Electra Index. ${g.short_description ?? ""}`.slice(0, 300),
    alternates: { canonical: `/gateways/${g.slug}` },
  };
}

export default async function GatewayPage({ params }: { params: P }) {
  const { slug } = await params;
  const r = await getGateway(slug);
  if (!r) notFound();
  const { gateway: g, history, prices } = r;
  const s = g.status ? STATUS[g.status] : null;

  return (
    <div className="wrap" style={{ paddingTop: 24, paddingBottom: 48 }}>
      <nav className="crumbs" aria-label="Breadcrumb"><Link href="/gateways">AI Gateways</Link><span>/</span><span className="ink">{g.name}</span></nav>
      <div style={{ display: "flex", alignItems: "center", gap: 14, marginTop: 6 }}>
        <Logo name={g.name} website={g.website} size={52} />
        <div>
          <h1 className="h1-md" style={{ margin: 0 }}>{g.name}</h1>
          <div className="small muted">AI gateway{g.company ? ` · ${g.company}` : ""}{g.country ? ` · ${g.country}` : ""}</div>
        </div>
      </div>
      {g.short_description ? <p className="lede" style={{ marginTop: 14 }}>{g.short_description}</p> : null}

      <section className="grid cols-3" style={{ marginTop: 24 }}>
        <div className="card span-2">
          <div className="card-head"><h2>Live status</h2><span className={`x4-v ${s?.tone ?? ""}`} style={{ marginLeft: "auto" }}>{s ? (s.tone === "pos" ? "✓ " : "") + s.label : "Not tested yet"}</span></div>
          <div className="card-body">
            <div className="x4-stats x4-sum" style={{ gridTemplateColumns: "repeat(3, minmax(0, 1fr))" }}>
              <div><span>Availability · 7 d</span><b>{g.uptime_7d_pct != null ? `${Number(g.uptime_7d_pct)}%` : "—"}</b><em>{g.checks_7d ? `${g.up_7d} of ${g.checks_7d} tests` : ""}</em></div>
              <div><span>Median response · 24 h</span><b>{g.median_ms_24h != null ? `${g.median_ms_24h} ms` : "—"}</b></div>
              <div><span>Models listed</span><b>{g.models_count != null ? g.models_count.toLocaleString("en-US") : "—"}</b><em>{g.priced_models ? `${g.priced_models} with a public price` : ""}</em></div>
            </div>
            {history.length ? (
              <>
                <div className="gw-bars" aria-label="Tests over the last 48 hours">
                  {history.map((h) => <i key={h.checked_at} className={h.status === "down" ? "ko" : "ok"} title={`${shortDate(h.checked_at)} ${new Date(h.checked_at).toISOString().slice(11, 16)} UTC · ${STATUS[h.status]?.label ?? h.status}${h.latency_ms != null ? ` · ${h.latency_ms} ms` : ""}`} />)}
                </div>
                <p className="small muted" style={{ margin: "6px 0 0" }}>Last 48 hours, one bar per test · last test {g.checked_at ? timeAgo(g.checked_at) : "—"}</p>
              </>
            ) : <p className="small muted">The first test runs within 30 minutes.</p>}
          </div>
        </div>
        <div className="card">
          <div className="card-head"><h2>At a glance</h2></div>
          <div className="glance">
            <div><span className="muted small">Publisher</span><b className="small">{g.company ?? "Not stated"}</b></div>
            <div><span className="muted small">Country</span><b className="small">{g.country ?? "Not stated"}</b></div>
            {g.base_url ? <div><span className="muted small">Base URL</span><b className="mono small" style={{ wordBreak: "break-all" }}>{g.base_url}</b></div> : null}
            {g.protocols?.length ? <div><span className="muted small">Compatible with</span><b className="small">{g.protocols.join(", ")}</b></div> : null}
            <div><span className="muted small">Tracked since</span><b className="mono small">{shortDate(g.first_seen_at)}</b></div>
          </div>
        </div>
      </section>

      <section className="card" style={{ marginTop: 20 }}>
        <div className="card-head"><h2>Pricing</h2></div>
        <div className="card-body prose">
          <p>{g.pricing_note ?? "Pricing not published."}</p>
          <p className="small" style={{ marginBottom: 0 }}>
            {g.website ? <a href={g.website} target="_blank" rel="noopener">Website ↗</a> : null}
            {g.pricing_url ? <> · <a href={g.pricing_url} target="_blank" rel="nofollow noopener">Pricing ↗</a></> : null}
            {g.docs_url ? <> · <a href={g.docs_url} target="_blank" rel="nofollow noopener">Documentation ↗</a></> : null}
          </p>
          {g.sources?.length ? <p className="small muted" style={{ marginBottom: 0 }}>Facts read on {g.checked_on ? shortDate(g.checked_on) : "—"} from: {g.sources.map((u, i) => <span key={u}>{i ? ", " : ""}<a href={u} target="_blank" rel="nofollow noopener">{u.replace(/^https?:\/\//, "").slice(0, 50)}</a></span>)}</p> : null}
        </div>
      </section>

      <section style={{ marginTop: 24 }}>
        <h2 style={{ marginBottom: 6 }}>Model prices on {g.name}</h2>
        <p className="small muted" style={{ marginTop: 0 }}>As published by the gateway in its model list, in USD per million tokens. Click a model to compare its price on every gateway.</p>
        {prices.length ? (
          <div className="card table-wrap" style={{ marginTop: 10, maxHeight: 640, overflowY: "auto" }}>
            <table>
              <thead><tr><th>Model</th><th>Input</th><th>Output</th><th>Context</th></tr></thead>
              <tbody>
                {prices.map((p) => (
                  <tr key={p.model_id}>
                    <td><Link href={modelHref(p.model_key)} className="strong ink">{prettyModel(p.model_key, p.model_name)}</Link><div className="desc mono" style={{ fontSize: 12 }}>{p.model_id}</div></td>
                    <td className="mono">{mtok(p.input_usd_mtok)}</td>
                    <td className="mono">{mtok(p.output_usd_mtok)}</td>
                    <td className="mono small">{p.context_length ? `${Math.round(p.context_length / 1000)}k` : "—"}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : (
          <div className="card" style={{ marginTop: 10 }}><div className="card-body small muted">{g.status === "key_required" ? `${g.name} shows its model list only with an API key, so its prices are not read automatically yet.` : "Prices are read every 6 hours; none published in the model list so far."}</div></div>
        )}
      </section>
    </div>
  );
}
