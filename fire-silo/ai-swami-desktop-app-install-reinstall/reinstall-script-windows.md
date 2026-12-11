# 🔥 Fire Silo — Ai Swami Desktop App Script and Re-install for Windows Desktop

**Silo Path:** Fire Silo → Ai Swami Desktop App install / reinstall → Reinstall Script  
**Version:** 4.2.0  
**Creator:** G.T. Burden | Blueflame Enterprise  
**DRIG/pp Reference:** drig-015  
**Classification:** Gold Standard Reference Document  
**Date:** 2026-03-12  

---

## Clean Reinstall Command (PowerShell)

```powershell
& ([scriptblock]::Create((irm https://aiswami.ai/installers/AiSwami-Install-PowerShell.ps1))) -Reinstall
```

**Fixed:** Patched `public/installers/AiSwami-Install-PowerShell.ps1` — resolves `op_Addition` reinstall crash and hardens `$script:InstallLog` / `$script:RepairLog` initialization for all repair/reinstall paths.

---

## Post-Install Verification

After install completes:

1. Run **3 test queries** in the desktop app
2. Check the install report:
   ```
   %LOCALAPPDATA%\AiSwami\install-report.txt
   ```
3. Look for **PASS** results on all pipeline checks

---

## What the Reinstall Does

| Step | Description |
|------|-------------|
| 1 | Terminates stale `msedge.exe` processes tied to AiSwami |
| 2 | Removes old shortcuts (Desktop + Start Menu) |
| 3 | Clears registry uninstaller entry |
| 4 | Deletes runtime directory (Service Worker, Cache, GPUCache, Network) |
| 5 | Performs fresh install (icon, launcher, shortcuts, registry) |
| 6 | Validates query pipeline via `Test-QueryPipelineReady` |
| 7 | Generates `install-report.txt` with PASS/FAIL results |

---

## Authorized Access

- **Creator/Developer:** G.T. Burden
- **Organization:** Blueflame Enterprise
- **Designees:** Per G.T. Burden authorization only

---

*Archived in the AI Swami Fire Silo as a Gold Standard reference per the Fire Silo Ingestion Protocol.*
