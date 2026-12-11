# Colibri + Ollama connection inspection

Official source checked 2026-11-20: https://github.com/JustVugg/colibri
API default: http://127.0.0.1:8000/v1; exact model/port comes from the installed runtime, not a web search.
MCP source: https://github.com/JustVugg/colibri/blob/main/docs/MCP_SERVER.md
Its MCP transport is local stdio (`py -3 C:\your-existing-colibri\c\coli mcp`), not an HTTP endpoint or an official NPM package. Do not install unrelated packages named Colibri.

## Inspect on your PC
Download AiSwami-Colibri-Inspect.ps1 and AiSwami-Colibri-Inspect.py into the same folder.
Run `./AiSwami-Colibri-Inspect.ps1` to list Ollama models and the existing ngrok agent's forwarding addresses.
Run it with `-ColibriRoot` set to your existing trusted checkout to inspect Colibri's exact model, local address and catalog. The script asks before executing its read-only status command. It does not install, start, stop or expose anything; output excludes credentials, configuration environments and logs.

## Start only your existing services
Check `curl.exe http://localhost:11434/api/version` and `ollama list`.
Run `ollama run glm4:9b "What is 2 plus 2? Answer briefly."` only if the model is already installed; a missing model needs an explicitly approved download.
Use the previously supplied AiSwami-PC-UI-Startup.ps1 with your existing named protected ngrok configuration. Keep the ngrok window open. Do not remove authentication, replace a tunnel or create a generic unprotected tunnel.
For an already configured Colibri installation, run `py -3 C:\your-existing-colibri\c\coli status --json`; if stopped, review and explicitly run `py -3 C:\your-existing-colibri\c\coli start` locally. This may load a large model; check available RAM/disk first. Do not run setup automatically.

Provide the current HTTPS forwarding address (no credentials) and the inspector's secret-free Colibri model/address output. Ollama's 11434 tunnel cannot proxy a distinct 8000 server or a stdio MCP process without a separately approved protected adapter. Ping/tracert cannot recover a private listening port, MAC across the internet, access policy or a stopped PC process.

## Ai Swami status
The MoE registry records Colibri's source, OpenAI protocol and stdio tool lane, not operational availability. The protected `ollama-proxy` `pc_catalog` action reads only the registered PC's version/model catalog/loaded models and never falls back to billed cloud compute. An actual successful inference and MCP initialize/list-tools result are still required before certifying operation. Disk streaming/CUDA claims are upstream descriptions, not measurements of your PC.

## Windows release archives and optional real checks · 2026-11-23
The inspector now recognizes both `c/coli` in a source checkout and `coli` beside `coli.cmd` in an extracted Windows archive. It uses the installed Python interpreter, not an unrelated NPM package. `C:\Python314` identifies Python, not Colibri; use the folder actually containing the Colibri launcher.

If Python is not on PATH, supply `-PythonPath 'C:\Python314\python.exe'` after confirming that file exists. Select your actual Colibri folder with `-ColibriRoot`.

```powershell
# Example only: use your actual extracted Colibri directory.
.\AiSwami-Colibri-Inspect.ps1 -ColibriRoot 'C:\Colibri' -PythonPath 'C:\Python314\python.exe'
# Optional checks each ask for confirmation; no packages, downloads or cloud calls.
.\AiSwami-Colibri-Inspect.ps1 -ColibriRoot 'C:\Colibri' -PythonPath 'C:\Python314\python.exe' -TestAnswer -CheckMcp
```

The answer check sends one bounded arithmetic prompt to the exact model reported by local Colibri status. It requires the response to identify that same model; no substitution or billed fallback. It reports verification and arithmetic outcome rather than raw answers. A slow or memory-constrained model can fail the 30-second check; that is not proof it can never run.

The MCP check creates its own temporary stdio child, performs `initialize`, `notifications/initialized`, and `tools/list`, then closes only that inspection child. It never invokes `install`, `start`, `stop`, or another tool. A successful local handshake does not establish an HTTP bridge to Ai Swami.

## LLM, VLM and native-code boundaries
Colibri's upstream project describes C engines, GGUF support, CUDA/Vulkan placement and disk streaming, including language and vision-capable families. These are source references, not measurements or proof your v2.1.0 archive has every feature listed on the moving main branch. Match the installed release, exact model files, licence and local RAM/disk/GPU report before selection. Do not automatically download weights, replace DLLs, change drivers, resize buffers, or upgrade the runtime.

An OpenAI-compatible model URL is not an MCP endpoint. An Ollama 11434 tunnel is not a Colibri 8000 tunnel. C/C++ engine sources cannot execute inside the React page or a cloud function merely by registering them. Tool access, image input and streaming must each be verified through the corresponding adapter before activation. Keep current tunnel/login and Ai Swami role gates. A header or standard account does not confer free provider inference; only the local inspection paths here avoid provider API calls.

Storage assessment: `/fire-silo/NRL-2026-1123-STORAGE-COLIBRI-ASSESSMENT.md`.

## Your Ollama Python example · 2026-11-28
`from ollama import chat` talks to Ollama on the machine running Python; it does not connect Colibri or create an Ai Swami cloud connection. `gemma4` must not be silently treated as the installed `gemma4:26b` variant. That variant previously exhausted this PC's memory. Check the exact installed names first; no automatic pulls or changes to running models are included.

The optional `/installers/AiSwami-Ollama-Chat.py` uses the official SDK with an explicit loopback host, no proxy/redirect forwarding, a 60-second request timeout, and bounded per-request context/output. It verifies the reply's model identity and prints the real answer. It does not save model settings, change GPU allocation, start/stop servers, use ngrok credentials, or fall back to cloud inference.

Run on your PC, only if you approve installing the SDK:
```powershell
& 'C:\Python314\python.exe' -m pip install ollama
& 'C:\Python314\python.exe' .\AiSwami-Ollama-Chat.py --list
# Only if that exact name appears in --list:
& 'C:\Python314\python.exe' .\AiSwami-Ollama-Chat.py --model 'glm4:9b' --prompt 'Why is the sky blue?'
```

Use `gemma4` only if `--list` returns exactly that name and you choose to attempt it. SDK installation is optional and manual, not performed by Ai Swami. A local model avoids a provider inference bill, but no claim is made that electricity, data or storage usage is free. The existing signed-in Local Chat page remains at `/local-chat`; its protected PC/Ollama/OpenRouter adapters are unchanged.

## Protected port-8000 forwarding · 2026-11-30
Do not expose raw Colibri port 8000. Download `AiSwami-Colibri-Bridge.py`, `AiSwami-Colibri-Bridge.ps1` and optionally `AiSwami-Colibri-Client.mjs` into the same folder. The Python bridge listens on loopback port 8001, requires a separate bearer token, and forwards only model catalog and bounded text chat to Colibri on loopback port 8000. It never forwards tools or arbitrary headers.

```powershell
# Inspection only: no token needed and no service changes.
.\AiSwami-Colibri-Bridge.ps1 -PythonPath 'C:\Python314\python.exe'

# Create a long random token in your password manager. Set it only in this local process.
# Do not paste it into chat, source files or the transaction JSON.
$secureToken = Read-Host 'Enter the private bridge token (32+ characters)' -AsSecureString
$tokenPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureToken)
try { $env:COLIBRI_BRIDGE_TOKEN = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($tokenPointer) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($tokenPointer) }
.\AiSwami-Colibri-Bridge.ps1 -Action StartBridge -PythonPath 'C:\Python314\python.exe'

# Optional Node.js / Copilot CLI local catalog and exact-model answer:
$env:COLIBRI_BRIDGE_URL = 'http://127.0.0.1:8001'
node .\AiSwami-Colibri-Client.mjs models
node .\AiSwami-Colibri-Client.mjs chat --model 'EXACT_CATALOG_MODEL' --prompt 'What is 2 plus 2?'
```

Only after reserving a public HTTPS hostname and approving exposure, run the following. It starts an additional ngrok agent and preserves the Ollama agent. Your ngrok account must permit that agent and hostname. If it does not, add an equivalent protected endpoint to your existing agent configuration yourself; this script does not rewrite it.

```powershell
.\AiSwami-Colibri-Bridge.ps1 -Action StartTunnel -PythonPath 'C:\Python314\python.exe' -PublicUrl 'https://YOUR-RESERVED-HOSTNAME.ngrok-free.dev' -ProtectedExposureApproved
```

The launcher stops only its own new child if health, anonymous denial or authenticated catalog verification fails. After success, add the public origin as `COLIBRI_URL` and the same private token as `COLIBRI_TOKEN` through Ai Swami Project Settings → Secrets. Then use `/local-chat` → **My PC (Colibri)** → **Load models**. A catalog is not an answer; Send performs the exact-model inference check and reports `colibri-pc` only when the returned model matches. No paid fallback exists.

The secret-free local `connection-state.json` placeholder holds transaction/model/status/headroom metadata only. `X-AiSwami-Headroom` is advisory ASCII telemetry, not OAuth and not proof of model fit. Existing Ai Swami OAuth/provider consent and Master Admin role checks remain in force. MCP stdio is unchanged and no tool-call bridge is exposed. Full contract: `/fire-silo/NRL-2026-1130-COLIBRI-PROTECTED-BRIDGE.md`.

## Comprehensive guided PC connector · 2026-11-30
Download `AiSwami-Colibri-Connect.ps1` beside both bridge files. It wraps the existing protected bridge rather than creating another route. The default action only inspects; no token, inference, report write or service change occurs.

```powershell
# 1. Inspection only.
.\AiSwami-Colibri-Connect.ps1 -PythonPath 'C:\Python314\python.exe'

# 2. Start/reuse the protected local bridge and verify the exact model catalog.
# The script securely asks for the 32+ character bridge token; it never prints or saves it.
.\AiSwami-Colibri-Connect.ps1 -Action ConnectLocal -PythonPath 'C:\Python314\python.exe'

# 3. Optional: send one bounded local question to one exact catalog model.
# This may load the selected model and use substantial PC RAM; no cloud fallback exists.
.\AiSwami-Colibri-Connect.ps1 -Action Verify -Model 'EXACT_CATALOG_MODEL' -TestAnswer

# 4. Only after reserving an HTTPS hostname and approving protected exposure:
.\AiSwami-Colibri-Connect.ps1 -Action ConnectPublic -PythonPath 'C:\Python314\python.exe' -PublicUrl 'https://YOUR-RESERVED-HOSTNAME.ngrok-free.dev' -ProtectedExposureApproved
```

After `ConnectPublic`, save the public origin as `COLIBRI_URL` and the same private token as `COLIBRI_TOKEN` in Ai Swami Project Settings → Secrets. Then use `/local-chat` → **My PC (Colibri)** → **Load models** → **Send**. The script's optional inference check is loopback-only; a successful cloud-to-PC answer is confirmed only when Local Chat reports `colibri-pc` and the exact model.

The connector calls no external model/provider and has no paid fallback. It does not claim zero PC, network, tunnel-plan, Cloud or hosting costs. Signed-in users may use their own verified provider billing or free allowance only through separately configured personal provider connections; the script neither supplies nor transfers billing, accepts provider API/OAuth credentials, or opens project-funded access. Contract: `/fire-silo/NRL-2026-1130-COLIBRI-GUIDED-CONNECTOR.md`.