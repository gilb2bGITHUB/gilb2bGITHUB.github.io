# Ai Swami preservation-first vLLM sidecar

This is a revision of your uploaded Windows bootstrapper, not an Ollama or ngrok repair. It does not connect vLLM to Ai Swami automatically. Run as your normal Windows user; elevation is not required. Review the script before running it and follow your existing PowerShell policy (no policy bypass).

## What was corrected

- Tensor parallel size is validated against actual WSL GPU count, not VRAM. A single 96 GB GPU is still one GPU.
- No guessed driver-branch requirement, registry tuning, machine-wide environment variables, automatic GPU backend choice, Windows installation/reboots, package-wide upgrade, or SYSTEM startup task.
- Existing Ollama, ngrok, models, ports, and services are preserved. This wrapper never starts a public tunnel.
- Explicit chosen model and pinned vLLM release; no model recommendations or silent substitutions. Download/license/storage authorization remains yours.
- Dedicated WSL Python environment and model cache; installation, server startup, and optional per-user sign-in prompt require separate exact confirmation.
- Loopback-only port 8000; conflicts fail closed. Loopback is not account authentication: other local users/processes may reach it. Do not expose it publicly without a separately reviewed authenticated bridge.
- No success inferred from GPU presence or installation. Insufficient VRAM can still cause startup failure, and concurrent Ollama workloads can contend for memory.

## Run from the folder containing the downloaded script

1. Inspect your existing Ubuntu WSL setup:

```powershell
.\AiSwami-vLLM-Preservation-First.ps1
```

If your registered distribution is Ubuntu-24.04, add `-Distro Ubuntu-24.04` to every command. WSL, supported Windows NVIDIA drivers, Python 3.11–3.14 and Python venv support must already be present. The wrapper will stop rather than install these prerequisites. Review the chosen release requirements; this wrapper's checks are not a compatibility guarantee. Do not install a Linux NVIDIA display driver inside WSL.

2. Install only after selecting a compatible release and model:

```powershell
.\AiSwami-vLLM-Preservation-First.ps1 -Action Install
```

It prompts for your exact model repository and exact numeric vLLM version, then requires `INSTALL ISOLATED VLLM`. Default tensor parallel size is 1 and context length is 2048; choose larger settings only if measured capacity supports them. This installs third-party packages from the configured Python package index. The later model download uses the model host and can require your separately configured access. No credentials are collected by this wrapper.

3. Start separately:

```powershell
.\AiSwami-vLLM-Preservation-First.ps1 -Action Start
```

Type `START LOCAL VLLM`. Keep that window open. A model can download at this step. Once the server reports ready, in another window:

```powershell
Invoke-RestMethod http://localhost:8000/v1/models
```

A returned model list proves API availability only. To verify inference, use the exact returned model ID in a separately authorized chat request; this revision does not run inference automatically.

4. Optional sign-in approval window:

```powershell
.\AiSwami-vLLM-Preservation-First.ps1 -Action EnableStartup
```

Type `ENABLE VLLM SIGNIN PROMPT`. This creates only your Windows-user Startup shortcut; every launch still asks for server-start approval. To undo that shortcut, open `shell:startup` and remove **Ai Swami vLLM approval**. No scheduled SYSTEM task is used.

## Partial failures and limits

An interrupted/failed installation may leave the isolated sidecar folder. The script refuses to overwrite it; inspect it before manually removing only that new folder. Existing services remain untouched. Linux files are under `~/.local/share/ai-swami/vllm-sidecar`; the wrapper copy is under `%LOCALAPPDATA%\AiSwami\vLLM-Sidecar`. No automatic retry, upgrade, rollback, or model changes.

PowerShell syntax and isolated policy checks were tested outside Windows; Windows startup, WSL installation, GPU compatibility, downloads, model inference, and public reachability require execution on your PC and remain unverified.

## Official references

- https://docs.vllm.ai/en/stable/getting_started/installation/gpu/
- https://docs.vllm.ai/en/stable/getting_started/quickstart/
- https://docs.vllm.ai/en/stable/cli/serve/
- https://docs.vllm.ai/en/stable/serving/parallelism_scaling/
- https://learn.microsoft.com/en-us/windows/wsl/tutorials/gpu-compute