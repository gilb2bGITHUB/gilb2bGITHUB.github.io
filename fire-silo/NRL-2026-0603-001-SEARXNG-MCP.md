# NRL-2026-0603-001 — SearXNG MCP Bridge (Localhost → Ai Swami)

**Date:** 2026-06-03
**Classification:** FIRE_SILO_PERMANENT
**Disposition:** STRICTLY_ADDITIVE_NON_SUBTRACTIVE

## Purpose
Funnels a Creator-managed local SearXNG instance into Ai Swami as an MCP tool
source, so external/managed search infrastructure can supplement (never
replace) existing search providers.

## Components
- `/mcp.json` — MCP server declaration (`searxng-local`) with GET/POST `/search?format=json` shapes.
- `supabase/functions/searxng-search` — master-admin-gated proxy; reads `SEARXNG_URL` (+ optional `SEARXNG_TOKEN`).
- `src/lib/searxng-mcp-bridge.ts` — client bridge exposing `window.__searxngMcpBridge.invoke({ q })`.

## Operator Setup
1. Run SearXNG locally (default port 8888 or your choice).
2. Expose via tunnel:
   - `ngrok http 8888` → copy `https://...ngrok.app`
   - or `cloudflared tunnel --url http://localhost:8888`
3. Set secret `SEARXNG_URL` to that public URL (no trailing slash).
4. Optional: set `SEARXNG_TOKEN` if your SearXNG requires bearer auth.

## Sandbox Constraint
The Lovable sandbox cannot dial `localhost` directly — the edge function
returns `state: "not_configured"` (HTTP 503) until `SEARXNG_URL` is set.
This is by design and never crashes callers.

## Governance
Subordinate to Master Admin, Prime Directives, Protection Doctrine
(NRL-2026-0521-016), Anti-Corruption Guard (NRL-2026-0517-001), Trust &
Epistemic Integrity, Feature Preservation Mandate. Additive, non-subtractive.
