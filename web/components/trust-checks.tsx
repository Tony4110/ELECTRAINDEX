import Link from "next/link";
import { db } from "@/lib/db";

type TC = { publisher: string | null; country: string | null; prices: number; prices_checked_at: string | null; pricing_url: string | null;
            privacy_url: string | null; listed_since: string | null; verified: boolean; verified_since: string | null; rechecked_at: string | null; claimed: boolean };

const d = (s: string | null, fr: boolean) => s ? new Date(s).toLocaleDateString(fr ? "fr-FR" : "en-GB", { day: "numeric", month: "short", year: "numeric" }) : null;

/** "What Electra checked": the public verification record of an agent or app page. */
export async function TrustChecks({ type, slug, lang = "en" }: { type: "agent" | "app"; slug: string; lang?: string }) {
  const c = db();
  if (!c) return null;
  const { data, error } = await c.rpc("trust_checks", { p_type: type, p_slug: slug });
  if (error || !data) return null;
  const t = data as TC; const fr = lang === "fr";
  const rows: [boolean, string, string][] = [
    [!!t.publisher, fr ? "Éditeur identifié" : "Publisher identified", t.publisher ?? (fr ? "non indiqué" : "not shown")],
    [!!t.country, fr ? "Pays identifié" : "Country identified", t.country ?? (fr ? "non indiqué" : "not shown")],
    [t.prices > 0, fr ? "Prix officiels relevés" : "Official prices read", t.prices > 0 ? `${t.prices} ${fr ? "offre(s)" : "plan(s)"}${t.prices_checked_at ? ` · ${d(t.prices_checked_at, fr)}` : ""}` : (fr ? "pas de prix relevé" : "no price recorded")],
    [!!t.privacy_url, fr ? "Politique de confidentialité" : "Privacy policy", t.privacy_url ? (fr ? "trouvée" : "found") : (fr ? "non relevée" : "not recorded")],
    [t.verified, "Electra Verified", t.verified ? `${fr ? "badge affiché sur son site" : "badge shown on its website"}${t.rechecked_at ? ` · ${fr ? "revérifié le" : "re-checked"} ${d(t.rechecked_at, fr)}` : t.verified_since ? ` · ${fr ? "depuis le" : "since"} ${d(t.verified_since, fr)}` : ""}` : (fr ? "pas encore" : "not yet")],
    [t.claimed, fr ? "Revendiquée par l'éditeur" : "Claimed by its publisher", t.claimed ? (fr ? "propriétaire confirmé" : "owner confirmed") : (fr ? "pas encore" : "not yet")],
  ];
  return (
    <div className="card" style={{ marginTop: 20 }}>
      <div className="card-head"><h2>{fr ? "Ce qu'Electra a vérifié" : "What Electra checked"}</h2>
        <span className="small muted">{fr ? "Mêmes critères pour tous · " : "Same criteria for everyone · "}<a href="/listing-standard">{fr ? "notre standard" : "listing standard"}</a></span></div>
      <div className="card-body">
        <ul style={{ listStyle: "none", padding: 0, margin: 0, display: "grid", gap: 6 }}>
          {rows.map(([ok, label, val]) => (
            <li key={label} className="small"><span style={{ display: "inline-block", width: 20, color: ok ? "#16753A" : "var(--muted, #8A8F8C)", fontWeight: 700 }}>{ok ? "✓" : "–"}</span><b>{label}</b> <span className="muted">· {val}</span></li>
          ))}
        </ul>
        {(!t.claimed || !t.verified) && (
          <p className="small" style={{ margin: "12px 0 0" }}>
            {fr ? "Vous êtes l'éditeur ? " : "Are you the publisher? "}
            {!t.claimed && <Link href={`/claim?product=${type}/${slug}`}>{fr ? "Revendiquez cette fiche" : "Claim this listing"}</Link>}
            {!t.claimed && !t.verified ? " · " : ""}
            {!t.verified && <Link href={`/verified?server=${slug}`}>{fr ? "Devenez Electra Verified (gratuit)" : "Get Electra Verified (free)"}</Link>}
          </p>
        )}
      </div>
    </div>
  );
}
