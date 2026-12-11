#Requires -Version 5.1
# ═══════════════════════════════════════════════════════════════════════════
#  AI SWAMI — Windows Desktop App Installer (PowerShell)
#  Creator: G.T. Burden | Blueflame Enterprise
#  Restricted: Creator/Developer & Designees Only
#  Version: 4.2.0 | DRIG/pp Reference: drig-015
#  Method: Standalone WebView2 Desktop Application (Edge-based)
#  Enhancement: IoT/HASPA + JSON + Node.js/Python Assist
# ═══════════════════════════════════════════════════════════════════════════

param(
    [string]$InstallDir = "$env:LOCALAPPDATA\AiSwami",
    [string]$ShortcutName = "AI Swami",
    [switch]$NoShortcut,
    [switch]$NoStartMenu,
    [switch]$NoProtocolHandler,
    [switch]$NoIoTScan,
    [switch]$Silent,
    [switch]$Uninstall
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$AppName       = "AI Swami"
$AppVersion    = "4.2.1"
$AppUrl        = "https://aiswami.ai"
$IconUrl       = "https://aiswami.ai/ai-swami-icon.png"
$ProtocolName  = "aiswami"
$AppId         = "BlueflameEnterprise.AiSwami"
$Publisher     = "Blueflame Enterprise - G.T. Burden"

# IoT/HASPA Configuration Endpoints
$IoTConfigUrl  = "$AppUrl/installers/iot-device-config.json"
$IoTCoreToolsUrl = "$AppUrl/installers/iot-core"

$InstallLog    = @()
$StepsDone     = 0
$TotalSteps    = 12

# ───────────────────────────────────────────────────────────────────────────
# UTILITIES
# ───────────────────────────────────────────────────────────────────────────

function Write-Banner {
    Write-Host ""
    Write-Host "  ================================================================" -ForegroundColor Cyan
    Write-Host "       AI SWAMI  -  Windows Desktop Application Installer" -ForegroundColor Cyan
    Write-Host "       Blueflame Enterprise  |  G.T. Burden" -ForegroundColor DarkCyan
    Write-Host "       Version $AppVersion  |  IoT/HASPA Assisted  |  drig-015" -ForegroundColor DarkGray
    Write-Host "  ================================================================" -ForegroundColor Cyan
    Write-Host ""
}

function Write-Step {
    param([string]$Icon, [string]$Message, [ConsoleColor]$Color = "White")
    Write-Host "  $Icon $Message" -ForegroundColor $Color
}

function Write-ProgressBar {
    param([int]$Step, [int]$Total, [string]$Label)
    $pct = [math]::Round(($Step / $Total) * 100)
    $filled = [math]::Round($pct / 5)
    $empty = 20 - $filled
    $bar = ("#" * $filled) + ("-" * $empty)
    Write-Host "  [$bar] $pct% - $Label" -ForegroundColor DarkCyan
}

function Log-Status {
    param([string]$Component, [string]$Status, [string]$Detail = "")
    $script:InstallLog += [PSCustomObject]@{
        Component = $Component
        Status    = $Status
        Detail    = $Detail
        Timestamp = (Get-Date -Format "HH:mm:ss")
    }
}

# ───────────────────────────────────────────────────────────────────────────
# IOT HARDWARE SCAN & JSON DEVICE PROFILE
# ───────────────────────────────────────────────────────────────────────────

function Get-IoTDeviceProfile {
    Write-Step "[IOT]" "Scanning hardware for IoT/HASPA device profile..." Cyan

    $cpuInfo = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $gpuInfo = Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Select-Object -First 1
    $memInfo = Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue
    $osInfo  = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $netInfo = Get-CimInstance Win32_NetworkAdapterConfiguration -Filter "IPEnabled=true" -ErrorAction SilentlyContinue | Select-Object -First 1
    $diskInfo = Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" -ErrorAction SilentlyContinue | Select-Object -First 1

    $totalMemGB = 0
    if ($memInfo) { $totalMemGB = [math]::Round(($memInfo | Measure-Object -Property Capacity -Sum).Sum / 1GB, 1) }

    $cpuCores = if ($cpuInfo) { $cpuInfo.NumberOfLogicalProcessors } else { $env:NUMBER_OF_PROCESSORS }
    $cpuName = if ($cpuInfo) { $cpuInfo.Name.Trim() } else { "Unknown" }
    $cpuSpeed = if ($cpuInfo) { $cpuInfo.MaxClockSpeed } else { 0 }

    $gpuName = if ($gpuInfo) { $gpuInfo.Name } else { "Unknown" }
    $gpuMemMB = if ($gpuInfo -and $gpuInfo.AdapterRAM) { [math]::Round($gpuInfo.AdapterRAM / 1MB) } else { 0 }
    $gpuDriver = if ($gpuInfo) { $gpuInfo.DriverVersion } else { "N/A" }

    $diskFreeGB = if ($diskInfo) { [math]::Round($diskInfo.FreeSpace / 1GB, 1) } else { 0 }
    $diskTotalGB = if ($diskInfo) { [math]::Round($diskInfo.Size / 1GB, 1) } else { 0 }

    $osName = if ($osInfo) { $osInfo.Caption } else { "Windows" }
    $osBuild = if ($osInfo) { $osInfo.BuildNumber } else { "Unknown" }

    # Determine recommended analysis level (L1-L5)
    $analysisLevel = 1
    if ($totalMemGB -ge 4 -and [int]$cpuCores -ge 4) { $analysisLevel = 2 }
    if ($totalMemGB -ge 8 -and [int]$cpuCores -ge 4 -and $gpuMemMB -ge 1024) { $analysisLevel = 3 }
    if ($totalMemGB -ge 16 -and [int]$cpuCores -ge 8 -and $gpuMemMB -ge 2048) { $analysisLevel = 4 }
    if ($totalMemGB -ge 32 -and [int]$cpuCores -ge 12 -and $gpuMemMB -ge 4096) { $analysisLevel = 5 }

    # Determine compatibility score (0-100)
    $compatScore = 40
    if ($totalMemGB -ge 4) { $compatScore += 10 }
    if ($totalMemGB -ge 8) { $compatScore += 10 }
    if ([int]$cpuCores -ge 4) { $compatScore += 10 }
    if ([int]$cpuCores -ge 8) { $compatScore += 5 }
    if ($gpuMemMB -ge 1024) { $compatScore += 10 }
    if ($gpuMemMB -ge 4096) { $compatScore += 5 }
    if ($diskFreeGB -ge 10) { $compatScore += 5 }
    if ($cpuSpeed -ge 2500) { $compatScore += 5 }
    $compatScore = [math]::Min($compatScore, 100)

    # Determine optimization tier
    $optimTier = switch ($analysisLevel) {
        1 { "Basic" }
        2 { "Standard" }
        3 { "Enhanced" }
        4 { "High-Performance" }
        5 { "Ultra" }
    }

    # Build device fingerprint
    $fingerprint = "$cpuName|$gpuName|${totalMemGB}GB|$osBuild" | ForEach-Object {
        $md5 = [System.Security.Cryptography.MD5]::Create()
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($_)
        $hash = $md5.ComputeHash($bytes)
        ($hash | ForEach-Object { $_.ToString("x2") }) -join ""
    }

    $profile = @{
        deviceFingerprint = $fingerprint
        scanTimestamp     = (Get-Date -Format "o")
        installer         = "PowerShell v$AppVersion"
        hardware = @{
            cpu = @{
                name          = $cpuName
                cores         = [int]$cpuCores
                maxClockMHz   = $cpuSpeed
                architecture  = $env:PROCESSOR_ARCHITECTURE
            }
            gpu = @{
                name          = $gpuName
                memoryMB      = $gpuMemMB
                driverVersion = $gpuDriver
            }
            memory = @{
                totalGB       = $totalMemGB
            }
            disk = @{
                freeGB        = $diskFreeGB
                totalGB       = $diskTotalGB
            }
        }
        os = @{
            name    = $osName
            build   = $osBuild
            version = [System.Environment]::OSVersion.VersionString
            locale  = (Get-Culture).Name
            timezone = (Get-TimeZone).Id
        }
        network = @{
            ipAddress     = if ($netInfo) { ($netInfo.IPAddress | Select-Object -First 1) } else { "Unknown" }
            macAddress    = if ($netInfo) { $netInfo.MACAddress } else { "Unknown" }
            dhcpEnabled   = if ($netInfo) { $netInfo.DHCPEnabled } else { $false }
        }
        analysis = @{
            recommendedLevel  = $analysisLevel
            maxSupportedLevel = $analysisLevel
            compatibilityScore = $compatScore
            optimizationTier   = $optimTier
        }
        capabilities = @{
            webglSupported      = ($gpuMemMB -gt 0)
            hardwareAcceleration = ($gpuMemMB -ge 512)
            touchSupported       = $false
            highDPI             = ($gpuInfo -and $gpuInfo.CurrentHorizontalResolution -ge 2560)
        }
        refractionCache = @{
            maxEntries      = [math]::Min(512, $totalMemGB * 64)
            slingshotArcs   = [math]::Min(64, $totalMemGB * 8)
            performanceSamples = 200
        }
    }

    # Display scan results
    Write-Step "   " "CPU: $cpuName ($cpuCores cores @ ${cpuSpeed}MHz)" DarkGray
    Write-Step "   " "GPU: $gpuName (${gpuMemMB}MB VRAM)" DarkGray
    Write-Step "   " "RAM: ${totalMemGB}GB | Disk: ${diskFreeGB}GB free of ${diskTotalGB}GB" DarkGray
    Write-Step "   " "Analysis Level: L$analysisLevel ($optimTier) | Score: $compatScore/100" DarkGray

    return $profile
}

function Get-IoTResourceConfig {
    param([hashtable]$DeviceProfile)

    $level = $DeviceProfile.analysis.recommendedLevel
    $memGB = $DeviceProfile.hardware.memory.totalGB
    $gpuMB = $DeviceProfile.hardware.gpu.memoryMB

    $config = @{
        configVersion = "4.1.0"
        generatedAt   = (Get-Date -Format "o")
        generatedBy   = "AiSwami-Installer-IoT"
        deviceFingerprint = $DeviceProfile.deviceFingerprint
        rendering = @{
            targetFPS       = if ($level -ge 4) { 60 } elseif ($level -ge 2) { 30 } else { 15 }
            maxResolution   = if ($level -ge 4) { "2160p" } elseif ($level -ge 3) { "1440p" } elseif ($level -ge 2) { "1080p" } else { "720p" }
            enableWebGL     = ($gpuMB -ge 512)
            enableAnimations = ($level -ge 2)
            reducedMotion   = ($level -lt 2)
        }
        caching = @{
            maxCacheEntries  = [math]::Min(512, $memGB * 64)
            maxCacheSizeMB   = [math]::Min(256, $memGB * 32)
            enablePrefetch   = ($level -ge 3)
            ttlMinutes       = if ($level -ge 3) { 60 } else { 30 }
        }
        processing = @{
            maxConcurrentRequests = [math]::Min(8, $level * 2)
            timeoutSeconds        = if ($level -ge 3) { 240 } else { 120 }
            maxTokens             = if ($level -ge 4) { 24000 } elseif ($level -ge 2) { 16000 } else { 8000 }
            enableBatchProcessing = ($level -ge 3)
        }
        media = @{
            maxVideoResolution = if ($level -ge 4) { "4K" } elseif ($level -ge 3) { "1080p" } else { "720p" }
            enableHardwareCodec = ($gpuMB -ge 1024)
            maxGameFPS          = if ($level -ge 4) { 60 } elseif ($level -ge 2) { 30 } else { 15 }
        }
        iotBridge = @{
            enableTelemetry   = $true
            spongeLanes       = [math]::Min(128, $level * 32)
            translationBuffer = [math]::Min(512, $level * 128)
            hshsRelay         = ($level -ge 3)
        }
    }

    return $config
}

# ───────────────────────────────────────────────────────────────────────────
# UNINSTALL
# ───────────────────────────────────────────────────────────────────────────

if ($Uninstall) {
    Write-Banner
    Write-Step "[X]" "Uninstalling $AppName..." Yellow

    $desktopShortcut = [System.IO.Path]::Combine([Environment]::GetFolderPath("Desktop"), "$ShortcutName.lnk")
    $startMenuDir = [System.IO.Path]::Combine([Environment]::GetFolderPath("StartMenu"), "Programs", $AppName)

    if (Test-Path $desktopShortcut) { Remove-Item $desktopShortcut -Force; Write-Step "[OK]" "Desktop shortcut removed" Green }
    if (Test-Path $startMenuDir) { Remove-Item $startMenuDir -Recurse -Force; Write-Step "[OK]" "Start Menu entry removed" Green }

    $protoPath = "HKCU:\Software\Classes\$ProtocolName"
    if (Test-Path $protoPath) { Remove-Item $protoPath -Recurse -Force; Write-Step "[OK]" "Protocol handler removed" Green }

    $regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami"
    if (Test-Path $regPath) { Remove-Item $regPath -Force; Write-Step "[OK]" "Registry entry removed" Green }

    $appPathsReg = "HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths\AiSwami.exe"
    if (Test-Path $appPathsReg) { Remove-Item $appPathsReg -Force; Write-Step "[OK]" "App Paths removed" Green }

    if (Test-Path $InstallDir) { Remove-Item $InstallDir -Recurse -Force; Write-Step "[OK]" "Install directory removed" Green }

    Write-Host ""
    Write-Step "[OK]" "$AppName has been completely uninstalled." Green
    if (-not $Silent) { pause }
    exit 0
}

# ───────────────────────────────────────────────────────────────────────────
# INSTALL
# ───────────────────────────────────────────────────────────────────────────

Write-Banner

# Step 1: System requirements
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "System requirements"
Write-Step "[1]" "Checking system requirements..." Cyan
Write-Step "   " "OS: $([System.Environment]::OSVersion.VersionString)" DarkGray
Write-Step "   " "PowerShell: $($PSVersionTable.PSVersion)" DarkGray
Write-Step "   " "User: $env:USERNAME" DarkGray

$osVer = [System.Environment]::OSVersion.Version
if ($osVer.Major -lt 10) {
    Write-Step "[!]" "Windows 10 or later is required." Red
    Log-Status "System" "FAILED" "Windows version too old"
    exit 1
}
Log-Status "System" "OK" "$([System.Environment]::OSVersion.VersionString)"
Write-Step "[OK]" "System requirements met" Green

# Step 2: IoT/HASPA Hardware Scan
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "IoT/HASPA hardware scan"
$deviceProfile = $null
$resourceConfig = $null
if (-not $NoIoTScan) {
    Write-Step "[2]" "Running IoT/HASPA hardware scan..." Cyan
    try {
        $deviceProfile = Get-IoTDeviceProfile
        $resourceConfig = Get-IoTResourceConfig -DeviceProfile $deviceProfile
        Log-Status "IoT Scan" "OK" "Level L$($deviceProfile.analysis.recommendedLevel) | Score $($deviceProfile.analysis.compatibilityScore)/100"
        Write-Step "[OK]" "IoT device profile generated (L$($deviceProfile.analysis.recommendedLevel) $($deviceProfile.analysis.optimizationTier))" Green
    } catch {
        Log-Status "IoT Scan" "WARN" "Scan failed: $($_.Exception.Message)"
        Write-Step "[!]" "IoT scan failed - using defaults" Yellow
    }
} else {
    Log-Status "IoT Scan" "SKIPPED" "User opted out"
    Write-Step "[-]" "IoT scan skipped" DarkGray
}

# Step 3: Create directory structure
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "Directory structure"
Write-Step "[3]" "Creating install directories..." Cyan

$subDirs = @("bin", "config", "logs", "data", "icons", "iot", "iot\profiles", "iot\tools")
foreach ($dir in $subDirs) {
    $dirPath = Join-Path $InstallDir $dir
    if (-not (Test-Path $dirPath)) { New-Item -ItemType Directory -Path $dirPath -Force | Out-Null }
}
Log-Status "Directories" "OK" $InstallDir
Write-Step "[OK]" "Directory structure created" Green

# Step 4: Download icon
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "Application icon"
Write-Step "[4]" "Downloading app icon..." Cyan
$iconPng = Join-Path $InstallDir "icons\aiswami.png"
$iconIco = Join-Path $InstallDir "icons\aiswami.ico"
try {
    Invoke-WebRequest -Uri $IconUrl -OutFile $iconPng -UseBasicParsing
    try {
        Add-Type -AssemblyName System.Drawing
        $bmp = [System.Drawing.Bitmap]::new($iconPng)
        $ico = [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
        $fs = [System.IO.FileStream]::new($iconIco, [System.IO.FileMode]::Create)
        $ico.Save($fs)
        $fs.Close(); $ico.Dispose(); $bmp.Dispose()
        Log-Status "Icon" "OK" "PNG + ICO"
        Write-Step "[OK]" "Icon downloaded and converted" Green
    } catch {
        $iconIco = $null
        Log-Status "Icon" "PARTIAL" "PNG only"
        Write-Step "[!]" "Icon downloaded (ICO conversion skipped)" Yellow
    }
} catch {
    $iconPng = $null; $iconIco = $null
    Log-Status "Icon" "SKIPPED" "Download failed"
    Write-Step "[!]" "Icon download failed" Yellow
}

# Step 5: Save IoT device profile and resource config JSON
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "IoT JSON configuration"
Write-Step "[5]" "Writing IoT device profile and resource configuration..." Cyan

if ($deviceProfile) {
    $profileJson = $deviceProfile | ConvertTo-Json -Depth 5
    $profilePath = Join-Path $InstallDir "iot\profiles\device-profile.json"
    Set-Content -Path $profilePath -Value $profileJson -Force
    Write-Step "   " "Device profile saved: device-profile.json" DarkGray

    $configJson = $resourceConfig | ConvertTo-Json -Depth 5
    $configJsonPath = Join-Path $InstallDir "iot\resource-config.json"
    Set-Content -Path $configJsonPath -Value $configJson -Force
    Write-Step "   " "Resource config saved: resource-config.json" DarkGray

    Log-Status "IoT JSON" "OK" "Device profile + resource config"
    Write-Step "[OK]" "IoT JSON configuration files saved" Green
} else {
    # Write default config
    $defaultConfig = @{
        configVersion = $AppVersion
        generatedAt = (Get-Date -Format "o")
        generatedBy = "AiSwami-Installer-Default"
        rendering = @{ targetFPS = 30; maxResolution = "1080p"; enableWebGL = $true; enableAnimations = $true }
        caching = @{ maxCacheEntries = 256; maxCacheSizeMB = 128; enablePrefetch = $false }
        processing = @{ maxConcurrentRequests = 4; timeoutSeconds = 120; maxTokens = 16000 }
        iotBridge = @{ enableTelemetry = $true; spongeLanes = 64; translationBuffer = 256 }
    } | ConvertTo-Json -Depth 5
    $defaultPath = Join-Path $InstallDir "iot\resource-config.json"
    Set-Content -Path $defaultPath -Value $defaultConfig -Force
    Log-Status "IoT JSON" "OK" "Default config (no scan)"
    Write-Step "[OK]" "Default IoT configuration saved" Green
}

# Step 6: Download IoT Core tool references
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "IoT Core toolkit"
Write-Step "[6]" "Fetching IoT Core toolkit manifest..." Cyan

$iotToolManifest = @(
    @{ name = "IoTCoreShell.cmd"; desc = "IoT Core administrative shell" },
    @{ name = "buildpkg.cmd"; desc = "Build component packages" },
    @{ name = "buildimage.cmd"; desc = "Create device images" },
    @{ name = "setenv.cmd"; desc = "Set environment variables" },
    @{ name = "LaunchTool.cmd"; desc = "Launch IoT development toolkit" },
    @{ name = "inf2cab.cmd"; desc = "Convert INF to CAB" },
    @{ name = "inf2pkg.cmd"; desc = "Convert INF to IoT package" },
    @{ name = "newproduct.cmd"; desc = "Create new product config" },
    @{ name = "newbsp.cmd"; desc = "Create Board Support Package" }
)

$downloadedTools = 0
foreach ($tool in $iotToolManifest) {
    $toolUrl = "$IoTCoreToolsUrl/$($tool.name)"
    $toolDest = Join-Path $InstallDir "iot\tools\$($tool.name)"
    try {
        Invoke-WebRequest -Uri $toolUrl -OutFile $toolDest -UseBasicParsing -ErrorAction Stop
        $downloadedTools++
    } catch { }
}

# Save tool manifest JSON
$manifestJson = @{
    manifestVersion = $AppVersion
    generatedAt = (Get-Date -Format "o")
    toolsBaseUrl = $IoTCoreToolsUrl
    tools = $iotToolManifest | ForEach-Object {
        @{
            name = $_.name
            description = $_.desc
            localPath = "iot\tools\$($_.name)"
            remoteUrl = "$IoTCoreToolsUrl/$($_.name)"
        }
    }
} | ConvertTo-Json -Depth 4
$manifestPath = Join-Path $InstallDir "iot\iot-toolkit-manifest.json"
Set-Content -Path $manifestPath -Value $manifestJson -Force

Log-Status "IoT Toolkit" "OK" "$downloadedTools of $($iotToolManifest.Count) tools cached"
Write-Step "[OK]" "IoT toolkit: $downloadedTools tools cached, manifest saved" Green

# Step 7: Create application launcher
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "Application launcher"
Write-Step "[7]" "Building desktop application launcher..." Cyan

$launcherCmd = Join-Path $InstallDir "bin\AiSwami.cmd"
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

$userDataRoot = Join-Path $InstallDir "data"
$profileRoot = Join-Path $userDataRoot "browser-profile"
$safeProfile = Join-Path $userDataRoot "browser-profile-safe"
$userDataDir = $safeProfile

# Build launch URL with IoT params if available
$launchNonce = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
$launchUrl = "$AppUrl/?desktop=true&desktop_restore=1&desktop_lkg=1&safe_mode=1&velocity=off&creator_bypass=gtburden&sync_source=published-lkg-current&desktop_nonce=$launchNonce"
if ($deviceProfile) {
    $lvl = $deviceProfile.analysis.recommendedLevel
    $score = $deviceProfile.analysis.compatibilityScore
    $launchUrl = "$AppUrl/?desktop=true&desktop_restore=1&desktop_lkg=1&safe_mode=1&velocity=off&creator_bypass=gtburden&iot_level=$lvl&iot_score=$score&sync_source=published-lkg-current&desktop_nonce=$launchNonce"
}
$desktopLaunchFlags = "--disable-features=TranslateUI,msEdgeLockProfile,RendererCodeIntegrity --disable-dev-shm-usage --no-first-run --no-default-browser-check --disable-extensions --disable-component-extensions-with-background-pages --disable-background-networking --disable-sync --enable-logging --v=1"

if ($edgePath) {
    $launcherContent = @"
@echo off
title AI Swami - Desktop Application
echo [%DATE% %TIME%] AI Swami launched >> "%~dp0..\logs\app.log"
if not "%~1"=="" echo [%DATE% %TIME%] Protocol: %~1 >> "%~dp0..\logs\app.log"
REM Desktop paint restore: isolate a fresh Chromium profile on every launch
for %%P in ("$profileRoot" "$safeProfile") do (
    for %%D in ("Service Worker" "Cache" "Code Cache" "CacheStorage" "Network" "GPUCache" "DawnCache" "ShaderCache" "GrShaderCache" "IndexedDB" "Local Storage" "Session Storage" "databases" "blob_storage" "File System" "WebStorage" "Cookies" "Cookies-journal" "Preferences" "Secure Preferences") do (
        if exist "%%~P\%%~D" rd /s /q "%%~P\%%~D" >nul 2>&1
        if exist "%%~P\Default\%%~D" rd /s /q "%%~P\Default\%%~D" >nul 2>&1
    )
)
if not exist "$safeProfile" mkdir "$safeProfile" >nul 2>&1
start "" "$edgePath" --app="$launchUrl" --user-data-dir="$userDataDir" --window-size=1400,900 $desktopLaunchFlags
exit /b 0
"@
    $browserUsed = if ($edgePath -match "edge") { "Microsoft Edge" } else { "Google Chrome" }
    Log-Status "Launcher" "OK" "$browserUsed app-mode"
} else {
    $launcherContent = @"
@echo off
title AI Swami - Desktop Application
echo [%DATE% %TIME%] AI Swami launched (default browser) >> "%~dp0..\logs\app.log"
start "" "$launchUrl"
exit /b 0
"@
    $browserUsed = "Default Browser"
    Log-Status "Launcher" "OK" "Default browser (Edge not found)"
}
Set-Content -Path $launcherCmd -Value $launcherContent -Force
Write-Step "[OK]" "Application launcher created ($browserUsed)" Green

# Create Update/Repair script
$updateScript = Join-Path $InstallDir "bin\AiSwami-Update.cmd"
$updateContent = @"
@echo off
title AI Swami - Update / Repair
echo ================================================================
echo   AI Swami - Update ^& Repair Utility v$AppVersion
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
echo [OK] Desktop runtime reset.
echo.
echo [2] Verifying network connectivity...
powershell -NoProfile -Command "try{`$r=[System.Net.WebRequest]::Create('$AppUrl');`$r.Timeout=5000;`$r.GetResponse().Close();Write-Host '[OK] Connected to AI Swami servers'}catch{Write-Host '[FAIL] Cannot reach AI Swami servers'}"
echo.
echo [3] Launching AI Swami with fresh profile...
$(if ($edgePath) { "start `"`" `"$edgePath`" --app=`"$launchUrl`" --user-data-dir=`"$userDataDir`" --window-size=1400,900 $desktopLaunchFlags" } else { "start `"`" `"$launchUrl`"" })
echo.
echo [OK] AI Swami repair complete. App should load with fresh data.
echo     If the issue persists, re-run the full installer.
echo.
pause
exit /b 0
"@
Set-Content -Path $updateScript -Value $updateContent -Force
Log-Status "Update Script" "OK" "AiSwami-Update.cmd"
Write-Step "[OK]" "Update/Repair script created" Green

# Step 8: Create VBS silent launcher
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "Silent launcher"
Write-Step "[8]" "Creating silent launcher..." Cyan

$vbsPath = Join-Path $InstallDir "bin\AiSwami.vbs"
$vbsContent = @"
Dim args : args = ""
If WScript.Arguments.Count > 0 Then args = WScript.Arguments(0)
Set WshShell = CreateObject("WScript.Shell")
WshShell.Run Chr(34) & "$launcherCmd" & Chr(34) & " " & args, 0, False
"@
Set-Content -Path $vbsPath -Value $vbsContent -Force
Log-Status "Silent Launcher" "OK" "VBS wrapper"
Write-Step "[OK]" "Silent launcher created" Green

# Step 8b: Download and invoke Node.js / Python assist scripts
Write-Step "[8b]" "Downloading Node.js & Python assist scripts..." Cyan

$nodeAssistPath = Join-Path $InstallDir "bin\aiswami-assist.js"
$pythonAssistPath = Join-Path $InstallDir "bin\aiswami-assist.py"
$assistsReady = @()

# Download Node.js assist
try {
    Invoke-WebRequest -Uri "$AppUrl/installers/aiswami-assist.js" -OutFile $nodeAssistPath -UseBasicParsing -ErrorAction Stop
    Write-Step "   " "Node.js assist script downloaded" DarkGray
} catch {
    Write-Step "   " "Node.js assist download skipped" DarkGray
}

# Download Python assist
try {
    Invoke-WebRequest -Uri "$AppUrl/installers/aiswami-assist.py" -OutFile $pythonAssistPath -UseBasicParsing -ErrorAction Stop
    Write-Step "   " "Python assist script downloaded" DarkGray
} catch {
    Write-Step "   " "Python assist download skipped" DarkGray
}

# Try Node.js assist (generates additional device profile + local server config)
$nodeAvailable = $false
$nodeVersion = "N/A"
try {
    $nodeCheck = & node --version 2>$null
    if ($nodeCheck) {
        $nodeAvailable = $true
        $nodeVersion = $nodeCheck
        Write-Step "   " "Node.js $nodeVersion detected — running assist..." DarkGray
        if (Test-Path $nodeAssistPath) {
            & node $nodeAssistPath --profile 2>$null | Out-File (Join-Path $InstallDir "iot\profiles\device-profile-node.json") -Force
            $assistsReady += "Node.js ($nodeVersion)"
            Write-Step "   " "Node.js device profile generated" DarkGray
        }
    }
} catch { }

# Try Python assist (generates additional device profile)
$pythonAvailable = $false
$pythonVersion = "N/A"
$pythonCmd = $null
foreach ($cmd in @("python3", "python", "py")) {
    try {
        $pyCheck = & $cmd --version 2>&1
        if ($pyCheck -match "Python (\d+\.\d+)") {
            $pythonAvailable = $true
            $pythonVersion = $Matches[1]
            $pythonCmd = $cmd
            break
        }
    } catch { }
}

if ($pythonAvailable -and (Test-Path $pythonAssistPath)) {
    Write-Step "   " "Python $pythonVersion detected — running assist..." DarkGray
    try {
        & $pythonCmd $pythonAssistPath --profile 2>$null | Out-File (Join-Path $InstallDir "iot\profiles\device-profile-python.json") -Force
        $assistsReady += "Python ($pythonVersion)"
        Write-Step "   " "Python device profile generated" DarkGray
    } catch { }
}

if ($assistsReady.Count -gt 0) {
    Log-Status "Runtime Assist" "OK" ($assistsReady -join " + ")
    Write-Step "[OK]" "Runtime assist: $($assistsReady -join ', ')" Green
} else {
    Log-Status "Runtime Assist" "SKIP" "Node.js/Python not found (optional)"
    Write-Step "[-]" "Runtime assist skipped (Node.js/Python not found — optional)" DarkGray
}

# Step 9: Desktop shortcut
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "Desktop shortcut"
if (-not $NoShortcut) {
    Write-Step "[9]" "Creating desktop shortcut..." Cyan
    $desktopPath = [Environment]::GetFolderPath("Desktop")
    $shortcutFile = Join-Path $desktopPath "$ShortcutName.lnk"
    $WScriptShell = New-Object -ComObject WScript.Shell
    $shortcut = $WScriptShell.CreateShortcut($shortcutFile)
    $shortcut.TargetPath = "wscript.exe"
    $shortcut.Arguments = "`"$vbsPath`""
    $shortcut.WorkingDirectory = $InstallDir
    $shortcut.Description = "$AppName - Intelligent Search & Knowledge Engine"
    $shortcut.WindowStyle = 7
    if ($iconIco) { $shortcut.IconLocation = "$iconIco,0" }
    elseif ($iconPng) { $shortcut.IconLocation = "$iconPng,0" }
    $shortcut.Save()
    Log-Status "Desktop Shortcut" "OK" $shortcutFile
    Write-Step "[OK]" "Desktop shortcut created" Green
} else {
    Log-Status "Desktop Shortcut" "SKIPPED" "User opted out"
    Write-Step "[-]" "Desktop shortcut skipped" DarkGray
}

# Step 10: Start Menu
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "Start Menu"
if (-not $NoStartMenu) {
    Write-Step "[10]" "Creating Start Menu entries..." Cyan
    $startMenuPath = [System.IO.Path]::Combine([Environment]::GetFolderPath("StartMenu"), "Programs", $AppName)
    if (-not (Test-Path $startMenuPath)) { New-Item -ItemType Directory -Path $startMenuPath -Force | Out-Null }
    $WScriptShell = New-Object -ComObject WScript.Shell

    $smShortcut = $WScriptShell.CreateShortcut((Join-Path $startMenuPath "$ShortcutName.lnk"))
    $smShortcut.TargetPath = "wscript.exe"
    $smShortcut.Arguments = "`"$vbsPath`""
    $smShortcut.WorkingDirectory = $InstallDir
    $smShortcut.Description = "$AppName"
    if ($iconIco) { $smShortcut.IconLocation = "$iconIco,0" }
    $smShortcut.Save()

    $uninstShortcut = $WScriptShell.CreateShortcut((Join-Path $startMenuPath "Uninstall $AppName.lnk"))
    $uninstShortcut.TargetPath = "powershell.exe"
    $uninstShortcut.Arguments = "-ExecutionPolicy Bypass -File `"$PSCommandPath`" -Uninstall"
    $uninstShortcut.WorkingDirectory = $InstallDir
    $uninstShortcut.Save()

    Log-Status "Start Menu" "OK" "App + Uninstall"
    Write-Step "[OK]" "Start Menu entries created" Green
} else {
    Log-Status "Start Menu" "SKIPPED" "User opted out"
    Write-Step "[-]" "Start Menu skipped" DarkGray
}

# Step 11: Registry integration
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "Windows registration"
Write-Step "[11]" "Registering with Windows..." Cyan

if (-not $NoProtocolHandler) {
    $protoPath = "HKCU:\Software\Classes\$ProtocolName"
    if (-not (Test-Path $protoPath)) { New-Item -Path $protoPath -Force | Out-Null }
    Set-ItemProperty -Path $protoPath -Name "(Default)" -Value "URL:AI Swami Protocol"
    Set-ItemProperty -Path $protoPath -Name "URL Protocol" -Value ""
    if ($iconIco) {
        $iconKeyPath = "$protoPath\DefaultIcon"
        if (-not (Test-Path $iconKeyPath)) { New-Item -Path $iconKeyPath -Force | Out-Null }
        Set-ItemProperty -Path $iconKeyPath -Name "(Default)" -Value "`"$iconIco`""
    }
    $cmdPath = "$protoPath\shell\open\command"
    if (-not (Test-Path $cmdPath)) { New-Item -Path $cmdPath -Force | Out-Null }
    Set-ItemProperty -Path $cmdPath -Name "(Default)" -Value "wscript.exe `"$vbsPath`" `"%1`""
    Log-Status "Protocol Handler" "OK" "aiswami://"
}

$regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami"
if (-not (Test-Path $regPath)) { New-Item -Path $regPath -Force | Out-Null }
Set-ItemProperty -Path $regPath -Name "DisplayName" -Value $AppName
Set-ItemProperty -Path $regPath -Name "DisplayVersion" -Value $AppVersion
Set-ItemProperty -Path $regPath -Name "Publisher" -Value $Publisher
Set-ItemProperty -Path $regPath -Name "InstallLocation" -Value $InstallDir
Set-ItemProperty -Path $regPath -Name "InstallDate" -Value (Get-Date -Format "yyyyMMdd")
Set-ItemProperty -Path $regPath -Name "UninstallString" -Value "powershell -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Uninstall"
Set-ItemProperty -Path $regPath -Name "QuietUninstallString" -Value "powershell -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Uninstall -Silent"
Set-ItemProperty -Path $regPath -Name "NoModify" -Value 1
Set-ItemProperty -Path $regPath -Name "NoRepair" -Value 1
Set-ItemProperty -Path $regPath -Name "EstimatedSize" -Value 10240
Set-ItemProperty -Path $regPath -Name "URLInfoAbout" -Value $AppUrl
if ($iconIco) { Set-ItemProperty -Path $regPath -Name "DisplayIcon" -Value $iconIco }

$appPathsReg = "HKCU:\Software\Microsoft\Windows\CurrentVersion\App Paths\AiSwami.exe"
if (-not (Test-Path $appPathsReg)) { New-Item -Path $appPathsReg -Force | Out-Null }
Set-ItemProperty -Path $appPathsReg -Name "(Default)" -Value "wscript.exe"
Set-ItemProperty -Path $appPathsReg -Name "Path" -Value $InstallDir

Log-Status "Windows Registry" "OK" "Add/Remove + App Paths + Protocol"
Write-Step "[OK]" "Windows registration complete" Green

# Step 12: Save master config and verify
$StepsDone++
Write-ProgressBar $StepsDone $TotalSteps "Finalize and verify"
Write-Step "[12]" "Saving configuration and verifying..." Cyan

$configPath = Join-Path $InstallDir "config\app.json"
$appConfig = @{
    appName         = $AppName
    version         = $AppVersion
    appId           = $AppId
    installDir      = $InstallDir
    appUrl          = $AppUrl
    protocol        = $ProtocolName
    browser         = $browserUsed
    browserPath     = $edgePath
    iotEnabled      = (-not $NoIoTScan)
    iotLevel        = if ($deviceProfile) { $deviceProfile.analysis.recommendedLevel } else { $null }
    iotScore        = if ($deviceProfile) { $deviceProfile.analysis.compatibilityScore } else { $null }
    iotTier         = if ($deviceProfile) { $deviceProfile.analysis.optimizationTier } else { $null }
    installedAt     = (Get-Date -Format "o")
    installedBy     = $env:USERNAME
    osVersion       = [System.Environment]::OSVersion.VersionString
} | ConvertTo-Json -Depth 3
Set-Content -Path $configPath -Value $appConfig -Force

if ($PSCommandPath) {
    Copy-Item -Path $PSCommandPath -Destination (Join-Path $InstallDir "bin\Uninstall-AiSwami.ps1") -Force -ErrorAction SilentlyContinue
}

Log-Status "Configuration" "OK" $configPath

# ── VERIFICATION ──
$verifyResults = @()
$allPassed = $true

$checks = @(
    @{ Name = "Application launcher"; Path = $launcherCmd },
    @{ Name = "Silent launcher (VBS)"; Path = $vbsPath },
    @{ Name = "App configuration"; Path = $configPath },
    @{ Name = "IoT resource config"; Path = (Join-Path $InstallDir "iot\resource-config.json") },
    @{ Name = "IoT toolkit manifest"; Path = (Join-Path $InstallDir "iot\iot-toolkit-manifest.json") }
)

foreach ($check in $checks) {
    if (Test-Path $check.Path) {
        $verifyResults += "  [PASS] $($check.Name)"
    } else {
        $verifyResults += "  [FAIL] $($check.Name)"
        $allPassed = $false
    }
}

if ((-not $NoShortcut) -and (Test-Path ([System.IO.Path]::Combine([Environment]::GetFolderPath("Desktop"), "$ShortcutName.lnk")))) {
    $verifyResults += "  [PASS] Desktop shortcut"
} elseif ($NoShortcut) {
    $verifyResults += "  [SKIP] Desktop shortcut"
} else {
    $verifyResults += "  [FAIL] Desktop shortcut"; $allPassed = $false
}

if (Test-Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami") {
    $verifyResults += "  [PASS] Windows registry (Add/Remove)"
} else {
    $verifyResults += "  [FAIL] Windows registry"; $allPassed = $false
}

if ($edgePath) { $verifyResults += "  [PASS] Browser engine ($browserUsed)" }
else { $verifyResults += "  [WARN] No Edge/Chrome - using default browser" }

if ($deviceProfile) {
    $verifyResults += "  [PASS] IoT device profile (L$($deviceProfile.analysis.recommendedLevel))"
} elseif ($NoIoTScan) {
    $verifyResults += "  [SKIP] IoT device profile"
} else {
    $verifyResults += "  [WARN] IoT scan unavailable"
}

Log-Status "Verification" $(if ($allPassed) { "OK" } else { "PARTIAL" }) "Complete"

# ───────────────────────────────────────────────────────────────────────────
# INSTALL STATUS REPORT
# ───────────────────────────────────────────────────────────────────────────

Write-Host ""
Write-Host "  ================================================================" -ForegroundColor $(if ($allPassed) { "Green" } else { "Yellow" })
Write-Host "       INSTALLATION STATUS REPORT" -ForegroundColor $(if ($allPassed) { "Green" } else { "Yellow" })
Write-Host "  ================================================================" -ForegroundColor $(if ($allPassed) { "Green" } else { "Yellow" })
Write-Host ""

Write-Host "  Component                    Status     Detail" -ForegroundColor Cyan
Write-Host "  ----------------------------+----------+---------------------------" -ForegroundColor DarkGray
foreach ($entry in $InstallLog) {
    $statusColor = switch ($entry.Status) {
        "OK"      { "Green" }
        "PARTIAL" { "Yellow" }
        "SKIPPED" { "DarkGray" }
        "WARN"    { "Yellow" }
        "FAILED"  { "Red" }
        default   { "White" }
    }
    $comp = $entry.Component.PadRight(28)
    $stat = $entry.Status.PadRight(10)
    Write-Host "  $comp " -NoNewline -ForegroundColor White
    Write-Host "$stat " -NoNewline -ForegroundColor $statusColor
    Write-Host "$($entry.Detail)" -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "  Verification:" -ForegroundColor Cyan
foreach ($v in $verifyResults) {
    $vColor = if ($v -match "\[PASS\]") { "Green" } elseif ($v -match "\[FAIL\]") { "Red" } elseif ($v -match "\[WARN\]") { "Yellow" } else { "DarkGray" }
    Write-Host $v -ForegroundColor $vColor
}

if ($deviceProfile) {
    Write-Host ""
    Write-Host "  IoT/HASPA Profile:" -ForegroundColor Cyan
    Write-Host "    Device Fingerprint : $($deviceProfile.deviceFingerprint.Substring(0,16))..." -ForegroundColor DarkGray
    Write-Host "    Analysis Level     : L$($deviceProfile.analysis.recommendedLevel) ($($deviceProfile.analysis.optimizationTier))" -ForegroundColor White
    Write-Host "    Compatibility      : $($deviceProfile.analysis.compatibilityScore)/100" -ForegroundColor White
    Write-Host "    Refraction Cache   : $($deviceProfile.refractionCache.maxEntries) entries, $($deviceProfile.refractionCache.slingshotArcs) arcs" -ForegroundColor DarkGray
    Write-Host "    Sponge Lanes       : $($resourceConfig.iotBridge.spongeLanes) | Buffer: $($resourceConfig.iotBridge.translationBuffer)" -ForegroundColor DarkGray
}

Write-Host ""
if ($allPassed) {
    Write-Host "  [SUCCESS] AI Swami v$AppVersion installed successfully!" -ForegroundColor Green
} else {
    Write-Host "  [PARTIAL] AI Swami v$AppVersion installed with warnings." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "  How to Launch:" -ForegroundColor Cyan
Write-Host "    - Double-click '$ShortcutName' on Desktop" -ForegroundColor White
Write-Host "    - Start Menu > Programs > $AppName" -ForegroundColor White
Write-Host "    - Win+R > AiSwami > Enter" -ForegroundColor White
Write-Host "    - Click any aiswami:// link" -ForegroundColor White
Write-Host ""
Write-Host "  Install Location : $InstallDir" -ForegroundColor DarkGray
Write-Host "  Browser Engine   : $browserUsed" -ForegroundColor DarkGray
Write-Host "  Installed        : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor DarkGray
Write-Host ""
Write-Host "  ================================================================" -ForegroundColor Cyan
Write-Host "   Blueflame Enterprise | G.T. Burden | DRIG/pp: drig-015" -ForegroundColor DarkGray
Write-Host "  ================================================================" -ForegroundColor Cyan
Write-Host ""

# Save install report
$reportPath = Join-Path $InstallDir "logs\install-report.txt"
$iotSection = if ($deviceProfile) { @"

IOT/HASPA PROFILE:
  Fingerprint      : $($deviceProfile.deviceFingerprint)
  Analysis Level   : L$($deviceProfile.analysis.recommendedLevel) ($($deviceProfile.analysis.optimizationTier))
  Compatibility    : $($deviceProfile.analysis.compatibilityScore)/100
  CPU              : $($deviceProfile.hardware.cpu.name) ($($deviceProfile.hardware.cpu.cores) cores)
  GPU              : $($deviceProfile.hardware.gpu.name) ($($deviceProfile.hardware.gpu.memoryMB)MB)
  RAM              : $($deviceProfile.hardware.memory.totalGB)GB
  Refraction Cache : $($deviceProfile.refractionCache.maxEntries) entries
  Sponge Lanes     : $($resourceConfig.iotBridge.spongeLanes)
"@ } else { "`nIOT: Scan skipped or unavailable" }

$reportContent = @"
AI SWAMI - INSTALLATION REPORT
==============================
Version    : $AppVersion (IoT/HASPA Assisted)
Date       : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
User       : $env:USERNAME
OS         : $([System.Environment]::OSVersion.VersionString)
Location   : $InstallDir
Browser    : $browserUsed
Status     : $(if ($allPassed) { 'SUCCESS' } else { 'PARTIAL' })

DESKTOP PAINT RESTORE:
  Profile    : data\browser-profile-safe
  Launch URL : $launchUrl
  Auto-Repair: Service Worker + Network + Default profile cache clear on every launch
  Paint Fix  : desktop_restore boot guard + disabled GPU compositor cache

COMPONENT LOG:
$(($InstallLog | ForEach-Object { "  $($_.Component): $($_.Status) - $($_.Detail)" }) -join "`n")

VERIFICATION:
$($verifyResults -join "`n")
$iotSection

JSON FILES GENERATED:
  config\app.json              - Application configuration
  iot\resource-config.json     - Device-optimized resource limits
  iot\profiles\device-profile.json - Full hardware profile
  iot\iot-toolkit-manifest.json    - IoT Core tool manifest

DRIG/pp: drig-015 | Blueflame Enterprise | G.T. Burden
"@
Set-Content -Path $reportPath -Value $reportContent -Force
Set-Content -Path (Join-Path $InstallDir "install-report.txt") -Value $reportContent -Force

if (-not $Silent) { pause }
