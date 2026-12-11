# AiSwami-Ollama-Tunnel.ps1 — NRL-2026-0927-OLLAMA-TUNNEL
# Makes the Ollama on this PC reachable by Ai Swami through a secure tunnel.
# Windows 10/11 (PowerShell 5.1+). Windows 7/8: install Ollama + cloudflared by hand, then run this.
# Also works with PowerShell 7 on macOS/Linux.
#   powershell -ExecutionPolicy Bypass -File .\AiSwami-Ollama-Tunnel.ps1 [-Model qwen2.5:7b] [-UseNgrok]
param([string]$Model = 'qwen2.5:7b', [switch]$UseNgrok, [switch]$RegisterClaude)
$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072 } catch {}

function Has($c) { [bool](Get-Command $c -ErrorAction SilentlyContinue) }

# 1. Ollama installed?
if (-not (Has 'ollama')) {
  if (Has 'winget') { winget install -e --id Ollama.Ollama --accept-source-agreements --accept-package-agreements }
  else { throw 'Install Ollama from https://ollama.com/download, then run this script again.' }
}

# 2. Let the tunnel reach it: listen on this PC, accept the tunnel's origin.
$env:OLLAMA_HOST = '127.0.0.1:11434'
$env:OLLAMA_ORIGINS = '*'
try { Invoke-RestMethod http://127.0.0.1:11434/api/tags -TimeoutSec 3 | Out-Null; Write-Host 'Ollama already running.' }
catch { Start-Process ollama -ArgumentList 'serve' -WindowStyle Hidden; Start-Sleep 4 }
Invoke-RestMethod http://127.0.0.1:11434/api/tags -TimeoutSec 10 | Out-Null
Write-Host 'Ollama answers locally on port 11434.'

# 3. Model present?
ollama pull $Model

# 4. Tunnel. Cloudflare needs no account; ngrok needs `ngrok config add-authtoken <token>` once.
if ($UseNgrok) {
  if (-not (Has 'ngrok')) { if (Has 'winget') { winget install -e --id Ngrok.Ngrok } else { throw 'Install ngrok from https://ngrok.com/download' } }
  Start-Process ngrok -ArgumentList 'http 11434 --host-header=localhost:11434' -WindowStyle Minimized
  Start-Sleep 4
  $url = (Invoke-RestMethod http://127.0.0.1:4040/api/tunnels).tunnels | Where-Object { $_.public_url -like 'https*' } | Select-Object -First 1 -ExpandProperty public_url
} else {
  if (-not (Has 'cloudflared')) { if (Has 'winget') { winget install -e --id Cloudflare.cloudflared } else { throw 'Install cloudflared from https://github.com/cloudflare/cloudflared/releases' } }
  $log = Join-Path $env:TEMP 'aiswami-cloudflared.log'
  Start-Process cloudflared -ArgumentList "tunnel --url http://localhost:11434 --http-host-header localhost:11434 --logfile `"$log`"" -WindowStyle Minimized
  $url = $null
  for ($i = 0; $i -lt 30 -and -not $url; $i++) { Start-Sleep 1; if (Test-Path $log) { $url = (Select-String -Path $log -Pattern 'https://[a-z0-9-]+\.trycloudflare\.com' | Select-Object -First 1).Matches.Value } }
}
if (-not $url) { throw 'Tunnel did not report an address. Check the tunnel window for errors.' }

# 5. Verify from the public side.
Invoke-RestMethod "$url/api/tags" -TimeoutSec 15 | Out-Null
Write-Host ''
Write-Host "Tunnel works: $url" -ForegroundColor Green
Write-Host 'Give Ai Swami this address exactly as shown (no /v1 at the end) for the OLLAMA_URL setting.'
Write-Host 'Keep this window and the tunnel window open while you use Ai Swami with Ollama.'

# 6. Optional: let Claude Desktop discover Ai Swami + this Ollama tunnel.
#    Run with -RegisterClaude to write/merge %APPDATA%\Claude\claude_desktop_config.json.
if ($RegisterClaude) {
  $cfgPath = Join-Path $env:APPDATA 'Claude\claude_desktop_config.json'
  $cfg = @{}
  if (Test-Path $cfgPath) {
    try { $cfg = Get-Content $cfgPath -Raw | ConvertFrom-Json } catch { $cfg = @{} }
  }
  if (-not $cfg.mcpServers) { $cfg | Add-Member -NotePropertyName mcpServers -NotePropertyValue ([pscustomobject]@{}) -Force }
  $cfg.mcpServers | Add-Member -NotePropertyName 'ai-swami-ollama' -Force -NotePropertyValue ([pscustomobject]@{
    type = 'http'; url = $url; description = 'Ai Swami local Ollama via secure tunnel (AiSwami-Ollama-Tunnel.ps1)'
  })
  $cfg.mcpServers | Add-Member -NotePropertyName 'ai-swami-app' -Force -NotePropertyValue ([pscustomobject]@{
    type = 'http'; url = 'https://aiswami.ai'; description = 'Ai Swami app — discover models, agents and skills'
  })
  New-Item -ItemType Directory -Force -Path (Split-Path $cfgPath) | Out-Null
  $cfg | ConvertTo-Json -Depth 10 | Set-Content $cfgPath -Encoding UTF8
  Write-Host "Claude Desktop config updated: $cfgPath" -ForegroundColor Green
  Write-Host 'Restart Claude Desktop — Ai Swami and your Ollama tunnel will appear as MCP servers.'
}
