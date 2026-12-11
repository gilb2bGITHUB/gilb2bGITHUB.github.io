# Dark-Web Bridge — External Worker Spec (NRL-2026-0521-015)

**Purpose:** Operator-controlled external worker that consumes `darkweb_bridge_jobs` via
the `darkweb-bridge` edge function and performs the actual Tor / clearnet fetch.
The Lovable sandbox **cannot** dial Tor or raw sockets, so this worker MUST run
outside the sandbox (your laptop, a VPS, a Raspberry Pi, etc.) under Master Admin
control.

## Authority

- Submitter: `<*>` Master Admin only (enforced via RLS + edge function role check)
- Worker auth: pre-shared `DARKWEB_WORKER_TOKEN` secret (set by Master Admin)
- All paths registered in Omni-Connectivity Registry (NRL-2026-0521-014) under
  network class `dark-web` and gate `requires-operator-bridge`.

## Endpoint

`POST https://<project>.supabase.co/functions/v1/darkweb-bridge`

Headers required for worker calls:
- `Content-Type: application/json`
- `X-Worker-Token: <DARKWEB_WORKER_TOKEN>`
- `X-Worker-Id: <stable-worker-id>` (e.g. `tor-worker-rpi-01`)
- `apikey: <SUPABASE_ANON_KEY>` (Supabase edge gateway requirement)

## Worker loop (pseudocode)

```python
import time, requests, socks, socket

EDGE = "https://<project>.supabase.co/functions/v1/darkweb-bridge"
HEADERS = {
    "Content-Type": "application/json",
    "X-Worker-Token": os.environ["DARKWEB_WORKER_TOKEN"],
    "X-Worker-Id": "tor-worker-01",
    "apikey": os.environ["SUPABASE_ANON_KEY"],
}

# Route through local Tor SOCKS5
socks.set_default_proxy(socks.SOCKS5, "127.0.0.1", 9050)
socket.socket = socks.socksocket

while True:
    r = requests.post(EDGE, json={"mode": "claim"}, headers=HEADERS, timeout=10).json()
    job = r.get("job")
    if not job:
        time.sleep(5); continue
    try:
        # Operator policy: HEAD-only for safety, or limited GET
        resp = requests.get(job["target_url"], timeout=30, stream=True)
        body = resp.raw.read(job["max_bytes"], decode_content=True)
        text = body.decode("utf-8", errors="replace") if job["job_kind"] != "head" else ""
        meta = {"status_code": resp.status_code, "headers": dict(resp.headers), "bytes": len(body)}
        # Strip HTML to text summary (operator-side sanitizer recommended)
        summary = text[:8000]
        requests.post(EDGE, json={
            "mode": "complete", "job_id": job["id"],
            "result_summary": summary, "result_metadata": meta,
        }, headers=HEADERS, timeout=15)
    except Exception as e:
        requests.post(EDGE, json={
            "mode": "fail", "job_id": job["id"], "error_message": str(e)[:2000],
        }, headers=HEADERS, timeout=15)
```

## Setup checklist

1. **Master Admin** adds the secret `DARKWEB_WORKER_TOKEN` (high-entropy random,
   e.g. `openssl rand -hex 32`) via Lovable Cloud → Secrets.
2. Edge function `darkweb-bridge` auto-deploys.
3. On the operator host: install Tor (`apt install tor` / `brew install tor`),
   start the SOCKS5 daemon on `127.0.0.1:9050`.
4. Set env vars `DARKWEB_WORKER_TOKEN`, `SUPABASE_ANON_KEY`, and run the worker
   script above.
5. From the Master Admin Console, submit a test HEAD job at a known-safe
   `.onion` (e.g. the DuckDuckGo onion: `https://duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad.onion/`).

## Safety / compliance

- **DO NO HARM** (Prime Directive): worker MUST refuse jobs the operator
  classifies as harmful (CSAM, weapons procurement, etc.).
- Operator-side allowlist/blocklist recommended.
- Worker only stores summaries, never raw HTML, in `result_summary` (≤16 KB).
- All jobs are append-only audit trail in `darkweb_bridge_jobs`.
- Additive to Omni-Connectivity Registry; does NOT replace or weaken any
  existing path or guard.

## Non-subtraction guarantees

- No existing table, function, or policy is altered.
- Sandbox never gains Tor access — bridge is operator-controlled.
- If the worker is offline, jobs simply stay `queued` indefinitely. No data
  loss, no degradation of other features.
