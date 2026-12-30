import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { db } from "@/lib/db";

export const metadata: Metadata = { title: "Manage your listing", robots: { index: false, follow: false } };
export const dynamic = "force-dynamic";
type SP = Promise<{ t?: string; welcome?: string; s?: string }>;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
type Info = { name: string; type: string; slug: string; page: string; short_description: string | null; pricing_url: string | null; privacy_url: string | null; docs_url: string | null; pending: { field: string; value: string }[] };

const FIELDS: [keyof Info & string, string, string][] = [
  ["short_description", "Description (one or two neutral sentences, 20 to 300 characters)", "What it does, for whom."],
  ["pricing_url", "Official pricing page", "https://your-product.com/pricing"],
  ["privacy_url", "Privacy policy", "https://your-product.com/privacy"],
  ["docs_url", "Documentation", "https://docs.your-product.com"],
];
const MSG: Record<string, string> = {
  proposed: "Thank you: your correction will be reviewed against your official website, usually within a day. You will get an email.",
  same: "This is already what your page shows.", empty: "Please fill in the field.", length: "The description must be 20 to 300 characters.",
  url: "Please enter a full https:// address.", rate_limited: "Too many corrections today. Please try again tomorrow.", invalid: "This link is not valid.",
};

async function propose(form: FormData) {
  "use server";
  const t = String(form.get("t") ?? ""); const c = db();
  if (!c || !UUID.test(t)) redirect("/claim");
  const { data } = await c.rpc("claim_propose", { p_manage: t, p_field: String(form.get("field") ?? ""), p_value: String(form.get("value") ?? "").slice(0, 400) });
  redirect(`/claim/manage?t=${t}&s=${(data as { status?: string } | null)?.status ?? "invalid"}`);
}

export default async function ManagePage({ searchParams }: { searchParams: SP }) {
  const sp = await searchParams; const t = sp.t ?? ""; const c = db();
  const info = c && UUID.test(t) ? ((await c.rpc("claim_get", { p_manage: t })).data as Info | null) : null;
  if (!info) return <div style={{ maxWidth: 640 }}><h1>Manage your listing</h1><p className="lede">This link is not valid. Use the private link from your confirmation email, or claim your listing again on <a href="/claim">electraindex.com/claim</a>.</p></div>;
  return (
    <div style={{ maxWidth: 760 }}>
      <div className="eyebrow">Claimed by its publisher</div>
      <h1>{info.name}</h1>
      {sp.welcome && <p className="lede"><b>Your claim is confirmed.</b> Keep this page private: its link is your key.</p>}
      {sp.s && <p className="lede"><b>{MSG[sp.s] ?? "Done."}</b></p>}
      <p className="small">Public page: <a href={info.page}>{info.page}</a>. Prices, scores and live tests are measured by our robots and cannot be edited here.</p>
      {FIELDS.map(([f, label, ph]) => {
        const pending = info.pending.find((p) => p.field === f);
        return (
          <form key={f} action={propose} className="card" style={{ marginTop: 14 }}>
            <div className="card-body">
              <input type="hidden" name="t" value={t} /><input type="hidden" name="field" value={f} />
              <label className="small"><b>{label}</b></label>
              <p className="small muted" style={{ margin: "4px 0" }}>Now: {String(info[f] ?? "—")}</p>
              {pending && <p className="small" style={{ margin: "4px 0" }}>Waiting for review: {pending.value}</p>}
              <div className="follow-row">
                {f === "short_description"
                  ? <textarea name="value" maxLength={300} rows={2} placeholder={ph} style={{ flex: 1 }} />
                  : <input name="value" type="url" maxLength={300} placeholder={ph} />}
                <button type="submit" className="btn">Propose</button>
              </div>
            </div>
          </form>
        );
      })}
      <p className="small muted" style={{ marginTop: 16 }}>Not Electra Verified yet? <a href={`/verified?server=${info.slug}`}>Show our badge and get the Verified mark and a free monthly market report</a>.</p>
    </div>
  );
}
