/**
 * Electra Research — frozen, citable snapshots. Numbers come from REPORT_DATA_STORY.sql run on the date below;
 * they are never recomputed on the fly, so a journalist quoting them always finds the same figures.
 */
export const MCP_NOV_2026 = {
  slug: "state-of-mcp-november-2026",
  title: "The State of MCP — November 2026",
  date: "2026-11-11",
  dateLabel: "11 November 2026",
  servers: 53954,
  remote: 36861,
  tested: 35576,
  onlineTools: 20999,
  onlineNoTools: 148,
  auth: 11252,
  noAnswer: 3177,
  tools: 350980,
  medianTools: 7,
  agents: 303,
  agentsPaidPrice: 148,
  agentsFree: 128,
  medianEntryUsd: 25,
  apps: 49,
  tasks: 100,
  csv: "/research/state-of-mcp-2026-11.csv",
};

export const pct = (a: number, b: number) => `${(Math.round((a / b) * 1000) / 10).toLocaleString("en-US")}%`;
export const n = (x: number) => x.toLocaleString("en-US");

/** December 2026: MCP + agents (REPORT_DATA_STORY.sql, 3 Dec 2026) and x402 agent payments (Electra Finance, 3 Dec 2026). */
export const AGENT_ECONOMY_DEC_2026 = {
  slug: "state-of-the-agent-economy-december-2026",
  title: "The State of the Agent Economy — December 2026",
  date: "2026-12-03",
  dateLabel: "3 December 2026",
  servers: 68980,
  serversNov: 53954,
  remote: 49516,
  tested: 47827,
  onlineTools: 28329,
  auth: 15387,
  noAnswer: 3929,
  tools: 454482,
  medianTools: 7,
  new30: 20903,
  newPrev30: 15504,
  agents: 450,
  agentsPaidPrice: 260,
  agentsFree: 199,
  medianEntryUsd: 21.5,
  medianEntryUsdNov: 25,
  apps: 51,
  x402Endpoints: 94683,
  x402Tested: 85470,
  x402Payable: 83462,
  x402PayablePct: 97.7,
  x402MedianUsd: 0.003,
  x402Base: 94563,
  x402Solana: 113,
  x402Hosts: 3633,
  x402TopHostEndpoints: 46158, // agent-data.centorprat.workers.dev
  csv: "/research/state-of-the-agent-economy-2026-12.csv",
};
