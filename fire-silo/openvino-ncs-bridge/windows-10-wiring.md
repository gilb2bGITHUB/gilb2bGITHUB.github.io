# 🔥 Fire Silo — OpenVINO ⇄ NCS / NCP 2+1 Bridge · Windows 10 Wiring Guide

**Silo Path:** Fire Silo → OpenVINO NCS Bridge → Windows 10 Wiring
**NRL:** NRL-2026-0517-001-OPENVINO-BRIDGE
**Disposition:** STRICTLY ADDITIVE — does not modify, replace, or disable any existing process, pane, function, or feature.
**Audience:** Master Admin / Developer (G.T. Burden, Blueflame Enterprise) and designees.
**Date:** 2026-05-18

---

## 0 · What this guide does

Wires the **Intel NCS / NCS2 (2 + 1)** hardware on a Windows 10 host into Ai Swami via the
**OpenVINO Runtime**, exposed to the cloud app through a tiny **FastAPI host wrapper**
plus optional public tunnel. All paths are additive and fall back gracefully when a
path is unavailable:

| # | Path | When used | Fallback |
|---|------|-----------|----------|
| 1 | **Edge Relay** (`openvino-relay`) → host `/v1/infer` | Browser → Cloud → your host | `mode:"stub"` |
| 2 | **NCS 2+1 Participation Booster** | Always, in-browser warm-keep + tri-dispatch | n/a (emulated descriptor) |
| 3 | **IoT Sample Bus** (CustomEvent channels) | Cross-pane capability hints | silently no-ops |
| 4 | **Public Tunnel** (ngrok / Cloudflare) | Host not reachable from Cloud LAN | local LAN only |
| 5 | **LAN / Virtual Intranet** (HyperV bridge) | Same network as host | use tunnel |

---

## 1 · Prerequisites on Windows 10

1. **Python 3.10 or 3.11** — `winget install Python.Python.3.11`
2. **Intel NCS2 USB driver** — plug stick in, confirm in Device Manager → `Movidius MyriadX VPU`. If NCS1 sibling present, it shows as `Movidius Myriad 2`.
3. **OpenVINO Runtime 2024.4+** — installed by `requirements.txt` below.
4. **Optional: WSL2 + `usbipd-win`** if you want the host to run inside WSL/Docker and still see the USB sticks. Bare-metal Windows works without it.
5. **PowerShell 5.1+** (built into Win10).

> NCS2 / Myriad X requires the **legacy** OpenVINO MYRIAD plugin (≤ 2022.3) for native silicon execution. The 2024.x line still loads IR models on CPU/GPU and the MULTI/AUTO plugin can co-schedule across devices — the host wrapper accepts both. For native NCS2 silicon, install OpenVINO 2022.3.2 alongside; the wrapper auto-detects available plugins via `Core.available_devices`.

---

## 2 · Install the host wrapper

The scaffold lives at `/mnt/documents/openvino-host/` (delivered earlier in this NRL):

```powershell
cd $env:USERPROFILE
git clone <your-mirror-or-copy> openvino-host
cd openvino-host
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Convert (or copy) at least one model to OpenVINO IR. Example:

```powershell
pip install optimum[openvino] transformers
optimum-cli export openvino --model TinyLlama/TinyLlama-1.1B-Chat-v1.0 .\models\tinyllama
```

---

## 3 · Run the host wrapper

```powershell
$env:OPENVINO_MODELS_DIR = "$PWD\models"
$env:OPENVINO_DEFAULT_DEVICE = "AUTO"     # or MYRIAD, MULTI:MYRIAD.1,MYRIAD.2, HDDL
$env:OPENVINO_HOST_TOKEN = "<generate-a-long-random-string>"
$env:PORT = "8000"
python server.py
```

Verify locally (no auth required for `/v1/health`):

```powershell
curl http://localhost:8000/v1/health
```

Authenticated infer:

```powershell
curl -X POST http://localhost:8000/v1/infer `
  -H "Authorization: Bearer $env:OPENVINO_HOST_TOKEN" `
  -H "Content-Type: application/json" `
  -d '{"task":"probe","device":"AUTO"}'
```

---

## 4 · Expose the host to Lovable Cloud

Cloud edge functions cannot reach `localhost`. Pick **one**:

### 4a · ngrok (fastest)

```powershell
winget install ngrok.ngrok
ngrok config add-authtoken <your-token>
ngrok http 8000
```

Copy the `https://xxxx.ngrok-free.app` URL.

### 4b · Cloudflare Tunnel (persistent)

```powershell
winget install Cloudflare.cloudflared
cloudflared tunnel --url http://localhost:8000
```

### 4c · LAN-only (advanced)

If your Lovable Cloud edge function runs in a private network with route to your LAN (HyperV bridge, site-to-site VPN), use `http://<host-lan-ip>:8000` directly.

---

## 5 · Wire the URL + token into Ai Swami

In the **Master Admin Suite Console** → *OpenVINO ⇄ NCS / NCP 2+1 Bridge* panel, the relay automatically reads two backend secrets:

- `OPENVINO_HOST_URL` — e.g. `https://xxxx.ngrok-free.app`
- `OPENVINO_HOST_TOKEN` — the same long random string set in step 3

To add/update these, ask the Lovable agent: *"add OpenVINO host secrets"*. The agent will use the secrets tool; no env files to edit by hand.

After saving, return to the panel and click **Probe /v1/health**. Expected:

```json
{ "ok": true, "mode": "host", "status": 200, "host": "https://xxxx.ngrok-free.app" }
```

---

## 6 · Initialize & enable the NCS 2+1 stack

The booster + bridge auto-activate at boot (see `src/Bootstrap.ts`). To re-arm manually from the Master Admin panel:

1. Click **Activate Bridge + Booster** — idempotent; safe to spam.
2. Click **Tri-Dispatch 24KB tile** — fans one logical tile to NCS2 #1, NCS2 #2, **and** NCS1 sibling in parallel.
3. Click **Sample /v1/infer** — sends a real generate request through the relay.

LED state and live utilization are visible in the existing **NCS2 Cluster** and **NCS2 Diagnostic Log** panels (unchanged).

---

## 7 · Novel features added by this bridge

All additive — no existing behavior removed.

| Feature | Where | Notes |
|---|---|---|
| OpenVINO plugin descriptor registry (MYRIAD ×3, HDDL, CPU, GPU, AUTO, MULTI) | `src/lib/openvino-ncs-engagement-bridge.ts` | Broadcasts to System Orchestrator, Core Logic, vDLA, Flow Chart |
| Tri-dispatch fan-out (NCS2 #1 + NCS2 #2 + NCS1) | `src/lib/ncs-participation-booster.ts` | Opt-in helper, does not replace `autoDispatchNCS` |
| Cross-runtime engagement surface (Azure · NCS · OpenVINO · Edge · Python · TS · Vite · React · Node · VS · CUDA) | `ENGAGEMENT_SURFACE` constant | Subscribers may voluntarily raise weighting |
| Edge relay with graceful stub | `supabase/functions/openvino-relay` | Never breaks the frontend when host is offline |
| Master Admin panel with probe + sample infer | `src/components/OpenVinoNcsBridgePanel.tsx` | Read-only for non-admins |

---

## 8 · Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Probe returns `mode:"stub"` | `OPENVINO_HOST_URL` not set | Add the secret via Lovable agent |
| Probe returns `mode:"host-unreachable"` | Tunnel down / firewall | Restart `ngrok` / allow `python.exe` through Windows Firewall |
| Probe returns `status: 401` | Token mismatch | Re-issue token, update both host env and `OPENVINO_HOST_TOKEN` secret |
| NCS2 stick not in `Core.available_devices` | Driver / OpenVINO version | Install OpenVINO 2022.3.2 alongside for MYRIAD plugin |
| WSL/Docker can't see USB | usbipd not bound | `usbipd bind --busid <id>` then `usbipd attach --wsl --busid <id>` |

---

## 9 · Authorized access

- **Creator/Developer:** G.T. Burden
- **Organization:** Blueflame Enterprise
- **Designees:** per G.T. Burden authorization only
- **Subordinate to:** Master Admin, Prime Directives, Feature Preservation Mandate, Anti-Corruption Guard, Non-Subtraction Guard, VPR-4

*Archived in the AI Swami Fire Silo as a Gold Standard reference per the Fire Silo Ingestion Protocol.*
