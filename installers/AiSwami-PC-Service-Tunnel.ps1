# AiSwami-PC-Service-Tunnel.ps1 — starts the local resource service and a secure tunnel.
param(
  [string]$ProjectFolder = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
  [ValidateSet('cloudflared','ngrok')][string]$Tunnel = 'cloudflared'
)
$ErrorActionPreference = 'Stop'
$serviceFolder = Join-Path $ProjectFolder 'mcp-resource-service'
if (-not (Test-Path (Join-Path $serviceFolder 'McpResourceService.csproj'))) { throw "MCP resource service not found at $serviceFolder" }
if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) { throw 'Install the .NET 8 SDK from https://dotnet.microsoft.com/download/dotnet/8.0' }

Start-Process dotnet -ArgumentList @('run','--urls','http://localhost:5080') -WorkingDirectory $serviceFolder -WindowStyle Minimized
for ($i=0; $i -lt 30; $i++) { try { $health=Invoke-RestMethod 'http://localhost:5080/health' -TimeoutSec 2; if ($health.ok) { break } } catch {}; Start-Sleep 1 }
if (-not $health.ok) { throw 'The PC resource service did not answer at http://localhost:5080/health' }

if ($Tunnel -eq 'ngrok') {
  if (-not (Get-Command ngrok -ErrorAction SilentlyContinue)) { throw 'Install ngrok and configure its auth token first.' }
  Start-Process ngrok -ArgumentList @('http','5080') -WindowStyle Minimized
  Start-Sleep 4
  $url=((Invoke-RestMethod 'http://127.0.0.1:4040/api/tunnels').tunnels | Where-Object { $_.public_url -like 'https*' } | Select-Object -First 1 -ExpandProperty public_url)
} else {
  if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) { throw 'Install Cloudflare Tunnel with: winget install -e --id Cloudflare.cloudflared' }
  $log=Join-Path $env:TEMP 'aiswami-pc-service-cloudflared.log'
  Start-Process cloudflared -ArgumentList @('tunnel','--url','http://localhost:5080','--http-host-header','localhost:5080','--logfile',$log) -WindowStyle Minimized
  $url=$null
  for ($i=0; $i -lt 30 -and -not $url; $i++) { Start-Sleep 1; if (Test-Path $log) { $url=(Select-String -Path $log -Pattern 'https://[a-z0-9-]+\.trycloudflare\.com' | Select-Object -First 1).Matches.Value } }
}
if (-not $url) { throw 'The secure tunnel did not report a public HTTPS address.' }
$remote=Invoke-RestMethod "$url/health" -TimeoutSec 15
if (-not $remote.ok -or $remote.service -ne 'ai-swami-pc-resource') { throw 'The public tunnel health response was not the Ai Swami PC resource service.' }
Write-Host "PC resource service is healthy: http://localhost:5080" -ForegroundColor Green
Write-Host "Register this HTTPS address in Game Maker > Your PC service: $url" -ForegroundColor Cyan
