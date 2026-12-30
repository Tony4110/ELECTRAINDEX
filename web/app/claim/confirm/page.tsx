import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { db } from "@/lib/db";

export const metadata: Metadata = { title: "Confirm your claim", robots: { index: false, follow: false } };
type SP = Promise<{ t?: string; bad?: string }>;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

async function confirm(form: FormData) {
  "use server";
  const t = String(form.get("t") ?? ""); const c = db();
  if (!c || !UUID.test(t)) redirect("/claim/confirm?bad=1");
  const { data } = await c.rpc("claim_confirm", { p_token: t });
  const m = (data as { manage?: string } | null)?.manage;
  redirect(m ? `/claim/manage?t=${m}&welcome=1` : "/claim/confirm?bad=1");
}

/** A button, not a link: mail scanners open links, they never press buttons. */
export default async function ConfirmPage({ searchParams }: { searchParams: SP }) {
  const sp = await searchParams;
  if (sp.bad) return <div style={{ maxWidth: 640 }}><h1>This link is not valid</h1><p className="lede">It may have expired (3 days) or the listing is already claimed. You can ask again on <a href="/claim">electraindex.com/claim</a>.</p></div>;
  return (
    <div style={{ maxWidth: 640 }}>
      <h1>Confirm your claim</h1>
      <p className="lede">Press the button to confirm that you manage this listing on Electra Index.</p>
      <form action={confirm} className="chips" style={{ marginTop: 20 }}>
        <input type="hidden" name="t" value={sp.t ?? ""} />
        <button type="submit" className="btn primary">Confirm</button>
      </form>
    </div>
  );
}
