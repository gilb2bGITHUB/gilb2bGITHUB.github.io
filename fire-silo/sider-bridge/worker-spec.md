# Sider Bridge — External Worker Spec (NRL-2026-0603-005)

**Purpose:** Operator-controlled external worker that consumes
`sider_bridge_jobs` via the `sider-bridge` edge function and runs the
[Sider AI OpenClaw CLI](https://sider.ai/) on the operator's machine.
The Lovable sandbox cannot install Chrome extensions or run the Sider CLI,
so this worker MUST run outside the sandbox under Master Admin control.

Mirrors the Dark-Web Bridge pattern (NRL-2026-0521-015).

## Authority

- Submitter: Master Admin only (RLS + edge-fn role check)
- Worker auth: pre-shared `SIDER_WORKER_TOKEN` secret (Master Admin sets)
- Edge queue allowlist: only `openclaw ...` and `sider ...` commands are
  accepted; shell metacharacters, `--setup-token`, and `reg_...` registration
  tokens are rejected before storage.
- Sandboxing: jobs stay `queued` indefinitely if no worker is online — no
  silent fallback, no sandbox-initiated outbound to Sider services.

## Endpoint

`POST https://<project>.supabase.co/functions/v1/sider-bridge`

Worker headers:
- `Content-Type: application/json`
- `X-Worker-Token: <SIDER_WORKER_TOKEN>`
- `X-Worker-Id: <stable-worker-id>` (e.g. `sider-worker-mac-01`)
- `apikey: <SUPABASE_ANON_KEY>`

## Worker loop (Node.js example)

```javascript
// sider-worker.js
import { execFile } from "node:child_process";
import { promisify } from "node:util";
const run = promisify(execFile);

const EDGE = "https://<project>.supabase.co/functions/v1/sider-bridge";
const HEADERS = {
  "Content-Type": "application/json",
  "X-Worker-Token": process.env.SIDER_WORKER_TOKEN,
  "X-Worker-Id": process.env.SIDER_WORKER_ID ?? "sider-worker-01",
  "apikey": process.env.SUPABASE_ANON_KEY,
};

async function call(mode, extra = {}) {
  const r = await fetch(EDGE, { method: "POST", headers: HEADERS, body: JSON.stringify({ mode, ...extra }) });
  return r.json();
}

while (true) {
  const { job } = await call("claim");
  if (!job) { await new Promise(r => setTimeout(r, 5000)); continue; }
  try {
    // Operator-side allowlist repeats the edge-function allowlist.
    const allowed = ["openclaw", "sider"];
    const parts = String(job.command).split(/\s+/);
    if (!allowed.includes(parts[0])) throw new Error("command_not_allowlisted");
    if (/[;&|`$<>\\\n\r]/.test(job.command)) throw new Error("shell_metacharacters_forbidden");
    const { stdout, stderr } = await run(parts[0], parts.slice(1), { timeout: 60_000, maxBuffer: job.max_bytes });
    await call("complete", {
      job_id: job.id,
      result_summary: (stdout + "\n" + stderr).slice(0, job.max_bytes),
      result_metadata: { exitCode: 0 },
    });
  } catch (e) {
    await call("fail", { job_id: job.id, error_message: String(e).slice(0, 2000) });
  }
}
```

## Setup checklist

1. **Master Admin** adds the secret `SIDER_WORKER_TOKEN` (high-entropy, e.g.
   `openssl rand -hex 32`) in Lovable Cloud → Secrets.
2. Edge function `sider-bridge` auto-deploys.
3. On the operator host: install Sider's OpenClaw CLI from the Sider AI site
   (https://sider.ai/). Confirm `openclaw --version` works.
4. Set env: `SIDER_WORKER_TOKEN`, `SUPABASE_ANON_KEY`, then run the worker
   script above.
5. From Master Admin Console → "Sider Bridge", submit a test `version` job
   and confirm `completed` status.

## Token rotation note (Sider setup token)

The Sider OpenClaw setup token (`reg_...`) shared in chat history is a
**registration token for Sider's CLI**, not a project secret stored in
Lovable Cloud. Treat it as compromised:

- Revoke it in your Sider account dashboard (Sider has its own token-revocation flow).
- Generate a fresh `reg_...` token in Sider.
- Use the new token only when running `npx -y @sider-ai/chrome-openclaw-sider-cli install --setup-token '<NEW>'` **on your operator host**, never in chat.

## Safety / compliance

- **DO NO HARM** (Prime Directive): worker MUST refuse jobs outside the
  command allowlist.
- Operator may add additional allowlist/blocklist rules per environment.
- Worker only stores `stdout`/`stderr` summaries (≤16 KB).
- All jobs are append-only audit in `sider_bridge_jobs` (RLS Master Admin).
- Additive to Omni-Connectivity Registry; does NOT replace or weaken any
  existing path or guard.

## Non-subtraction guarantees

- No existing table, function, or policy altered.
- Sandbox never gains Sider CLI access — bridge is operator-controlled.
- If the worker is offline, jobs simply stay `queued`. No data loss, no
  degradation of other features.
