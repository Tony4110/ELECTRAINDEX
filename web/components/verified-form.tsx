"use client";
import { useActionState } from "react";
import { requestVerified, type VerifiedState } from "@/app/actions/verified";

const MSG: Record<string, string> = {
  already: "This product is already Electra Verified, or its request is being checked.",
  not_found: "We could not find this product on Electra Index. Use its page (electraindex.com/agents/…, /apps/… or /mcp/…) or its website. Not listed yet? Submit it first: electraindex.com/submit",
  not_hosted: "This MCP server runs locally, so we cannot test it live: Electra Verified for local servers is coming.",
  not_owner_page: "The badge page must be on your own website (same domain as your product) or, for an MCP server, its GitHub repository.",
  invalid_email: "Please enter a valid email address.",
  invalid_url: "Please enter the full address of the page that shows the badge (https://…).",
  rate_limited: "Too many requests right now. Please try again tomorrow.",
  error: "Something went wrong. Please try again later.",
};

export function VerifiedForm({ server = "" }: { server?: string }) {
  const [state, action, pending] = useActionState<VerifiedState, FormData>(requestVerified, { status: "idle" });
  if (state.status === "confirm_sent") return (
    <p className="report-ok">Check your inbox: press the button in our email to confirm. We then look for the badge{state.name ? ` of ${state.name}` : ""} on your page, usually within 15 minutes.</p>
  );
  return (
    <form action={action} className="follow-form">
      <label className="hp" aria-hidden="true">Website<input name="website" tabIndex={-1} autoComplete="off" /></label>
      <label className="small" htmlFor="v-server">Your product on Electra Index</label>
      <input id="v-server" name="server" defaultValue={server} required maxLength={300} placeholder="https://electraindex.com/agents/your-agent, /apps/your-app or /mcp/your-server" />
      <label className="small" htmlFor="v-page" style={{ marginTop: 10, display: "block" }}>The page that shows the badge</label>
      <input id="v-page" name="page" type="url" required maxLength={500} placeholder="https://your-product.com (the page with the badge)" />
      <label className="small" htmlFor="v-email" style={{ marginTop: 10, display: "block" }}>Your email (to confirm, and for alerts)</label>
      <div className="follow-row">
        <input id="v-email" name="email" type="email" required maxLength={200} placeholder="you@company.com" autoComplete="email" />
        <button type="submit" className="btn primary" disabled={pending}>{pending ? "Sending…" : "Get Verified →"}</button>
      </div>
      {state.status !== "idle" ? <p className="form-error" role="alert">{MSG[state.status] ?? MSG.error}</p> : null}
      <p className="small muted" style={{ marginBottom: 0 }}>Free. Your email is never published or shared. <a href="/privacy">Privacy</a></p>
    </form>
  );
}
