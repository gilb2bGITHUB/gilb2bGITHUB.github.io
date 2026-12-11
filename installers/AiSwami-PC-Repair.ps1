# Interactive, local-only repair. No provider keys, downloads, process kills or automatic tunnels.
[CmdletBinding()]
param(
  [ValidateSet('Check','StartOllama','StartPCService','TestModel','EnableStartup')][string]$Action = 'Check',
  [string]$Model = '',
  [switch]$LibraryOnly
)
$ErrorActionPreference = 'Stop'
function Get-PCRepairDecision([bool]$Healthy, [bool]$Existing) {
  if ($Healthy) { return 'reuse' }
  if ($Existing) { return 'preserve' }
  return 'start'
}
function Test-PCRepairModel([string]$Selected, [string[]]$Installed) {
  return [bool]($Selected -and $Installed -ccontains $Selected)
}
function Get-PCRepairHealth {
  try { return Invoke-RestMethod 'http://localhost:5080/health' -TimeoutSec 4 } catch { return $null }
}
if ($LibraryOnly) { return }
if ($env:OS -ne 'Windows_NT') { throw 'Run this script on your Windows PC, not on the cloud server.' }
if ($Action -eq 'Check') {
  & "$PSScriptRoot\AiSwami-Connection-Doctor.ps1" -CheckLocal
  try {
    $tags = Invoke-RestMethod 'http://127.0.0.1:11434/api/tags' -TimeoutSec 5
    Write-Host 'Installed Ollama models (catalog only):'
    $tags.models | ForEach-Object { Write-Host $_.name }
  } catch { Write-Warning 'Local Ollama catalog did not answer.' }
  Write-Host 'PC public access, provider credentials and inference have not been tested.'
  return
}
if ($Action -eq 'EnableStartup') {
  & "$PSScriptRoot\AiSwami-PC-Resident.ps1" -Action Install
  return
}
if ($Action -eq 'StartOllama') {
  $healthy = $false
  try { $healthy = [bool](Invoke-RestMethod 'http://127.0.0.1:11434/api/version' -TimeoutSec 4).version } catch {}
  $existing = [bool](Get-Process -Name ollama -ErrorAction SilentlyContinue)
  $decision = Get-PCRepairDecision $healthy $existing
  if ($decision -ne 'start') { Write-Host "Ollama: $decision. No active process changed."; return }
  $exe = Get-Command ollama -ErrorAction SilentlyContinue
  if (-not $exe) { throw 'Ollama is not installed. Install it from the official vendor; no installation was attempted.' }
  $previousHost = $env:OLLAMA_HOST
  try { $env:OLLAMA_HOST = '127.0.0.1:11434'; Start-Process $exe.Source -ArgumentList 'serve' -WindowStyle Minimized | Out-Null }
  finally { $env:OLLAMA_HOST = $previousHost }
  Write-Host 'Started private Ollama; run -Action Check to confirm readiness. No model was pulled.'
  return
}
if ($Action -eq 'TestModel') {
  $tags = Invoke-RestMethod 'http://127.0.0.1:11434/api/tags' -TimeoutSec 5
  $names = @($tags.models | ForEach-Object { [string]$_.name })
  if (-not (Test-PCRepairModel $Model $names)) { throw 'Select the exact installed name from -Action Check. No model will be pulled or substituted.' }
  if ($Model -match '(?i)cloud') { throw 'Cloud-tagged models are not a local/free test. Use the existing paid-call authorization flow.' }
  Write-Warning 'An installed model name alone cannot prove it is local. Only continue if this selected model executes on your PC without paid remote access.'
  if ((Read-Host 'Type LOCAL to authorize one model request') -cne 'LOCAL') { Write-Host 'Cancelled without inference.'; return }
  $body = @{model=$Model;stream=$false;messages=@(@{role='user';content='Reply with only: local connection test'});options=@{num_predict=24}} | ConvertTo-Json -Depth 5
  $timer = [Diagnostics.Stopwatch]::StartNew()
  $r = Invoke-RestMethod 'http://127.0.0.1:11434/api/chat' -Method Post -ContentType 'application/json' -Body $body -TimeoutSec 120
  $timer.Stop()
  if (-not $r.message.content) { throw 'Selected model returned no answer. No fallback was used.' }
  [pscustomobject]@{Endpoint='127.0.0.1:11434';Model=$r.model;Answered=$true;Milliseconds=$timer.ElapsedMilliseconds;Source='local-endpoint; underlying hardware not verified'} | ConvertTo-Json
  return
}
# Token stays in this PowerShell process, never in a shortcut, child command line or disk file.
$health = Get-PCRepairHealth
$busyPort = @(Get-NetTCPConnection -LocalPort 5080 -State Listen -ErrorAction SilentlyContinue).Count -gt 0
$decision = Get-PCRepairDecision ([bool]($health -and $health.ok -eq $true -and $health.service -eq 'ai-swami-pc-resource')) $busyPort
if ($decision -ne 'start') { Write-Host "PC service: $decision. Existing port/process preserved; its token protection must be verified separately."; return }
$servicePath = Join-Path $PSScriptRoot 'AiSwami-PC-Service-Standalone.ps1'
if (-not (Test-Path -LiteralPath $servicePath)) { throw 'Save the existing standalone PC service beside this repair script first.' }
$secure = Read-Host 'Enter your private PC service token (at least 32 characters; never paste in chat)' -AsSecureString
$ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
$plain = $null
try {
  $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
  if ($plain.Length -lt 32) { throw 'Use a service token of at least 32 characters.' }
  Write-Host 'Starting private PC service on 5080 without a tunnel. Keep this window open. Stable Diffusion must already have --api enabled.'
  & $servicePath -Port 5080 -Tunnel none -Token $plain -SdUrl 'http://127.0.0.1:7860' -NoAutoLaunch
} finally {
  $plain = $null
  [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
  $secure.Dispose()
}