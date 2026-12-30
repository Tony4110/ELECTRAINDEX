import type { Metadata } from "next";
import Link from "next/link";
import { headers } from "next/headers";
import { redirect } from "next/navigation";
import { db } from "@/lib/db";

export const metadata: Metadata = {
  title: "Claim your listing",
  description: "Publisher of an AI agent or AI app listed on Electra Index? Confirm you manage it with an email on your product's domain, then propose corrections to your page. Free. Never changes a ranking.",
  alternates: { canonical: "/claim" },
};
export const dynamic = "force-dynamic";
type SP = Promise<{ product?: string; s?: string; domain?: string; name?: string }>;

const MSG: Record<string, string> = {
  confirm_sent: "Check your inbox: press the button in our email to confirm. The link is valid for 3 days.",
  already: "This listing is already claimed by its publisher. If that is not you, write to contact@electraindex.com.",
  not_found: "We could not find this product among our listed AI agents and apps. Use its page (electraindex.com/agents/… or /apps/…) or its website. Not listed yet? Submit it first.",
  wrong_domain: "Use an email address on your product's own domain",
  invalid_email: "Please enter a valid email address.",
  rate_limited: "Too many requests today. Please try again tomorrow.",
  error: "Something went wrong. Please try again later.",
};

async function request(form: FormData) {
  "use server";
  if (String(form.get("website") ?? "")) redirect("/claim?s=confirm_sent");   // honeypot
  const c = db();
  if (!c) redirect("/claim?s=error");
  const h = await headers();
  const client = (h.get("x-nf-client-connection-ip") ?? h.get("x-forwarded-for") ?? "").split(",")[0].trim();
  const product = String(form.get("product") ?? "").slice(0, 300);
  const { data, error } = await c.rpc("claim_request", { p_ref: product.includes("/") && !product.includes(".") ? `https://electraindex.com/${product.replace(/^agent\//, "agents/").replace(/^app\//, "apps/")}` : product, p_email: String(form.get("email") ?? "").slice(0, 200), p_client: client || null });
  const d = (data ?? {}) as { status?: string; domain?: string; name?: string };
  const q = new URLSearchParams({ s: error ? "error" : d.status ?? "error", product, ...(d.domain ? { domain: d.domain } : {}), ...(d.name ? { name: d.name } : {}) });
  redirect(`/claim?${q}`);
}

export default async function ClaimPage({ searchParams }: { searchParams: SP }) {
  const sp = await searchParams;
  if (sp.s === "confirm_sent") return (
    <div style={{ maxWidth: 720 }}><h1>Almost done</h1><p className="lede">{MSG.confirm_sent}</p></div>
  );
  return (
    <div style={{ maxWidth: 760 }}>
      <div className="eyebrow">For publishers of AI agents and AI apps · free</div>
      <h1>Claim your listing</h1>
      <p className="lede">Confirm that you manage your product&apos;s page on Electra Index, then propose corrections: description, pricing page, privacy policy, documentation. We check each one against your official website before it goes live, and your page shows &quot;Claimed by its publisher&quot;.</p>
      <div className="card follow-box" style={{ marginTop: 20 }}>
        <div className="card-body">
          <form action={request} className="follow-form">
            <label className="hp" aria-hidden="true">Website<input name="website" tabIndex={-1} autoComplete="off" /></label>
            <label className="small" htmlFor="c-product">Your product on Electra Index</label>
            <input id="c-product" name="product" required maxLength={300} defaultValue={sp.product ?? ""} placeholder="https://electraindex.com/agents/your-agent or your website" />
            <label className="small" htmlFor="c-email" style={{ marginTop: 10, display: "block" }}>Your email, on your product&apos;s domain (e.g. you@your-product.com)</label>
            <div className="follow-row">
              <input id="c-email" name="email" type="email" required maxLength={200} placeholder="you@your-product.com" autoComplete="email" />
              <button type="submit" className="btn primary">Claim →</button>
            </div>
            {sp.s ? <p className="form-error" role="alert">{MSG[sp.s] ?? MSG.error}{sp.s === "wrong_domain" && sp.domain ? ` (${sp.domain}), or the email you used for Electra Verified.` : sp.s === "wrong_domain" ? ", or the email you used for Electra Verified." : ""}</p> : null}
            <p className="small muted" style={{ marginBottom: 0 }}>Free. Claiming never changes a score or a ranking. Your email is never published. <a href="/privacy">Privacy</a></p>
          </form>
        </div>
      </div>
      <div className="card" style={{ marginTop: 20 }}>
        <div className="card-head"><h2>Claimed and Verified: two different marks</h2></div>
        <div className="card-body small">
          <p style={{ marginTop: 0 }}><b>Claimed</b> means the publisher confirmed they manage the page. <b>Electra Verified</b> means our badge is on their website and we re-check their publisher, prices and privacy policy every month. You can have both: <Link href="/verified">get Verified</Link>.</p>
          <p style={{ marginBottom: 0 }}>Facts we measure (prices read on your official page, scores, live tests) are never edited by hand: they come from our robots, the same way for everyone.</p>
        </div>
      </div>
    </div>
  );
}
