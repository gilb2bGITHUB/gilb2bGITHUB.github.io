# Windows PowerShell 5.1+. Checks an existing protected service; never starts/kills services.
[CmdletBinding()]
param(
  [ValidateSet('Check','Start')][string]$Action = 'Check',
  [string]$NgrokConfig = '',
  [ValidatePattern('^[a-zA-Z0-9_-]*$')][string]$TunnelName = '',
  [switch]$ProtectedTunnelApproved,
  [switch]$LibraryOnly
)
$ErrorActionPreference = 'Stop'
function Get-ResourceTunnelDecision([bool]$Healthy, [bool]$Protected, [bool]$Approved, [bool]$Configured, [bool]$ExistingNgrok) {
  if (-not $Healthy) { return 'service-unavailable' }
  if (-not $Protected) { return 'service-unprotected' }
  if (-not $Approved -or -not $Configured) { return 'approval-required' }
  if ($ExistingNgrok) { return 'preserve-existing' }
  return 'start'
}
function Test-ResourceHealth($Response) {
  return [bool]($Response -and $Response.ok -eq $true -and $Response.service -eq 'ai-swami-pc-resource')
}
if ($LibraryOnly) { return }
$healthy = $false
try { $healthy = Test-ResourceHealth (Invoke-RestMethod 'http://127.0.0.1:5080/health' -TimeoutSec 5) } catch {}
$protected = $false
if ($healthy) {
  try {
    # Only a real 401/403 establishes that this existing service rejects anonymous access.
    Invoke-WebRequest 'http://127.0.0.1:5080/hardware' -UseBasicParsing -TimeoutSec 5 | Out-Null
  } catch {
    if ($_.Exception.Response) {
      $status = [int]$_.Exception.Response.StatusCode
      $protected = $status -eq 401 -or $status -eq 403
    }
  }
}
Write-Host "Port 5080: correct service=$healthy; anonymous hardware access rejected=$protected"
if (-not $healthy) { throw 'Start your token-protected Ai Swami PC service on 5080 first. This script will not replace another service or create a tunnel.' }
if (-not $protected) { throw 'Protection is unconfirmed. Start the PC service with a private service token before exposing port 5080. No tunnel started.' }
if ($Action -eq 'Check') { Write-Host 'Local protection check passed. Public reachability and token-authenticated operations are not yet verified.'; return }
$ngrok = Get-Command ngrok -ErrorAction SilentlyContinue
$configured = [bool]($ngrok -and $TunnelName -and $NgrokConfig -and (Test-Path -LiteralPath $NgrokConfig -PathType Leaf))
$existing = [bool](Get-Process -Name ngrok -ErrorAction SilentlyContinue)
$decision = Get-ResourceTunnelDecision $healthy $protected ([bool]$ProtectedTunnelApproved) $configured $existing
if ($decision -eq 'preserve-existing') {
  throw 'An ngrok process already exists. It was left untouched. Add/start the 5080 named tunnel using your existing ngrok configuration/session, or a separately configured agent inspection port; do not stop the Ollama tunnel.'
}
if ($decision -ne 'start') { throw 'Supply an existing ngrok config and named tunnel, then approve it with -ProtectedTunnelApproved. Confirm it targets ONLY http://127.0.0.1:5080 and preserves your access controls. No tunnel started.' }
$configPath = (Resolve-Path -LiteralPath $NgrokConfig).Path
Write-Host 'Starting only the approved named tunnel. Keep this window open; no account token or service token is read or printed.'
Write-Host 'Use the HTTPS forwarding address shown by ngrok. Verify its /health response before registering the base address and private service token in Ai Swami.'
& $ngrok.Source start $TunnelName --config $configPath
if ($LASTEXITCODE -ne 0) { throw "ngrok exited with code $LASTEXITCODE. No other processes were changed." }