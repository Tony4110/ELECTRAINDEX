import type { MetadataRoute } from "next";
import { SITE } from "@/lib/site";

// Static on purpose (28 Dec 2026): robots.txt used to read the database to list every sitemap.
// When the database was slow or the site was down, robots.txt answered with an error, and Google stops crawling
// a site whose robots.txt fails ("2 files with critical errors" in Search Console). Now it never depends on anything.
// The sitemap index (/sitemap.xml) already lists every child sitemap.
export const dynamic = "force-static";

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [{
      userAgent: "*",
      allow: "/",
      // API routes (badges, JSON, MCP endpoint) and React data requests (?_rsc=) are not pages: they used most of Google's crawl budget
      disallow: ["/api/", "/*?_rsc=", "/search", "/submit?", "/go/", "/monitor/r/", "/monitor?", "/spotlight/r/", "/spotlight?", "/review", "/claim/confirm", "/claim/manage"],
    }],
    // no "host" line: Google ignores it and flags it as a warning in Search Console
    sitemap: `${SITE}/sitemap.xml`,
  };
}
