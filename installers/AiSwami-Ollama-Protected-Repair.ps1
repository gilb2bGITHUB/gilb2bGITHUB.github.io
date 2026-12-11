# Windows PowerShell 5.1+. Uses only an existing, operator-approved protected tunnel.
[CmdletBinding()]
param([string]$NgrokConfig = '', [ValidatePattern('^[a-zA-Z0-9_-]*$')][string]$TunnelName = '')
$ErrorActionPreference = 'Stop'
try {
  $version = Invoke-RestMethod 'http://127.0.0.1:11434/api/version' -TimeoutSec 5
  if (-not $version.version) { throw 'Not an Ollama version response' }
  Write-Host "Local Ollama version: $($version.version)"
} catch { throw 'Ollama is not responding on 11434. Start your existing Ollama service first. No services or models were changed.' }
if (Get-Process -Name ngrok -ErrorAction SilentlyContinue) {
  Write-Warning 'An ngrok process already exists and was preserved. Check its window for the Ollama endpoint and Session Status online; do not stop your other tunnels.'
  return
}
$ngrok = Get-Command ngrok -ErrorAction SilentlyContinue
if (-not $ngrok -and (Test-Path -LiteralPath '.\ngrok.exe' -PathType Leaf)) { $ngrok = Get-Command '.\ngrok.exe' }
if (-not $ngrok) { throw 'Run this script from the folder containing ngrok.exe, or put ngrok on PATH. Nothing was installed.' }
if (-not $NgrokConfig) { $NgrokConfig = Read-Host 'Full path to your EXISTING protected ngrok config (do not enter any password)' }
if (-not $NgrokConfig -or -not (Test-Path -LiteralPath $NgrokConfig -PathType Leaf)) { throw 'Existing config required. No public tunnel was started.' }
if (-not $TunnelName) { $TunnelName = Read-Host 'Name of the EXISTING Ollama tunnel in that config (not a password)' }
if ($TunnelName -notmatch '^[a-zA-Z0-9_-]+$') { throw 'A valid existing named tunnel is required.' }
Write-Host 'Confirm this named tunnel targets localhost:11434, uses spotted-starring-frayed.ngrok-free.dev, and retains your existing private login/access policy.'
$approve = Read-Host 'Type START PROTECTED OLLAMA to approve only this existing tunnel'
if ($approve -cne 'START PROTECTED OLLAMA') { Write-Host 'Cancelled. No tunnel or service changed.'; return }
if (Get-Process -Name ngrok -ErrorAction SilentlyContinue) { throw 'An ngrok process appeared. Preserving it; no competing tunnel started.' }
$configPath = (Resolve-Path -LiteralPath $NgrokConfig).Path
Write-Host 'Keep this window open. Check Session Status online, then ask Ai Swami to recheck protected PC health. Local version alone does not prove public reachability or inference.'
& $ngrok.Source start $TunnelName --config $configPath
if ($LASTEXITCODE -ne 0) { throw "ngrok exited with code $LASTEXITCODE. Existing services and models were left untouched." }