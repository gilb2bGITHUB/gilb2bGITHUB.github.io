# Windows PowerShell 5.1+. Local launcher, not a browser-to-PC remote control.
[CmdletBinding()]
param(
  [ValidateSet('Inspect','Run','ResourceWorker','SelfTest')][string]$Action = 'Inspect',
  [switch]$StartResourceService,
  [string]$NgrokPath = '',
  [string]$NgrokConfig = '',
  [ValidatePattern('^[a-zA-Z0-9_-]*$')][string]$OllamaTunnelName = '',
  [switch]$ProtectedTunnelApproved,
  [switch]$NoOpenUI
)
$ErrorActionPreference = 'Stop'
function Get-StartupDecision([bool]$Healthy, [bool]$Occupied, [bool]$Available) {
  if ($Healthy) { return 'reuse' }
  if ($Occupied) { return 'preserve' }
  if ($Available) { return 'start' }
  return 'missing'
}
function Get-StartupTunnelDecision([bool]$OllamaHealthy, [bool]$Existing, [bool]$Configured, [bool]$Approved) {
  if ($Existing) { return 'preserve' }
  if (-not $OllamaHealthy) { return 'service-unavailable' }
  if (-not $Configured -or -not $Approved) { return 'approval-required' }
  return 'start'
}
function Test-StartupPort([int]$Port) {
  $client = New-Object Net.Sockets.TcpClient
  try {
    $pending = $client.BeginConnect('127.0.0.1', $Port, $null, $null)
    if (-not $pending.AsyncWaitHandle.WaitOne(700)) { return $false }
    $client.EndConnect($pending); return $true
  } catch { return $false } finally { $client.Dispose() }
}
function Test-StartupHealth([string]$Kind) {
  try {
    if ($Kind -eq 'ollama') {
      $r = Invoke-RestMethod 'http://127.0.0.1:11434/api/version' -TimeoutSec 3
      return [bool]$r.version
    }
    $r = Invoke-RestMethod 'http://localhost:5080/health' -TimeoutSec 3
    return [bool]($r.ok -eq $true -and $r.service -eq 'ai-swami-pc-resource')
  } catch { return $false }
}
function Wait-StartupHealth([string]$Kind) {
  for ($i = 0; $i -lt 10; $i++) {
    if (Test-StartupHealth $Kind) { return $true }
    Start-Sleep -Seconds 1
  }
  return $false
}
function Confirm-Startup([string]$Text) { return ((Read-Host "$Text [y/N]") -eq 'y') }
if ($Action -eq 'SelfTest') {
  $checks = 0
  foreach ($healthy in @($false,$true)) {
    foreach ($occupied in @($false,$true)) {
      foreach ($available in @($false,$true)) {
        $expected = if ($healthy) { 'reuse' } elseif ($occupied) { 'preserve' } elseif ($available) { 'start' } else { 'missing' }
        if ((Get-StartupDecision $healthy $occupied $available) -ne $expected) { throw 'Service preservation rule failed' }; $checks++
      }
    }
  }
  foreach ($healthy in @($false,$true)) {
    foreach ($existing in @($false,$true)) {
      foreach ($configured in @($false,$true)) {
        foreach ($approved in @($false,$true)) {
          $expected = if ($existing) { 'preserve' } elseif (-not $healthy) { 'service-unavailable' } elseif (-not $configured -or -not $approved) { 'approval-required' } else { 'start' }
          if ((Get-StartupTunnelDecision $healthy $existing $configured $approved) -ne $expected) { throw 'Protected tunnel rule failed' }; $checks++
        }
      }
    }
  }
  Write-Host "$checks startup policy checks passed; no services started."; return
}
if ($env:OS -ne 'Windows_NT') { throw 'Run this launcher locally on your Windows PC.' }
$resourceScript = Join-Path $PSScriptRoot 'AiSwami-PC-Service-Standalone.ps1'
if ($Action -eq 'ResourceWorker') {
  if (-not (Test-Path -LiteralPath $resourceScript -PathType Leaf)) { throw 'Place the existing standalone service script beside this launcher.' }
  if (Test-StartupPort 5080) { Write-Host 'Port 5080 is occupied; left untouched.'; return }
  # Prompt in this child process: no token in command arguments, files or logs.
  $secure = Read-Host 'Enter your separate PC service token (not your Ai Swami password)' -AsSecureString
  if ($secure.Length -lt 16) { throw 'Use a private PC service token of at least 16 characters.' }
  $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
  try {
    $token = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
    & $resourceScript -Tunnel none -Token $token -NoAutoLaunch
  } finally { $token = $null; [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr); $secure.Dispose() }
  return
}
$mutex = New-Object Threading.Mutex($false, 'Local\AiSwami-PC-UI-Startup')
$locked = $false
try {
  try { $locked = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $locked = $true }
  if (-not $locked) { Write-Host 'Another launcher is running; no duplicate started.'; return }
  $ollama = Get-Command ollama -ErrorAction SilentlyContinue
  $ollamaHealthy = Test-StartupHealth 'ollama'
  $decision = Get-StartupDecision $ollamaHealthy ([bool]((Test-StartupPort 11434) -or (Get-Process ollama -ErrorAction SilentlyContinue))) ([bool]$ollama)
  Write-Host "Ollama: $decision"
  if ($Action -eq 'Run' -and $decision -eq 'start' -and (Confirm-Startup 'Start installed Ollama on loopback only, without loading a model?')) {
    $previous = $env:OLLAMA_HOST
    try { $env:OLLAMA_HOST = '127.0.0.1:11434'; Start-Process $ollama.Source -ArgumentList 'serve' -WindowStyle Minimized | Out-Null }
    finally { $env:OLLAMA_HOST = $previous }
    $ollamaHealthy = Wait-StartupHealth 'ollama'
  }
  $resourceHealthy = Test-StartupHealth 'resource'
  $resourceDecision = Get-StartupDecision $resourceHealthy (Test-StartupPort 5080) (Test-Path -LiteralPath $resourceScript -PathType Leaf)
  Write-Host "PC resource service: $resourceDecision"
  if ($Action -eq 'Run' -and $StartResourceService -and $resourceDecision -eq 'start' -and (Confirm-Startup 'Start the existing local PC resource service? Its window will prompt for a separate token; no public tunnel will be created.')) {
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    Start-Process $ps -ArgumentList @('-NoProfile','-File',('"' + $PSCommandPath + '"'),'-Action','ResourceWorker') | Out-Null
    $resourceHealthy = Wait-StartupHealth 'resource'
  }
  $ngrok = if ($NgrokPath) { Get-Item -LiteralPath $NgrokPath -ErrorAction SilentlyContinue } else { Get-Command ngrok -ErrorAction SilentlyContinue }
  $exe = if ($NgrokPath -and $ngrok) { $ngrok.FullName } elseif ($ngrok) { $ngrok.Source } else { '' }
  $configured = [bool]($exe -and $OllamaTunnelName -and $NgrokConfig -and (Test-Path -LiteralPath $NgrokConfig -PathType Leaf))
  $tunnelDecision = Get-StartupTunnelDecision $ollamaHealthy ([bool](Get-Process ngrok -ErrorAction SilentlyContinue)) $configured ([bool]$ProtectedTunnelApproved)
  Write-Host "Ollama named tunnel: $tunnelDecision"
  if ($Action -eq 'Run' -and $tunnelDecision -eq 'start' -and (Confirm-Startup 'Confirm the named tunnel targets only localhost:11434 and retains your existing authentication/access policy; start it?')) {
    $config = (Resolve-Path -LiteralPath $NgrokConfig).Path
    Start-Process $exe -ArgumentList @('start',$OllamaTunnelName,'--config',('"' + $config + '"')) | Out-Null
    Write-Host 'Tunnel launch requested, not verified: check ngrok Session Status online and test PC health in Ai Swami.'
  }
  Write-Host "Measured local readiness: Ollama=$ollamaHealthy; PC resource=$resourceHealthy. Not proof of inference or cloud reachability."
  Write-Host 'SearXNG 8080, MSI and image services are not started: no approved launch configuration is supplied. No installs, model pulls, kills, firewall changes or inference.'
  if ($Action -eq 'Run' -and -not $NoOpenUI) { Start-Process 'https://aiswamiai.com' | Out-Null }
} finally { if ($locked) { $mutex.ReleaseMutex() }; $mutex.Dispose() }