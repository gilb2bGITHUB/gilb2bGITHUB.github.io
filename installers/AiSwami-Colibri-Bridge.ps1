# Windows PowerShell 5.1+. Inspect first; preserve Colibri, Ollama and existing tunnels.
[CmdletBinding()]
param(
  [ValidateSet('Check','StartBridge','StartTunnel')][string]$Action = 'Check',
  [string]$PythonPath = '',
  [string]$StatePath = (Join-Path $env:LOCALAPPDATA 'AiSwami\Colibri\connection-state.json'),
  [string]$PublicUrl = '',
  [switch]$ProtectedExposureApproved
)
$ErrorActionPreference = 'Stop'
$bridge = Join-Path $PSScriptRoot 'AiSwami-Colibri-Bridge.py'
if (-not (Test-Path -LiteralPath $bridge -PathType Leaf)) { throw 'Place AiSwami-Colibri-Bridge.py beside this script.' }
$python = Get-Command py -ErrorAction SilentlyContinue
$prefix = @('-3')
if (-not $python) { $python = Get-Command python -ErrorAction SilentlyContinue; $prefix = @() }
if ($PythonPath) {
  if (-not (Test-Path -LiteralPath $PythonPath -PathType Leaf)) { throw 'PythonPath must name your installed python.exe.' }
  $python = Get-Command (Resolve-Path -LiteralPath $PythonPath).Path
  $prefix = @()
}
if (-not $python) { throw 'Python 3.10+ is required. No package will be installed automatically.' }
function Quote-Argument([string]$Value) { return '"' + ($Value -replace '"', '\"') + '"' }
function Invoke-BridgePython([string[]]$Arguments) {
  & $python.Source ($prefix + $Arguments)
  if ($LASTEXITCODE -ne 0) { throw 'The local Colibri bridge command did not finish successfully.' }
}
function Get-StatusCode($ErrorRecord) {
  if ($ErrorRecord.Exception.Response) { return [int]$ErrorRecord.Exception.Response.StatusCode }
  return 0
}
function Test-Bridge([string]$Base, [string]$Token) {
  $result = [pscustomobject]@{ Healthy = $false; AnonymousDenied = $false; CatalogReady = $false }
  try {
    $health = Invoke-RestMethod ($Base + '/health') -TimeoutSec 5
    $result.Healthy = [bool]($health.ok -eq $true -and $health.service -eq 'ai-swami-colibri-bridge' -and $health.authorization -eq 'required')
  } catch {}
  try {
    Invoke-WebRequest ($Base + '/v1/models') -UseBasicParsing -TimeoutSec 8 | Out-Null
  } catch {
    $status = Get-StatusCode $_
    $result.AnonymousDenied = [bool]($status -eq 401 -or $status -eq 403)
  }
  if ($Token.Length -ge 32) {
    try {
      $catalog = Invoke-RestMethod ($Base + '/v1/models') -Headers @{ Authorization = ('Bearer ' + $Token) } -TimeoutSec 10
      $result.CatalogReady = [bool]($null -ne $catalog.data)
    } catch {}
  }
  return $result
}
function Assert-Token {
  if ($env:COLIBRI_BRIDGE_TOKEN.Length -lt 32) {
    throw 'Set COLIBRI_BRIDGE_TOKEN in this PowerShell process to a private random value of at least 32 characters. Add that same value later through Ai Swami secret settings; never paste it into chat or a file.'
  }
}
function Test-PublicOrigin([string]$Value) {
  try {
    $uri = [uri]$Value
    return [bool]($uri.Scheme -eq 'https' -and $uri.Host.Contains('.') -and -not $uri.UserInfo -and -not $uri.Query -and -not $uri.Fragment -and ($uri.AbsolutePath -eq '/' -or $uri.AbsolutePath -eq ''))
  } catch { return $false }
}

if ($Action -eq 'Check') {
  Invoke-BridgePython @($bridge, 'check', '--state-file', $StatePath)
  Write-Host 'Inspection only: no service, tunnel, package, model or network configuration was changed.'
  return
}
Assert-Token
if ($Action -eq 'StartBridge') {
  $existing = Test-Bridge 'http://127.0.0.1:8001' $env:COLIBRI_BRIDGE_TOKEN
  if ($existing.Healthy -and $existing.AnonymousDenied) {
    Write-Host 'The existing protected Colibri bridge was preserved.'
  } else {
    $arguments = $prefix + @(Quote-Argument $bridge, 'serve', '--state-file', Quote-Argument $StatePath)
    $process = Start-Process -FilePath $python.Source -ArgumentList $arguments -PassThru
    $ready = $false
    for ($i = 0; $i -lt 20 -and -not $ready; $i++) {
      Start-Sleep -Milliseconds 500
      $status = Test-Bridge 'http://127.0.0.1:8001' $env:COLIBRI_BRIDGE_TOKEN
      $ready = [bool]($status.Healthy -and $status.AnonymousDenied)
      if ($process.HasExited) { break }
    }
    if (-not $ready) {
      if (-not $process.HasExited) { Stop-Process -Id $process.Id }
      throw 'The new bridge failed its local health or anonymous-access check. Only the new child process was stopped; existing services were untouched.'
    }
  }
  $verified = Test-Bridge 'http://127.0.0.1:8001' $env:COLIBRI_BRIDGE_TOKEN
  if (-not $verified.CatalogReady) { throw 'The protected bridge is running, but Colibri port 8000 did not return a valid model catalog. Start/inspect your existing Colibri service; no model was loaded automatically.' }
  Write-Host 'Protected loopback bridge and Colibri model catalog verified on port 8001. No public tunnel was started.'
  return
}

if (-not $ProtectedExposureApproved) { throw 'Public exposure requires -ProtectedExposureApproved after you choose the hostname and accept that model catalog/chat will be reachable with the private bridge token.' }
if (-not (Test-PublicOrigin $PublicUrl)) { throw 'PublicUrl must be your reserved root HTTPS hostname, without a path, query or credentials.' }
$local = Test-Bridge 'http://127.0.0.1:8001' $env:COLIBRI_BRIDGE_TOKEN
if (-not ($local.Healthy -and $local.AnonymousDenied -and $local.CatalogReady)) { throw 'Run StartBridge first and require health, anonymous denial and an authenticated Colibri catalog. No tunnel was started.' }
$ngrok = Get-Command ngrok -ErrorAction SilentlyContinue
if (-not $ngrok) { throw 'Install/authenticate ngrok yourself first. No token or installer is supplied by this script.' }
Write-Host 'Starting one additional ngrok agent for the protected loopback bridge on port 8001. Existing Ollama and ngrok processes are preserved.'
$arguments = @('http', '8001', '--url', $PublicUrl, '--host-header=localhost:8001')
$tunnel = Start-Process -FilePath $ngrok.Source -ArgumentList $arguments -PassThru
$public = $null
for ($i = 0; $i -lt 30; $i++) {
  Start-Sleep -Seconds 1
  $candidate = Test-Bridge $PublicUrl $env:COLIBRI_BRIDGE_TOKEN
  if ($candidate.Healthy -and $candidate.AnonymousDenied -and $candidate.CatalogReady) { $public = $candidate; break }
  if ($tunnel.HasExited) { break }
}
if (-not $public) {
  if (-not $tunnel.HasExited) { Stop-Process -Id $tunnel.Id }
  throw 'Public health, anonymous denial or authenticated catalog verification failed. Only the new tunnel child was stopped. Check that your ngrok account permits the additional agent and reserved hostname.'
}
Invoke-BridgePython @($bridge, 'record-public', '--state-file', $StatePath, '--public-url', $PublicUrl)
Write-Host ('Protected Colibri forwarding verified: ' + $PublicUrl)
Write-Host 'Register this origin as COLIBRI_URL through Ai Swami secret settings. Store the same private bridge token as COLIBRI_TOKEN. Do not send either token to chat.'
Write-Host 'Keep the new bridge and ngrok windows open. This verifies catalog access, not a real model answer; use Local Chat for an exact-model answer check.'
