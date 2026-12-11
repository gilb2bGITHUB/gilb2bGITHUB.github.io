# Preservation-first Desktop reinstall and residence

Download `AiSwami-Desktop-Preserve-Reinstall.ps1` and `AiSwami-PC-Resident.ps1` into the same folder using Desktop App or Master Admin → Tool Server Console. Nothing runs from the browser.

In Windows PowerShell, from that folder:

```powershell
.\AiSwami-Desktop-Preserve-Reinstall.ps1 -Action Inspect
.\AiSwami-Desktop-Preserve-Reinstall.ps1 -Action SelfTest
.\AiSwami-Desktop-Preserve-Reinstall.ps1 -Action Reinstall -Approved -WhatIf
.\AiSwami-Desktop-Preserve-Reinstall.ps1 -Action Reinstall -Approved
```

This adds/refreshes **Ai Swami Connected** on your Desktop. It preserves the original app, launchers, recovery machinery, browser profiles, models, ports, running processes and tunnel configuration. It does not execute the legacy clean-reinstall script, install dependencies, download models or alter execution policy. Edge must already be installed. Existing additional shortcuts are backed up before refresh.

Optional Ollama sign-in residence, after inspecting the resident script:

```powershell
.\AiSwami-Desktop-Preserve-Reinstall.ps1 -Action EnableResident -Approved
```

This enables the existing per-user resident supervisor for absent Ollama only; it does not start it immediately or load models. An existing resident startup is preserved unchanged. If you also want automatic tunnel startup, supply **your existing protected named ngrok configuration**, its tunnel name and explicit `-ProtectedTunnelApproved`; do not insert tokens in commands or share configuration contents. Existing ngrok processes stay untouched.

Sign in with the same Master Admin account on another device to restore the latest full cloud connection reference in Tool Server Console. Registrations and model catalogs restore; active services, installed models, device credentials and GPU memory do not move between devices. No inference, provider charges, routing authorization or training is established by restoration.

Validation: 102 new residence tests and 104 related regressions passed; PowerShell parsing and 102 script policy self-tests plus 1,000 existing resident policy checks passed in the sandbox. Two fresh authenticated browser contexts restored the same 787-entry/13-provider snapshot; downloads matched script bytes. Actual Windows shortcut/Startup execution and physical second-device operation remain unverified. Nothing published.

Skill applied: Additive-only change check.