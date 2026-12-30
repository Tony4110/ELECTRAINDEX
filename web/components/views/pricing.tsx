import Link from "next/link";
import type { ReactNode } from "react";
import { x402Config } from "@/lib/mcp/x402";
import { lhref, type Lang } from "@/lib/i18n";


export const PRICING_META = {
  en: {
    title: "Pricing — Electra Index for developers, publishers and sponsors",
    description: "Free index, alerts and MCP server. Electra Verified, free while our badge is shown, and Monitoring Pro (founding offer: $29.99 a year). Sponsored placements that never change a ranking.",
  },
  fr: {
    title: "Tarifs — Electra Index pour les développeurs, les éditeurs et les sponsors",
    description: "Index, alertes et serveur MCP gratuits. Electra Verified, gratuit tant que notre badge est affiché, et Monitoring Pro (offre fondateur : 29,99 $ par an). Des emplacements sponsorisés qui ne changent jamais un classement.",
  },
};

/** Pricing page. Prices and links are the same in every language; only the text changes. */
export function PricingView({ lang = "en" }: { lang?: Lang }) {
  const fr = lang === "fr";
  const T = (en: ReactNode, frText: ReactNode) => (fr ? frText : en);
  const L = (p: string) => lhref(lang, p);
  const x402On = !!x402Config();
  const spotlightUrl = (process.env.NEXT_PUBLIC_STRIPE_SPOTLIGHT_URL ?? "") && (process.env.MCP_API_SECRET ?? "") ? process.env.NEXT_PUBLIC_STRIPE_SPOTLIGHT_URL : "";
  const lifetimeOn = !!((process.env.NEXT_PUBLIC_STRIPE_MONITOR_ANNUAL_URL || process.env.NEXT_PUBLIC_STRIPE_MONITOR_LIFETIME_URL) ?? "") && !!(process.env.MCP_API_SECRET ?? "");
  return (
    <>
      <div className="eyebrow">{T("Pricing", "Tarifs")}</div>
      <h1>{T("Simple pricing. Rankings are never for sale.", "Des tarifs simples. Les classements ne sont jamais à vendre.")}</h1>
      <p className="lede">{T("The index is free for everyone. You only pay for extra data or extra visibility, and neither ever changes a score or a rank.",
        "L'index est gratuit pour tout le monde. Vous ne payez que pour des données en plus ou de la visibilité en plus, et ni l'un ni l'autre ne change jamais un score ou un classement.")}</p>

      <div className="grid cols-2 pricing-grid" style={{ marginTop: 28 }}>
        <div className="card price-card">
          <div className="card-body">
            <p className="price-for">{T("For everyone", "Pour tous")}</p>
            <p className="price-name">{T("Free", "Gratuit")}</p>
            <p className="price-amount">{T("$0", "0 $")}</p>
            <ul className="price-list">
              <li>{T("The full index: over 450 AI agents, 95,000 MCP servers, AI apps and AI gateways, verified prices", "L'index complet : plus de 450 agents IA, 95 000 serveurs MCP, des apps et des AI gateways, des prix vérifiés")}</li>
              <li>{T("Alerts by email when a tool or agent changes", "Des alertes par e-mail quand un outil ou un agent change")}</li>
              <li>{T(<>The <Link href="/mcp-server">Electra Index MCP server</Link>: search, server facts, use-case rankings, agent prices</>,
                <>Le <Link href="/mcp-server">serveur MCP d&apos;Electra Index</Link> : recherche, informations sur les serveurs, classements par usage, prix des agents</>)}</li>
              <li>{T(<>Weekly <Link href="/pulse">MCP &amp; Agent Pulse</Link></>, <>Le <Link href="/pulse">MCP &amp; Agent Pulse</Link> chaque semaine</>)}</li>
            </ul>
            <div className="program-box">
              <p className="program-title">{T("Electra Verified · free while our badge is shown", "Electra Verified · gratuit tant que notre badge est affiché")}</p>
              <ul className="price-list" style={{ flex: "none" }}>
                <li>{T("AI agents and apps: the Verified mark, re-checked every month, and a free monthly market report", "Agents et apps IA : la marque Verified, revérifiée chaque mois, et un rapport de marché mensuel gratuit")}</li>
                <li>{T("Hosted MCP servers: tested every 12 hours, an email when they stop answering", "Serveurs MCP hébergés : testés toutes les 12 heures, un e-mail en cas de panne")}</li>
                <li>{T("Badge with live status and 30-day availability (MCP)", "Badge avec statut en direct et disponibilité sur 30 jours (MCP)")}</li>
                <li>{T("No fees, no ranking advantage, no paid positions", "Aucun frais, aucun avantage au classement, aucune position payante")}</li>
              </ul>
              <p className="small" style={{ margin: "6px 0 0" }}>{T(
                <>Add your badge to your site or README, then <Link href="/verified#start">get Verified</Link>. Not listed yet? <Link href={L("/submit")}>List your product</Link>.</>,
                <>Ajoutez votre badge sur votre site ou README, puis <Link href="/verified#start">activez Verified</Link>. Pas encore listé ? <Link href={L("/submit")}>Lister votre produit</Link>.</>)}</p>
            </div>
            <div className="price-foot"><Link href="/mcp-server" className="btn">{T("Connect the MCP server", "Connecter le serveur MCP")}</Link></div>
          </div>
        </div>

        <div className="card price-card featured" id="monitoring">
          <div className="card-body">
            <p className="price-for">{T("For publishers", "Pour les éditeurs")}</p>
            <p className="price-name">Monitoring Pro</p>
            {lifetimeOn ? (
              <>
                <p style={{ margin: 0 }}><span className="offer-tag" style={{ margin: 0 }}>{T("Exclusive launch offer", "Offre de lancement exclusive")}</span></p>
                <p className="price-amount">{T("$29.99", "29,99 $")} <span className="small muted">{T("a year, founding price", "par an, prix fondateur")}</span></p>
                <p className="offer-instead" style={{ margin: 0 }}>{T("Instead of", "Au lieu de")} <span className="offer-strike">{T("$9.99/month", "9,99 $/mois")}</span> (<span className="offer-strike">{T("$120 a year", "120 $ par an")}</span>)</p>
              </>
            ) : <p className="price-amount">{T("$9.99", "9,99 $")} <span className="small muted">{T("per month", "par mois")}</span></p>}
            <ul className="price-list">
              <li>{T(<>Your hosted MCP server checked <b>every 30 minutes</b></>, <>Votre serveur MCP hébergé vérifié <b>toutes les 30 minutes</b></>)}</li>
              <li>{T(<>Email <b>within the hour</b> when it stops answering, and when it is back</>, <>Un e-mail <b>dans l&apos;heure</b> quand il ne répond plus, et quand il revient</>)}</li>
              <li>{T("Private 90-day report: answer rate, outages, every check", "Un rapport privé sur 90 jours : taux de réponse, pannes, chaque vérification")}</li>
              <li>{T("Status badge for your README or website, with your answer rate", "Un badge de statut pour votre README ou votre site, avec votre taux de réponse")}</li>
            </ul>
            <div className="price-foot">
            {lifetimeOn ? <a href={(process.env.NEXT_PUBLIC_STRIPE_MONITOR_ANNUAL_URL || process.env.NEXT_PUBLIC_STRIPE_MONITOR_LIFETIME_URL)} className="btn primary" rel="noopener">{T("Get it for $29.99 a year", "En profiter pour 29,99 $ par an")}</a> : <Link href={`${L("/monitor")}#start`} className="btn primary">{T("Monitor my server", "Surveiller mon serveur")}</Link>}
            <p className="small muted" style={{ marginBottom: 0 }}>{T(<>For people who <b>publish</b> a hosted MCP server.</>, <>Pour ceux qui <b>publient</b> un serveur MCP hébergé.</>)}{lifetimeOn
              ? T(<> Pay by card, enter your server address at checkout, cancel anytime. <Link href={L("/monitor")}>Details</Link></>, <> Paiement par carte, vous indiquez l&apos;adresse de votre serveur au paiement, résiliable à tout moment. <Link href={L("/monitor")}>Détails</Link></>)
              : T(" Cancel anytime.", " Résiliable à tout moment.")}</p>
            <p className="small" style={{ marginBottom: 0 }}>{T(<><b>Free alternative:</b> <Link href="/verified">Electra Verified</Link>, a test every 12 hours and outage emails while our badge is on your site or README.</>,
              <><b>Alternative gratuite :</b> <Link href="/verified">Electra Verified</Link>, un test toutes les 12 heures et des alertes e-mail tant que notre badge est sur votre site ou votre README.</>)}</p>
            </div>
          </div>
        </div>
      </div>

      <div className="card" style={{ marginTop: 24 }}>
        <div className="card-body" style={{ display: "flex", gap: 16, alignItems: "center", flexWrap: "wrap", justifyContent: "space-between" }}>
          <div>
            <b>{T("Not listed yet?", "Pas encore listé ?")}</b>{" "}
            <span className="muted">{T("Review: free, answer by email within 24 hours. The same criteria for everyone, and the badge and Electra Verified come with every listing.",
              "Examen : gratuit, réponse par e-mail sous 24 heures. Les mêmes critères pour tous, et le badge et Electra Verified viennent avec chaque listing.")}</span>
          </div>
          <Link href={L("/submit")} className="btn dark">{T("List your product", "Lister votre produit")}</Link>
        </div>
      </div>

      <div className="card" style={{ marginTop: 24 }}>
        <div className="card-body" style={{ display: "flex", gap: 16, alignItems: "center", flexWrap: "wrap", justifyContent: "space-between" }}>
          <span>
            <span className="offer-tag" style={{ marginRight: 10 }}>{T("Launch offer", "Offre de lancement")}</span>
            <b>Launch Spotlight · {T("$14.99", "14,99 $")}</b> <span className="offer-instead">{T("instead of", "au lieu de")} <span className="offer-strike">{T("$69.99", "69,99 $")}</span></span>
            <span className="small" style={{ display: "block", marginTop: 4 }}>{T("60 days of Sponsored visibility for your agent or MCP server on the pages where people compare. No subscription. No click? The next 60 days are free.",
              "60 jours de visibilité sponsorisée pour votre agent ou votre serveur MCP, sur les pages où les gens comparent. Sans abonnement. Aucun clic ? Les 60 jours suivants sont offerts.")}</span>
          </span>
          <span style={{ display: "flex", gap: 10, flexWrap: "wrap" }}>
            {spotlightUrl ? <a href={spotlightUrl} className="btn primary" rel="noopener">{T("Get it for $14.99", "En profiter pour 14,99 $")}</a> : null}
            <Link href={L("/spotlight")} className="btn">{T("Details", "Détails")}</Link>
          </span>
        </div>
      </div>

      <div className="card faq" style={{ marginTop: 24 }}>
        <div className="card-head"><h2>{T("Questions", "Questions fréquentes")}</h2></div>
        <div className="card-body">
          {fr ? <>
            <details><summary>Où trouver ma clé développeur ?</summary><p>Dans l&apos;e-mail envoyé juste après votre achat, depuis alerts@electraindex.com (pensez à vérifier vos spams). La clé commence par <code>ei_</code> et ne s&apos;affiche qu&apos;une fois : gardez-la secrète, comme un mot de passe.</p></details>
            <details><summary>Où saisir la clé ?</summary><p>Dans votre client MCP, avec l&apos;en-tête <code>Authorization: Bearer ei_…</code>. La marche à suivre pour Claude Code, Cursor, VS Code et les autres : <Link href="/mcp-server#setup">configuration</Link>.</p></details>
            <details><summary>J&apos;ai perdu ma clé ou utilisé tous mes appels.</summary><p>Écrivez à contact@electraindex.com depuis l&apos;adresse utilisée pour l&apos;achat. Nous pouvons vous envoyer une nouvelle clé pour les appels qu&apos;il vous reste.</p></details>
            <details><summary>Quelle différence entre Electra Verified et Monitoring Pro ?</summary><p>Les deux surveillent votre serveur MCP hébergé. <Link href="/verified">Electra Verified</Link> est gratuit tant que notre badge est sur votre site ou README : un test toutes les 12 heures et un e-mail en cas de panne. <Link href={L("/monitor")}>Monitoring Pro</Link> teste toutes les 30 minutes, vous écrit dans l&apos;heure et ajoute un rapport privé sur 90 jours. Aucun des deux ne change votre score.</p></details>
            <details><summary>Puis-je payer pour être mieux classé ?</summary><p>Non. Nous vendons l&apos;accès aux données, leur historique et leur surveillance, ainsi que des emplacements sponsorisés clairement signalés. Nous ne vendons jamais un score, un classement ni la suppression d&apos;une information. <Link href="/sources#what-we-sell">Ce que nous vendons</Link></p></details>
          </> : <>
            <details><summary>Where do I find my developer key?</summary><p>In the email sent right after your purchase, from alerts@electraindex.com (check your spam folder). The key starts with <code>ei_</code> and is shown only once: keep it private, like a password.</p></details>
            <details><summary>Where do I enter the key?</summary><p>In your MCP client, as the header <code>Authorization: Bearer ei_…</code>. Step-by-step for Claude Code, Cursor, VS Code and others: <Link href="/mcp-server#setup">setup</Link>.</p></details>
            <details><summary>I lost my key or used all my calls.</summary><p>Write to contact@electraindex.com from the email you used to buy. We can send a new key for the calls you have left.</p></details>
            <details><summary>What is the difference between Electra Verified and Monitoring Pro?</summary><p>Both watch your hosted MCP server. <Link href="/verified">Electra Verified</Link> is free while our badge is on your site or README: a test every 12 hours and an email when it stops answering. <Link href="/monitor">Monitoring Pro</Link> tests every 30 minutes, emails you within the hour and adds a private 90-day report. Neither changes your score.</p></details>
            <details><summary>Can I pay to rank higher?</summary><p>No. We sell access to data, its history and its monitoring, and clearly labelled sponsored placements. We never sell a score, a rank or the removal of a fact. <Link href="/sources#what-we-sell">What we sell</Link></p></details>
          </>}
        </div>
      </div>
    </>
  );
}
