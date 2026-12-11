# 🔥 Fire Silo Document — Ai Swami Desktop App Install / Reinstall

**Silo Path:** Fire Silo → Ai Swami Desktop App install / reinstall  
**Version:** 4.2.0  
**Creator:** G.T. Burden | Blueflame Enterprise  
**DRIG/pp Reference:** drig-015  
**Classification:** Gold Standard Reference Document  
**Date:** 2026-03-12  

---

## Purpose

This Fire Silo subfolder contains the official installation and reinstallation documentation for the AI Swami Desktop Application on Windows 10/11 systems. The desktop app runs via Microsoft Edge's chromeless `--app` mode, providing a native-style window experience with auto-healing query pipeline support.

---

## PowerShell Install Commands

### Fresh Install
```powershell
irm https://aiswami.ai/installers/AiSwami-Install-PowerShell.ps1 | iex
```

### Clean Reinstall (Uninstall → Reinstall)
```powershell
& ([scriptblock]::Create((irm https://aiswami.ai/installers/AiSwami-Install-PowerShell.ps1))) -Reinstall
```

### Repair Only (Cache Clear + Pipeline Fix)
```powershell
& ([scriptblock]::Create((irm https://aiswami.ai/installers/AiSwami-Install-PowerShell.ps1))) -RepairOnly
```

### Force Offline Mode
```powershell
& ([scriptblock]::Create((irm https://aiswami.ai/installers/AiSwami-Install-PowerShell.ps1))) -ForceOfflineMode
```

---

## Script Capabilities

| Feature | Description |
|---------|-------------|
| **Install** | Downloads icon/QR, creates Edge app-mode launcher, desktop shortcut, Start Menu entry, registry uninstaller |
| **Reinstall** | Terminates stale processes, removes old shortcuts/registry/runtime dirs, then performs fresh install |
| **Repair** | Clears Service Worker, Network, GPU caches; regenerates launcher with anti-cache flags |
| **Query Pipeline** | Validates `query-core.json` timeouts/fallback, launcher SW auto-repair flags, endpoint reachability |
| **Offline Mode** | Configures launcher for offline-first operation with SW bypass |
| **Health Check** | `Test-QueryPipelineReady` verifies all pipeline components post-install |

---

## Post-Install Verification

After installation, check:
```
%LOCALAPPDATA%\AiSwami\install-report.txt
```

The report includes:
- Install/reinstall status
- Pipeline verification results (PASS/FAIL)
- Cache clearing confirmation
- Endpoint reachability checks
- Launcher flag validation

---

## Launcher Details

The generated `AiSwami.cmd` launcher:
- Uses `msedge.exe --app=` for chromeless window
- Includes `desktop_nonce` for unique execution states
- Anti-cache flags: `--disable-application-cache --disk-cache-size=1 --media-cache-size=1`
- Auto-clears Service Worker and Network caches on every launch
- Registers `aiswami://` protocol handler

---

## File Structure

```
%LOCALAPPDATA%\AiSwami\
├── AiSwami.cmd              # Desktop launcher
├── icon.ico                 # App icon (converted from PNG)
├── qrcode.png               # QR code for mobile access
├── install-report.txt       # Post-install verification log
├── runtime\                 # Edge user data directory
│   └── Default\
│       ├── Service Worker\  # (cleared on each launch)
│       ├── Cache\           # (cleared on each launch)
│       ├── GPUCache\        # (cleared on reinstall)
│       └── Network\         # (cleared on reinstall)
└── query-core.json          # Query pipeline configuration
```

---

## Authorized Access

- **Creator/Developer:** G.T. Burden
- **Organization:** Blueflame Enterprise
- **Designees:** Per G.T. Burden authorization only

---

*This document is archived in the AI Swami Fire Silo as a Gold Standard reference per the Fire Silo Ingestion Protocol.*
