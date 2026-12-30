import Link from "next/link";
import { redirect } from "next/navigation";
import { db, getThemes } from "@/lib/db";
import { SetupNotice } from "@/components/ui";
import { dict, isLang, lhref, themeName, type Lang } from "@/lib/i18n";

export type SubmitSP = Promise<{ ok?: string; error?: string; code?: string }>;
const LS = {
  en: { h: "Before you submit: our 4 checks, shown on your website", items: ["Live product, usable or buyable today", "Publisher: company or person, with its country", "Public prices, or a clear free plan", "Privacy policy linked"], never: "Never listed: watermark or logo removers, uncensored models, names copied from another brand's model.", more: "Listing standard" },
  fr: { h: "Avant de soumettre : nos 4 critères, visibles sur votre site", items: ["Produit en ligne, utilisable ou achetable aujourd'hui", "Éditeur : société ou personne, avec son pays", "Prix publics, ou une offre gratuite claire", "Politique de confidentialité en lien"], never: "Jamais listés : retrait de filigranes ou de logos, modèles « uncensored », noms copiés d'un modèle d'une autre marque.", more: "Notre standard" },
};
// Paid express review retired on 30 Dec 2026: every request is read by our robot and answered within 24 hours, free.
const VB = {
  en: { title: "Get more from your listing: Electra Verified, free", intro: "Display our badge on your own website and receive extra verification and insights, for as long as it stays there:",
        items: [["AI agents and AI apps: ", "the Electra Verified mark on your page and badge, plus a free monthly competitive report (your price against your theme, new competitors, their price changes, visitors we sent you)."],
                ["Hosted MCP servers: ", "live tests every 12 hours, an email when your server stops answering, and its 30-day availability on your badge."]],
        rule: "No fees. No ranking advantage. No paid positions. Every product is ranked on the same public criteria, with or without the badge.", more: "How Electra Verified works" },
  fr: { title: "Tirez davantage de votre fiche : Electra Verified, gratuit", intro: "Affichez notre badge sur votre propre site et bénéficiez de vérifications et d'informations supplémentaires, tant qu'il y reste :",
        items: [["Agents et apps IA : ", "la marque Electra Verified sur votre page et votre badge, et un rapport mensuel gratuit de positionnement (votre prix face à votre thème, nouveaux concurrents, leurs changements de prix, visiteurs envoyés)."],
                ["Serveurs MCP hébergés : ", "tests en direct toutes les 12 heures, un e-mail quand votre serveur ne répond plus, et sa disponibilité sur 30 jours sur votre badge."]],
        rule: "Aucun frais. Aucun avantage au classement. Aucune position payante. Tous les produits sont classés selon les mêmes critères publics, avec ou sans badge.", more: "Comment fonctionne Electra Verified" },
};
const EXPRESS_URL = "";
const XT = {
  en: { title: "How fast should we review it?", std: "Standard review", stdPrice: "Free", stdNote: "within 30 to 60 days", exp: "Express review", expPrice: "$19.99", expNote: "within 48 hours", rule: "Same criteria for everyone. Express buys a faster review, never a listing or a better rank: if your product cannot be listed, you are refunded in full.", okExp: "Payment received: we will review your request within 48 hours and email you the result." },
  fr: { title: "En combien de temps voulez-vous être examiné ?", std: "Examen standard", stdPrice: "Gratuit", stdNote: "sous 30 à 60 jours", exp: "Examen express", expPrice: "19,99 $", expNote: "sous 48 heures", rule: "Les mêmes critères pour tous. L'express achète un examen plus rapide, jamais une inscription ni un meilleur rang : si votre produit ne peut pas être listé, vous êtes intégralement remboursé.", okExp: "Paiement reçu : nous examinons votre demande sous 48 heures et vous envoyons le résultat par e-mail." },
};

async function submit(form: FormData) {
  "use server";
  const s = (k: string) => String(form.get(k) ?? "").trim();
  const lang: Lang = isLang(s("lang")) ? (s("lang") as Lang) : "en";
  const back = lhref(lang, "/submit");
  if (s("company_site")) redirect(`${back}?ok=1`); // honeypot: bots fill it, people never see it
  const url = (v: string) => (v && !/^https?:\/\//i.test(v) ? `https://${v}` : v);
  const row = {
    kind: s("kind") === "tool" ? "tool" : s("kind") === "app" ? "app" : "agent",
    name: s("name"), website: url(s("website")), pricing_url: url(s("pricing_url")) || null,
    theme: s("theme") || null,
    // who is behind it is required (listing criterion 3); kept at the top of the description for the reviewer
    description: [s("publisher") ? `Publisher: ${s("publisher")}` : "", s("description")].filter(Boolean).join(" — ").slice(0, 600) || null, contact_email: s("contact_email"),
    offers_opt_in: form.get("offers_opt_in") === "on",
  };
  const c = db();
  if (!c) redirect(`${back}?error=setup`);
  const express = EXPRESS_URL && form.get("review") === "express";
  const token = express ? crypto.randomUUID() : null;
  const payload: Record<string, unknown> = token ? { ...row, express_token: token } : row;
  const { error } = await c.from("submissions").insert(payload);
  if (error) {
    console.error("submit_insert", error.code, error.message, error.details);
    redirect(`${back}?${new URLSearchParams({ error: "invalid", code: `${error.code ?? ""} ${error.message ?? ""}`.trim().slice(0, 160) })}`);
  }
  if (token) redirect(`${EXPRESS_URL}?${new URLSearchParams({ client_reference_id: token, prefilled_email: row.contact_email })}`);
  redirect(`${back}?ok=1`);
}

export async function SubmitView({ searchParams, lang = "en" }: { searchParams: SubmitSP; lang?: Lang }) {
  if (!db()) return <SetupNotice />;
  const t = dict(lang).submit;
  const sp = await searchParams;
  const themes = await getThemes();

  if (sp.ok) return (
    <>
      <div className="eyebrow">{t.eyebrow}</div>
      <h1>{t.okH1}</h1>
      <p className="lede">{sp.ok === "express" ? (lang === "fr" ? XT.fr : XT.en).okExp : t.okLede}</p>
      <div className="chips" style={{ marginTop: 20 }}><Link href="/new" className="btn primary">{t.okNew}</Link><Link href={lhref(lang, "/")} className="btn">{t.okBack}</Link></div>
    </>
  );

  return (
    <>
      <div className="eyebrow">{t.eyebrow}</div>
      <h1>{t.h1}</h1>
      <p className="lede">{t.lede}</p>
      {(() => { const L = lang === "fr" ? LS.fr : LS.en; return (
        <div className="card" style={{ maxWidth: 860, margin: "12px 0", padding: "10px 14px" }}>
          <p className="small" style={{ margin: 0 }}><b>{L.h}</b></p>
          <p className="small" style={{ margin: "4px 0" }}>{L.items.map((x, i) => <span key={i}>✓ {x}{i < L.items.length - 1 ? " · " : ""}</span>)}</p>
          <p className="small muted" style={{ margin: 0 }}>{L.never} <a href="/listing-standard">{L.more}</a></p>
        </div>); })()}
      <p className="small muted" style={{ maxWidth: 860 }}>{t.mcpNote1} <a href="https://registry.modelcontextprotocol.io" rel="noopener">{t.mcpNote2}</a>{t.mcpNote3}</p>
      {sp.error ? <p className="form-error" role="alert">{sp.error === "setup" ? t.errSetup : t.errInvalid}{sp.code ? <span className="small" style={{ display: "block", marginTop: 4, opacity: .8 }}>Technical detail: {sp.code.slice(0, 160)}</span> : null}</p> : null}
      <form action={submit} className="form card">
        <input type="hidden" name="lang" value={lang} />
        <div className="card-body form-grid">
          <label>{t.what}
            <select name="kind" defaultValue="agent"><option value="agent">{t.kindAgent}</option><option value="tool">{t.kindTool}</option><option value="app">{t.kindApp}</option></select>
          </label>
          <label>{t.name}<input name="name" required minLength={2} maxLength={120} placeholder={t.namePh} /></label>
          <label>{t.website}<input name="website" required maxLength={300} placeholder="https://your-agent.com" inputMode="url" /></label>
          <label>{t.publisher}<input name="publisher" required maxLength={120} placeholder={t.publisherPh} /></label>
          <label>{t.pricing}<input name="pricing_url" maxLength={300} placeholder="https://your-agent.com/pricing" inputMode="url" /></label>
          <label>{t.theme}
            {/* the value stays the English theme name: that is what the database expects */}
            <select name="theme" defaultValue=""><option value="">{t.chooseTheme}</option>{themes.map((x) => <option key={x.theme_slug} value={x.theme}>{themeName(lang, x.theme_slug, x.theme)}</option>)}</select>
          </label>
          <label>{t.email}<input name="contact_email" type="email" required maxLength={200} placeholder="you@company.com" /><span className="small muted">{t.emailNote} <a href="/privacy">{t.privacy}</a></span></label>
          <label className="full">{t.desc}<textarea name="description" maxLength={600} rows={3} placeholder={t.descPh} /></label>
          <p className="full small" style={{ margin: 0 }}><b>{lang === "fr" ? "Gratuit · réponse par e-mail sous 24 heures." : "Free · answer by email within 24 hours."}</b> <span className="muted">{lang === "fr" ? "Les mêmes critères pour tous, personne ne peut payer pour les contourner." : "Same criteria for everyone, no one can pay to skip them."}</span></p>
          {EXPRESS_URL ? (() => { const x = lang === "fr" ? XT.fr : XT.en; return (
            <fieldset className="full review-choice">
              <legend className="program-title">{x.title}</legend>
              <div className="review-opts">
                <label className="review-opt"><input type="radio" name="review" value="standard" defaultChecked /><span className="ro-body"><b>{x.std}</b><span className="ro-price muted">{x.stdPrice}</span><span className="small muted">{x.stdNote}</span></span></label>
                <label className="review-opt express"><input type="radio" name="review" value="express" /><span className="ro-body"><b>⚡ {x.exp}</b><span className="ro-price">{x.expPrice}</span><span className="small">{x.expNote}</span></span></label>
              </div>
              <p className="small muted" style={{ margin: "6px 0 0" }}>{x.rule}</p>
            </fieldset>
          ); })() : null}
          <div className="full program-box">
            {(() => { const V = lang === "fr" ? VB.fr : VB.en; return (<>
              <p className="program-title">{V.title}</p>
              <p className="small" style={{ margin: "0 0 8px" }}>{V.intro}</p>
              <ul className="program-list">{V.items.map(([b, rest]) => <li key={b}><b>{b}</b>{rest}</li>)}</ul>
              <p className="small muted" style={{ margin: "0 0 10px" }}>{V.rule} <a href="/verified">{V.more}</a></p>
            </>); })()}
            <label className="check-line strong-check"><input type="checkbox" name="offers_opt_in" /> {t.optIn}</label>
            <p className="small muted" style={{ margin: "4px 0 0" }}>{t.optional}</p>
          </div>
          <label className="hp" aria-hidden="true">Company site<input name="company_site" tabIndex={-1} autoComplete="off" /></label>
          <div className="full"><button type="submit" className="btn primary">{t.button}</button></div>
        </div>
      </form>
      <p className="note">{t.next}</p>
    </>
  );
}
