import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { db } from "@/lib/db";

export const metadata: Metadata = { title: "Review a correction", robots: { index: false, follow: false } };
type SP = Promise<{ t?: string; msg?: string }>;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
type Info = { name: string; page: string; field: string; old: string | null; new: string; status: string; by: string; method: string };

async function decide(form: FormData) {
  "use server";
  const t = String(form.get("t") ?? ""); const c = db();
  if (!c || !UUID.test(t)) redirect("/review/edit?msg=Invalid%20link.");
  const { data, error } = await c.rpc("claim_edit_decide", { p_token: t, p_approve: form.get("a") === "approve" });
  redirect(`/review/edit?t=${t}&msg=${encodeURIComponent(error ? "Error: " + error.message : String((data as { message?: string } | null)?.message ?? "Done."))}`);
}

export default async function EditReview({ searchParams }: { searchParams: SP }) {
  const sp = await searchParams; const t = sp.t ?? ""; const c = db();
  const x = c && UUID.test(t) ? ((await c.rpc("claim_edit_get", { p_token: t })).data as Info | null) : null;
  return (
    <div style={{ maxWidth: 720 }}>
      <h1>Publisher correction</h1>
      {sp.msg && <p className="lede"><b>{sp.msg}</b></p>}
      {!x ? <p className="lede">This link is not valid.</p> : (
        <>
          <p className="lede"><b>{x.name}</b> · <a href={x.page} target="_blank" rel="noopener">{x.page}</a></p>
          <p className="small muted">Field: {x.field.replace(/_/g, " ")} · by {x.by} ({x.method === "domain_email" ? "email on the product domain" : "Electra Verified email"}) · status: {x.status}</p>
          <p className="small"><b>Now:</b> {x.old ?? "—"}</p>
          <p className="small"><b>Proposed:</b> {x.new}</p>
          {x.status === "pending" && (
            <form action={decide} className="chips" style={{ marginTop: 16 }}>
              <input type="hidden" name="t" value={t} />
              <button type="submit" name="a" value="approve" className="btn primary">Publish</button>
              <button type="submit" name="a" value="reject" className="btn">Reject</button>
            </form>
          )}
        </>
      )}
    </div>
  );
}
