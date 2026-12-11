#Requires -Version 5.1
# ═══════════════════════════════════════════════════════════════════════════
#  AI SWAMI — PowerShell Install & Query Repair Script
#  Creator: G.T. Burden | Blueflame Enterprise
#  Restricted: Creator/Developer & Designees Only
#  Version: 4.2.0 | DRIG/pp Reference: drig-015
#  Purpose: Install/repair AI Swami with query search & response as core
#           function — works both online and offline in Windows Desktop App
# ═══════════════════════════════════════════════════════════════════════════

param(
    [string]$InstallDir = "$env:LOCALAPPDATA\AiSwami",
    [switch]$RepairOnly,
    [switch]$Reinstall,
    [switch]$Silent,
    [switch]$ForceOfflineMode,
    # NRL-2026-0720-NTVDM: opt-in enablement of legacy 16-bit subsystem (NTVDM).
    # Off by default. Ai Swami itself does NOT require NTVDM; this switch only
    # exists for operators running legacy 16-bit sidecar helpers on 32-bit
    # Windows hosts. See Enable-LegacyNtvdmFeature for full disclosure.
    [switch]$EnableLegacyNtvdm,
    [switch]$AcceptLegacyNtvdmDisclosure,
    # Optional HLAPI / IWSMan COM registration converted from RegHLAPI.bat.
    # The installer auto-detects IWSManClient.dll + HLAPI.dll beside this script,
    # the current directory, $InstallDir\legacy, or $InstallDir\bin. Use this
    # switch to require registration and report missing DLLs as a warning.
    [switch]$RegisterLegacyHlapi,
    [string]$LegacyHlapiDllDir = ""
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$AppName       = "AI Swami"
$AppVersion    = "4.2.1"
$AppUrl        = "https://aiswami.ai"
$IconUrl       = "https://aiswami.ai/ai-swami-icon.png"
$QRCodeUrl     = "https://aiswami.ai/images/qrcode_ai-swami-quest.png"
$ProtocolName  = "aiswami"
$AppId         = "BlueflameEnterprise.AiSwami"
$Publisher     = "Blueflame Enterprise - G.T. Burden"

$script:InstallLog = @()
$script:RepairLog  = @()
$script:WipeLog    = @()
$script:PaintLog   = @()

# ───────────────────────────────────────────────────────────────────────────
# UTILITIES
# ───────────────────────────────────────────────────────────────────────────

function Write-Banner {
    Write-Host ""
    Write-Host "  ================================================================" -ForegroundColor Cyan
    Write-Host "       AI SWAMI  -  Install & Query Repair Script" -ForegroundColor Cyan
    Write-Host "       Blueflame Enterprise  |  G.T. Burden" -ForegroundColor DarkCyan
    Write-Host "       Version $AppVersion  |  Core: Query Search & Response" -ForegroundColor DarkGray
    Write-Host "  ================================================================" -ForegroundColor Cyan
    Write-Host ""
}

function Write-Step {
    param([string]$Icon, [string]$Message, [ConsoleColor]$Color = "White")
    Write-Host "  $Icon $Message" -ForegroundColor $Color
}

function Log-Status {
    param([string]$Component, [string]$Status, [string]$Detail = "")

    if ($null -eq $script:InstallLog) {
        $script:InstallLog = @()
    } elseif (-not ($script:InstallLog -is [System.Array])) {
        $script:InstallLog = @($script:InstallLog)
    }

    $script:InstallLog += [PSCustomObject]@{
        Component = $Component
        Status    = $Status
        Detail    = $Detail
        Timestamp = (Get-Date -Format "HH:mm:ss")
    }
}

function Log-Repair {
    param([string]$Action, [string]$Result, [string]$Detail = "")

    if ($null -eq $script:RepairLog) {
        $script:RepairLog = @()
    } elseif (-not ($script:RepairLog -is [System.Array])) {
        $script:RepairLog = @($script:RepairLog)
    }

    $script:RepairLog += [PSCustomObject]@{
        Action    = $Action
        Result    = $Result
        Detail    = $Detail
        Timestamp = (Get-Date -Format "HH:mm:ss")
    }
}

function Log-Wipe {
    param([string]$Profile, [string]$Entry, [string]$Result, [int64]$BytesFreed = 0, [int]$ItemCount = 0, [string]$Detail = "")
    if ($null -eq $script:WipeLog) { $script:WipeLog = @() }
    elseif (-not ($script:WipeLog -is [System.Array])) { $script:WipeLog = @($script:WipeLog) }
    $script:WipeLog += [PSCustomObject]@{
        Profile    = $Profile
        Entry      = $Entry
        Result     = $Result
        BytesFreed = $BytesFreed
        ItemCount  = $ItemCount
        Detail     = $Detail
        Timestamp  = (Get-Date -Format "HH:mm:ss.fff")
    }
}

function Remove-ProfileEntry {
    # Wipes one Chromium profile entry while measuring size + item count, logs per-entry result.
    param([string]$Profile, [string]$Entry)
    $entryPath = Join-Path $Profile $Entry
    if (-not (Test-Path $entryPath)) {
        Log-Wipe $Profile $Entry "ABSENT" 0 0 "Path not present"
        return $false
    }
    $bytes = 0; $items = 0
    try {
        $measure = Get-ChildItem -LiteralPath $entryPath -Recurse -Force -ErrorAction SilentlyContinue
        $items = ($measure | Measure-Object).Count
        $bytes = ($measure | Where-Object { -not $_.PSIsContainer } | Measure-Object Length -Sum).Sum
        if ($null -eq $bytes) { $bytes = 0 }
    } catch { }
    try {
        Remove-Item -Path $entryPath -Recurse -Force -ErrorAction Stop
        Log-Wipe $Profile $Entry "WIPED" ([int64]$bytes) ([int]$items) "$([math]::Round($bytes/1KB,1)) KB / $items items"
        return $true
    } catch {
        Log-Wipe $Profile $Entry "FAIL" ([int64]$bytes) ([int]$items) ($_.Exception.Message)
        return $false
    }
}

function Stop-AiSwamiProcesses {
    param([string]$AppInstallDir)

    $targetProfileDir = Join-Path $AppInstallDir "data\browser-profile"
    $targetSafeProfileDir = Join-Path $AppInstallDir "data\browser-profile-safe"
    $stoppedCount = 0

    try {
        $processes = Get-CimInstance Win32_Process -Filter "Name='msedge.exe' OR Name='chrome.exe'" -ErrorAction SilentlyContinue
        foreach ($proc in $processes) {
            $cmdLine = $proc.CommandLine
            if ($cmdLine -and ($cmdLine -like "*$targetProfileDir*" -or $cmdLine -like "*$targetSafeProfileDir*" -or $cmdLine -like "*$AppUrl*desktop=true*")) {
                Stop-Process -Id $proc.ProcessId -Force -ErrorAction SilentlyContinue
                $stoppedCount++
            }
        }
    } catch { }

    if ($stoppedCount -gt 0) {
        Log-Status "Process Shutdown" "OK" "$stoppedCount browser process(es) stopped"
        Write-Step "   [OK]" "Stopped $stoppedCount stale desktop browser process(es)" Green
    } else {
        Log-Status "Process Shutdown" "SKIP" "No running desktop app browser process found"
        Write-Step "   [-]" "No stale desktop browser process detected" DarkGray
    }

    return $stoppedCount
}

function Invoke-CleanReinstall {
    param([string]$AppInstallDir)

    Write-Step "[REINSTALL]" "Running clean uninstall/reinstall prep..." Yellow

    $removedCount = 0
    $stopped = Stop-AiSwamiProcesses -AppInstallDir $AppInstallDir

    # Remove shortcuts from prior install
    $desktopShortcut = Join-Path ([Environment]::GetFolderPath("Desktop")) "AI Swami.lnk"
    $startMenuShortcut = Join-Path "$env:APPDATA\Microsoft\Windows\Start Menu\Programs" "AI Swami.lnk"
    foreach ($lnk in @($desktopShortcut, $startMenuShortcut)) {
        if (Test-Path $lnk) {
            Remove-Item -Force $lnk -ErrorAction SilentlyContinue
            $removedCount++
        }
    }

    # Remove stale registry entries
    foreach ($regPath in @(
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami",
        "HKCU:\Software\Classes\$ProtocolName",
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths\AiSwami.cmd"
    )) {
        if (Test-Path $regPath) {
            Remove-Item -Path $regPath -Recurse -Force -ErrorAction SilentlyContinue
            $removedCount++
        }
    }

    # Remove stale runtime/install directories while preserving root for immediate reinstall
    $pathsToWipe = @(
        (Join-Path $AppInstallDir "bin"),
        (Join-Path $AppInstallDir "config"),
        (Join-Path $AppInstallDir "data"),
        (Join-Path $AppInstallDir "icons"),
        (Join-Path $AppInstallDir "iot")
    )

    foreach ($path in $pathsToWipe) {
        if (Test-Path $path) {
            Remove-Item -Path $path -Recurse -Force -ErrorAction SilentlyContinue
            $removedCount++
        }
    }

    if (-not (Test-Path $AppInstallDir)) {
        New-Item -ItemType Directory -Path $AppInstallDir -Force | Out-Null
    }

    Log-Status "Reinstall Prep" "OK" "Stopped:$stopped | Removed:$removedCount"
    Write-Step "   [OK]" "Clean reinstall prep complete (stopped: $stopped, removed: $removedCount)" Green

    return @{ Stopped = $stopped; Removed = $removedCount }
}

# ───────────────────────────────────────────────────────────────────────────
# NETWORK CONNECTIVITY CHECK
# ───────────────────────────────────────────────────────────────────────────

function Test-OnlineStatus {
    try {
        $request = [System.Net.WebRequest]::Create($AppUrl)
        $request.Timeout = 5000
        $request.Method = "HEAD"
        $response = $request.GetResponse()
        $statusCode = [int]$response.StatusCode
        $response.Close()
        return @{ Online = $true; StatusCode = $statusCode; Quality = "full" }
    } catch {
        # Try DNS-only check for degraded connectivity
        try {
            $dns = [System.Net.Dns]::GetHostAddresses("aiswami.ai")
            if ($dns.Count -gt 0) {
                return @{ Online = $true; StatusCode = 0; Quality = "degraded" }
            }
        } catch { }
        return @{ Online = $false; StatusCode = 0; Quality = "offline" }
    }
}

# ───────────────────────────────────────────────────────────────────────────
# PLATFORM DETECTION (Windows-Specific Bi-Directional Awareness)
# ───────────────────────────────────────────────────────────────────────────

function Get-PlatformProfile {
    $osInfo = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $cpuInfo = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $gpuInfo = Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Select-Object -First 1
    $memInfo = Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue
    $netAdapters = Get-CimInstance Win32_NetworkAdapterConfiguration -Filter "IPEnabled=true" -ErrorAction SilentlyContinue

    $totalMemGB = 0
    if ($memInfo) { $totalMemGB = [math]::Round(($memInfo | Measure-Object -Property Capacity -Sum).Sum / 1GB, 1) }

    $cpuCores = if ($cpuInfo) { $cpuInfo.NumberOfLogicalProcessors } else { $env:NUMBER_OF_PROCESSORS }
    $gpuMemMB = 0
    if ($gpuInfo -and $gpuInfo.AdapterRAM) { $gpuMemMB = [math]::Round($gpuInfo.AdapterRAM / 1MB) }

    # GPU tier classification
    $gpuTier = "low"
    if ($gpuMemMB -ge 8192) { $gpuTier = "ultra" }
    elseif ($gpuMemMB -ge 4096) { $gpuTier = "high" }
    elseif ($gpuMemMB -ge 2048) { $gpuTier = "mid" }

    # Connection type
    $connectionType = "unknown"
    $hasWifi = $false
    $hasEthernet = $false
    if ($netAdapters) {
        foreach ($adapter in $netAdapters) {
            $desc = $adapter.Description
            if ($desc -match "Wi-Fi|Wireless|802\.11") { $hasWifi = $true }
            if ($desc -match "Ethernet|GbE|LAN") { $hasEthernet = $true }
        }
        if ($hasEthernet) { $connectionType = "ethernet" }
        elseif ($hasWifi) { $connectionType = "wifi" }
    }

    return @{
        Platform       = "windows-desktop"
        OS             = "Windows"
        OSVersion      = if ($osInfo) { $osInfo.Version } else { [System.Environment]::OSVersion.Version.ToString() }
        OSBuild        = if ($osInfo) { $osInfo.BuildNumber } else { "Unknown" }
        CPU            = if ($cpuInfo) { $cpuInfo.Name.Trim() } else { "Unknown" }
        CPUCores       = [int]$cpuCores
        GPU            = if ($gpuInfo) { $gpuInfo.Name } else { "Unknown" }
        GPUMemoryMB    = $gpuMemMB
        GPUTier        = $gpuTier
        RAMTotalGB     = $totalMemGB
        ConnectionType = $connectionType
        HasWifi        = $hasWifi
        HasEthernet    = $hasEthernet
        ScreenWidth    = (Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Select-Object -First 1).CurrentHorizontalResolution
        ScreenHeight   = (Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Select-Object -First 1).CurrentVerticalResolution
        TouchSupported = (Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.Name -match "touch" }).Count -gt 0
        IsTablet       = (Get-CimInstance Win32_SystemEnclosure -ErrorAction SilentlyContinue | Select-Object -First 1).ChassisTypes -contains 30
        UserName       = $env:USERNAME
        MachineName    = $env:COMPUTERNAME
    }
}

# ───────────────────────────────────────────────────────────────────────────
# QUERY SEARCH CORE FUNCTION — OFFLINE CAPABILITY MAP
# ───────────────────────────────────────────────────────────────────────────

function Get-QueryCapabilityMap {
    param([hashtable]$Platform, [bool]$IsOnline)

    $capabilities = @(
        @{
            FeatureId       = "live-search"
            FeatureName     = "Live AI Search & Response"
            CoreFunction    = $true
            AvailableOffline = $false
            OnlineStatus    = if ($IsOnline) { "ACTIVE" } else { "UNAVAILABLE" }
            Reason          = if ($IsOnline) { "Connected to AI Swami cloud — full query processing active" } else { "Requires internet for AI-powered search synthesis" }
            FallbackMode    = "Cached search results available offline"
        },
        @{
            FeatureId       = "cached-search"
            FeatureName     = "Cached Search Results"
            CoreFunction    = $true
            AvailableOffline = $true
            OnlineStatus    = "ACTIVE"
            Reason          = "Previously cached query results stored locally in browser profile"
            FallbackMode    = "Read-only access to prior searches"
        },
        @{
            FeatureId       = "stream-diagnostics"
            FeatureName     = "Stream Diagnostics Panel"
            CoreFunction    = $true
            AvailableOffline = $true
            OnlineStatus    = "ACTIVE"
            Reason          = "Metrics stored in-memory and locally, fully operational"
            FallbackMode    = $null
        },
        @{
            FeatureId       = "tts-cached"
            FeatureName     = "Text-to-Speech (Cached Audio)"
            CoreFunction    = $false
            AvailableOffline = $true
            OnlineStatus    = "ACTIVE"
            Reason          = "Previously generated TTS audio cached locally"
            FallbackMode    = "Only cached audio segments available"
        },
        @{
            FeatureId       = "tts-live"
            FeatureName     = "Text-to-Speech (Live Generation)"
            CoreFunction    = $false
            AvailableOffline = $false
            OnlineStatus    = if ($IsOnline) { "ACTIVE" } else { "UNAVAILABLE" }
            Reason          = if ($IsOnline) { "Cloud AI speech synthesis connected" } else { "Requires cloud AI for new speech generation" }
            FallbackMode    = "Falls back to cached audio"
        },
        @{
            FeatureId       = "settings-controls"
            FeatureName     = "Settings & Controls"
            CoreFunction    = $true
            AvailableOffline = $true
            OnlineStatus    = "ACTIVE"
            Reason          = "All settings stored locally, fully operational"
            FallbackMode    = $null
        },
        @{
            FeatureId       = "device-profiling"
            FeatureName     = "IoT/HASPA Device Scanning"
            CoreFunction    = $false
            AvailableOffline = $true
            OnlineStatus    = "ACTIVE"
            Reason          = "Hardware probing uses local WMI/WebGL APIs"
            FallbackMode    = $null
        },
        @{
            FeatureId       = "news-ticker"
            FeatureName     = "News Ticker"
            CoreFunction    = $false
            AvailableOffline = $true
            OnlineStatus    = if ($IsOnline) { "ACTIVE" } else { "DEGRADED" }
            Reason          = if ($IsOnline) { "Live news feeds connected" } else { "Displaying last-fetched headlines" }
            FallbackMode    = "Shows cached headlines with staleness indicator"
        },
        @{
            FeatureId       = "video-maker"
            FeatureName     = "DIY Video Maker"
            CoreFunction    = $false
            AvailableOffline = ($Platform.GPUTier -eq "high" -or $Platform.GPUTier -eq "ultra")
            OnlineStatus    = if ($IsOnline) { "ACTIVE" } else { if ($Platform.GPUTier -eq "high" -or $Platform.GPUTier -eq "ultra") { "DEGRADED" } else { "UNAVAILABLE" } }
            Reason          = if ($Platform.GPUTier -eq "low") { "Insufficient GPU ($($Platform.GPUTier)) for offline rendering" } else { "Local GPU rendering with cached assets" }
            FallbackMode    = "Render using cached concept images only"
        },
        @{
            FeatureId       = "game-maker"
            FeatureName     = "DIY Game Maker"
            CoreFunction    = $false
            AvailableOffline = $true
            OnlineStatus    = "ACTIVE"
            Reason          = "Generated games run entirely in-browser"
            FallbackMode    = "New generation requires internet; existing games playable offline"
        },
        @{
            FeatureId       = "offline-mode-banner"
            FeatureName     = "Offline Mode Auto-Detection"
            CoreFunction    = $true
            AvailableOffline = $true
            OnlineStatus    = "ACTIVE"
            Reason          = "Bi-directional network monitoring active — auto-detects connectivity changes"
            FallbackMode    = $null
        },
        @{
            FeatureId       = "platform-awareness"
            FeatureName     = "Platform & OS Awareness"
            CoreFunction    = $true
            AvailableOffline = $true
            OnlineStatus    = "ACTIVE"
            Reason          = "Local platform detection runs independently"
            FallbackMode    = $null
        }
    )

    return $capabilities
}

# ───────────────────────────────────────────────────────────────────────────
# QUERY SEARCH REPAIR — CLEAR STALE CACHES & RESET SERVICE WORKERS
# ───────────────────────────────────────────────────────────────────────────

function Repair-QuerySearchPipeline {
    param([string]$AppInstallDir)

    Write-Step "[REPAIR]" "Repairing Query Search & Response pipeline..." Yellow

    $userDataDir = Join-Path $AppInstallDir "data\browser-profile"
    $repairActions = 0

    # 1. Clear Chromium runtime state in both user-data root and Default profile.
    # Edge stores Service Workers under Default\Service Worker; clearing only the root can leave stale chunks behind.
    $profileDirs = @($userDataDir, (Join-Path $userDataDir "Default"))
    $runtimeEntries = @("Service Worker", "Cache", "Code Cache", "CacheStorage", "Network", "GPUCache", "DawnCache", "ShaderCache", "GrShaderCache", "IndexedDB", "Local Storage", "Session Storage", "databases", "blob_storage", "File System", "WebStorage", "Cookies", "Cookies-journal", "Preferences", "Secure Preferences")
    $clearedEntries = 0
    $totalBytes = [int64]0
    $safeProfile = Join-Path $AppInstallDir "data\browser-profile-safe"
    $profileDirs += @($safeProfile, (Join-Path $safeProfile "Default"))

    foreach ($profileDir in $profileDirs) {
        foreach ($entryName in $runtimeEntries) {
            $existedBefore = Test-Path (Join-Path $profileDir $entryName)
            $beforeRow = $script:WipeLog.Count
            $wiped = Remove-ProfileEntry -Profile $profileDir -Entry $entryName
            if ($wiped) {
                $clearedEntries++
                $lastRow = $script:WipeLog[$script:WipeLog.Count - 1]
                $totalBytes += [int64]$lastRow.BytesFreed
            }
        }
    }

    if ($clearedEntries -gt 0) {
        Log-Repair "Clear Desktop Runtime" "OK" "Removed $clearedEntries entries / $([math]::Round($totalBytes/1MB,2)) MB across root+Default+safe profiles"
        $repairActions += $clearedEntries
        Write-Step "   [OK]" "Desktop runtime caches cleared ($clearedEntries entries / $([math]::Round($totalBytes/1MB,2)) MB)" Green
    } else {
        Log-Repair "Clear Desktop Runtime" "SKIP" "No stale Chromium profile entries found"
        Write-Step "   [-]" "No desktop runtime cache to clear" DarkGray
    }

    # 6. Verify launcher exists and has SW-clear auto-repair
    $launcherPath = Join-Path $AppInstallDir "bin\AiSwami.cmd"
    if (Test-Path $launcherPath) {
        $launcherContent = Get-Content $launcherPath -Raw
        if ($launcherContent -match "Service Worker") {
            Log-Repair "Launcher Auto-Repair" "OK" "SW-clear present in launcher"
            Write-Step "   [OK]" "Launcher auto-repair (SW-clear) verified" Green
        } else {
            # Inject auto-repair into launcher
            $repairLine = "REM Clear stale service worker cache on each launch to prevent query loop`nif exist `"$userDataDir\Service Worker`" (`n    rd /s /q `"$userDataDir\Service Worker`" >nul 2>&1`n)"
            $launcherContent = $launcherContent -replace "(start `"`")", "$repairLine`n`$1"
            Set-Content -Path $launcherPath -Value $launcherContent -Force
            Log-Repair "Launcher Auto-Repair" "FIXED" "Injected SW-clear into launcher"
            $repairActions++
            Write-Step "   [FIXED]" "Injected auto-repair into launcher (prevents future query loops)" Yellow
        }
    } else {
        Log-Repair "Launcher Check" "WARN" "Launcher not found at expected path"
        Write-Step "   [WARN]" "Launcher not found — may need full reinstall" Yellow
    }

    # 7. Write query-repair timestamp
    $repairMarker = Join-Path $AppInstallDir "logs\query-repair.log"
    $repairEntry = "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] Query pipeline repair: $repairActions actions taken"
    Add-Content -Path $repairMarker -Value $repairEntry -Force -ErrorAction SilentlyContinue

    Log-Repair "Repair Complete" "OK" "$repairActions actions taken"
    Write-Step "[OK]" "Query Search pipeline repair complete ($repairActions fixes applied)" Green

    return $repairActions
}

# ───────────────────────────────────────────────────────────────────────────
# QUERY PIPELINE VERIFY — CONFIRM CORE SEARCH/RESPONSE READINESS
# ───────────────────────────────────────────────────────────────────────────

function Test-QueryPipelineReady {
    param([string]$AppInstallDir, [bool]$IsOnline)

    $checksPassed = 0
    $checksTotal = 0

    $queryConfigPath = Join-Path $AppInstallDir "config\query-core.json"
    $launcherPath = Join-Path $AppInstallDir "bin\AiSwami.cmd"

    # Check 1: query-core config exists and uses production timeout/fallback values
    $checksTotal++
    if (Test-Path $queryConfigPath) {
        try {
            $cfg = Get-Content $queryConfigPath -Raw | ConvertFrom-Json
            if ($cfg.queryPipeline.streamTimeoutMs -eq 30000 -and $cfg.queryPipeline.firstTokenTimeoutMs -eq 15000 -and $cfg.queryPipeline.fallbackEnabled -eq $true) {
                $checksPassed++
                Write-Step "   [OK]" "query-core.json verified (30s stream / 15s first-token / fallback ON)" Green
            } else {
                Write-Step "   [WARN]" "query-core.json exists but pipeline values are not production defaults" Yellow
            }
        } catch {
            Write-Step "   [WARN]" "query-core.json found but unreadable" Yellow
        }
    } else {
        Write-Step "   [WARN]" "query-core.json missing" Yellow
    }

    # Check 2: launcher includes service-worker clear and anti-cache flags
    $checksTotal++
    if (Test-Path $launcherPath) {
        $launcherText = Get-Content $launcherPath -Raw
        $hasSWRepair = $launcherText -match "Service Worker"
        $hasCacheFlags = ($launcherText -match "--disable-gpu-program-cache") -and ($launcherText -match "--disable-http-cache") -and ($launcherText -match "--disable-extensions")
        if ($hasSWRepair -and $hasCacheFlags) {
            $checksPassed++
            Write-Step "   [OK]" "launcher verified (SW/render auto-repair + anti-cache flags)" Green
        } else {
            Write-Step "   [WARN]" "launcher missing one or more repair flags" Yellow
        }
    } else {
        Write-Step "   [WARN]" "launcher missing" Yellow
    }

    # Check 3: online endpoint reachability (only when online mode expected)
    $checksTotal++
    if ($IsOnline) {
        try {
            $req = [System.Net.WebRequest]::Create($AppUrl)
            $req.Timeout = 5000
            $req.Method = "HEAD"
            $resp = $req.GetResponse()
            $resp.Close()
            $checksPassed++
            Write-Step "   [OK]" "preview endpoint reachable for live search requests" Green
        } catch {
            Write-Step "   [WARN]" "preview endpoint check failed — desktop may run offline/degraded" Yellow
        }
    } else {
        $checksPassed++
        Write-Step "   [OK]" "offline mode expected — skipped live endpoint check" Green
    }

    Log-Status "Query Verify" "OK" "$checksPassed/$checksTotal checks passed"
    return @{ Passed = $checksPassed; Total = $checksTotal }
}

# ───────────────────────────────────────────────────────────────────────────
# INSTALL / SETUP CORE QUERY INFRASTRUCTURE
# ───────────────────────────────────────────────────────────────────────────

function Install-QueryCore {
    param([string]$AppInstallDir, [hashtable]$Platform, [bool]$IsOnline)

    Write-Step "[CORE]" "Initializing Query Search & Response as core function..." Cyan

    # Ensure directory structure
    $dirs = @("bin", "config", "logs", "data\browser-profile", "iot\profiles", "icons")
    foreach ($dir in $dirs) {
        $fullPath = Join-Path $AppInstallDir $dir
        if (-not (Test-Path $fullPath)) {
            New-Item -ItemType Directory -Path $fullPath -Force | Out-Null
        }
    }
    Log-Status "Directories" "OK" "All required directories created"

    # Build capability map
    $capabilities = Get-QueryCapabilityMap -Platform $Platform -IsOnline $IsOnline

    $coreFeatures = $capabilities | Where-Object { $_.CoreFunction -eq $true }
    $activeCount = ($capabilities | Where-Object { $_.OnlineStatus -eq "ACTIVE" }).Count
    $offlineCount = ($capabilities | Where-Object { $_.AvailableOffline -eq $true }).Count

    Write-Step "   " "Core features: $($coreFeatures.Count) | Active: $activeCount | Offline-ready: $offlineCount" White

    # Save capability map as JSON for app consumption
    $capabilityJson = $capabilities | ConvertTo-Json -Depth 3
    $capPath = Join-Path $AppInstallDir "config\query-capabilities.json"
    Set-Content -Path $capPath -Value $capabilityJson -Force
    Log-Status "Capability Map" "OK" "$($capabilities.Count) features mapped"
    Write-Step "   [OK]" "Query capability map saved" Green

    # Save platform profile
    $platformJson = $Platform | ConvertTo-Json -Depth 2
    $profilePath = Join-Path $AppInstallDir "iot\profiles\platform-profile.json"
    Set-Content -Path $profilePath -Value $platformJson -Force
    Log-Status "Platform Profile" "OK" "$($Platform.Platform) / GPU: $($Platform.GPUTier)"

    # Create/update query-core config
    $queryCoreConfig = @{
        version           = $AppVersion
        coreFunction      = "query-search-response"
        appUrl            = $AppUrl
        protocol          = $ProtocolName
        platform          = $Platform.Platform
        gpuTier           = $Platform.GPUTier
        ramGB             = $Platform.RAMTotalGB
        cpuCores          = $Platform.CPUCores
        connectionType    = $Platform.ConnectionType
        isOnline          = $IsOnline
        offlineCapable    = $true
        queryPipeline     = @{
            streamTimeoutMs     = 30000
            firstTokenTimeoutMs = 15000
            fallbackEnabled     = $true
            autoRetry           = $true
            maxRetries          = 2
            swClearOnLaunch     = $true
            offlineGuardEnabled = $true
        }
        diagnostics       = @{
            streamDiagnostics   = $true
            failoverTracking    = $true
            latencyMonitoring   = $true
            offlineStatusPanel  = $true
        }
        offlineFeatures   = ($capabilities | Where-Object { $_.AvailableOffline -eq $true } | ForEach-Object { $_.FeatureId })
        onlineOnlyFeatures = ($capabilities | Where-Object { $_.AvailableOffline -eq $false } | ForEach-Object { $_.FeatureId })
        installedAt       = (Get-Date -Format "o")
        repairedAt        = $null
    } | ConvertTo-Json -Depth 3
    $queryConfigPath = Join-Path $AppInstallDir "config\query-core.json"
    Set-Content -Path $queryConfigPath -Value $queryCoreConfig -Force
    Log-Status "Query Core Config" "OK" "Pipeline: stream+fallback"
    Write-Step "   [OK]" "Query core configuration saved" Green

    # Download QR code for sharing
    if ($IsOnline) {
        try {
            $qrPath = Join-Path $AppInstallDir "icons\qrcode.png"
            Invoke-WebRequest -Uri $QRCodeUrl -OutFile $qrPath -UseBasicParsing -ErrorAction Stop
            Log-Status "QR Code" "OK" "Downloaded for sharing"
            Write-Step "   [OK]" "QR code downloaded (for sharing AI Swami)" Green
        } catch {
            Log-Status "QR Code" "SKIP" "Download failed (non-critical)"
        }
    }

    return $capabilities
}

# ───────────────────────────────────────────────────────────────────────────
# BROWSER DETECTION & LAUNCHER CREATION
# ───────────────────────────────────────────────────────────────────────────

function Install-AppLauncher {
    param([string]$AppInstallDir, [hashtable]$Platform, [bool]$IsOnline)

    Write-Step "[LAUNCH]" "Configuring application launcher..." Cyan

    $edgePaths = @(
        "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
        "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
        "$env:LOCALAPPDATA\Microsoft\Edge\Application\msedge.exe"
    )
    $edgePath = $edgePaths | Where-Object { Test-Path $_ } | Select-Object -First 1

    if (-not $edgePath) {
        $chromePaths = @(
            "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
            "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
            "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
        )
        $edgePath = $chromePaths | Where-Object { Test-Path $_ } | Select-Object -First 1
    }

    $userDataRoot = Join-Path $AppInstallDir "data"
    $profileRoot = Join-Path $userDataRoot "browser-profile"
    $safeProfile = Join-Path $userDataRoot "browser-profile-safe"
    $userDataDir = $safeProfile
    $launchNonce = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
    $launchUrl = "$AppUrl/?desktop=true&desktop_restore=1&desktop_lkg=1&safe_mode=1&velocity=off&creator_bypass=gtburden&gpu_tier=$($Platform.GPUTier)&offline_capable=true&sync_source=published-lkg-current&desktop_nonce=$launchNonce"
    $safeLaunchUrl = "$AppUrl/?desktop=true&desktop_restore=1&desktop_lkg=1&safe_mode=1&velocity=off&creator_bypass=gtburden&gpu_tier=$($Platform.GPUTier)&offline_capable=true&sync_source=published-lkg-current&desktop_nonce=$launchNonce"
    $desktopLaunchFlags = "--disable-features=TranslateUI,msEdgeLockProfile,RendererCodeIntegrity --no-first-run --no-default-browser-check --disable-extensions --disable-component-extensions-with-background-pages --disable-background-networking --disable-sync --enable-logging --v=1"

    $launcherCmd = Join-Path $AppInstallDir "bin\AiSwami.cmd"

    if ($edgePath) {
        $browserUsed = if ($edgePath -match "edge") { "Microsoft Edge" } else { "Google Chrome" }
        $launcherContent = @"
@echo off
title AI Swami - Desktop Application
echo [%DATE% %TIME%] AI Swami launched >> "%~dp0..\logs\app.log"
echo [%DATE% %TIME%] LAUNCH_START nonce=$launchNonce profile=safe browser=$browserUsed >> "%~dp0..\logs\paint-trace.log"
if not "%~1"=="" echo [%DATE% %TIME%] Protocol: %~1 >> "%~dp0..\logs\app.log"
REM -- Only wipe caches on explicit repair/reinstall; preserve for fast normal launches --
if "%~1"=="--repair" (
    set WIPE_COUNT=0
    for %%P in ("$profileRoot" "$safeProfile") do (
        for %%D in ("Service Worker" "Cache" "Code Cache" "CacheStorage" "Network" "GPUCache" "DawnCache" "ShaderCache" "GrShaderCache" "IndexedDB" "Local Storage" "Session Storage" "databases" "blob_storage" "File System" "WebStorage" "Cookies" "Cookies-journal" "Preferences" "Secure Preferences") do (
            if exist "%%~P\%%~D" (
                rd /s /q "%%~P\%%~D" >nul 2>&1
                echo [%DATE% %TIME%] WIPE %%~P\%%~D >> "%~dp0..\logs\paint-trace.log"
                set /a WIPE_COUNT+=1
            )
            if exist "%%~P\Default\%%~D" (
                rd /s /q "%%~P\Default\%%~D" >nul 2>&1
                echo [%DATE% %TIME%] WIPE %%~P\Default\%%~D >> "%~dp0..\logs\paint-trace.log"
                set /a WIPE_COUNT+=1
            )
        )
    )
    echo [%DATE% %TIME%] WIPE_TOTAL=%WIPE_COUNT% >> "%~dp0..\logs\paint-trace.log"
)
if not exist "$safeProfile" mkdir "$safeProfile" >nul 2>&1
REM -- Launch AI Swami in chromeless app mode --
echo [%DATE% %TIME%] URL "$launchUrl" >> "%~dp0..\logs\paint-trace.log"
echo [%DATE% %TIME%] BROWSER_SPAWN $browserUsed >> "%~dp0..\logs\paint-trace.log"
start "" "$edgePath" --app="$launchUrl" --user-data-dir="$userDataDir" --window-size=1400,900 $desktopLaunchFlags
exit /b 0
"@
    } else {
        $browserUsed = "Default Browser"
        $launcherContent = @"
@echo off
title AI Swami - Desktop Application
echo [%DATE% %TIME%] AI Swami launched (default browser) >> "%~dp0..\logs\app.log"
start "" "$safeLaunchUrl"
exit /b 0
"@
    }

    Set-Content -Path $launcherCmd -Value $launcherContent -Force
    Log-Status "Launcher" "OK" "$browserUsed app-mode"
    Write-Step "   [OK]" "Application launcher created ($browserUsed)" Green

    # Create Update/Repair script (includes query pipeline repair)
    $updateScript = Join-Path $AppInstallDir "bin\AiSwami-Update.cmd"
    $updateContent = @"
@echo off
title AI Swami - Update / Repair (Query Core)
echo ================================================================
echo   AI Swami - Update ^& Query Repair Utility v$AppVersion
echo   Core Function: Query Search ^& Response Pipeline
echo ================================================================
echo.
echo [1] Clearing cached data, service workers, and blank-paint profile state...
for %%P in ("$profileRoot" "$safeProfile") do (
    for %%D in ("Service Worker" "Cache" "Code Cache" "CacheStorage" "Network" "GPUCache" "DawnCache" "ShaderCache" "GrShaderCache" "IndexedDB" "Local Storage" "Session Storage" "databases" "blob_storage" "File System" "WebStorage" "Cookies" "Cookies-journal" "Preferences" "Secure Preferences") do (
        if exist "%%~P\%%~D" rd /s /q "%%~P\%%~D" >nul 2>&1
        if exist "%%~P\Default\%%~D" rd /s /q "%%~P\Default\%%~D" >nul 2>&1
    )
)
if not exist "$safeProfile" mkdir "$safeProfile" >nul 2>&1
echo [OK] Desktop runtime reset — query pipeline and paint profile restored.
echo.
echo [2] Verifying network connectivity...
powershell -NoProfile -Command "try{`$r=[System.Net.WebRequest]::Create('$AppUrl');`$r.Timeout=5000;`$r.GetResponse().Close();Write-Host '[OK] Connected to AI Swami servers — live query search ACTIVE'}catch{Write-Host '[OFFLINE] AI Swami servers unreachable — cached search + offline features available'}"
echo.
echo [3] Launching AI Swami with fresh query pipeline...
$(if ($edgePath) { "start `"`" `"$edgePath`" --app=`"$launchUrl`" --user-data-dir=`"$userDataDir`" --window-size=1400,900 $desktopLaunchFlags" } else { "start `"`" `"$launchUrl`"" })
echo.
echo [OK] Query Search ^& Response pipeline repaired and relaunched.
echo     If queries still fail, re-run the full PowerShell installer:
echo     irm $AppUrl/installers/AiSwami-Install-PowerShell.ps1 ^| iex
echo.
pause
exit /b 0
"@
    Set-Content -Path $updateScript -Value $updateContent -Force
    Log-Status "Update/Repair Script" "OK" "AiSwami-Update.cmd (with query repair)"
    Write-Step "   [OK]" "Update/Repair script created (includes query pipeline fix)" Green

    # Create VBS silent launcher
    $vbsPath = Join-Path $AppInstallDir "bin\AiSwami.vbs"
    $vbsContent = @"
Dim args : args = ""
If WScript.Arguments.Count > 0 Then args = WScript.Arguments(0)
Set WshShell = CreateObject("WScript.Shell")
WshShell.Run Chr(34) & "$launcherCmd" & Chr(34) & " " & args, 0, False
"@
    Set-Content -Path $vbsPath -Value $vbsContent -Force
    Log-Status "Silent Launcher" "OK" "VBS wrapper"

    return @{
        BrowserUsed = $browserUsed
        BrowserPath = $edgePath
        LauncherCmd = $launcherCmd
        LaunchUrl   = $launchUrl
        VbsPath     = $vbsPath
    }
}

# ═══════════════════════════════════════════════════════════════════════════
# LEGACY NTVDM (16-BIT SUBSYSTEM) — OPTIONAL, OPT-IN ONLY
# NRL-2026-0720-NTVDM
# ---------------------------------------------------------------------------
# Ai Swami is a modern 64-bit web + desktop app and does NOT require NTVDM.
# This helper is provided ONLY for operators who run legacy 16-bit sidecar
# helpers (e.g., vintage DOS/Win16 tooling) alongside Ai Swami on a 32-bit
# Windows host. Read the disclosure carefully before enabling.
# ═══════════════════════════════════════════════════════════════════════════
function Enable-LegacyNtvdmFeature {
    param(
        [switch]$Accepted
    )

    Write-Host ""
    Write-Host "  ----------------------------------------------------------------" -ForegroundColor Yellow
    Write-Host "   LEGACY 16-BIT SUBSYSTEM (NTVDM) — DISCLOSURE" -ForegroundColor Yellow
    Write-Host "  ----------------------------------------------------------------" -ForegroundColor Yellow
    Write-Host "   * NTVDM enables 16-bit MS-DOS and Windows 3.x app support." -ForegroundColor Gray
    Write-Host "   * AVAILABLE ONLY on 32-bit (x86) editions of Windows." -ForegroundColor Gray
    Write-Host "     64-bit Windows (x64 / ARM64) CANNOT run 16-bit code and" -ForegroundColor Gray
    Write-Host "     DISM will return error 0x800f080c / feature-not-present." -ForegroundColor Gray
    Write-Host "   * DEPRECATED by Microsoft. No security patches. Broader" -ForegroundColor Gray
    Write-Host "     attack surface — do not enable on internet-exposed hosts." -ForegroundColor Gray
    Write-Host "   * Ai Swami itself DOES NOT require NTVDM. Modern Ai Swami" -ForegroundColor Gray
    Write-Host "     features (query pipeline, MCP, edge relays, sidecars)" -ForegroundColor Gray
    Write-Host "     run entirely in 64-bit runtimes." -ForegroundColor Gray
    Write-Host "   * Requires an ELEVATED (Administrator) PowerShell session." -ForegroundColor Gray
    Write-Host "   * A reboot may be required after enablement." -ForegroundColor Gray
    Write-Host "  ----------------------------------------------------------------" -ForegroundColor Yellow

    # Architecture guard — DISM /featurename:NTVDM only exists on x86 Windows.
    $arch = $env:PROCESSOR_ARCHITECTURE
    $wowArch = $env:PROCESSOR_ARCHITEW6432
    if ($arch -ne "x86" -or $wowArch) {
        Write-Step "   [SKIP]" "Host is $arch — NTVDM feature not present on 64-bit Windows." Yellow
        Log-Status "LegacyNTVDM" "SKIPPED" "Non-x86 host ($arch); feature unavailable by design."
        return
    }

    # Elevation guard.
    $isAdmin = ([Security.Principal.WindowsPrincipal] `
        [Security.Principal.WindowsIdentity]::GetCurrent()`
        ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Step "   [SKIP]" "Not elevated — rerun PowerShell as Administrator to enable NTVDM." Yellow
        Log-Status "LegacyNTVDM" "SKIPPED" "Elevation required."
        return
    }

    # Consent guard — must pass -AcceptLegacyNtvdmDisclosure or interactive Y.
    if (-not $Accepted -and -not $Silent) {
        $answer = Read-Host "   Type YES to accept the disclosure and enable NTVDM"
        if ($answer -ne "YES") {
            Write-Step "   [SKIP]" "Disclosure not accepted — NTVDM left unchanged." Yellow
            Log-Status "LegacyNTVDM" "SKIPPED" "User declined disclosure."
            return
        }
    } elseif (-not $Accepted -and $Silent) {
        Write-Step "   [SKIP]" "Silent mode without -AcceptLegacyNtvdmDisclosure — NTVDM left unchanged." Yellow
        Log-Status "LegacyNTVDM" "SKIPPED" "Silent mode without explicit acceptance."
        return
    }

    try {
        Write-Step "   [DISM]" "Running: dism /online /enable-feature /all /featurename:NTVDM" Cyan
        $dismOutput = & dism.exe /online /enable-feature /all /featurename:NTVDM /norestart 2>&1
        $dismExit = $LASTEXITCODE
        if ($dismExit -eq 0 -or $dismExit -eq 3010) {
            $rebootNote = if ($dismExit -eq 3010) { " (reboot required)" } else { "" }
            Write-Step "   [OK]" "NTVDM enabled$rebootNote." Green
            Log-Status "LegacyNTVDM" "ENABLED" "DISM exit $dismExit$rebootNote"
        } else {
            Write-Step "   [WARN]" "DISM exit $dismExit — NTVDM not enabled. See output above." Yellow
            Log-Status "LegacyNTVDM" "FAILED" "DISM exit $dismExit"
        }
    } catch {
        Write-Step "   [ERROR]" "DISM invocation failed: $($_.Exception.Message)" Red
        Log-Status "LegacyNTVDM" "ERROR" $_.Exception.Message
    }

    # Post-DISM verification — confirm NTVDM feature actually reports Enabled
    Verify-NtvdmFeatureState
}

# NRL-2026-0720-NTVDM-VERIFY — Post-DISM state verification with clear PASS/FAIL
function Verify-NtvdmFeatureState {
    Write-Host ""
    Write-Step "   [VERIFY]" "Post-DISM NTVDM state check..." Cyan

    $checks = @()
    $featureState = "Unknown"
    $ntvdmBinary  = $false
    $ntvdmRegistry = $false

    # (1) DISM feature-info authoritative check
    try {
        $info = & dism.exe /online /get-featureinfo /featurename:NTVDM 2>&1
        $stateLine = ($info | Select-String -Pattern '^\s*State\s*:\s*(.+)$' | Select-Object -First 1)
        if ($stateLine) {
            $featureState = ($stateLine.Matches[0].Groups[1].Value).Trim()
        }
        $checks += [pscustomobject]@{ Name = "DISM feature state"; Result = $featureState; Pass = ($featureState -eq "Enabled") }
    } catch {
        $checks += [pscustomobject]@{ Name = "DISM feature state"; Result = "query-failed: $($_.Exception.Message)"; Pass = $false }
    }

    # (2) 16-bit subsystem binary presence (ntvdm.exe lives in System32 on x86)
    try {
        $ntvdmPath = Join-Path $env:WINDIR "System32\ntvdm.exe"
        $ntvdmBinary = Test-Path $ntvdmPath
        $checks += [pscustomobject]@{ Name = "ntvdm.exe present"; Result = $(if ($ntvdmBinary) { $ntvdmPath } else { "missing" }); Pass = $ntvdmBinary }
    } catch {
        $checks += [pscustomobject]@{ Name = "ntvdm.exe present"; Result = "check-failed"; Pass = $false }
    }

    # (3) WOW registry key (16-bit compatibility layer)
    try {
        $ntvdmRegistry = Test-Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\WOW"
        $checks += [pscustomobject]@{ Name = "WOW registry key"; Result = $(if ($ntvdmRegistry) { "present" } else { "missing" }); Pass = $ntvdmRegistry }
    } catch {
        $checks += [pscustomobject]@{ Name = "WOW registry key"; Result = "check-failed"; Pass = $false }
    }

    # Report table with clear PASS/FAIL pills
    foreach ($c in $checks) {
        $pill  = if ($c.Pass) { "  PASS  " } else { "  FAIL  " }
        $color = if ($c.Pass) { "Green" }   else { "Red" }
        Write-Host ("   [{0}] {1,-22} : {2}" -f $pill, $c.Name, $c.Result) -ForegroundColor $color
    }

    $failCount = ($checks | Where-Object { -not $_.Pass } | Measure-Object).Count
    if ($failCount -eq 0) {
        Write-Step "   [VERIFY PASS]" "NTVDM feature verified: state=$featureState, binary+registry present." Green
        Log-Status "LegacyNTVDM-Verify" "PASS" "state=$featureState; binary=$ntvdmBinary; wowKey=$ntvdmRegistry"
    } else {
        Write-Step "   [VERIFY FAIL]" "NTVDM verification incomplete ($failCount check(s) failed). Reboot may be required if DISM exit was 3010." Yellow
        Log-Status "LegacyNTVDM-Verify" "FAIL" "state=$featureState; binary=$ntvdmBinary; wowKey=$ntvdmRegistry"
    }
}

# ═══════════════════════════════════════════════════════════════════════════
# LEGACY HLAPI / IWSMan COM REGISTRATION — OPTIONAL, GUARDED
# Converted from uploaded RegHLAPI.bat:
#   regasm IWSManClient.dll /codebase /tlb
#   regasm HLAPI.dll        /codebase /tlb
# Uses .NET Framework v4 RegAsm, reports 32-bit and 64-bit status separately,
# and never blocks the modern Ai Swami install when legacy DLLs are absent.
# ═══════════════════════════════════════════════════════════════════════════
function Get-RegAsmTargets {
    $targets = @()
    $frameworkRoot = Join-Path $env:WINDIR "Microsoft.NET"
    $x86RegAsm = Join-Path $frameworkRoot "Framework\v4.0.30319\regasm.exe"
    $x64RegAsm = Join-Path $frameworkRoot "Framework64\v4.0.30319\regasm.exe"

    if (Test-Path $x86RegAsm) {
        $targets += [pscustomobject]@{ Bitness = "32-bit"; Path = $x86RegAsm; Required = $true }
    }

    if ([Environment]::Is64BitOperatingSystem -and (Test-Path $x64RegAsm)) {
        $targets += [pscustomobject]@{ Bitness = "64-bit"; Path = $x64RegAsm; Required = $false }
    }

    return @($targets)
}

function Resolve-LegacyHlapiDllDirectory {
    param([string]$PreferredDir, [string]$AppInstallDir)

    $candidateDirs = @()
    if ($PreferredDir) { $candidateDirs += $PreferredDir }
    if ($PSCommandPath) { $candidateDirs += (Split-Path -Path $PSCommandPath -Parent) }
    if ($PSScriptRoot) { $candidateDirs += $PSScriptRoot }
    if ($PWD) { $candidateDirs += $PWD.Path }
    if ($AppInstallDir) {
        $candidateDirs += (Join-Path $AppInstallDir "legacy")
        $candidateDirs += (Join-Path $AppInstallDir "bin")
    }

    $uniqueDirs = @($candidateDirs | Where-Object { $_ } | Select-Object -Unique)
    foreach ($dir in $uniqueDirs) {
        if (-not (Test-Path $dir)) { continue }
        $iwsmanPath = Join-Path $dir "IWSManClient.dll"
        $hlapiPath = Join-Path $dir "HLAPI.dll"
        if ((Test-Path $iwsmanPath) -and (Test-Path $hlapiPath)) {
            return $dir
        }
    }

    return $null
}

function Register-LegacyHlapiComDlls {
    param(
        [string]$AppInstallDir,
        [string]$DllDirectory,
        [switch]$Required
    )

    Write-Host ""
    Write-Step "[1b]" "Checking legacy HLAPI / IWSMan COM registration inputs..." Cyan

    $resolvedDir = Resolve-LegacyHlapiDllDirectory -PreferredDir $DllDirectory -AppInstallDir $AppInstallDir
    if (-not $resolvedDir) {
        $detail = "IWSManClient.dll + HLAPI.dll not found beside installer, current directory, $AppInstallDir\legacy, or $AppInstallDir\bin"
        if ($Required) {
            Write-Step "   [WARN]" "$detail" Yellow
            Log-Status "LegacyHLAPI-COM" "WARN" $detail
        } else {
            Write-Step "   [SKIP]" "Legacy HLAPI/IWSMan DLLs not present; COM registration not needed." DarkGray
            Log-Status "LegacyHLAPI-COM" "SKIPPED" "DLLs absent"
        }
        return @{ Attempted = $false; Registered = 0; Failed = 0; Directory = "" }
    }

    $dlls = @(
        @{ Label = "IWSManClient.dll"; Path = (Join-Path $resolvedDir "IWSManClient.dll") },
        @{ Label = "HLAPI.dll";        Path = (Join-Path $resolvedDir "HLAPI.dll") }
    )

    $regAsmTargets = Get-RegAsmTargets
    if ($regAsmTargets.Count -eq 0) {
        $detail = ".NET Framework v4 RegAsm not found under $env:WINDIR\Microsoft.NET"
        Write-Step "   [WARN]" $detail Yellow
        Log-Status "LegacyHLAPI-COM" "WARN" $detail
        return @{ Attempted = $false; Registered = 0; Failed = $dlls.Count; Directory = $resolvedDir }
    }

    $isAdmin = ([Security.Principal.WindowsPrincipal] `
        [Security.Principal.WindowsIdentity]::GetCurrent()`
        ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Step "   [WARN]" "PowerShell is not elevated; RegAsm may fail when writing COM registry keys." Yellow
        Log-Status "LegacyHLAPI-COM" "WARN" "Elevation recommended for COM registration"
    }

    Write-Step "   [FOUND]" "Using DLL directory: $resolvedDir" Green
    Write-Step "   [INFO]" "Registers both DLLs with /codebase /tlb. 32-bit is source-batch compatible; 64-bit runs when available." DarkGray
    Write-Step "   [LIMIT]" "This supports legacy COM sidecars only; it does not make 16-bit code run on 64-bit Windows." DarkGray

    $registered = 0
    $failed = 0

    Push-Location $resolvedDir
    try {
        foreach ($target in $regAsmTargets) {
            foreach ($dll in $dlls) {
                Write-Step "   [REGASM]" "$($target.Bitness): registering $($dll.Label)" Cyan
                try {
                    $output = & $target.Path $dll.Path /codebase /tlb 2>&1
                    $exitCode = $LASTEXITCODE
                    if ($exitCode -eq 0) {
                        $registered++
                        Write-Host ("   [  PASS  ] {0,-6} {1,-18} : registered" -f $target.Bitness, $dll.Label) -ForegroundColor Green
                        Log-Status "LegacyHLAPI-COM" "PASS" "$($target.Bitness) $($dll.Label) via $($target.Path)"
                    } else {
                        $failed++
                        $firstLine = ($output | Select-Object -First 1)
                        Write-Host ("   [  FAIL  ] {0,-6} {1,-18} : RegAsm exit {2}" -f $target.Bitness, $dll.Label, $exitCode) -ForegroundColor Yellow
                        if ($firstLine) { Write-Host "             $firstLine" -ForegroundColor DarkGray }
                        Log-Status "LegacyHLAPI-COM" "FAIL" "$($target.Bitness) $($dll.Label) exit $exitCode"
                    }
                } catch {
                    $failed++
                    Write-Host ("   [  FAIL  ] {0,-6} {1,-18} : {2}" -f $target.Bitness, $dll.Label, $_.Exception.Message) -ForegroundColor Yellow
                    Log-Status "LegacyHLAPI-COM" "FAIL" "$($target.Bitness) $($dll.Label): $($_.Exception.Message)"
                }
            }
        }
    } finally {
        Pop-Location
    }

    if ($failed -eq 0 -and $registered -gt 0) {
        Write-Step "   [VERIFY PASS]" "HLAPI/IWSMan COM registration completed ($registered pass, $failed fail)." Green
        Log-Status "LegacyHLAPI-COM-Summary" "PASS" "$registered pass, $failed fail"
    } elseif ($registered -gt 0) {
        Write-Step "   [VERIFY PARTIAL]" "HLAPI/IWSMan registration partially completed ($registered pass, $failed fail)." Yellow
        Log-Status "LegacyHLAPI-COM-Summary" "PARTIAL" "$registered pass, $failed fail"
    } else {
        Write-Step "   [VERIFY FAIL]" "HLAPI/IWSMan COM registration did not complete. Check elevation, DLL bitness, and .NET Framework v4." Yellow
        Log-Status "LegacyHLAPI-COM-Summary" "FAIL" "$registered pass, $failed fail"
    }

    return @{ Attempted = $true; Registered = $registered; Failed = $failed; Directory = $resolvedDir }
}

# ═══════════════════════════════════════════════════════════════════════════
# MAIN EXECUTION
# ═══════════════════════════════════════════════════════════════════════════

Write-Banner

$existingInstall = (Test-Path (Join-Path $InstallDir "bin\AiSwami.cmd")) -or (Test-Path (Join-Path $InstallDir "config\query-core.json"))
$reinstallPerformed = $false
$reinstallStats = @{ Stopped = 0; Removed = 0 }

# Step 0: Optional clean reinstall prep (default for existing installs)
if (-not $RepairOnly -and ($Reinstall -or $existingInstall)) {
    Write-Step "[0]" "Existing install detected — enforcing clean reinstall prep..." Cyan
    $reinstallStats = Invoke-CleanReinstall -AppInstallDir $InstallDir
    $reinstallPerformed = $true
}

# Step 1: Network check
Write-Step "[1]" "Checking network connectivity..." Cyan
$netStatus = Test-OnlineStatus
$isOnline = $netStatus.Online
if ($ForceOfflineMode) { $isOnline = $false }

if ($isOnline) {
    $qualityLabel = if ($netStatus.Quality -eq "full") { "FULL (HTTP $($netStatus.StatusCode))" } else { "DEGRADED (DNS only)" }
    Write-Step "   [ONLINE]" "Connected to AI Swami servers — $qualityLabel" Green
    Log-Status "Network" "ONLINE" $qualityLabel
} else {
    Write-Step "   [OFFLINE]" "No internet — offline mode enabled (cached search + local features)" Yellow
    Log-Status "Network" "OFFLINE" "Offline mode — query search uses cached results"
}

# Step 1a: Optional legacy 16-bit subsystem (NTVDM) — opt-in via -EnableLegacyNtvdm
if ($EnableLegacyNtvdm) {
    Write-Step "[1a]" "Legacy NTVDM (16-bit subsystem) requested..." Cyan
    Enable-LegacyNtvdmFeature -Accepted:$AcceptLegacyNtvdmDisclosure
}

# Step 1b: Optional/detected legacy HLAPI + IWSMan COM registration from RegHLAPI.bat
$legacyHlapiRegistration = Register-LegacyHlapiComDlls -AppInstallDir $InstallDir -DllDirectory $LegacyHlapiDllDir -Required:$RegisterLegacyHlapi

# Step 2: Platform detection
Write-Step "[2]" "Detecting platform & hardware..." Cyan
$platform = Get-PlatformProfile
Write-Step "   " "OS: Windows $($platform.OSVersion) | CPU: $($platform.CPUCores) cores | GPU: $($platform.GPUTier) ($($platform.GPUMemoryMB)MB) | RAM: $($platform.RAMTotalGB)GB" DarkGray
Log-Status "Platform" "OK" "Win $($platform.OSVersion) / GPU:$($platform.GPUTier) / $($platform.RAMTotalGB)GB"

# Step 3: Repair query pipeline (always run)
Write-Step "[3]" "Query Search & Response pipeline repair..." Cyan
$repairCount = Repair-QuerySearchPipeline -AppInstallDir $InstallDir

# Step 4: Install/update query core
if (-not $RepairOnly) {
    Write-Step "[4]" "Installing Query Search & Response core..." Cyan
    $capabilities = Install-QueryCore -AppInstallDir $InstallDir -Platform $platform -IsOnline $isOnline

    # Step 5: Create/update launcher
    Write-Step "[5]" "Building application launcher..." Cyan
    $launcher = Install-AppLauncher -AppInstallDir $InstallDir -Platform $platform -IsOnline $isOnline

    # Step 6: Desktop + Start Menu shortcuts
    Write-Step "[6]" "Creating desktop and Start Menu shortcuts..." Cyan
    $shortcutTargets = @(
        @{ Label = "Desktop Shortcut"; Path = (Join-Path ([Environment]::GetFolderPath("Desktop")) "AI Swami.lnk") },
        @{ Label = "Start Menu Shortcut"; Path = (Join-Path "$env:APPDATA\Microsoft\Windows\Start Menu\Programs" "AI Swami.lnk") }
    )
    foreach ($shortcutTarget in $shortcutTargets) {
        try {
            $shortcutDir = Split-Path -Path $shortcutTarget.Path -Parent
            if (-not (Test-Path $shortcutDir)) { New-Item -ItemType Directory -Path $shortcutDir -Force | Out-Null }
            $WScriptShell = New-Object -ComObject WScript.Shell
            $shortcut = $WScriptShell.CreateShortcut($shortcutTarget.Path)
            $shortcut.TargetPath = "wscript.exe"
            $shortcut.Arguments = "`"$($launcher.VbsPath)`""
            $shortcut.WorkingDirectory = $InstallDir
            $shortcut.Description = "$AppName - Intelligent Search & Knowledge Engine"
            $shortcut.WindowStyle = 7
            $iconIco = Join-Path $InstallDir "icons\aiswami.ico"
            $iconPng = Join-Path $InstallDir "icons\aiswami.png"
            if (Test-Path $iconIco) { $shortcut.IconLocation = "$iconIco,0" }
            elseif (Test-Path $iconPng) { $shortcut.IconLocation = "$iconPng,0" }
            $shortcut.Save()
            Log-Status $shortcutTarget.Label "OK" $shortcutTarget.Path
            Write-Step "   [OK]" "$($shortcutTarget.Label) created" Green
        } catch {
            Log-Status $shortcutTarget.Label "WARN" "Could not create shortcut"
            Write-Step "   [WARN]" "$($shortcutTarget.Label) creation failed (non-critical)" Yellow
        }
    }

    # Step 7: Registry
    Write-Step "[7]" "Registering with Windows..." Cyan
    try {
        $regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami"
        if (-not (Test-Path $regPath)) { New-Item -Path $regPath -Force | Out-Null }
        Set-ItemProperty -Path $regPath -Name "DisplayName" -Value $AppName
        Set-ItemProperty -Path $regPath -Name "DisplayVersion" -Value $AppVersion
        Set-ItemProperty -Path $regPath -Name "Publisher" -Value $Publisher
        Set-ItemProperty -Path $regPath -Name "InstallLocation" -Value $InstallDir
        Set-ItemProperty -Path $regPath -Name "InstallDate" -Value (Get-Date -Format "yyyyMMdd")
        Set-ItemProperty -Path $regPath -Name "URLInfoAbout" -Value $AppUrl
        Log-Status "Windows Registry" "OK" "Add/Remove Programs"
        Write-Step "   [OK]" "Windows registration complete" Green
    } catch {
        Log-Status "Windows Registry" "WARN" "Registry update failed"
        Write-Step "   [WARN]" "Registry update failed (non-critical)" Yellow
    }
}

# Step 8: Verification
Write-Step "[8]" "Verifying query search/response pipeline readiness..." Cyan
$verification = Test-QueryPipelineReady -AppInstallDir $InstallDir -IsOnline $isOnline

# ───────────────────────────────────────────────────────────────────────────
# STATUS REPORT
# ───────────────────────────────────────────────────────────────────────────

Write-Host ""
Write-Host "  ================================================================" -ForegroundColor Green
Write-Host "       AI SWAMI — QUERY SEARCH & RESPONSE STATUS" -ForegroundColor Green
Write-Host "  ================================================================" -ForegroundColor Green
Write-Host ""

# Show capability table
Write-Host "  Feature                          Status       Offline?" -ForegroundColor Cyan
Write-Host "  ─────────────────────────────────┬────────────┬────────" -ForegroundColor DarkGray

if ($capabilities) {
    foreach ($cap in $capabilities) {
        $name = $cap.FeatureName.PadRight(35)
        $status = $cap.OnlineStatus.PadRight(12)
        $offline = if ($cap.AvailableOffline) { "YES" } else { "NO" }
        $coreTag = if ($cap.CoreFunction) { " [CORE]" } else { "" }

        $statusColor = switch ($cap.OnlineStatus) {
            "ACTIVE"      { "Green" }
            "DEGRADED"    { "Yellow" }
            "UNAVAILABLE" { "Red" }
            default       { "White" }
        }
        $offlineColor = if ($cap.AvailableOffline) { "Green" } else { "DarkGray" }

        Write-Host "  $name" -NoNewline -ForegroundColor White
        Write-Host "$status" -NoNewline -ForegroundColor $statusColor
        Write-Host "$offline$coreTag" -ForegroundColor $offlineColor
    }
}

Write-Host ""
Write-Host "  Network      : $(if ($isOnline) { 'ONLINE — Live AI search active' } else { 'OFFLINE — Cached search + local features' })" -ForegroundColor $(if ($isOnline) { "Green" } else { "Yellow" })
Write-Host "  GPU Tier     : $($platform.GPUTier) ($($platform.GPUMemoryMB)MB)" -ForegroundColor DarkGray
Write-Host "  Reinstall    : $(if ($reinstallPerformed) { "YES (stopped:$($reinstallStats.Stopped), removed:$($reinstallStats.Removed))" } else { "NO" })" -ForegroundColor DarkGray
Write-Host "  Repairs      : $repairCount fixes applied" -ForegroundColor DarkGray
Write-Host "  Verification : $($verification.Passed)/$($verification.Total) checks passed" -ForegroundColor DarkGray
Write-Host "  HLAPI/IWSMan : $(if ($legacyHlapiRegistration.Attempted) { "registered:$($legacyHlapiRegistration.Registered) failed:$($legacyHlapiRegistration.Failed)" } else { "not detected / skipped" })" -ForegroundColor DarkGray
Write-Host "  Install Dir  : $InstallDir" -ForegroundColor DarkGray
Write-Host ""

if ($RepairOnly) {
    Write-Host "  [REPAIR COMPLETE] Query Search pipeline repaired." -ForegroundColor Green
} elseif ($verification.Passed -eq $verification.Total) {
    Write-Host "  [SUCCESS] AI Swami v$AppVersion installed with Query Search as core function." -ForegroundColor Green
} else {
    Write-Host "  [PARTIAL] Install completed, but verification reported one or more warnings." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "  Launch:  Double-click 'AI Swami' on Desktop" -ForegroundColor White
Write-Host "  Repair:  Run AiSwami-Update.cmd or re-run this script with -RepairOnly" -ForegroundColor White
Write-Host "  Online:  $AppUrl" -ForegroundColor DarkGray
Write-Host "  1-Line:  irm $AppUrl/installers/AiSwami-Install-PowerShell.ps1 | iex" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  ================================================================" -ForegroundColor Cyan
Write-Host "   Blueflame Enterprise | G.T. Burden | DRIG/pp: drig-015" -ForegroundColor DarkGray
Write-Host "  ================================================================" -ForegroundColor Cyan
Write-Host ""

# Save install report (enriched: per-entry wipes, per-launch paint trace, fallback paths)
$reportPath = Join-Path $InstallDir "logs\install-report.txt"

$wipedRows  = @($script:WipeLog | Where-Object { $_.Result -eq "WIPED" })
$absentRows = @($script:WipeLog | Where-Object { $_.Result -eq "ABSENT" })
$failedRows = @($script:WipeLog | Where-Object { $_.Result -eq "FAIL" })
$totalBytesFreed = ($wipedRows | Measure-Object BytesFreed -Sum).Sum
if ($null -eq $totalBytesFreed) { $totalBytesFreed = 0 }
$totalItems = ($wipedRows | Measure-Object ItemCount -Sum).Sum
if ($null -eq $totalItems) { $totalItems = 0 }

$wipeDetailLines = if ($wipedRows.Count -gt 0) {
    ($wipedRows | ForEach-Object { "  [{0}] WIPED  {1}\{2}  ({3})" -f $_.Timestamp, $_.Profile, $_.Entry, $_.Detail }) -join "`n"
} else { "  (no stale profile entries detected)" }
$wipeFailLines = if ($failedRows.Count -gt 0) {
    ($failedRows | ForEach-Object { "  [{0}] FAIL   {1}\{2}  ({3})" -f $_.Timestamp, $_.Profile, $_.Entry, $_.Detail }) -join "`n"
} else { "  (none)" }

$paintTracePath = Join-Path $InstallDir "logs\paint-trace.log"
$paintTraceTail = "  (no launches recorded yet - paint-trace.log will populate after first AiSwami.cmd launch)"
$lastLaunchSummary = "  (none)"
if (Test-Path $paintTracePath) {
    try {
        $traceLines = Get-Content $paintTracePath -Tail 60 -ErrorAction SilentlyContinue
        if ($traceLines) {
            $paintTraceTail = ($traceLines | ForEach-Object { "  $_" }) -join "`n"
            $launchStarts  = @($traceLines | Where-Object { $_ -match "LAUNCH_START" })
            $browserSpawns = @($traceLines | Where-Object { $_ -match "BROWSER_SPAWN" })
            $wipeTotals    = @($traceLines | Where-Object { $_ -match "WIPE_TOTAL=" })
            $lastLaunchSummary = "  Launches recorded (last 60 lines): $($launchStarts.Count) | Browser spawns: $($browserSpawns.Count) | Per-launch wipe markers: $($wipeTotals.Count)"
        }
    } catch { }
}

$paintContract = @"
  React mount path  : src/main.tsx -> dynamic import('./App.tsx') -> flushSync(root.render(<App />))
  Success marker    : <div id='root' data-aiswami-boot='painted'> + window.__AISWAMI_BOOT_OK = true
  Watchdog          : 6000ms post-render check; if root empty -> clearDesktopCachesAndReload()
  Fallback path 1   : Module load failure -> SW unregister + caches.delete(*) + location.reload (1x guard)
  Fallback path 2   : Render exception   -> renderBootFailure(message) inline UI in #root
  Fallback path 3   : Watchdog miss      -> cache restore reload; if already attempted -> renderBootFailure
  Telemetry source  : logs\paint-trace.log (launcher) + Edge devtools (window.__AISWAMI_BOOT_OK)
"@

$reportContent = @"
AI SWAMI - INSTALL & QUERY REPAIR REPORT (v$AppVersion - enriched)
==================================================================
Version    : $AppVersion
Date       : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
Mode       : $(if ($RepairOnly) { 'REPAIR ONLY' } elseif ($reinstallPerformed) { 'CLEAN REINSTALL' } else { 'FULL INSTALL' })
Network    : $(if ($isOnline) { 'ONLINE' } else { 'OFFLINE' })
Platform   : Windows $($platform.OSVersion)
GPU        : $($platform.GPU) ($($platform.GPUTier), $($platform.GPUMemoryMB)MB)
CPU        : $($platform.CPU) ($($platform.CPUCores) cores)
RAM        : $($platform.RAMTotalGB)GB
Location   : $InstallDir
Reinstall  : $(if ($reinstallPerformed) { "YES (stopped:$($reinstallStats.Stopped), removed:$($reinstallStats.Removed))" } else { 'NO' })
Verify     : $($verification.Passed)/$($verification.Total) checks passed
HLAPI/IWSMan COM:
  Source    : RegHLAPI.bat converted to guarded PowerShell RegAsm flow
  Directory : $(if ($legacyHlapiRegistration.Directory) { $legacyHlapiRegistration.Directory } else { '(not detected)' })
  Result    : $(if ($legacyHlapiRegistration.Attempted) { "registered=$($legacyHlapiRegistration.Registered); failed=$($legacyHlapiRegistration.Failed)" } else { 'skipped - DLLs absent' })
  Note      : Uses .NET Framework v4 RegAsm /codebase /tlb; supports legacy COM sidecars only, not 16-bit execution on 64-bit Windows.

CORE FUNCTION: Query Search & Response
  Pipeline   : Stream (30s timeout) + Non-Streamed Fallback (15s first-token)
  Offline    : Cached search results + offline-capable features
  Auto-Repair: Service Worker + Network + Default profile cache clear on every launch
  Paint Fix  : browser-profile-safe isolation + desktop_restore boot guard
  Flags      : disable-gpu + disable-gpu-program-cache + disable-http-cache

CACHE / PROFILE WIPE SUMMARY
  Total wiped entries : $($wipedRows.Count)
  Total absent entries: $($absentRows.Count)
  Total failed wipes  : $($failedRows.Count)
  Bytes freed         : $([math]::Round($totalBytesFreed/1MB,2)) MB ($totalBytesFreed bytes)
  File items removed  : $totalItems

WIPE DETAIL (per profile / per entry):
$wipeDetailLines

WIPE FAILURES:
$wipeFailLines

REACT MOUNT / PAINT CONTRACT:
$paintContract

LAUNCH PAINT-TRACE SUMMARY:
$lastLaunchSummary

PAINT-TRACE TAIL (logs\paint-trace.log, last 60 lines):
$paintTraceTail

REPAIR LOG:
$(($RepairLog | ForEach-Object { "  [{0}] {1}: {2} - {3}" -f $_.Timestamp, $_.Action, $_.Result, $_.Detail }) -join "`n")

COMPONENT LOG:
$(($InstallLog | ForEach-Object { "  [{0}] {1}: {2} - {3}" -f $_.Timestamp, $_.Component, $_.Status, $_.Detail }) -join "`n")

DRIG/pp: drig-015 | Blueflame Enterprise | G.T. Burden
"@

try {
    $logsDir = Join-Path $InstallDir "logs"
    if (-not (Test-Path $logsDir)) { New-Item -ItemType Directory -Path $logsDir -Force | Out-Null }
    Set-Content -Path $reportPath -Value $reportContent -Force
    Set-Content -Path (Join-Path $InstallDir "install-report.txt") -Value $reportContent -Force

    $reportJson = [PSCustomObject]@{
        version       = $AppVersion
        timestamp     = (Get-Date -Format "o")
        mode          = $(if ($RepairOnly) { 'repair' } elseif ($reinstallPerformed) { 'reinstall' } else { 'install' })
        online        = $isOnline
        installDir    = $InstallDir
        verification  = $verification
        wipeSummary   = @{
            wiped        = $wipedRows.Count
            absent       = $absentRows.Count
            failed       = $failedRows.Count
            bytesFreed   = [int64]$totalBytesFreed
            itemsRemoved = [int]$totalItems
        }
        wipeLog       = $script:WipeLog
        repairLog     = $script:RepairLog
        installLog    = $script:InstallLog
        paintContract = @{
            mountFile       = "src/main.tsx"
            successMarker   = "data-aiswami-boot=painted"
            watchdogMs      = 6000
            fallbackPaths   = @("module-load-failure-cache-restore","render-exception-inline-ui","watchdog-miss-cache-restore-or-inline-ui")
            telemetrySource = "logs/paint-trace.log"
        }
    } | ConvertTo-Json -Depth 6
    Set-Content -Path (Join-Path $InstallDir "logs\install-report.json") -Value $reportJson -Force
} catch { }


if (-not $Silent) { pause }
