import type { Metadata } from "next";
import Link from "next/link";
import { VerifiedForm } from "@/components/verified-form";

export const metadata: Metadata = {
  title: "Electra Verified: the free trust mark for AI agents, AI apps and MCP servers",
  description: "Listed on Electra Index and showing our badge on your own website? Your product becomes Electra Verified, free: the mark on your page and badge, re-checked every month. Hosted MCP servers are also tested every 12 hours. Never changes a score or a ranking.",
  alternates: { canonical: "/verified" },
};
export const dynamic = "force-dynamic";

export default async function VerifiedPage({ searchParams }: { searchParams: Promise<{ server?: string }> }) {
  const sp = await searchParams;
  return (
    <div style={{ maxWidth: 860 }}>
      <div className="eyebrow">For publishers of AI agents, AI apps and MCP servers · free</div>
      <h1>Electra Verified</h1>
      <p className="lede">Your product passed the four checks of our <Link href="/listing-standard">listing standard</Link>. Show our badge on your own website and it becomes Electra Verified: verified, and re-verified, by an independent index. Free, as long as the badge is there.</p>

      <div className="card" style={{ marginTop: 24 }}>
        <div className="card-head"><h2>What Verified gives you</h2></div>
        <div className="card-body table-wrap">
          <table className="table">
            <thead><tr><th></th><th>AI agents and AI apps</th><th>Hosted MCP servers</th></tr></thead>
            <tbody>
              <tr><td>Price</td><td colSpan={2}><b>Free, while our badge is shown on your website</b></td></tr>
              <tr><td>The mark</td><td colSpan={2}>&quot;Electra Verified&quot; on your Electra Index page and on your badge</td></tr>
              <tr><td>Monthly report</td><td><b>Free competitive report</b> on the 1st: your price against your theme, new competitors, their price changes, visitors we sent you</td><td>Live status and 30-day availability on your badge</td></tr>
              <tr><td>Re-verification</td><td>Every month we re-read your website: publisher, country, prices, privacy policy</td><td>Live tests every 12 hours, a failure confirmed 30 minutes later</td></tr>
              <tr><td>Emails</td><td>A warning, and 14 days to fix, if something we check disappears</td><td>An email when the server stops answering and when it is back</td></tr>
              <tr><td>Score and ranking</td><td colSpan={2}>Identical for everyone. Verified adds checks, never points. <Link href="/sources">How we measure</Link></td></tr>
            </tbody>
          </table>
          <p className="small muted" style={{ marginBottom: 0 }}>Need MCP checks every 30 minutes and a private 90-day report? <Link href="/monitor">Monitoring Pro</Link>.</p>
        </div>
      </div>

      <div className="card follow-box" style={{ marginTop: 24 }} id="start">
        <div className="card-head"><h2>Get Verified in one minute</h2></div>
        <div className="card-body">
          <ol className="steps-mini">
            <li><b>Add the badge</b> to your website (footer is fine). Copy it from the <b>Share</b> box of your page on Electra Index, or from your &quot;is listed&quot; email.</li>
            <li><b>Tell us</b> your product, the page that shows the badge, and your email.</li>
            <li><b>Confirm</b> with the button in our email. We find the badge, usually within 15 minutes, and Verified starts.</li>
          </ol>
          <VerifiedForm server={sp.server ?? ""} />
          <p className="small muted" style={{ marginTop: 10, marginBottom: 0 }}>Not listed yet? <Link href="/submit">Submit your product</Link> first: answer within 24 hours.</p>
        </div>
      </div>

      <div className="card" style={{ marginTop: 24 }}>
        <div className="card-head"><h2>Questions</h2></div>
        <div className="card-body faq">
          <details><summary>How do you check the badge?</summary><p>Our robot reads the page you gave us once a week and looks for a link or image pointing to your page on Electra Index. The page must be on your own website (same domain as your product) or, for an MCP server, its GitHub repository.</p></details>
          <details><summary>What if I remove the badge?</summary><p>We email you and keep Verified for 7 more days. After that Verified stops. Your listing, your page and your score do not change.</p></details>
          <details><summary>What does the monthly check look at?</summary><p>The same four points as our listing standard: a working product, the publisher and its country, public prices, a privacy policy. If one disappears, we tell you first and you have 14 days to fix it before Verified pauses.</p></details>
          <details><summary>Does Verified improve my rank?</summary><p>No. Rankings are never for sale and never given: Verified adds checks, not points. It tells your visitors that an independent index checked who you are, and keeps checking.</p></details>
          <details><summary>Is the badge link good for SEO?</summary><p>The badge link is marked nofollow: it is a proof of independent verification, not a backlink exchange.</p></details>
        </div>
      </div>
    </div>
  );
}
