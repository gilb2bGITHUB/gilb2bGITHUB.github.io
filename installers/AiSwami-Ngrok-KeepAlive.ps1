# AiSwami-Ngrok-KeepAlive.ps1
# Brings the Ai Swami Ollama tunnel online on the established static ngrok
# address and restarts it automatically if it drops. Windows PowerShell 5.1+.
# Usage (from the folder holding ngrok.exe, or anywhere if ngrok is on PATH):
#   powershell -ExecutionPolicy Bypass -File .\AiSwami-Ngrok-KeepAlive.ps1
# Stop with Ctrl+C.

param(
  [string]$Domain = "spotted-starring-frayed.ngrok-free.dev",
  [int]$Port = 11434,
  [int]$CheckSeconds = 30
)

$ErrorActionPreference = "Continue"
$PublicUrl = "https://$Domain"

function Find-Ngrok {
  $cmd = Get-Command ngrok -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  foreach ($p in @("$PSScriptRoot\ngrok.exe", "$env:USERPROFILE\Downloads\ngrok.exe", "$env:USERPROFILE\Downloads\ngrok\ngrok.exe", "$env:LOCALAPPDATA\ngrok\ngrok.exe")) {
    if (Test-Path $p) { return $p }
  }
  return $null
}

function Test-Ollama {
  try { $null = Invoke-RestMethod -Uri "http://localhost:$Port/api/version" -TimeoutSec 5; return $true } catch { return $false }
}

function Test-Tunnel {
  try {
    $r = Invoke-WebRequest -Uri "$PublicUrl/api/version" -UseBasicParsing -TimeoutSec 10 -Headers @{ "ngrok-skip-browser-warning" = "1" }
    return ($r.StatusCode -eq 200 -and $r.Content -match '"version"')
  } catch { return $false }
}

$ngrok = Find-Ngrok
if (-not $ngrok) {
  Write-Host "ngrok.exe not found. Put it next to this script or in Downloads, then run again." -ForegroundColor Red
  exit 1
}
Write-Host "Using ngrok: $ngrok"

if (-not (Test-Ollama)) {
  Write-Host "Ollama is not answering on localhost:$Port. Starting 'ollama serve'..." -ForegroundColor Yellow
  Start-Process -FilePath "ollama" -ArgumentList "serve" -WindowStyle Minimized -ErrorAction SilentlyContinue
  Start-Sleep -Seconds 5
  if (-not (Test-Ollama)) { Write-Host "Ollama still not answering. Open the Ollama app, then rerun." -ForegroundColor Red; exit 1 }
}
Write-Host "Ollama OK on localhost:$Port" -ForegroundColor Green

$proc = $null
$restarts = 0
while ($true) {
  if (-not $proc -or $proc.HasExited) {
    if ($proc) { $restarts++; Write-Host "$(Get-Date -Format T) Tunnel process stopped - restarting (#$restarts)" -ForegroundColor Yellow }
    Get-Process ngrok -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    $proc = Start-Process -FilePath $ngrok -PassThru -WindowStyle Minimized -ArgumentList @(
      "http", "$Port", "--url", $PublicUrl, "--host-header=localhost:$Port")
    Start-Sleep -Seconds 8
  }
  if (Test-Tunnel) {
    Write-Host "$(Get-Date -Format T) ONLINE  $PublicUrl  (Ai Swami can reach your Ollama)" -ForegroundColor Green
  } else {
    Write-Host "$(Get-Date -Format T) Tunnel not answering - restarting ngrok" -ForegroundColor Yellow
    if (-not (Test-Ollama)) { Write-Host "  (Ollama on localhost:$Port is down too)" -ForegroundColor Red }
    try { $proc.Kill() } catch {}
    $proc = $null
    continue
  }
  Start-Sleep -Seconds $CheckSeconds
}
