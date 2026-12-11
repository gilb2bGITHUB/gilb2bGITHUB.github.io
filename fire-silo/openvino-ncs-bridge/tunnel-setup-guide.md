# OpenVINO Public Tunnel Setup Guide
**NRL-2026-0517-001-OPENVINO-TUNNEL-GUIDE** · Master Admin / Developer reference

Strictly additive. Saves the resulting public URL into the `OPENVINO_HOST_URL`
secret (and optional `OPENVINO_HOST_TOKEN`) so the **Cloud Relay** path in the
OpenVINO ⇄ NCS / NCP 2+1 Bridge panel can reach your local OVMS / FastAPI host
from anywhere. The **Browser-Direct** path keeps working unchanged on the host
machine and auto-falls-back to Cloud Relay if a request returns
`host-unreachable` / CORS error (settings preserved).

---

## 0. Prerequisites
- Local host running on `http://127.0.0.1:8000` (OVMS REST or FastAPI wrapper).
- `/v1/health` returns `200 OK`.
- Host CORS allows your published origin (e.g. `https://aiswamiai.com`,
  `https://aiswami.ai`) and the Lovable preview origin
  (`https://*.lovable.app`).

---

## Option A — ngrok (fastest)

1. **Install** (Windows 10, PowerShell as Admin):
   ```powershell
   winget install ngrok.ngrok
   ```
2. **Auth** (one-time, free account at https://dashboard.ngrok.com):
   ```powershell
   ngrok config add-authtoken <YOUR_NGROK_AUTHTOKEN>
   ```
3. **Tunnel** port 8000:
   ```powershell
   ngrok http 8000
   ```
4. Copy the `Forwarding` URL, e.g. `https://ab12-34-56-78-90.ngrok-free.app`.
5. **Save into secret** — Master Admin Suite Console → OpenVINO Bridge →
   *Set OPENVINO_HOST_URL* (or in this app's secrets manager). Paste the full
   `https://...` URL. Leave `OPENVINO_HOST_TOKEN` blank unless you added auth.
6. In the Bridge panel click **Probe /v1/health** (mode: Cloud Relay). You
   should see `{"ok":true,"mode":"host"}`.

> Pin the URL: free ngrok URLs rotate on restart. Paid plans give a stable
> domain. Re-save the secret after each rotation, or use Cloudflare (below).

---

## Option B — Cloudflare Tunnel (stable URL, free)

1. **Install**:
   ```powershell
   winget install --id Cloudflare.cloudflared
   ```
2. **Login** (opens browser):
   ```powershell
   cloudflared tunnel login
   ```
3. **Quick tunnel** (random URL, no domain needed):
   ```powershell
   cloudflared tunnel --url http://localhost:8000
   ```
   Copy the printed `https://<random>.trycloudflare.com` URL.
4. **Named tunnel** (stable, requires a Cloudflare domain):
   ```powershell
   cloudflared tunnel create openvino-host
   cloudflared tunnel route dns openvino-host openvino.yourdomain.com
   cloudflared tunnel run openvino-host
   ```
   Final URL: `https://openvino.yourdomain.com`.
5. **Save into secret** `OPENVINO_HOST_URL` exactly as `https://...` (no
   trailing slash). Token optional.

---

## 1. Verify end-to-end

| Check | Command / Action | Expected |
|---|---|---|
| Local host | `curl http://127.0.0.1:8000/v1/health` | `200 {"ok":true,...}` |
| Tunnel host | `curl https://<tunnel-url>/v1/health` | `200 {"ok":true,...}` |
| Cloud Relay | Bridge panel → **Probe /v1/health** (Cloud Relay) | `mode:"host", ok:true` |
| Sample infer | Bridge panel → **Sample /v1/infer** | structured JSON |
| Direct fallback | Disconnect host, run Browser-Direct probe | auto-falls back to Cloud Relay with note |

---

## 2. Security hardening (recommended)

- Set `OPENVINO_HOST_TOKEN` to a strong random Bearer secret; require it in your
  FastAPI wrapper (`Authorization: Bearer <token>`).
- Restrict CORS `Access-Control-Allow-Origin` to your exact origins.
- For Cloudflare named tunnels, gate with **Cloudflare Access** (email OTP or SSO).

---

## 3. Operational notes (Anti-Sycophancy + Truth-Floor)

- ngrok free URLs rotate ⇒ Cloud Relay probes will return `host-unreachable`
  until the secret is updated. The panel will say so explicitly, not silently
  succeed.
- Browser-Direct continues to work on the host machine even when the tunnel
  is down; failures auto-fallback to Cloud Relay and the original Direct URL
  / token are preserved in `localStorage`.
- Never paste the Bearer token into chat or commits — only into the secret
  store.

---

_Subordinate to: Master Admin, Prime Directives, Feature Preservation
Mandate, Anti-Corruption Guard. Additive only._
