<#
Ai Swami Local Build (NRL-2026-1206-LBK) - Windows PowerShell 5.1 or newer.

Builds a game, an animation or a video ON THIS DEVICE, shaped for the device
type in the profile below (computer, handheld, TV, console, phone), then makes
a local install program and offers to run it.

What it does, in order - it asks before each step and stops if you say no:
  1. Reads this device's processor, memory, graphics and free disk (read only).
  2. Downloads the source, only when the source is an https link.
  3. Builds in a work folder, using only tools already on this device.
  4. Makes an install program and offers to run it (it asks again before storing).

Render standard 2 (video and animation):
  - Graphics-chip encoders (NVIDIA, Intel, AMD) are tried first, in their quality
    mode; the processor (software) encoder is the last resort. Each one must pass
    a real test encode on this device before it is used.
  - HEVC files are 10-bit when this device can encode that.
  - A source with fewer frames per second than the target keeps its own frame
    rate, so no frame is shown twice. With smooth = "on" the in-between frames
    are worked out from the motion instead (slow; can smear fast movement).
  - If the free Real-ESRGAN enlarger (realesrgan-ncnn-vulkan) is already on this
    device, the script offers to enlarge small sources with it on the graphics
    chip. It draws likely detail; that is not detail the source really had.
  - The finished file is compared with the frames before encoding (SSIM).

What it never does: install or remove software, use administrator rights,
change system settings, send your files anywhere, or call a paid service.
Making a picture larger sharpens and resizes it; it cannot add detail that
the source does not have.

Usage:  .\AiSwami-Local-Build.ps1 [-Source FILE_OR_HTTPS_LINK] [-Config FILE]
          [-Check] [-NoInstall] [-AssumeYes] [-WorkRoot DIR] [-InstallDir DIR]
          [-Enlarger PATH_TO_realesrgan-ncnn-vulkan.exe]
  -Check      only measure and show the plan; builds nothing
  -AssumeYes  answer yes to every question (only for runs you start yourself)
#>
param(
  [string]$Source = "",
  [string]$Config = "",
  [switch]$Check,
  [switch]$AssumeYes,
  [switch]$NoInstall,
  [string]$WorkRoot = "",
  [string]$InstallDir = "",
  [string]$Enlarger = ""
)
$ErrorActionPreference = 'Stop'
$Version = '2.0.0'

# >>> AISWAMI-PROFILE
$ProfileText = @'
schema = "aiswami-local-build/2"
product = "video"
target = "pc"
name = "ai-swami-build"
width = 1920
height = 1080
fps = 30
codec = "h264"
quality = 16
enhance = "auto"
smooth = "off"
source = ""
'@
# <<< AISWAMI-PROFILE

$OnWindows = ($PSVersionTable.PSEdition -ne 'Core') -or $IsWindows

function Say([string]$Text) { Write-Host $Text }
function Stop-Build([string]$Text, [int]$Code = 1) { Write-Host "STOPPED: $Text"; exit $Code }
function Ask([string]$Question) {
  if ($AssumeYes) { Say "$Question -> yes (this run was started with -AssumeYes)"; return $true }
  $a = Read-Host "$Question [y/N]"
  return ($a -match '^(y|yes)$')
}
# Runs a tool and returns its exit code and text, without PowerShell treating the tool's notes as errors.
function Invoke-Tool([string]$Exe, [string[]]$Arguments) {
  $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
  try {
    $out = (& $Exe @Arguments 2>&1 | Out-String)
    return [pscustomobject]@{ Code = $LASTEXITCODE; Output = $out.Trim() }
  } finally { $ErrorActionPreference = $old }
}

# ---------- profile ----------
if ($Config) {
  if (-not (Test-Path -LiteralPath $Config -PathType Leaf)) { Stop-Build "Config file not found: $Config" 2 }
  $ProfileText = Get-Content -LiteralPath $Config -Raw
}
$Settings = @{}
foreach ($line in ($ProfileText -split "`r?`n")) {
  if ($line -match '^\s*([a-z_]+)\s*=\s*(.*?)\s*$') {
    $k = $Matches[1]; $v = $Matches[2]
    if ($v -match '^"(.*)"$') { $v = $Matches[1] }
    if (-not $Settings.ContainsKey($k)) { $Settings[$k] = $v }
  }
}
function Get-IntKey([string]$Key, [int]$Min, [int]$Max) {
  $v = [string]$Settings[$Key]
  if ($v -notmatch '^\d{1,5}$' -or [int]$v -lt $Min -or [int]$v -gt $Max) { Stop-Build "Profile: $Key must be $Min-$Max." 2 }
  return [int]$v
}
$Product = [string]$Settings['product']; $Target = [string]$Settings['target']; $Name = [string]$Settings['name']; $Codec = [string]$Settings['codec']
if ($Product -cnotmatch '^(game|animation|video)$') { Stop-Build 'Profile: product must be game, animation or video.' 2 }
if ($Target -cnotmatch '^(pc|handheld|tv|console|phone)$') { Stop-Build 'Profile: target must be pc, handheld, tv, console or phone.' 2 }
if ($Codec -cnotmatch '^(h264|hevc)$') { Stop-Build 'Profile: codec must be h264 or hevc.' 2 }
if ($Name -cnotmatch '^[a-z0-9][a-z0-9-]{0,39}$') { Stop-Build 'Profile: name must be 1-40 lower-case letters, digits or dashes.' 2 }
$Width = Get-IntKey 'width' 320 7680; $Height = Get-IntKey 'height' 240 7680
$Fps = Get-IntKey 'fps' 12 120; $Quality = Get-IntKey 'quality' 12 32
$Enhance = [string]$Settings['enhance']; if (-not $Enhance) { $Enhance = 'auto' }
$Smooth = [string]$Settings['smooth']; if (-not $Smooth) { $Smooth = 'off' }
if ($Enhance -cnotmatch '^(auto|off)$') { Stop-Build 'Profile: enhance must be auto or off.' 2 }
if ($Smooth -cnotmatch '^(on|off)$') { Stop-Build 'Profile: smooth must be on or off.' 2 }

$Src = $Source; if (-not $Src) { $Src = [string]$Settings['source'] }
if ($Src -match '^http://') { Stop-Build 'Only https links are downloaded. Use an https link or a file on this device.' 2 }
$SrcIsLink = $Src -match '^https://'
if ($SrcIsLink -and $Src -match '[\s"''`<>\\]') { Stop-Build 'Source link has characters that are not allowed.' 2 }

$TargetLabel = @{ pc = 'this computer'; handheld = 'a handheld PC (ROG Ally class)'; tv = 'a TV (file for USB or casting)';
  console = 'a game console (file for its media player)'; phone = 'a phone or tablet (file to copy over)' }[$Target]
if (-not $WorkRoot) {
  if ($OnWindows) { $WorkRoot = Join-Path $env:LOCALAPPDATA 'AiSwami\build-work' } else { $WorkRoot = Join-Path $HOME '.cache/aiswami-build' }
}

Say "Ai Swami Local Build $Version"
Say "Plan: $Product `"$Name`" for $TargetLabel, up to ${Width}x${Height} at $Fps frames per second."
Say ''

# ---------- step 1: measure this device ----------
if (-not (Ask "1/4 Allow this script to read this device's processor, memory, graphics and free disk space? (read only)")) {
  Stop-Build 'You said no, so nothing was read and nothing was built.' 0
}
$Cores = [Environment]::ProcessorCount; $MemMb = 0; $Gpu = ''; $SystemName = 'unknown'
if ($OnWindows) {
  try { $MemMb = [int]((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1MB) } catch { $MemMb = 0 }
  try { $Gpu = ((Get-CimInstance Win32_VideoController | Select-Object -ExpandProperty Name) -join '; ') } catch { $Gpu = '' }
  try { $SystemName = (Get-CimInstance Win32_OperatingSystem).Caption } catch { $SystemName = 'Windows' }
} else {
  $SystemName = [System.Runtime.InteropServices.RuntimeInformation]::OSDescription
  if (Test-Path '/proc/meminfo') {
    $m = Select-String -Path '/proc/meminfo' -Pattern '^MemTotal:\s+(\d+)' | Select-Object -First 1
    if ($m) { $MemMb = [int]([long]$m.Matches[0].Groups[1].Value / 1024) }
  }
}
if (-not $Gpu) { $Gpu = 'not reported by this device' }
$Gpu = ($Gpu -replace '[\x00-\x1f"\\]', '')
New-Item -ItemType Directory -Force -Path $WorkRoot | Out-Null
$FreeMb = 0
try { $FreeMb = [int]((New-Object System.IO.DriveInfo ([System.IO.Path]::GetPathRoot((Resolve-Path -LiteralPath $WorkRoot).Path))).AvailableFreeSpace / 1MB) } catch { $FreeMb = 0 }

Say 'Measured on this device:'
Say "  System:      $SystemName"
Say "  Processor:   $Cores threads"
Say "  Memory:      $MemMb MB"
Say "  Graphics:    $Gpu"
Say "  Free disk:   $FreeMb MB in $WorkRoot"

# Memory rule: larger pictures need more memory while encoding.
$MaxLong = 7680; $LimitWhy = ''
if ($MemMb -gt 0) {
  if ($MemMb -lt 3500) { $MaxLong = 1280; $LimitWhy = 'under 3.5 GB memory' }
  elseif ($MemMb -lt 7500) { $MaxLong = 1920; $LimitWhy = 'under 7.5 GB memory' }
  elseif ($MemMb -lt 15000) { $MaxLong = 2560; $LimitWhy = 'under 15 GB memory' }
}
$Long = [Math]::Max($Width, $Height)
if ($Long -gt $MaxLong) {
  $Width = [int]([Math]::Floor($Width * $MaxLong / $Long / 2) * 2); $Height = [int]([Math]::Floor($Height * $MaxLong / $Long / 2) * 2)
  Say "  Size lowered to ${Width}x${Height} because this device has $LimitWhy."
}

$Encoder = 'none'
$HaveFfmpeg = [bool](Get-Command ffmpeg -ErrorAction SilentlyContinue) -and [bool](Get-Command ffprobe -ErrorAction SilentlyContinue)
$Pix = 'yuv420p'; $EncMode = ''; $EncArgs = @()
# Test encode of 3 small frames with the very options the build would use.
function Test-Encoder([string]$Enc, [string]$PixFmt, [string[]]$Extra) {
  $r = Invoke-Tool 'ffmpeg' (@('-nostdin','-hide_banner','-loglevel','error','-f','lavfi','-i','testsrc2=s=256x144:r=5','-frames:v','3','-vf',"format=$PixFmt",'-c:v',$Enc) + $Extra + @('-f','null','-'))
  return ($r.Code -eq 0)
}
# Quality mode: the encoder holds picture quality steady and spends the data it needs.
function Get-QualityArgs([string]$Enc) {
  $q = $Quality
  if ($Enc -eq 'libx264') { $sp = 'medium'; if ($Cores -ge 8) { $sp = 'slow' }; return @('-crf',"$q",'-preset',$sp) }
  if ($Enc -eq 'libx265') { $sp = 'fast'; if ($Cores -ge 8) { $sp = 'medium' }; return @('-crf',"$q",'-preset',$sp,'-x265-params','log-level=error') }
  if ($Enc -match '_nvenc$') { return @('-preset','p7','-tune','hq','-rc','vbr','-cq',"$q",'-b:v','0','-rc-lookahead','32','-spatial-aq','1') }
  if ($Enc -match '_qsv$') { return @('-preset','veryslow','-global_quality',"$q",'-look_ahead','1') }
  if ($Enc -match '_amf$') { return @('-quality','quality','-rc','cqp','-qp_i',"$q",'-qp_p',"$q",'-qp_b',"$($q + 2)") }
  return @('-q:v',"$(100 - $q * 2)")
}
# Fallback for graphics encoders that refuse quality mode: a generous fixed data rate.
function Get-RateArgs {
  $br = [int]($Width * $Height * $Fps / 6000); if ($Codec -eq 'hevc') { $br = [int]($br * 0.7) }; if ($br -lt 2500) { $br = 2500 }
  return @('-b:v',"${br}k",'-maxrate',"$([int]($br * 1.5))k",'-bufsize',"$($br * 2)k")
}
function Select-Encoder([string]$Want) {
  if ($Want -eq 'hevc') { $list = 'hevc_nvenc','hevc_qsv','hevc_amf','hevc_videotoolbox','libx265'; $pixes = 'yuv420p10le','yuv420p' }
  else { $list = 'h264_nvenc','h264_qsv','h264_amf','h264_videotoolbox','libx264'; $pixes = @('yuv420p') }
  foreach ($e in $list) {
    foreach ($px in $pixes) {
      $qa = Get-QualityArgs $e
      if (Test-Encoder $e $px $qa) { return [pscustomobject]@{ Enc = $e; Pix = $px; Mode = 'steady quality'; Args = $qa } }
      if ($e -match '^libx26') { continue }
      $ra = Get-RateArgs
      if (Test-Encoder $e $px $ra) { return [pscustomobject]@{ Enc = $e; Pix = $px; Mode = 'fixed data rate'; Args = $ra } }
    }
  }
  return $null
}
if ($Product -ne 'game') {
  if (-not $HaveFfmpeg) {
    Say ''
    Say 'This build needs FFmpeg (free, open source) and it is not on this device.'
    Say 'This script does not install software. To add it yourself, in a new window:'
    Say '  winget install Gyan.FFmpeg'
    Stop-Build 'Install FFmpeg, open a new PowerShell window, then run this script again.' 3
  }
  # Each encoder is tried with a 3-frame test; only one that really works is used.
  $picked = Select-Encoder $Codec
  if (-not $picked -and $Codec -eq 'hevc') {
    $picked = Select-Encoder 'h264'
    if ($picked) { Say '  No working HEVC encoder here, so H.264 is used instead.'; $Codec = 'h264' }
  }
  if (-not $picked) { Stop-Build 'No working video encoder was found in this FFmpeg.' 3 }
  $Encoder = $picked.Enc; $Pix = $picked.Pix; $EncMode = $picked.Mode; $EncArgs = @($picked.Args)
  if ($Encoder -match '^libx26') { $EncKind = 'processor (software)' } else { $EncKind = 'graphics hardware' }
  $PixLabel = '8-bit'; if ($Pix -eq 'yuv420p10le') { $PixLabel = '10-bit' }
  Say "  Encoder:     $Encoder - $EncKind, $EncMode, $PixLabel, confirmed with a test encode"
  if (-not $Enlarger) { $found = Get-Command 'realesrgan-ncnn-vulkan' -ErrorAction SilentlyContinue | Select-Object -First 1; if ($found) { $Enlarger = $found.Source } }
  if ($Enlarger -and -not (Test-Path -LiteralPath $Enlarger -PathType Leaf)) { Say "  Enlarger:    $Enlarger was not found, so it is not used."; $Enlarger = '' }
  if ($Enhance -eq 'off') { Say '  Enlarger:    switched off in the plan' }
  elseif ($Enlarger) { Say "  Enlarger:    Real-ESRGAN found ($Enlarger); offered when the source is smaller than the target" }
  else { Say '  Enlarger:    Real-ESRGAN is not on this device (free: github.com/xinntao/Real-ESRGAN, releases). Small sources are resized and sharpened instead.' }
}
Say ''

if ($Check) { Say 'Check only: nothing was downloaded, built or installed.'; exit 0 }
if (-not $Src) { Stop-Build 'No source given. Add -Source with a file on this device or an https link.' 2 }

$Work = Join-Path $WorkRoot $Name
# ---------- step 2: source ----------
if ($SrcIsLink) {
  if (-not (Ask "2/4 Allow downloading the source from $Src ?")) { Stop-Build 'You said no, so nothing was downloaded or built.' 0 }
  $srcDir = Join-Path $Work 'source'; New-Item -ItemType Directory -Force -Path $srcDir | Out-Null
  $path = ($Src -split '[?#]')[0]; $ext = [System.IO.Path]::GetExtension($path).TrimStart('.').ToLowerInvariant()
  if ($Product -eq 'game') { $ext = 'html' } elseif (@('mp4','mov','webm','mkv','gif') -notcontains $ext) { $ext = 'mp4' }
  $SrcLocal = Join-Path $srcDir "source.$ext"
  try {
    $old = $ProgressPreference; $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $Src -OutFile $SrcLocal -UseBasicParsing -MaximumRedirection 5 -TimeoutSec 3600
    $ProgressPreference = $old
  } catch { Stop-Build 'The download did not finish. Nothing was built.' }
  Say "  Downloaded $([int]((Get-Item -LiteralPath $SrcLocal).Length / 1KB)) KB."
} else {
  if (-not (Test-Path -LiteralPath $Src)) { Stop-Build "Source not found on this device: $Src" 2 }
  Say "2/4 Source is already on this device ($Src); nothing to download."
  $SrcLocal = (Resolve-Path -LiteralPath $Src).Path
}

# ---------- step 3: build ----------
if (-not (Ask "3/4 Allow building in $Work ? (uses this device's processor and graphics until it is done)")) { Stop-Build 'You said no, so nothing was built.' 0 }
$Payload = Join-Path $Work 'payload'; $Dist = Join-Path $Work 'dist'
foreach ($d in @($Payload, $Dist)) { if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force }; New-Item -ItemType Directory -Force -Path $d | Out-Null }
$Started = Get-Date
$OutFile = ''; $OutDims = ''; $NetAssets = @(); $AiUsed = 'none'; $OutFps = "$Fps"; $Ssim = $null; $FramesDir = ''

function Get-Dims([string]$File) {
  $r = Invoke-Tool 'ffprobe' @('-v','error','-select_streams','v:0','-show_entries','stream=width,height','-of','csv=p=0:s=x',$File)
  if ($r.Code -eq 0 -and $r.Output -match '(\d+)x(\d+)') { return @([int]$Matches[1], [int]$Matches[2]) }
  return $null
}

if ($Product -eq 'game') {
  if (-not (Test-Path -LiteralPath $SrcLocal -PathType Leaf)) { Stop-Build 'A game source must be one .html file.' 2 }
  if ((Get-Item -LiteralPath $SrcLocal).Length -gt 100MB) { Stop-Build 'The game file is larger than 100 MB.' 2 }
  $html = Get-Content -LiteralPath $SrcLocal -Raw
  if ($html -notmatch '(?i)<html|<!doctype|<canvas|<script') { Stop-Build 'The source does not look like a web game (.html) file.' 2 }
  $OutFile = Join-Path $Payload 'index.html'
  Copy-Item -LiteralPath $SrcLocal -Destination $OutFile
  $OutDims = "${Width}x${Height} window"
  $NetAssets = @([regex]::Matches($html, '(?:src|href)="(https://[^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique | Select-Object -First 20)
  $full = ''; if (@('handheld','tv','console') -contains $Target) { $full = ' --start-fullscreen' }
  $play = @"
@echo off
rem Starts "$Name" in its own window, using a browser already on this device.
rem The two graphics switches ask the browser for the stronger graphics chip; the browser decides.
set "GAME=%~dp0index.html"
for %%B in ("%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" "%ProgramFiles%\Microsoft\Edge\Application\msedge.exe" "%ProgramFiles%\Google\Chrome\Application\chrome.exe" "%LocalAppData%\Google\Chrome\Application\chrome.exe") do (
  if exist %%B ( start "" %%B --app="file:///%GAME:\=/%" --window-size=$Width,$Height$full --force_high_performance_gpu --enable-gpu-rasterization & exit /b 0 )
)
start "" "%GAME%"
"@
  Set-Content -LiteralPath (Join-Path $Payload 'Play.cmd') -Value $play -Encoding ASCII
} else {
  $inArgs = @(); $isDir = $false; $srcFps = ''; $nFrames = 0; $audioIn = 0; $sn = 0; $sd = 1
  $inv = [Globalization.CultureInfo]::InvariantCulture
  if (Test-Path -LiteralPath $SrcLocal -PathType Container) {
    if ($Product -ne 'animation') { Stop-Build 'A folder of pictures can only be built as an animation.' 2 }
    $pics = @(Get-ChildItem -LiteralPath $SrcLocal -File | Where-Object { $_.Extension -match '^\.(png|jpg|jpeg)$' } | Sort-Object Name)
    if ($pics.Count -eq 0) { Stop-Build 'The folder has no .png or .jpg pictures.' 2 }
    $listFile = Join-Path $Work 'frames.txt'
    $lines = foreach ($p in $pics) { "file '" + ($p.FullName -replace "'", "'\''") + "'"; "duration " + (1 / $Fps).ToString('0.000000', $inv) }
    Set-Content -LiteralPath $listFile -Value $lines -Encoding ASCII
    $inArgs = @('-f','concat','-safe','0','-i',$listFile); $isDir = $true; $nFrames = $pics.Count
    $dims = Get-Dims $pics[0].FullName
  } else {
    $inArgs = @('-i', $SrcLocal)
    $dims = Get-Dims $SrcLocal
    $rf = (Invoke-Tool 'ffprobe' @('-v','error','-select_streams','v:0','-show_entries','stream=r_frame_rate','-of','csv=p=0',$SrcLocal)).Output
    if ($rf -match '(\d+)/(\d+)' -and [int]$Matches[1] -gt 0 -and [int]$Matches[2] -gt 0) { $sn = [int]$Matches[1]; $sd = [int]$Matches[2]; $srcFps = "$sn/$sd" }
    $sdur = 0.0; [void][double]::TryParse(((Invoke-Tool 'ffprobe' @('-v','error','-show_entries','format=duration','-of','csv=p=0',$SrcLocal)).Output -split "`n")[0].Trim(), [Globalization.NumberStyles]::Float, $inv, [ref]$sdur)
    if ($srcFps) { $nFrames = [int][Math]::Round($sdur * $sn / $sd) }
  }
  if (-not $dims) { Stop-Build 'The source is not a picture sequence or video this FFmpeg can read.' }
  $sw = $dims[0]; $sh = $dims[1]
  if ($srcFps) { Say "  Source picture: ${sw}x${sh}, $srcFps frames per second" } else { Say "  Source picture: ${sw}x${sh}" }
  # Upright sources keep their shape: the size box is turned to match.
  if ($sh -gt $sw -and $Width -gt $Height) { $t = $Width; $Width = $Height; $Height = $t }
  $tl = [Math]::Max($Width, $Height); $sl = [Math]::Max($sw, $sh); $up = $tl -gt $sl

  # ----- optional: enlarge with Real-ESRGAN on this device's graphics chip -----
  if ($up -and $Enhance -eq 'auto' -and $Enlarger -and $nFrames -gt 0 -and ($tl / $sl) -ge 1.3) {
    $sc = 2; if (($tl / $sl) -gt 2) { $sc = 3 }; if (($tl / $sl) -gt 3) { $sc = 4 }
    $needMb = [int]($nFrames * $sw * $sh * ($sc * $sc + 1) * 3 / 1MB * 0.7 + 64)
    if ($FreeMb -gt 0 -and $needMb -gt $FreeMb) {
      Say "  Real-ESRGAN is skipped: it needs about $needMb MB for $nFrames frames and only $FreeMb MB is free."
    } elseif (Ask "3b/4 Allow enlarging $nFrames frames ${sc}x with Real-ESRGAN? (uses the graphics chip hard, about $needMb MB of disk, and can take a long time; it draws likely detail, not real detail)") {
      $FramesDir = Join-Path $Work 'frames'
      if (Test-Path -LiteralPath $FramesDir) { Remove-Item -LiteralPath $FramesDir -Recurse -Force }
      $fin = Join-Path $FramesDir 'in'; $fup = Join-Path $FramesDir 'up'
      New-Item -ItemType Directory -Force -Path $fin, $fup | Out-Null
      $t0 = Get-Date
      $r1 = Invoke-Tool 'ffmpeg' (@('-nostdin','-y','-hide_banner','-loglevel','error') + $inArgs + @('-map','0:v:0','-fps_mode','passthrough',(Join-Path $fin '%07d.png')))
      $aiOk = $r1.Code -eq 0
      if ($aiOk) { $r2 = Invoke-Tool $Enlarger @('-i',$fin,'-o',$fup,'-n','realesr-animevideov3','-s',"$sc",'-f','png'); $aiOk = $r2.Code -eq 0 }
      $gotIn = @(Get-ChildItem -LiteralPath $fin -File).Count; $gotUp = @(Get-ChildItem -LiteralPath $fup -File).Count
      if ($aiOk -and $gotIn -gt 0 -and $gotIn -eq $gotUp) {
        $AiUsed = "Real-ESRGAN ${sc}x"
        Say "  Real-ESRGAN enlarged $gotUp frames in $([int]((Get-Date) - $t0).TotalSeconds) s."
        if ($isDir) { $inArgs = @('-framerate',"$Fps",'-i',(Join-Path $fup '%07d.png')) }
        else { $inArgs = @('-framerate',$srcFps,'-i',(Join-Path $fup '%07d.png'),'-i',$SrcLocal); $audioIn = 1 }
      } else {
        Say "  Real-ESRGAN did not finish ($gotUp of $gotIn frames), so the source is resized and sharpened instead."
        Remove-Item -LiteralPath $FramesDir -Recurse -Force -ErrorAction SilentlyContinue; $FramesDir = ''
      }
    } else { Say '  Real-ESRGAN not used; the source is resized and sharpened instead.' }
  }

  $vf = "scale=w=${Width}:h=${Height}:force_original_aspect_ratio=decrease:force_divisible_by=2:flags=lanczos+accurate_rnd+full_chroma_int"
  if ($up -and $AiUsed -eq 'none') {
    $vf += ',unsharp=5:5:0.5:5:5:0.0'
    Say '  The source is smaller than the target: it is resized and sharpened (no new detail is created).'
  }
  # Frame rate: never show a frame twice. A slower source keeps its own rate unless smooth is on.
  if (-not $isDir -and $srcFps -and $sn -lt ($Fps * $sd)) {
    if ($Smooth -eq 'on') {
      $vf += ",minterpolate=fps=${Fps}:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1"
      Say "  Smooth motion: in-between frames are worked out to reach $Fps frames per second (slow, one processor thread)."
    } else { $OutFps = $srcFps; Say "  The source has $srcFps frames per second, so the file keeps that rate (no frame is shown twice)." }
  } else { $vf += ",fps=$Fps" }
  $vf += ",format=$Pix"
  $encArgs = @('-c:v', $Encoder) + $EncArgs
  if ($Codec -eq 'hevc') { $encArgs += @('-tag:v', 'hvc1') }
  if ($Product -eq 'video') { $audioArgs = @('-map','0:v:0','-map',"${audioIn}:a?",'-c:a','aac','-b:a','192k') } else { $audioArgs = @('-map','0:v:0','-an') }
  $OutFile = Join-Path $Payload "$Name.mp4"
  $all = @('-nostdin','-y','-hide_banner','-loglevel','error') + $inArgs + @('-vf', $vf) + $encArgs + $audioArgs + @('-movflags','+faststart', $OutFile)
  $r = Invoke-Tool 'ffmpeg' $all
  if ($r.Code -ne 0 -or -not (Test-Path -LiteralPath $OutFile)) { Say $r.Output; Stop-Build 'FFmpeg could not finish the build.' }
  $od = Get-Dims $OutFile; $OutDims = "$($od[0])x$($od[1])"
  $dur = (Invoke-Tool 'ffprobe' @('-v','error','-show_entries','format=duration','-of','csv=p=0',$OutFile)).Output
  $half = 0.0; [void][double]::TryParse($dur, [Globalization.NumberStyles]::Float, $inv, [ref]$half)
  $mid = ($half / 2).ToString('0.00', $inv)
  [void](Invoke-Tool 'ffmpeg' @('-nostdin','-y','-hide_banner','-loglevel','error','-ss',$mid,'-i',$OutFile,'-frames:v','1',(Join-Path $Payload 'preview.png')))
  # Measured check: how close the finished file is to the frames before encoding (first 10 seconds; 1.0 = identical).
  if ($Smooth -ne 'on' -or $OutFps -ne "$Fps") {
    $c = Invoke-Tool 'ffmpeg' (@('-nostdin','-hide_banner','-t','10','-i',$OutFile,'-t','10') + $inArgs + @('-filter_complex',"[1:v]$vf[r];[0:v]format=$Pix[o];[o][r]ssim",'-an','-f','null','-'))
    $hits = [regex]::Matches($c.Output, 'All:([0-9.]+)')
    if ($hits.Count -gt 0) {
      $val = 0.0
      if ([double]::TryParse($hits[$hits.Count - 1].Groups[1].Value, [Globalization.NumberStyles]::Float, $inv, [ref]$val)) {
        $Ssim = $val; Say "  Checked: the finished file matches the frames before encoding at $($val.ToString('0.000000', $inv)) (SSIM, 1.0 = identical)."
      }
    }
  }
  if ($FramesDir) { Remove-Item -LiteralPath $FramesDir -Recurse -Force -ErrorAction SilentlyContinue; $FramesDir = '' }
}
$BuildSeconds = [int]((Get-Date) - $Started).TotalSeconds
$OutKb = [int]((Get-Item -LiteralPath $OutFile).Length / 1KB)
$OutSha = (Get-FileHash -LiteralPath $OutFile -Algorithm SHA256).Hash.ToLowerInvariant()
$OutName = [System.IO.Path]::GetFileName($OutFile)

$readme = @("Ai Swami local build: $Name ($Product), shaped for $TargetLabel.", '')
$deviceRuns = @('pc','handheld') -contains $Target
if ($Product -eq 'game' -and $deviceRuns) { $readme += 'Start the game with Play.cmd (or the Start menu shortcut, if you allowed one).' }
elseif ($Product -eq 'game') { $readme += "TVs, consoles and phones cannot run this installer. Open the game's Ai Swami play link in that device's web browser; this folder is a copy for a computer." }
elseif ($deviceRuns) { $readme += "Open $Name.mp4 with any video player on this device." }
elseif ($Target -eq 'tv') { $readme += "Copy $Name.mp4 to a USB stick (exFAT) and open it with the TV's media player, or cast it. Check your TV's manual if the file does not play." }
elseif ($Target -eq 'console') { $readme += "Copy $Name.mp4 to a USB stick and open it with the console's media player app." }
else { $readme += "Copy $Name.mp4 to the phone or tablet (cable or your cloud folder)." }
if ($NetAssets.Count -gt 0) { $readme += ''; $readme += 'This game loads these parts from the internet each time it starts:'; $readme += ($NetAssets | ForEach-Object { "  $_" }) }
Set-Content -LiteralPath (Join-Path $Payload 'README.txt') -Value $readme -Encoding UTF8

$manifest = [ordered]@{
  schema = 'aiswami-local-build/2'; renderStandard = 2; name = $Name; product = $Product; target = $Target
  output = $OutName; outputSize = $OutDims; outputKb = $OutKb; sha256 = $OutSha
  fps = $(if ($Product -eq 'game') { "$Fps" } else { $OutFps }); pixelFormat = $(if ($Product -eq 'game') { 'none' } else { $Pix }); encoderMode = $(if ($Product -eq 'game') { 'none' } else { $EncMode })
  enlarger = $AiUsed; smooth = $Smooth; matchToSourceSsim = $Ssim
  codec = $(if ($Product -eq 'game') { 'none' } else { $Codec }); encoder = $Encoder; buildSeconds = $BuildSeconds
  measured = [ordered]@{ system = $SystemName; threads = $Cores; memoryMb = $MemMb; graphics = $Gpu }
  builtAtUtc = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'); builder = "AiSwami-Local-Build.ps1 $Version"
}
Set-Content -LiteralPath (Join-Path $Payload 'aiswami-build.json') -Value ($manifest | ConvertTo-Json -Depth 4) -Encoding UTF8

Say "  Built ${OutName}: $OutDims, $OutKb KB, in $BuildSeconds s."
if ($NetAssets.Count -gt 0) { Say "  Note: this game loads $($NetAssets.Count) part(s) from the internet when it starts (listed in README.txt)." }

# ---------- install program ----------
Compress-Archive -Path (Join-Path $Payload '*') -DestinationPath (Join-Path $Dist 'payload.zip') -Force
if ($deviceRuns) { $defaultDirText = 'Join-Path $base ("AiSwami" + $sep + "Builds" + $sep + $Name)' } else { $defaultDirText = 'Join-Path $docs ("AiSwami-Export" + $sep + $Name)' }
$installer = @"
# Ai Swami local install program for "$Name" ($Product, shaped for: $Target).
# Made on this device by AiSwami-Local-Build.ps1 $Version. Usage: .\Install-$Name.ps1 [-Dir FOLDER] [-AssumeYes]
param([string]`$Dir = '', [switch]`$AssumeYes)
`$ErrorActionPreference = 'Stop'
`$Name = '$Name'; `$Product = '$Product'; `$Target = '$Target'
"@ + @'

$OnWindows = ($PSVersionTable.PSEdition -ne 'Core') -or $IsWindows
$sep = [System.IO.Path]::DirectorySeparatorChar
if ($OnWindows) { $base = $env:LOCALAPPDATA; $docs = [Environment]::GetFolderPath('MyDocuments') } else { $base = Join-Path $HOME '.local/share'; $docs = $HOME }
function Ask([string]$Question) {
  if ($AssumeYes) { Write-Host "$Question -> yes (-AssumeYes)"; return $true }
  return ((Read-Host "$Question [y/N]") -match '^(y|yes)$')
}
'@ + "`nif (-not `$Dir) { `$Dir = $defaultDirText }`n" + @'
if (-not (Ask "Allow storing `"$Name`" in $Dir ? (no administrator rights are used)")) { Write-Host 'Nothing was installed.'; exit 0 }
New-Item -ItemType Directory -Force -Path $Dir | Out-Null
Expand-Archive -LiteralPath (Join-Path $PSScriptRoot 'payload.zip') -DestinationPath $Dir -Force
$play = Join-Path $Dir 'Play.cmd'
if ($OnWindows -and $Product -eq 'game' -and (@('pc','handheld') -contains $Target) -and (Test-Path -LiteralPath $play)) {
  if (Ask "Also add `"$Name`" to this device's Start menu?") {
    $programs = [Environment]::GetFolderPath('Programs')
    $link = Join-Path $programs "$Name (Ai Swami).lnk"
    $shell = New-Object -ComObject WScript.Shell
    $s = $shell.CreateShortcut($link); $s.TargetPath = $play; $s.WorkingDirectory = $Dir; $s.Save()
    Write-Host "Start menu shortcut added: $link"
  }
}
Write-Host "Installed in: $Dir"
Write-Host "Read README.txt in that folder for how to use it. To remove it, delete that folder."
'@
$InstallerPath = Join-Path $Dist "Install-$Name.ps1"
Set-Content -LiteralPath $InstallerPath -Value $installer -Encoding UTF8
# Double-click starter: runs the install program above for this one window only; no system setting is changed.
$cmd = "@echo off`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"%~dp0Install-$Name.ps1`"`r`npause`r`n"
Set-Content -LiteralPath (Join-Path $Dist "Install-$Name.cmd") -Value $cmd -Encoding ASCII -NoNewline
Say "  Install program made: $InstallerPath (with payload.zip beside it)"
Say ''

# ---------- step 4: install ----------
if ($NoInstall) { Say '4/4 Install skipped (-NoInstall). Run the install program yourself when you want.'; exit 0 }
if (Ask '4/4 Run the install program now? (it asks once more before it stores anything)') {
  $installArgs = @{}
  if ($InstallDir) { $installArgs['Dir'] = $InstallDir }
  if ($AssumeYes) { $installArgs['AssumeYes'] = $true }
  & $InstallerPath @installArgs
} else {
  Say "Not installed. The install program stays at: $InstallerPath"
}
