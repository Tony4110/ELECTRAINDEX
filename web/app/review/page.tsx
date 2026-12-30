import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { db } from "@/lib/db";

export const metadata: Metadata = { title: "Review a listing request", robots: { index: false, follow: false } };
type SP = Promise<{ t?: string; msg?: string }>;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
type Info = { name: string; website: string; status: string; reason: string | null; proposal: string | null; summary: string | null; publisher: string | null; country: string | null; kind: string | null; done: string | null };

const ACTIONS: [string, string][] = [
  ["list", "List it"], ["ask_publisher", "Ask for publisher + country"], ["ask_prices", "Ask for public prices"],
  ["ask_privacy", "Ask for a privacy policy"], ["not_launched", "Not launched yet"], ["out_of_scope", "Out of scope"],
  ["refuse", "Refuse (trust rules)"], ["ignore", "Close without email"],
];

async function decide(form: FormData) {
  "use server";
  const t = String(form.get("t") ?? ""); const a = String(form.get("a") ?? ""); const reason = String(form.get("reason") ?? "").slice(0, 200);
  const c = db();
  if (!c || !UUID.test(t)) redirect("/review?msg=" + encodeURIComponent("Invalid link."));
  const { data, error } = await c.rpc("auto_review_human", { p_token: t, p_action: a, p_reason: reason || null });
  const msg = error ? "Error: " + error.message : String((data as { message?: string } | null)?.message ?? "Done.");
  redirect(`/review?t=${t}&msg=${encodeURIComponent(msg)}`);
}

/** Buttons, not links: mail scanners open links, they never press buttons. */
export default async function ReviewPage({ searchParams }: { searchParams: SP }) {
  const sp = await searchParams; const t = sp.t ?? "";
  const c = db();
  const info = c && UUID.test(t) ? ((await c.rpc("auto_review_get", { p_token: t })).data as Info | null) : null;
  return (
    <div style={{ maxWidth: 720 }}>
      <h1>Listing request</h1>
      {sp.msg && <p className="lede"><b>{sp.msg}</b></p>}
      {!info ? <p className="lede">This link is not valid.</p> : (
        <>
          <p className="lede"><b>{info.name}</b> · <a href={info.website} rel="noopener nofollow" target="_blank">{info.website}</a></p>
          <p>{info.summary}</p>
          <p className="small muted">Type: {info.kind ?? "?"} · Publisher: {info.publisher ?? "not shown"} · Country: {info.country ?? "not shown"} · Status: {info.status}</p>
          <p className="small">Robot: {info.reason} · Proposal: <b>{info.proposal ?? "-"}</b></p>
          {info.done ? <p className="lede">Decided: {info.done}</p> : info.status !== "new" ? <p className="lede">No longer waiting ({info.status}).</p> : (
            <form action={decide} style={{ marginTop: 16 }}>
              <input type="hidden" name="t" value={t} />
              <label className="small">Refusal reason (only for Refuse, completes &quot;we do not list ...&quot;)<input name="reason" maxLength={200} placeholder="tools that remove logos or watermarks" style={{ width: "100%" }} /></label>
              <div className="chips" style={{ marginTop: 12 }}>
                {ACTIONS.map(([a, label]) => <button key={a} type="submit" name="a" value={a} className={a === info.proposal ? "btn primary" : "btn"}>{label}</button>)}
              </div>
            </form>
          )}
        </>
      )}
    </div>
  );
}
