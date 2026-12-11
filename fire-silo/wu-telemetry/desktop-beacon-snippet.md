# Windows Client Update Telemetry — Desktop Beacon

Posts MS Common Schema 4.0 WU events (e.g. `Microsoft.Windows.Update.ScanStartActivity`)
to the `wu-telemetry-ingest` edge function. Requires a logged-in Ai Swami session
(JWT) — the desktop app reuses the existing Supabase session.

## PowerShell (Windows 10 / 11)

```powershell
$Endpoint = "https://tazsrezjjxfvhklourqy.supabase.co/functions/v1/wu-telemetry-ingest"
$Jwt      = $env:AI_SWAMI_JWT   # populated by the desktop app on login

# Tail a recent ETW Windows Update event and forward it
$payload = @{
  ver  = "4.0"
  name = "Microsoft.Windows.Update.ScanStartActivity"
  time = (Get-Date).ToUniversalTime().ToString("o")
  ext  = @{
    device = @{ localId = "g:" + (Get-CimInstance Win32_ComputerSystemProduct).UUID; make = (Get-WmiObject Win32_ComputerSystem).Manufacturer; model = (Get-WmiObject Win32_ComputerSystem).Model }
    os     = @{ name = "Windows"; ver = (Get-CimInstance Win32_OperatingSystem).Version }
  }
  data = @{
    EventScenario          = "Started"
    WUDeviceID             = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate" -Name SusClientId -ErrorAction SilentlyContinue).SusClientId
    DeviceClass            = "PC.Desktop"
    OSBootId               = (Get-CimInstance Win32_OperatingSystem).LastBootUpTime.ToString("o")
    ClientVersion          = (Get-Item "$env:WINDIR\System32\wuauclt.exe").VersionInfo.FileVersion
    CallerApplicationName  = "MoUpdateOrchestrator"
    ServiceGuid            = "7971F918-A847-4430-9279-4A52D1EFE18D"
    CV                     = [Guid]::NewGuid().ToString()
    ActivityMatchingId     = [Guid]::NewGuid().ToString()
    IsWUfBEnabled          = 0
    IsWUfBDualScanEnabled  = 0
  }
} | ConvertTo-Json -Depth 6

Invoke-RestMethod -Method Post -Uri $Endpoint `
  -Headers @{ Authorization = "Bearer $Jwt"; "Content-Type" = "application/json" } `
  -Body $payload
```

## Notes
- The function is idempotent on `(device_local_id, correlation_vector, event_time)`.
- Batches up to 100 events per POST (send as a JSON array).
- All writes are append-only (mutation trigger blocks UPDATE/DELETE).
- RLS: caller can read their own rows; Master Admin sees the fleet.
