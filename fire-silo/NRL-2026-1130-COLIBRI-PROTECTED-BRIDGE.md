# NRL-2026-1130 · Protected Colibri bridge and demand-only chat

## Scope
Colibri remains an unverified local expert and stdio MCP reference until measured. Its OpenAI-compatible model service stays on the operator PC at `http://127.0.0.1:8000/v1`. A new optional Python standard-library bridge listens only on `127.0.0.1:8001`; this proxy, not raw Colibri, is the only service the new launcher can forward publicly.

## Security and authorization
- Existing Ai Swami account sign-in/OAuth consent and the `ollama-proxy` Master Admin role check remain authoritative. A local bridge token is a separate shared secret, never an OAuth access token or account role.
- The bridge requires `Authorization: Bearer` for `/v1/models` and `/v1/chat/completions`. `/health` identifies the service and states that authorization is required. All other paths, tools and arbitrary header forwarding are denied.
- The PowerShell launcher starts no tunnel unless the operator supplies a reserved public HTTPS origin and `-ProtectedExposureApproved`. It starts one additional ngrok process without stopping or replacing Ollama or existing tunnels. Public health, anonymous denial and authenticated catalog access must all pass; otherwise only the newly created tunnel child is stopped.
- `COLIBRI_URL` and `COLIBRI_TOKEN` are required cloud secrets after public verification. No token is written to the state file, printed, committed or accepted from chat. The edge route permits only public HTTPS hostnames, refuses redirects, bounds requests/responses and verifies that the requested model appears in the live catalog and answers under the same identity. There is no cloud/Ollama/OpenRouter fallback.

## Demand and memory
Local Chat has no default model catalog or automatic inference. A click loads only the selected PC Ollama, Colibri, Ollama cloud or OpenRouter catalog. Colibri model size remains unknown unless measured; the bridge can report OS available/total MiB in the bounded `X-AiSwami-Headroom` response header. This is advisory telemetry, not an authorization header or model-fit guarantee. Pre-chat RAM ranges reserve runtime/context overhead and high-risk PC choices require confirmation. Ollama PC chat retains `keep_alive: "0"`; no model residence or pull is added.

## Persistent placeholder and runtime compatibility
The Python bridge atomically writes `connection-state.json` under the operator's local Ai Swami data folder. It stores schema/service identity, optional verified public origin, one transaction ID/kind/model/state/timestamps/status/inference flag, and memory headroom. It never stores prompts, answers, request headers or credentials.

- PowerShell 5.1+: `AiSwami-Colibri-Bridge.ps1` wraps inspection, protected bridge startup and explicitly approved forwarding.
- Python 3.10+: `AiSwami-Colibri-Bridge.py` uses only the standard library.
- Node.js 18+ / JavaScript / Copilot CLI: `AiSwami-Colibri-Client.mjs` provides dependency-free catalog and exact-model chat commands using environment variables.
- Browser/React and Playwright: `/local-chat` uses the existing protected function SDK/session path.
- Lovable Cloud: the additive `colibri_catalog` and `colibri_chat` modes share the existing Master Admin gate. No database, RLS or managed auth changes.

## Verification boundary
Protocol fixtures can prove proxy and routing policy, not real Colibri/GPU inference. Actual model answering, Windows process behavior, public forwarding and MCP tool-server operation require the operator PC and live endpoint. The MCP lane remains initialize/tools-list inspection only; this build exposes no `tools/call` route. No frontend publication is implied.
