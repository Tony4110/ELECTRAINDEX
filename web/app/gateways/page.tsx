import Link from "next/link";
import type { Metadata } from "next";
import { SetupNotice, Empty } from "@/components/ui";
import { Logo } from "@/components/rank";
import { db } from "@/lib/db";
import { timeAgo } from "@/lib/format";
import { getGateways, getComparableModels, STATUS, mtok, modelHref, prettyModel } from "@/lib/gateways";

export const revalidate = 600;
export const metadata: Metadata = {
  title: "AI Gateways compared — live status and model prices",
  description: "OpenRouter, Vercel AI Gateway, Requesty, OneHop, RouteMux, Atlas Cloud: one API key for many AI models. Tested live every 30 minutes, with the price of the same model on each gateway.",
  alternates: { canonical: "/gateways" },
};

export default async function GatewaysPage() {
  if (!db()) return <SetupNotice />;
  const [gateways, models] = await Promise.all([getGateways(), getComparableModels(2, 40)]);
  const tested = gateways.filter((g) => g.status);
  const up = tested.filter((g) => g.status !== "down").length;
  const lat = tested.map((g) => Number(g.median_ms_24h ?? g.latency_ms)).filter((n) => Number.isFinite(n) && n > 0).sort((a, b) => a - b);
  const medLat = lat.length ? lat[Math.floor(lat.length / 2)] : null;
  const priced = gateways.reduce((s, g) => s + Number(g.priced_models ?? 0), 0);
  const last = tested.map((g) => g.checked_at).filter(Boolean).sort().pop() ?? null;

  return (
    <div className="pay-layout">
      <div className="pay-intro">
        <div className="eyebrow">AI Gateways · tested live</div>
        <h1 className="h1-md">One API key, many AI models: which gateway can you trust?</h1>
        <p className="lede">AI gateways let a developer or an AI agent call models from OpenAI, Anthropic, Google and others through a single endpoint. Our robot calls each gateway every 30 minutes, the way an app would, and reads the price each one publishes for the same model. Facts are sourced and dated. Nobody pays to be listed or ranked.</p>
      </div>
      <div className="pay-body">
        <div className="x4-stats x4-sum x4-5">
          <div><span>Gateways tracked</span><b>{gateways.length}</b></div>
          <div><span>Answering now</span><b>{tested.length ? `${up}/${tested.length}` : "—"}</b></div>
          <div><span>Median response · 24 h</span><b>{medLat != null ? `${Math.round(medLat)} ms` : "—"}</b><em>model list endpoint</em></div>
          <div><span>Model prices read</span><b>{priced.toLocaleString("en-US")}</b></div>
          <div><span>Last test</span><b>{last ? timeAgo(last) : "—"}</b></div>
        </div>

        {gateways.length === 0 ? (
          <div className="card" style={{ marginTop: 14 }}><div className="card-body"><Empty title="First tests running">The gateway list is being installed. Results appear here within the hour.</Empty></div></div>
        ) : (
          <div className="card table-wrap" style={{ marginTop: 14 }}>
            <table>
              <thead><tr><th>Gateway</th><th>Status now</th><th>Response · 24 h</th><th>Availability · 7 d</th><th>Models</th><th>Pricing</th></tr></thead>
              <tbody>
                {gateways.map((g) => {
                  const s = g.status ? STATUS[g.status] : null;
                  return (
                    <tr key={g.slug}>
                      <td>
                        <Link href={`/gateways/${g.slug}`} className="hd-it" style={{ display: "flex", alignItems: "center", gap: 10 }}>
                          <Logo name={g.name} website={g.website} size={28} />
                          <span><span className="strong ink">{g.name}</span><span className="desc" style={{ display: "block" }}>{[g.company, g.country].filter(Boolean).join(" · ") || "Publisher not stated"}</span></span>
                        </Link>
                      </td>
                      <td><span className={`x4-v ${s?.tone ?? ""}`}>{s ? (s.tone === "pos" ? "✓ " : "") + s.label : "Not tested yet"}</span></td>
                      <td className="mono">{g.median_ms_24h != null ? `${g.median_ms_24h} ms` : g.latency_ms != null ? `${g.latency_ms} ms` : "—"}</td>
                      <td className="mono">{g.uptime_7d_pct != null ? `${Number(g.uptime_7d_pct)}%` : "—"}<div className="desc">{g.checks_7d ? `${g.up_7d}/${g.checks_7d} tests` : ""}</div></td>
                      <td className="mono">{g.models_count != null ? g.models_count.toLocaleString("en-US") : "—"}<div className="desc">{g.priced_models ? `${g.priced_models} with public price` : g.status === "key_required" ? "list needs a key" : ""}</div></td>
                      <td className="small" style={{ maxWidth: 280 }}>{g.pricing_note ?? "—"}</td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        )}

        <section style={{ marginTop: 32 }}>
          <h2 style={{ marginBottom: 6 }}>Same model, different price</h2>
          <p className="small muted" style={{ marginTop: 0 }}>Models listed with a public price on at least two gateways. USD per million tokens, input / output, as each gateway publishes it.</p>
          {models.length ? (
            <div className="card table-wrap" style={{ marginTop: 10 }}>
              <table>
                <thead><tr><th>Model</th><th>Gateways</th><th>Cheapest input</th><th>Cheapest output</th><th>Highest input</th></tr></thead>
                <tbody>
                  {models.map((m) => (
                    <tr key={m.model_key}>
                      <td><Link href={modelHref(m.model_key)} className="strong ink">{prettyModel(m.model_key, m.model_name)}</Link><div className="desc mono" style={{ fontSize: 12 }}>{m.model_key}</div></td>
                      <td className="mono">{m.gateways}</td>
                      <td className="mono">{mtok(m.min_input)}</td>
                      <td className="mono">{mtok(m.min_output)}</td>
                      <td className="mono">{mtok(m.max_input)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <div className="card" style={{ marginTop: 10 }}><div className="card-body"><Empty title="Prices are being read">The comparison fills in after the first price reading, every 6 hours.</Empty></div></div>
          )}
        </section>

        <section className="card" style={{ marginTop: 28 }}>
          <div className="card-body prose">
            <h2 style={{ marginTop: 0 }}>How we test</h2>
            <p>Every 30 minutes our robot sends one request to each gateway public model list (for example <code>GET /v1/models</code>), without an API key and without calling a model, so the test costs the gateway nothing. <b>Online</b> means it answered; <b>Online · key required</b> means it answered and asked for a key, which is normal for a paid service; <b>Not responding</b> means an error or no answer within 15 seconds.</p>
            <p>Every 6 hours we read the per-model prices that a gateway publishes in that list, converted to USD per million tokens. A gateway that only shows prices after sign-in has no price here yet. Publisher facts come from each gateway official pages and are dated.</p>
            <p className="small muted" style={{ marginBottom: 0 }}>You run an AI gateway? <Link href="/submit">Ask for it to be tested, free</Link>.</p>
          </div>
        </section>
      </div>
    </div>
  );
}
