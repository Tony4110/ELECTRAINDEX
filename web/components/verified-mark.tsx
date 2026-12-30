import { db } from "@/lib/db";

/** "Electra Verified" mark on an agent or app page: listed (4 checks) + our badge on its own website, re-checked monthly. */
export async function VerifiedMark({ type, slug, lang = "en" }: { type: "agent" | "app"; slug: string; lang?: string }) {
  const c = db();
  if (!c) return null;
  const { data } = await c.rpc("verified_is_active", { p_type: type, p_slug: slug });
  if (data !== true) return null;
  const fr = lang === "fr";
  return (
    <a href="/verified" className="badge pos" style={{ textDecoration: "none", marginTop: 6, display: "inline-block" }}
       title={fr ? "Listé selon nos 4 critères, badge affiché sur son site, revérifié chaque mois" : "Listed on our 4 checks, badge shown on its own website, re-checked every month"}>
      ✓ Electra Verified
    </a>
  );
}
