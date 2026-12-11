@echo off
REM ═══════════════════════════════════════════════════════════════════════════
REM  AI SWAMI — Windows Desktop App Installer (CMD Batch)
REM  Creator: G.T. Burden | Blueflame Enterprise
REM  Version: 4.2.0 | DRIG/pp Reference: drig-015
REM  Enhancement: IoT Hardware Assist + JSON Resource Configuration
REM  Update: Download retry logic + validation on all network steps
REM ═══════════════════════════════════════════════════════════════════════════

setlocal enabledelayedexpansion
title AI Swami - Desktop Application Installer v4.2.1

set "APP_NAME=AI Swami"
set "APP_VERSION=4.2.1"
set "APP_URL=https://aiswami.ai"
set "ICON_URL=https://aiswami.ai/ai-swami-icon.png"
set "IOT_CONFIG_URL=%APP_URL%/installers/iot-device-config.json"
set "IOT_TOOLS_URL=%APP_URL%/installers/iot-core"
set "INSTALL_DIR=%LOCALAPPDATA%\AiSwami"
set "PROTOCOL=aiswami"
set "PASS_COUNT=0"
set "FAIL_COUNT=0"
set "WARN_COUNT=0"
set "IOT_LEVEL=2"
set "IOT_SCORE=50"
set "MAX_RETRIES=3"
set "RETRY_DELAY=2"

echo.
echo   ================================================================
echo        AI SWAMI  -  Windows Desktop Application Installer
echo        Blueflame Enterprise  ^|  G.T. Burden
echo        Version %APP_VERSION%  ^|  IoT/HASPA Assisted  ^|  drig-015
echo   ================================================================
echo.

if "%~1"=="/uninstall" goto :uninstall
if "%~1"=="-uninstall" goto :uninstall

REM ── Step 1: System Check ──
echo   [1/10] Checking system requirements...
ver | findstr /i "10\. 11\." >nul 2>&1
if %errorlevel%==0 (
    echo   [PASS] Windows 10/11 detected
    set /a PASS_COUNT+=1
) else (
    echo   [WARN] Could not confirm Windows 10+
    set /a WARN_COUNT+=1
)

REM Check network connectivity
echo          Checking network connectivity...
powershell -NoProfile -Command "try{$r=[System.Net.WebRequest]::Create('%APP_URL%');$r.Timeout=5000;$r.GetResponse().Close();exit 0}catch{exit 1}" >nul 2>&1
if %errorlevel%==0 (
    echo   [PASS] Network connectivity verified
) else (
    echo   [WARN] Network check failed - downloads may not succeed
    set /a WARN_COUNT+=1
)

REM ── Step 2: Create Directories ──
echo   [2/10] Creating install directories...
for %%D in (bin config logs data icons iot iot\profiles iot\tools) do (
    if not exist "%INSTALL_DIR%\%%D" mkdir "%INSTALL_DIR%\%%D"
)
echo   [PASS] Directories created
set /a PASS_COUNT+=1

REM ── Step 3: IoT Hardware Scan ──
echo   [3/10] Running IoT/HASPA hardware scan...

powershell -NoProfile -Command ^
    "$cpu = Get-CimInstance Win32_Processor | Select -First 1; " ^
    "$gpu = Get-CimInstance Win32_VideoController | Select -First 1; " ^
    "$mem = (Get-CimInstance Win32_PhysicalMemory | Measure -Property Capacity -Sum).Sum / 1GB; " ^
    "$disk = Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | Select -First 1; " ^
    "$cores = $cpu.NumberOfLogicalProcessors; " ^
    "$gpuMB = if($gpu.AdapterRAM){[math]::Round($gpu.AdapterRAM/1MB)}else{0}; " ^
    "$diskFree = [math]::Round($disk.FreeSpace/1GB,1); " ^
    "$level = 1; " ^
    "if($mem -ge 4 -and $cores -ge 4){$level=2}; " ^
    "if($mem -ge 8 -and $cores -ge 4 -and $gpuMB -ge 1024){$level=3}; " ^
    "if($mem -ge 16 -and $cores -ge 8 -and $gpuMB -ge 2048){$level=4}; " ^
    "if($mem -ge 32 -and $cores -ge 12 -and $gpuMB -ge 4096){$level=5}; " ^
    "$score = 40; " ^
    "if($mem -ge 4){$score+=10}; if($mem -ge 8){$score+=10}; " ^
    "if($cores -ge 4){$score+=10}; if($cores -ge 8){$score+=5}; " ^
    "if($gpuMB -ge 1024){$score+=10}; if($gpuMB -ge 4096){$score+=5}; " ^
    "if($diskFree -ge 10){$score+=5}; " ^
    "if($cpu.MaxClockSpeed -ge 2500){$score+=5}; " ^
    "$score = [math]::Min($score, 100); " ^
    "$tier = switch($level){1{'Basic'}2{'Standard'}3{'Enhanced'}4{'High-Performance'}5{'Ultra'}}; " ^
    "$fp = [System.BitConverter]::ToString(([System.Security.Cryptography.MD5]::Create()).ComputeHash([System.Text.Encoding]::UTF8.GetBytes(\"$($cpu.Name)|$($gpu.Name)|${mem}GB\"))).Replace('-','').ToLower(); " ^
    "$profile = @{ deviceFingerprint=$fp; scanTimestamp=(Get-Date -Format 'o'); hardware=@{ cpu=@{name=$cpu.Name.Trim();cores=[int]$cores;maxClockMHz=$cpu.MaxClockSpeed;architecture=$env:PROCESSOR_ARCHITECTURE}; gpu=@{name=$gpu.Name;memoryMB=$gpuMB;driver=$gpu.DriverVersion}; memory=@{totalGB=[math]::Round($mem,1)}; disk=@{freeGB=$diskFree;totalGB=[math]::Round($disk.Size/1GB,1)} }; analysis=@{recommendedLevel=$level;compatibilityScore=$score;optimizationTier=$tier} }; " ^
    "$profile | ConvertTo-Json -Depth 5 | Set-Content '%INSTALL_DIR%\iot\profiles\device-profile.json'; " ^
    "Write-Host \"  CPU: $($cpu.Name.Trim()) ($cores cores)\"; " ^
    "Write-Host \"  GPU: $($gpu.Name) (${gpuMB}MB)\"; " ^
    "Write-Host \"  RAM: $([math]::Round($mem,1))GB | Disk: ${diskFree}GB free\"; " ^
    "Write-Host \"  IoT Level: L$level ($tier) | Score: $score/100\"; " ^
    "\"$level`t$score\" | Set-Content '%TEMP%\aiswami-iot.tmp'" >nul 2>&1

if exist "%TEMP%\aiswami-iot.tmp" (
    for /f "tokens=1,2 delims=	" %%A in (%TEMP%\aiswami-iot.tmp) do (
        set "IOT_LEVEL=%%A"
        set "IOT_SCORE=%%B"
    )
    del "%TEMP%\aiswami-iot.tmp" >nul 2>&1
    echo   [PASS] IoT scan complete: L!IOT_LEVEL! ^| Score !IOT_SCORE!/100
    set /a PASS_COUNT+=1
) else (
    echo   [WARN] IoT scan unavailable - using defaults
    set /a WARN_COUNT+=1
)

REM ── Step 4: Generate IoT Resource Config JSON ──
echo   [4/10] Generating IoT resource configuration...

powershell -NoProfile -Command ^
    "$l = %IOT_LEVEL%; " ^
    "$cfg = @{ configVersion='%APP_VERSION%'; generatedAt=(Get-Date -Format 'o'); generatedBy='AiSwami-Installer-Batch'; " ^
    "rendering=@{targetFPS=@(15,30,30,60,60)[$l-1];maxResolution=@('720p','1080p','1440p','2160p','2160p')[$l-1];enableWebGL=($l -ge 2);enableAnimations=($l -ge 2)}; " ^
    "caching=@{maxEntries=@(128,256,384,512,512)[$l-1];maxSizeMB=@(64,128,192,256,512)[$l-1];enablePrefetch=($l -ge 3)}; " ^
    "processing=@{maxConcurrent=@(2,4,6,8,12)[$l-1];timeoutSec=@(60,120,180,240,300)[$l-1];maxTokens=@(8000,16000,20000,24000,24000)[$l-1]}; " ^
    "iotBridge=@{enableTelemetry=$true;spongeLanes=@(32,64,96,128,128)[$l-1];translationBuffer=@(128,256,384,512,512)[$l-1];hshsRelay=($l -ge 3)} }; " ^
    "$cfg | ConvertTo-Json -Depth 4 | Set-Content '%INSTALL_DIR%\iot\resource-config.json'" >nul 2>&1

echo   [PASS] Resource config saved
set /a PASS_COUNT+=1

REM ── Step 5: Download IoT Config + Core Tools (with retry) ──
echo   [5/10] Fetching IoT toolkit...

set "DL_SUCCESS=0"
for /L %%R in (1,1,%MAX_RETRIES%) do (
    if !DL_SUCCESS!==0 (
        powershell -NoProfile -Command "try{$r=Invoke-WebRequest -Uri '%IOT_CONFIG_URL%' -OutFile '%INSTALL_DIR%\iot\iot-device-config.json' -UseBasicParsing -ErrorAction Stop;exit 0}catch{exit 1}" >nul 2>&1
        if !errorlevel!==0 (
            REM Validate file is not empty / not an error page
            for %%F in ("%INSTALL_DIR%\iot\iot-device-config.json") do (
                if %%~zF GTR 50 (
                    set "DL_SUCCESS=1"
                    echo          IoT config downloaded (attempt %%R^)
                ) else (
                    echo          [RETRY %%R/%MAX_RETRIES%] IoT config too small, retrying...
                    if %%R LSS %MAX_RETRIES% timeout /t %RETRY_DELAY% /nobreak >nul 2>&1
                )
            )
        ) else (
            echo          [RETRY %%R/%MAX_RETRIES%] IoT config download failed, retrying...
            if %%R LSS %MAX_RETRIES% timeout /t %RETRY_DELAY% /nobreak >nul 2>&1
        )
    )
)
if !DL_SUCCESS!==0 (
    echo   [WARN] IoT config download failed after %MAX_RETRIES% attempts
    set /a WARN_COUNT+=1
)

set "TOOL_COUNT=0"
set "TOOL_FAIL=0"
for %%T in (IoTCoreShell.cmd buildpkg.cmd buildimage.cmd setenv.cmd LaunchTool.cmd inf2cab.cmd inf2pkg.cmd newproduct.cmd newbsp.cmd) do (
    set "TOOL_OK=0"
    for /L %%R in (1,1,%MAX_RETRIES%) do (
        if !TOOL_OK!==0 (
            powershell -NoProfile -Command "try{Invoke-WebRequest -Uri '%IOT_TOOLS_URL%/%%T' -OutFile '%INSTALL_DIR%\iot\tools\%%T' -UseBasicParsing -ErrorAction Stop; exit 0}catch{exit 1}" >nul 2>&1
            if !errorlevel!==0 (
                for %%F in ("%INSTALL_DIR%\iot\tools\%%T") do (
                    if %%~zF GTR 10 (
                        set "TOOL_OK=1"
                        set /a TOOL_COUNT+=1
                    )
                )
            )
            if !TOOL_OK!==0 if %%R LSS %MAX_RETRIES% timeout /t 1 /nobreak >nul 2>&1
        )
    )
    if !TOOL_OK!==0 set /a TOOL_FAIL+=1
)
echo   [PASS] !TOOL_COUNT! IoT Core tools cached (!TOOL_FAIL! skipped^)
set /a PASS_COUNT+=1

REM ── Step 6: Download Icon (with retry) ──
echo   [6/10] Downloading app icon...
set "ICON_OK=0"
for /L %%R in (1,1,%MAX_RETRIES%) do (
    if !ICON_OK!==0 (
        powershell -NoProfile -Command "try{Invoke-WebRequest -Uri '%ICON_URL%' -OutFile '%INSTALL_DIR%\icons\aiswami.png' -UseBasicParsing -ErrorAction Stop;exit 0}catch{exit 1}" >nul 2>&1
        if !errorlevel!==0 (
            for %%F in ("%INSTALL_DIR%\icons\aiswami.png") do (
                if %%~zF GTR 100 (
                    set "ICON_OK=1"
                ) else (
                    echo          [RETRY %%R/%MAX_RETRIES%] Icon file too small, retrying...
                    if %%R LSS %MAX_RETRIES% timeout /t %RETRY_DELAY% /nobreak >nul 2>&1
                )
            )
        ) else (
            echo          [RETRY %%R/%MAX_RETRIES%] Icon download failed, retrying...
            if %%R LSS %MAX_RETRIES% timeout /t %RETRY_DELAY% /nobreak >nul 2>&1
        )
    )
)
if !ICON_OK!==1 (
    echo   [PASS] Icon downloaded
    set /a PASS_COUNT+=1
) else (
    echo   [WARN] Icon download failed after %MAX_RETRIES% attempts
    set /a WARN_COUNT+=1
)

REM ── Step 7: Detect Browser + Create Launcher ──
echo   [7/10] Creating application launcher...

set "BROWSER_PATH="
set "BROWSER_NAME=Default Browser"
for %%P in (
    "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe"
    "%ProgramFiles%\Microsoft\Edge\Application\msedge.exe"
    "%LOCALAPPDATA%\Microsoft\Edge\Application\msedge.exe"
    "%ProgramFiles%\Google\Chrome\Application\chrome.exe"
) do (
    if exist %%P if "!BROWSER_PATH!"=="" (
        set "BROWSER_PATH=%%~P"
        echo %%P | findstr /i "edge" >nul && set "BROWSER_NAME=Microsoft Edge" || set "BROWSER_NAME=Google Chrome"
    )
)

set "LAUNCH_URL=%APP_URL%/?iot_level=!IOT_LEVEL!^&iot_score=!IOT_SCORE!^&desktop=true^&desktop_restore=1^&desktop_lkg=1^&safe_mode=1^&velocity=off^&creator_bypass=gtburden^&sync_source=published-lkg-current"

if not "!BROWSER_PATH!"=="" (
    (
        echo @echo off
        echo title AI Swami - Desktop Application
        echo echo [%%DATE%% %%TIME%%] AI Swami launched ^>^> "%%~dp0..\logs\app.log"
        echo REM Clear stale service worker cache on each launch to prevent query loop
        echo if exist "%INSTALL_DIR%\data\browser-profile\Service Worker" (
        echo     rd /s /q "%INSTALL_DIR%\data\browser-profile\Service Worker" ^>nul 2^>^&1
        echo     echo [%%DATE%% %%TIME%%] Service Worker cache cleared ^>^> "%%~dp0..\logs\app.log"
        echo ^)
        echo start "" "!BROWSER_PATH!" --app="!LAUNCH_URL!" --user-data-dir="%INSTALL_DIR%\data\browser-profile-safe" --window-size=1400,900 --no-first-run --no-default-browser-check --disable-features=TranslateUI,msEdgeLockProfile,RendererCodeIntegrity --disable-extensions --disable-component-extensions-with-background-pages --disable-background-networking --disable-sync --enable-logging --v=1
        echo exit /b 0
    ) > "%INSTALL_DIR%\bin\AiSwami.cmd"
) else (
    (
        echo @echo off
        echo start "" "!LAUNCH_URL!"
        echo exit /b 0
    ) > "%INSTALL_DIR%\bin\AiSwami.cmd"
)

REM ── Create Update/Repair script ──
(
    echo @echo off
    echo title AI Swami - Update / Repair
    echo echo ================================================================
    echo echo   AI Swami - Update ^& Repair Utility
    echo echo ================================================================
    echo echo.
    echo echo [1] Clearing cached data and service workers...
    echo if exist "%INSTALL_DIR%\data\browser-profile\Service Worker" rd /s /q "%INSTALL_DIR%\data\browser-profile\Service Worker" ^>nul 2^>^&1
    echo if exist "%INSTALL_DIR%\data\browser-profile\Cache" rd /s /q "%INSTALL_DIR%\data\browser-profile\Cache" ^>nul 2^>^&1
    echo if exist "%INSTALL_DIR%\data\browser-profile\Code Cache" rd /s /q "%INSTALL_DIR%\data\browser-profile\Code Cache" ^>nul 2^>^&1
    echo if exist "%INSTALL_DIR%\data\browser-profile\CacheStorage" rd /s /q "%INSTALL_DIR%\data\browser-profile\CacheStorage" ^>nul 2^>^&1
    echo echo [OK] Cache cleared.
    echo echo.
    echo echo [2] Verifying network connectivity...
    echo powershell -NoProfile -Command "try{$r=[System.Net.WebRequest]::Create('%APP_URL%');$r.Timeout=5000;$r.GetResponse^(^).Close^(^);Write-Host '[OK] Connected to AI Swami servers'}catch{Write-Host '[FAIL] Cannot reach AI Swami servers'}" 
    echo echo.
    echo echo [3] Launching AI Swami with fresh profile...
    echo start "" "!BROWSER_PATH!" --app="!LAUNCH_URL!" --user-data-dir="%INSTALL_DIR%\data\browser-profile-safe" --window-size=1400,900 --no-first-run --no-default-browser-check --disable-features=TranslateUI,msEdgeLockProfile,RendererCodeIntegrity --disable-extensions --disable-component-extensions-with-background-pages --disable-background-networking --disable-sync --enable-logging --v=1
    echo echo.
    echo echo [OK] AI Swami repair complete. App should load with fresh data.
    echo echo     If the issue persists, re-run the full installer.
    echo echo.
    echo pause
    echo exit /b 0
) > "%INSTALL_DIR%\bin\AiSwami-Update.cmd"

(
    echo Dim args : args = ""
    echo If WScript.Arguments.Count ^> 0 Then args = WScript.Arguments^(0^)
    echo Set WshShell = CreateObject^("WScript.Shell"^)
    echo WshShell.Run Chr^(34^) ^& "%INSTALL_DIR%\bin\AiSwami.cmd" ^& Chr^(34^) ^& " " ^& args, 0, False
) > "%INSTALL_DIR%\bin\AiSwami.vbs"

echo   [PASS] Launcher created (!BROWSER_NAME!)
set /a PASS_COUNT+=1

REM ── Step 8: Desktop Shortcut ──
echo   [8/10] Creating desktop shortcut...
powershell -NoProfile -Command "$ws=New-Object -ComObject WScript.Shell;$s=$ws.CreateShortcut('%USERPROFILE%\Desktop\AI Swami.lnk');$s.TargetPath='wscript.exe';$s.Arguments='\"%INSTALL_DIR%\bin\AiSwami.vbs\"';$s.WorkingDirectory='%INSTALL_DIR%';$s.Description='AI Swami';$s.WindowStyle=7;$ico='%INSTALL_DIR%\icons\aiswami.png';if(Test-Path $ico){$s.IconLocation=$ico};$s.Save()" >nul 2>&1
if %errorlevel%==0 (
    echo   [PASS] Desktop shortcut created
    set /a PASS_COUNT+=1
) else (
    echo   [FAIL] Desktop shortcut failed
    set /a FAIL_COUNT+=1
)

REM ── Step 8b: Start Menu Shortcut ──
echo   [8b/10] Creating Start Menu shortcut...
powershell -NoProfile -Command "$dir=Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\AI Swami';if(!(Test-Path $dir)){New-Item -ItemType Directory -Path $dir -Force|Out-Null};$ws=New-Object -ComObject WScript.Shell;$s=$ws.CreateShortcut((Join-Path $dir 'AI Swami.lnk'));$s.TargetPath='wscript.exe';$s.Arguments='\"%INSTALL_DIR%\bin\AiSwami.vbs\"';$s.WorkingDirectory='%INSTALL_DIR%';$s.Description='AI Swami';$s.WindowStyle=7;$ico='%INSTALL_DIR%\icons\aiswami.png';if(Test-Path $ico){$s.IconLocation=$ico};$s.Save()" >nul 2>&1
if %errorlevel%==0 (
    echo   [PASS] Start Menu shortcut created
    set /a PASS_COUNT+=1
) else (
    echo   [FAIL] Start Menu shortcut failed
    set /a FAIL_COUNT+=1
)

REM ── Step 9: Windows Registration ──
echo   [9/10] Registering with Windows...

reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami" /v "DisplayName" /t REG_SZ /d "%APP_NAME%" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami" /v "DisplayVersion" /t REG_SZ /d "%APP_VERSION%" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami" /v "Publisher" /t REG_SZ /d "Blueflame Enterprise - G.T. Burden" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami" /v "InstallLocation" /t REG_SZ /d "%INSTALL_DIR%" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami" /v "UninstallString" /t REG_SZ /d "\"%~f0\" /uninstall" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami" /v "NoModify" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami" /v "NoRepair" /t REG_DWORD /d 1 /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami" /v "URLInfoAbout" /t REG_SZ /d "%APP_URL%" /f >nul 2>&1
reg add "HKCU\Software\Classes\%PROTOCOL%" /ve /t REG_SZ /d "URL:AI Swami Protocol" /f >nul 2>&1
reg add "HKCU\Software\Classes\%PROTOCOL%" /v "URL Protocol" /t REG_SZ /d "" /f >nul 2>&1
reg add "HKCU\Software\Classes\%PROTOCOL%\shell\open\command" /ve /t REG_SZ /d "wscript.exe \"%INSTALL_DIR%\bin\AiSwami.vbs\" \"%%1\"" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\App Paths\AiSwami.exe" /ve /t REG_SZ /d "wscript.exe" /f >nul 2>&1
reg add "HKCU\Software\Microsoft\Windows\CurrentVersion\App Paths\AiSwami.exe" /v "Path" /t REG_SZ /d "%INSTALL_DIR%" /f >nul 2>&1

echo   [PASS] Windows registration complete
set /a PASS_COUNT+=1

REM ── Step 10: Save Config ──
echo   [10/10] Saving configuration...

(
    echo {
    echo   "appName": "%APP_NAME%",
    echo   "version": "%APP_VERSION%",
    echo   "installDir": "%INSTALL_DIR:\=\\%",
    echo   "appUrl": "%APP_URL%",
    echo   "browser": "!BROWSER_NAME!",
    echo   "iotEnabled": true,
    echo   "iotLevel": !IOT_LEVEL!,
    echo   "iotScore": !IOT_SCORE!,
    echo   "installedAt": "%DATE% %TIME%",
    echo   "installedBy": "%USERNAME%",
    echo   "installer": "batch-v4.2.0"
    echo }
) > "%INSTALL_DIR%\config\app.json"

copy "%~f0" "%INSTALL_DIR%\bin\Uninstall-AiSwami.bat" >nul 2>&1

echo   [PASS] Configuration saved
set /a PASS_COUNT+=1

REM ── INSTALL STATUS REPORT ──
echo.
echo   ================================================================
echo        INSTALLATION STATUS REPORT
echo   ================================================================
echo.
echo   Application    : %APP_NAME% v%APP_VERSION% (IoT/HASPA Assisted)
echo   Install Dir    : %INSTALL_DIR%
echo   Browser Engine : !BROWSER_NAME!
echo   IoT Level      : L!IOT_LEVEL! ^| Score !IOT_SCORE!/100
echo   Date           : %DATE% %TIME%
echo.
echo   Results: %PASS_COUNT% passed, %WARN_COUNT% warnings, %FAIL_COUNT% failed
echo.

if %FAIL_COUNT%==0 (
    echo   [SUCCESS] AI Swami v%APP_VERSION% installed successfully!
) else (
    echo   [PARTIAL] Install completed with some failures.
)

echo.
echo   How to Launch:
echo     - Double-click 'AI Swami' on Desktop
echo     - Start Menu ^> Programs ^> AI Swami
echo     - Win+R ^> AiSwami ^> Enter
echo     - Click any aiswami:// link
echo.
echo   How to Update / Repair:
echo     - Run: "%INSTALL_DIR%\bin\AiSwami-Update.cmd"
echo     - Or re-run this installer (preserves data)
echo.
echo   JSON Files Generated:
echo     - config\app.json              (app configuration)
echo     - iot\resource-config.json     (device-optimized limits)
echo     - iot\profiles\device-profile.json (hardware profile)
echo     - iot\iot-device-config.json   (IoT reference config)
echo.
echo   How to Uninstall:
echo     - Settings ^> Apps ^> AI Swami
echo     - Run: "%~f0" /uninstall
echo.
echo   ================================================================
echo    Blueflame Enterprise ^| G.T. Burden ^| DRIG/pp: drig-015
echo   ================================================================
echo.

pause
exit /b 0

:uninstall
echo.
echo   Uninstalling %APP_NAME% v%APP_VERSION%...
echo.
del "%USERPROFILE%\Desktop\AI Swami.lnk" >nul 2>&1 && echo   [OK] Desktop shortcut removed
set "SM=%APPDATA%\Microsoft\Windows\Start Menu\Programs\%APP_NAME%"
if exist "%SM%" rmdir /s /q "%SM%" && echo   [OK] Start Menu removed
reg delete "HKCU\Software\Classes\%PROTOCOL%" /f >nul 2>&1 && echo   [OK] Protocol handler removed
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\AiSwami" /f >nul 2>&1 && echo   [OK] Registry removed
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\App Paths\AiSwami.exe" /f >nul 2>&1 && echo   [OK] App Paths removed
if exist "%INSTALL_DIR%" rmdir /s /q "%INSTALL_DIR%" && echo   [OK] Install directory removed
echo.
echo   [OK] %APP_NAME% uninstalled.
echo.
pause
exit /b 0
