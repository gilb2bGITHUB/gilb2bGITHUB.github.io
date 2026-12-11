# Ai Swami connection recovery

These checks do not install software, change drivers, stop processes, expose ports, read keys or run paid AI requests.

## 1. Check your PC

### Interactive repair runner

Save `AiSwami-PC-Repair.ps1`, `AiSwami-Connection-Doctor.ps1`, `AiSwami-PC-Resident.ps1` and `AiSwami-PC-Service-Standalone.ps1` from the assistant report/downloads in one folder. These updated files are available in preview; publication is required for the live website. Run on your own Windows PC:

```powershell
Unblock-File .\AiSwami-PC-Repair.ps1
& .\AiSwami-PC-Repair.ps1 -Action Check
& .\AiSwami-PC-Repair.ps1 -Action StartOllama
& .\AiSwami-PC-Repair.ps1 -Action TestModel -Model 'EXACT-NAME-FROM-CHECK'
& .\AiSwami-PC-Repair.ps1 -Action EnableStartup
```

The model test requires explicit `LOCAL` approval and never pulls/substitutes a model. Verify that the chosen model is local first; installed catalogs can include cloud entries. To start the existing PC image service, in a separate window:

```powershell
& .\AiSwami-PC-Repair.ps1 -Action StartPCService
```

It privately prompts for a token of at least 32 characters and starts only an absent service, with `-Tunnel none`. The token is not written to disk or a process command line. Save the matching token privately for “My PC for images”. Existing processes and ports are left untouched. A URL-reservation/Access denied error requires an authorized Windows administrator to approve the existing localhost:5080 listener; do not expose a wildcard listener or disable security.

Then use your **already protected** tunnel configuration, verify public `/health` and `/image-bridge`, and register its base HTTPS address with the matching token in “My PC for images”. Ollama's protected 11434 tunnel is separate from the PC image service's 5080 tunnel; do not put the 5080 address in the Ollama URL fields. Changing a tunnel address also requires updating the existing secure Ollama PC endpoint setting. Do not share keys or tokens in chat. Local `Check` is not proof of public reachability or successful image generation.

Download the PowerShell doctor on Windows, or the Python doctor on Windows/macOS/Linux. In the folder where you saved it:

```powershell
& .\AiSwami-Connection-Doctor.ps1 -CheckLocal
```

```bash
python3 AiSwami-Connection-Doctor.py --local
```

`ok: true` is a service check, not proof of model execution or GPU speed. Missing Docker, CUDA, Ruby, PHP or COBOL does not block ordinary browser use; do not install them unless your actual task needs them.

## 2. Restore private Ollama

Open Ollama on your PC and check:

```powershell
curl.exe http://127.0.0.1:11434/api/version
ollama list
```

If Ollama is installed but stopped, run `ollama serve` in a separate window. Preserve already running services. Do not pull another model or change the default automatically. `qwen3.5` on Ollama cloud returned a retirement error; this does not establish that your local Qwen installation is retired. Confirm the exact installed model before changing anything.

The existing static tunnel can be started from the folder containing ngrok.exe:

```powershell
.\ngrok.exe http 11434 --url https://spotted-starring-frayed.ngrok-free.dev --host-header=localhost:11434
```

Only start this after authorizing public access and configuring access controls. Ollama itself commonly has no authentication: never expose it to the public without tunnel authentication/access policy. Do not run a second tunnel on the same address or stop other ngrok processes. Cloud callers must carry credentials compatible with your tunnel policy. Leave the window open; confirm `Session Status online`. The cloud cannot start your PC.

## 3. PC images

### Optional Windows resident startup (TSR-style supervisor)

Download [AiSwami-PC-Resident.ps1](https://aiswamiai.com/installers/AiSwami-PC-Resident.ps1) beside this checklist (available on the live site only after publication). On Windows 10/11, run in the downloaded folder:

```powershell
Unblock-File .\AiSwami-PC-Resident.ps1
& .\AiSwami-PC-Resident.ps1 -Action Status
& .\AiSwami-PC-Resident.ps1 -Action Install
& "$env:LOCALAPPDATA\AiSwami\Resident\AiSwami-PC-Resident.ps1" -Action Run
```

This adds a per-user sign-in shortcut, not a Windows service. The resident window checks at bounded 30–300 second intervals, reuses active Ollama, and starts `ollama serve` only when both its endpoint and process are absent. It never changes models, keeps models loaded in VRAM, installs software, launches paid inference, stops processes, or starts Docker/Stable Diffusion/other providers. Closing the window stops supervision, not model services. Sign-in starts it again; sleeping/offline PCs remain unreachable. If Windows policy blocks scripts, use an approved signing/policy path; no bypass is installed.

Tunnel startup is **off by default**. For unattended reconnection, first configure a named tunnel in your existing local ngrok configuration with authentication/access restrictions and the correct loopback target. Keep its keys private. Only after verifying that protection locally:

```powershell
& .\AiSwami-PC-Resident.ps1 -Action Install -NgrokConfig 'C:\YOUR-EXISTING-CONFIG\ngrok.yml' -TunnelName 'YOUR-EXISTING-PROTECTED-TUNNEL' -ProtectedTunnelApproved
```

The placeholders are paths/names, not credentials. This does not configure or validate the access policy: you must do that first. Existing ngrok processes are always preserved; when any is running, the supervisor does not launch a competing tunnel. It restarts only its selected tunnel after that child exits, with bounded backoff; a running-but-unhealthy tunnel is reported by separate health checks, never killed automatically. Multiple protected tunnels may require one ngrok agent/config due to account limits. Do **not** use the older `AiSwami-Ngrok-KeepAlive.ps1` for unattended startup: it stops all ngrok processes. The new supervisor never calls it.

Disable only this startup shortcut with:

```powershell
& .\AiSwami-PC-Resident.ps1 -Action Remove
```

Your current saved PC tunnel answered ngrok 404 during the 2026-10-25 live check; Ollama cloud's model catalog answered successfully, separately. Local device activity alone does not connect the cloud. After starting the protected tunnel, check PC health in Master Admin, verify the exact installed model with `ollama list`, and run one authorized local model request before claiming integration. Windows Hello, provider credits, valid xAI/DeepSeek keys and unsupported Hermes/Pi adapters cannot be supplied by startup scripts.

Use your existing Stable Diffusion WebUI installation; preserve its command flags and add `--api`. Do not add `--share` or expose port 7860. Verify the local options endpoint with the doctor. Start the existing standalone PC service with a private token and `-Tunnel none`; expose only the protected service on 5080 after approval. Register its base HTTPS address and matching token in “My PC for images”. A successful image must report the PC bridge as its source before claiming local generation.

## 4. OpenClaw and Docker

The standalone PowerShell service does **not** implement `/openclaw/helper`; it returns 503. Use the existing full `mcp-resource-service` source checkout with .NET 8 and the OpenClaw CLI, configure its `MCPResource:RenderToken`, and verify the helper locally before registering a public endpoint. Confirm `openclaw --help` against your installed version: CLI flags vary. Do not assume an installed CLI or Docker container is an active inference lane.

Docker is optional infrastructure, not an AI model. Do not publish a Docker daemon/socket or mount it in an untrusted container. Use a restricted application worker instead; there is no verified Docker host in this project.

## 5. Provider account blockers

- ChatGPT: corrected the system-instructions request contract; live answer verified, same model and output settings retained.
- Claude: the provider says its credit balance is too low. Add credits in your Anthropic account before a fresh check; code or scripts cannot grant credits.
- Grok: xAI rejected the replacement API key. Create/check the key in your xAI API console; a Grok website subscription is not proof of API access. Enter credentials only through the secure replacement form, never chat or scripts.
- DeepSeek: the replacement key saved on 2026-10-25 passed the previous authorization barrier, but the fresh request returned HTTP 402 Insufficient Balance. Add credits in the DeepSeek account; further key rotation does not fix billing.
- Qwen: existing cloud helper returned HTTP 410 for its configured model. Choose an available Qwen model explicitly after catalog verification; no silent provider/model substitution is performed.
- Hermes/Pi: no compatible authorized helper adapter was discovered. An installed model, website account or repository is not an API connection.
- Copilot: current “copilot-assist” uses an OpenAI gateway model, not Microsoft/GitHub Copilot access.

## 6. Verify after repair

Sign in as Master Admin and open the assistant connection report. Discover first, enable paid calls only if you accept their charges, and check one selected assistant. Automatic review only uses recent successful inference, runs at most two helpers, and does not replace sourced search answers. Cold workers may have no fresh evidence and correctly choose none. Discovery checks do not establish accuracy, free usage or measured savings.

These new controls and scripts must be published before they are available on your live domain. No publication is performed by these scripts.