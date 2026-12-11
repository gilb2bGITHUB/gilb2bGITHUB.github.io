# AiSwami-SearXNG-Tunnel.ps1 — starts local SearXNG (port 8080) and the PC resource
# service (port 5080), then exposes both over secure Cloudflare quick tunnels and
# prints the two HTTPS addresses to register in Ai Swami.
#
# Usage (PowerShell, from anywhere):
#   powershell -ExecutionPolicy Bypass -File .\AiSwami-SearXNG-Tunnel.ps1
# Options:
#   -SkipPcService     only tunnel SearXNG (8080)
#   -SkipSearXng       only tunnel the PC service (5080)
#   -SearXngPort 8080  override the local SearXNG port
#   -PcPort 5080       override the local PC service port
param(
  [string]$SearXngHost = '192.168.1.5',  # LAN address of the machine running SearXNG
  [int]$SearXngPort = 8080,
  [int]$PcPort = 5080,
  [switch]$SkipPcService,
  [switch]$SkipSearXng,
  [string]$PcServiceScript = ''  # optional path to AiSwami-PC-Service-Standalone.ps1
)
$ErrorActionPreference = 'Stop'

function Test-LocalHealth([string]$Url) {
  try { $r = Invoke-RestMethod $Url -TimeoutSec 3; return $r } catch { return $null }
}

function Wait-CloudflaredUrl([string]$LogPath, [int]$Seconds = 40) {
  for ($i = 0; $i -lt $Seconds; $i++) {
    Start-Sleep 1
    if (Test-Path $LogPath) {
      $m = Select-String -Path $LogPath -Pattern 'https://[a-z0-9-]+\.trycloudflare\.com' | Select-Object -First 1
      if ($m) { return $m.Matches.Value }
    }
  }
  return $null
}

if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) {
  throw 'Install Cloudflare Tunnel first: winget install -e --id Cloudflare.cloudflared'
}

$results = @{}

# --- SearXNG on 192.168.1.5:8080 ----------------------------------------------
if (-not $SkipSearXng) {
  $sxBase = "http://${SearXngHost}:$SearXngPort"
  $sx = Test-LocalHealth "$sxBase/healthz"
  if (-not $sx -and $SearXngHost -in @('localhost','127.0.0.1')) {
    # Not running locally — try to start it with Docker if available.
    if (Get-Command docker -ErrorAction SilentlyContinue) {
      Write-Host "Starting SearXNG container on port $SearXngPort ..." -ForegroundColor Yellow
      docker run -d --name aiswami-searxng --restart unless-stopped `
        -p "${SearXngPort}:8080" searxng/searxng | Out-Null
      for ($i = 0; $i -lt 30 -and -not $sx; $i++) { Start-Sleep 1; $sx = Test-LocalHealth "$sxBase/healthz" }
    }
  }
  if (-not $sx) { throw "SearXNG is not answering at $sxBase — start it on that machine and re-run (or pass -SearXngHost/-SearXngPort)." }

  $sxLog = Join-Path $env:TEMP 'aiswami-searxng-cloudflared.log'
  if (Test-Path $sxLog) { Remove-Item $sxLog -Force }
  Start-Process cloudflared -ArgumentList @('tunnel','--url',$sxBase,'--http-host-header',"${SearXngHost}:$SearXngPort",'--logfile',$sxLog) -WindowStyle Minimized
  $sxUrl = Wait-CloudflaredUrl $sxLog
  if (-not $sxUrl) { throw 'The SearXNG tunnel did not report a public HTTPS address.' }
  $check = Test-LocalHealth "$sxUrl/healthz"
  if (-not $check) { throw 'The public SearXNG tunnel did not answer its health check.' }
  $results.SearXng = $sxUrl
}

# --- PC resource service on 5080 ---------------------------------------------
if (-not $SkipPcService) {
  $pc = Test-LocalHealth "http://localhost:$PcPort/health"
  if (-not $pc -and $PcServiceScript -and (Test-Path $PcServiceScript)) {
    Write-Host "Starting PC resource service on port $PcPort ..." -ForegroundColor Yellow
    Start-Process powershell -ArgumentList @('-ExecutionPolicy','Bypass','-File',$PcServiceScript) -WindowStyle Minimized
    for ($i = 0; $i -lt 30 -and -not $pc; $i++) { Start-Sleep 1; $pc = Test-LocalHealth "http://localhost:$PcPort/health" }
  }
  if (-not $pc -or $pc.service -ne 'ai-swami-pc-resource') {
    Write-Host "PC resource service not running on $PcPort — skipping its tunnel (start AiSwami-PC-Service-Standalone.ps1 first, or pass -PcServiceScript)." -ForegroundColor DarkYellow
  } else {
    $pcLog = Join-Path $env:TEMP 'aiswami-pc-service-cloudflared.log'
    if (Test-Path $pcLog) { Remove-Item $pcLog -Force }
    Start-Process cloudflared -ArgumentList @('tunnel','--url',"http://localhost:$PcPort",'--http-host-header',"localhost:$PcPort",'--logfile',$pcLog) -WindowStyle Minimized
    $pcUrl = Wait-CloudflaredUrl $pcLog
    if (-not $pcUrl) { throw 'The PC service tunnel did not report a public HTTPS address.' }
    $remote = Test-LocalHealth "$pcUrl/health"
    if (-not $remote -or $remote.service -ne 'ai-swami-pc-resource') { throw 'The public PC service tunnel health response was not the Ai Swami PC resource service.' }
    $results.PcService = $pcUrl
  }
}

Write-Host ''
Write-Host '=== Ai Swami tunnels are live ===' -ForegroundColor Green
if ($results.SearXng) {
  Write-Host "SearXNG  (${SearXngHost}:$SearXngPort): $($results.SearXng)" -ForegroundColor Cyan
  Write-Host '  -> Register as the SEARXNG_URL secret (Master Admin / backend secrets).' -ForegroundColor Cyan
}
if ($results.PcService) {
  Write-Host "PC service (local $PcPort): $($results.PcService)" -ForegroundColor Cyan
  Write-Host '  -> Register in Game Maker > Your PC service.' -ForegroundColor Cyan
}
Write-Host 'Keep this window open; closing it stops the tunnels.' -ForegroundColor Yellow
