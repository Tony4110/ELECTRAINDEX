import type { Metadata } from "next";
import Link from "next/link";

export const metadata: Metadata = {
  title: "Listing standard",
  description: "What a product needs to be listed on Electra Index: a live product, an identified publisher, public prices and a privacy policy. And what we never list.",
  alternates: { canonical: "/listing-standard" },
};

export default function ListingStandard() {
  return (
    <div className="research">
      <div className="eyebrow">Listing standard</div>
      <h1>Every product on Electra Index meets the same four checks</h1>
      <p className="rs-lede">Electra Index is a trust layer: readers and AI agents rely on it to choose tools they will connect to their work and their data. So we check who is behind each product before we list it. Listing is free, the same rules apply to everyone, and no one can pay to skip them.</p>

      <h2>The four checks</h2>
      <ul className="rs-list">
        <li><b>A live product.</b> People can use or buy it today. Waitlists, early access and coming-soon pages wait until launch.</li>
        <li><b>An identified publisher.</b> The website itself shows the company name and its country, or the name of the person behind the product and the country, in the footer, the About page or the terms. A product name, a team name or a nickname is not enough.</li>
        <li><b>Public prices.</b> At least one price with amount and currency, or a clear free plan, on the website. We compare products on facts anyone can check.</li>
        <li><b>A privacy policy.</b> Linked from the website, because these tools handle your prompts, files and accounts.</li>
      </ul>
      <p>MCP servers follow one more rule: our MCP pages are built from the <a href="https://registry.modelcontextprotocol.io" rel="noopener">Official MCP Registry</a>, with live checks. Publish your server there and it appears on Electra Index within a day.</p>

      <h2>What we never list</h2>
      <ul className="rs-list">
        <li>Tools whose feature is removing watermarks, logos or text overlays from other people&apos;s images or videos.</li>
        <li>Services built on AI models with their safety limits removed (&quot;uncensored&quot; or &quot;abliterated&quot; models).</li>
        <li>Products named after another company&apos;s model or brand, which mislead buyers about who makes them.</li>
        <li>Deceptive tools: fake reviews or documents, deepfakes or voice clones of real people, spam.</li>
        <li>Biometric identification: tools that use a person&apos;s face or voice to find out who they are, or to find their profiles across websites and databases. Identity checks where the person takes part themselves are fine.</li>
      </ul>
      <p className="small muted">We may also refuse a biometric identification tool when what it does puts people&apos;s privacy at disproportionate risk. This applies to every product, without exception.</p>

      <h2>How a request is reviewed</h2>
      <p>A robot reads the official website of each request and records what it shows: publisher, country, prices, privacy policy. Clear cases are answered the same day, by email. Anything sensitive is reviewed by a person. If one point is missing, the email says which one: fix it on your website and <Link href="/submit">submit again</Link>, there is no limit.</p>
      <p className="small muted">Electra Index is published by Dreamotion OÜ (Estonia &amp; Switzerland). Questions: <a href="mailto:contact@electraindex.com">contact@electraindex.com</a>.</p>
    </div>
  );
}
