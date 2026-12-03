import type { Metadata } from "next";
import Link from "next/link";
import { AGENT_ECONOMY_DEC_2026 as R, pct, n } from "@/lib/research";
import { SITE } from "@/lib/site";

const URL = `/research/${R.slug}`;
const DESC = `${n(R.servers)} MCP servers indexed (+${pct(R.servers - R.serversNov, R.serversNov)} in three weeks); ${pct(R.onlineTools, R.tested)} of ${n(R.tested)} hosted servers work without a key; ${n(R.x402Endpoints)} paid x402 endpoints from ${n(R.x402Hosts)} hosts, ${R.x402PayablePct}% with valid payment terms, at a median of $${R.x402MedianUsd} per call.`;

export const metadata: Metadata = {
  title: R.title,
  description: DESC,
  alternates: { canonical: URL },
  openGraph: { title: `${R.title} · Electra Index Research`, description: DESC, type: "article", url: URL },
};

const BARS = [
  { k: "Answered and listed tools", v: R.onlineTools, c: "#16A34A" },
  { k: "Reachable, key or sign-in required", v: R.auth, c: "#E9A916" },
  { k: "Did not answer", v: R.noAnswer, c: "#DC2626" },
];

function StatusChart() {
  const W = 760, H = 160, left = 250, barH = 30, gap = 18;
  const max = Math.max(...BARS.map((b) => b.v));
  return (
    <svg viewBox={`0 0 ${W} ${H}`} role="img" aria-label="Live-check result of hosted MCP servers" style={{ width: "100%", height: "auto", display: "block" }}>
      {BARS.map((b, i) => {
        const y = 14 + i * (barH + gap);
        const w = Math.max(3, ((W - left - 150) * b.v) / max);
        return (
          <g key={b.k}>
            <text x={left - 12} y={y + barH / 2 + 5} textAnchor="end" fontSize="14" fill="currentColor">{b.k}</text>
            <rect x={left} y={y} width={w} height={barH} rx={6} fill={b.c} />
            <text x={left + w + 10} y={y + barH / 2 + 5} fontSize="14" fontWeight={700} fill="currentColor">{n(b.v)} · {pct(b.v, R.tested)}</text>
          </g>
        );
      })}
    </svg>
  );
}

const CITE = `Electra Index, "${R.title}", ${R.dateLabel}. ${SITE}${URL}`;
const growth = pct(R.new30 - R.newPrev30, R.newPrev30);

export default function StateOfAgentEconomyDec2026() {
  const jsonLd = [
    { "@context": "https://schema.org", "@type": "Article", headline: R.title, datePublished: R.date, dateModified: R.date, description: DESC,
      author: { "@type": "Organization", name: "Electra Index" }, publisher: { "@type": "Organization", name: "Dreamotion OÜ", url: "https://dreamotion.io" }, mainEntityOfPage: `${SITE}${URL}` },
    { "@context": "https://schema.org", "@type": "Dataset", name: `${R.title} — headline figures`, description: DESC, url: `${SITE}${URL}`, temporalCoverage: R.date,
      license: "https://creativecommons.org/licenses/by/4.0/", creator: { "@type": "Organization", name: "Electra Index" },
      distribution: [{ "@type": "DataDownload", encodingFormat: "text/csv", contentUrl: `${SITE}${R.csv}` }] },
  ];
  return (
    <article className="research">
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd) }} />
      <nav className="crumbs" aria-label="Breadcrumb"><Link href="/research">Research</Link><span>/</span><span className="ink">{R.title}</span></nav>
      <div className="eyebrow">Electra Index Research · Snapshot of {R.dateLabel}</div>
      <h1>{R.title}</h1>
      <p className="rs-lede">We test the tools and payment endpoints that AI agents rely on, live, the way an agent would. <b>The ecosystem is growing fast: {n(R.new30)} new MCP servers in 30 days, and {n(R.x402Endpoints)} paid endpoints that AI agents can already pay per call.</b></p>

      <div className="rs-kpis">
        <div className="rs-kpi"><b>{n(R.servers)}</b><span>MCP servers indexed (+{pct(R.servers - R.serversNov, R.serversNov)} since 11 Nov)</span></div>
        <div className="rs-kpi"><b>{pct(R.onlineTools, R.tested)}</b><span>of {n(R.tested)} hosted servers work without a key</span></div>
        <div className="rs-kpi"><b>{n(R.x402Endpoints)}</b><span>paid x402 endpoints from {n(R.x402Hosts)} hosts</span></div>
        <div className="rs-kpi"><b>${R.x402MedianUsd}</b><span>median price per call, {R.x402PayablePct}% payable</span></div>
      </div>

      <h2>Key findings</h2>
      <ol className="rs-findings">
        <li><b>MCP is accelerating.</b> {n(R.new30)} new servers were published in the last 30 days, {growth} more than in the 30 days before ({n(R.newPrev30)}). The index grew from {n(R.serversNov)} servers on 11 November to {n(R.servers)} on {R.dateLabel}.</li>
        <li><b>{pct(R.onlineTools, R.tested)} of hosted servers are usable on first contact, a stable share.</b> {n(R.onlineTools)} of {n(R.tested)} hosted servers answered an anonymous MCP session and listed their tools (59.0% in November). {pct(R.auth, R.tested)} ask for a key, often by design; {pct(R.noAnswer, R.tested)} did not answer.</li>
        <li><b>{n(R.tools)} tools are available to AI assistants</b> from online servers, with a median of {R.medianTools} tools per server.</li>
        <li><b>Agent payments are real, and cheap.</b> The public x402 catalogue lists {n(R.x402Endpoints)} paid HTTP endpoints{R.x402Hosts ? <> from {n(R.x402Hosts)} distinct hosts</> : null}. Of the {n(R.x402Tested)} we tested without paying, {R.x402PayablePct}% returned valid payment terms (price, network, token, recipient). The median price is ${R.x402MedianUsd} per call, almost entirely in USDC on Base ({pct(R.x402Base, R.x402Endpoints)}). <b>The catalogue is very concentrated:</b> a single host publishes {n(R.x402TopHostEndpoints)} endpoints, {pct(R.x402TopHostEndpoints, R.x402Endpoints)} of the total.</li>
        <li><b>AI agents got cheaper to start.</b> Among {n(R.agents)} AI agents, the median entry price fell to ${R.medianEntryUsd} a month (${R.medianEntryUsdNov} in November) and {pct(R.agentsFree, R.agents)} offer a free plan.</li>
      </ol>

      <div className="card rs-chart">
        <div className="small muted" style={{ marginBottom: 8 }}>Live-check result of {n(R.tested)} hosted MCP servers · {R.dateLabel}</div>
        <StatusChart />
        <div className="small muted" style={{ marginTop: 8 }}>Source: Electra Index live check. Free to reuse with a link to this page (CC BY 4.0).</div>
      </div>

      <h2>Method</h2>
      <ul className="rs-list">
        <li><b>MCP servers.</b> All published servers of the <a href="https://registry.modelcontextprotocol.io" target="_blank" rel="noopener noreferrer">Official MCP Registry</a> indexed by Electra Index. For each hosted endpoint, our robot <code>ElectraIndexBot</code> sends <code>initialize</code> then <code>tools/list</code>; it never calls a tool and never sends a key. States are those of the last check.</li>
        <li><b>x402 endpoints.</b> Every paid HTTP endpoint in the public x402 catalogue (Bazaar discovery, Coinbase CDP), test networks excluded. Our robot sends one normal request without paying and checks the answer is <i>402 Payment Required</i> with valid payment terms. <b>We do not execute payments</b>: &quot;payable&quot; means the payment terms are valid, not that a payment was settled. Prices are in USD when the token is USDC.</li>
        <li><b>Endpoints, not companies.</b> One provider can publish many endpoints (for example one per token or per city), so endpoint counts are not company counts.</li>
        <li><b>AI agents.</b> Prices read on official pricing pages; entry price = cheapest paid monthly price, yearly plans divided by 12.</li>
      </ul>

      <h2>Use these figures</h2>
      <div className="card rs-cite">
        <p className="small" style={{ margin: "0 0 8px" }}>Free to quote and reuse under <a href="https://creativecommons.org/licenses/by/4.0/" target="_blank" rel="noopener noreferrer">CC BY 4.0</a>, with a link to this page. Suggested citation:</p>
        <pre className="rs-pre">{CITE}</pre>
        <p style={{ margin: "12px 0 0" }}><a className="btn primary" href={R.csv} download>Download the data (CSV)</a> <Link className="btn" href="/press">Press kit</Link></p>
      </div>
      <p className="small muted">Questions, corrections or data requests: <a href="mailto:contact@electraindex.com">contact@electraindex.com</a>. Explore: <Link href="/mcp">MCP Tools</Link> · <Link href="/payments">Agent Payments</Link> · <Link href="/research/state-of-mcp-november-2026">November report</Link>.</p>
    </article>
  );
}
