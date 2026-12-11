<#
.SYNOPSIS
  Ai Swami endpoint / model / tunnel validation - inspection-first.

.DESCRIPTION
  Complete version of the "endpoint validation + keep-alive" fragment.
  Default action is Inspect: read-only checks, nothing is started, stopped,
  pulled, deleted or reconfigured.

  Preservation rules (always):
    * Never kills or restarts Ollama, ngrok, or any other process.
    * Never pulls, removes or edits models; never warms inference
      (keep-alive is a health ping, not a generation).
    * Never edits ngrok config, authtokens, traffic policy or firewall.
    * Tunnel login (Basic) is prompted in-process only when you pass
      -PromptTunnelLogin, kept in memory, and never written to disk/logs.

  -Action Repair is opt-in and asks before each step:
    * Ollama absent  -> start "ollama serve" (only if no ollama process).
    * Tunnel offline -> start the existing named ngrok tunnel (only if no
      ngrok process exists; never a generic unprotected tunnel).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\AiSwami-Endpoint-Validation.ps1
  .\AiSwami-Endpoint-Validation.ps1 -PromptTunnelLogin
  .\AiSwami-Endpoint-Validation.ps1 -Action Repair -NgrokPath C:\ngrok\ngrok.exe
  .\AiSwami-Endpoint-Validation.ps1 -Action KeepAlive -IntervalMinutes 10
#>
[CmdletBinding()]
param(
  [ValidateSet('Inspect','Repair','KeepAlive')]
  [string]$Action = 'Inspect',
  [string]$OllamaUrl = 'http://localhost:11434',
  [string]$TunnelUrl = 'https://spotted-starring-frayed.ngrok-free.dev',
  [string]$ResourceServiceUrl = 'http://localhost:5080',
  [string]$SearxngUrl = 'http://localhost:8080',
  [string]$NgrokPath = '.\ngrok.exe',
  [string[]]$Models = @('nomic-embed-text','llama3.2','qwen2.5:7b','gilb2b/aiswamiai.com'),
  [int]$IntervalMinutes = 10,
  [switch]$PromptTunnelLogin,
  [string]$ReportPath = "$env:LOCALAPPDATA\AiSwami\endpoint-validation.json"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:Results = New-Object System.Collections.Generic.List[object]
$script:TunnelHeaders = @{ 'ngrok-skip-browser-warning' = '1' }

function Add-Result([string]$Name, [string]$Status, [string]$Detail) {
  $script:Results.Add([pscustomobject]@{ name=$Name; status=$Status; detail=$Detail; at=(Get-Date).ToUniversalTime().ToString('o') })
  $color = switch ($Status) { 'pass' {'Green'} 'warn' {'Yellow'} default {'Red'} }
  Write-Host ("[{0}] {1} - {2}" -f $Status.ToUpper(), $Name, $Detail) -ForegroundColor $color
}

function Confirm-Step([string]$Question) {
  if ($Action -ne 'Repair') { return $false }
  $a = Read-Host "$Question [y/N]"
  return ($a -match '^(y|yes)$')
}

function Invoke-Probe([string]$Url, [hashtable]$Headers = @{}, [int]$TimeoutSec = 6) {
  try {
    $r = Invoke-WebRequest -Uri $Url -Headers $Headers -UseBasicParsing -TimeoutSec $TimeoutSec
    return [pscustomobject]@{ ok=$true; code=[int]$r.StatusCode; body=[string]$r.Content }
  } catch {
    $code = 0; $body = ''
    if ($_.Exception.Response) { try { $code = [int]$_.Exception.Response.StatusCode } catch {} }
    return [pscustomobject]@{ ok=$false; code=$code; body=$_.Exception.Message }
  }
}

function Set-TunnelLogin {
  if (-not $PromptTunnelLogin) { return }
  $user = Read-Host 'Tunnel login username (blank to skip)'
  if ([string]::IsNullOrWhiteSpace($user)) { return }
  $sec = Read-Host 'Tunnel login password' -AsSecureString
  $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
  try {
    $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
    $pair = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("${user}:$plain"))
    $script:TunnelHeaders['Authorization'] = "Basic $pair"
  } finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr); $plain = $null
  }
}

function Test-Ollama {
  $p = Invoke-Probe "$OllamaUrl/api/version"
  if ($p.ok) { Add-Result 'ollama-local' 'pass' "version $(($p.body | ConvertFrom-Json).version)"; return $true }
  Add-Result 'ollama-local' 'fail' "not reachable at $OllamaUrl ($($p.body))"; return $false
}

function Get-InstalledModels {
  $p = Invoke-Probe "$OllamaUrl/api/tags"
  if (-not $p.ok) { return @() }
  return @(($p.body | ConvertFrom-Json).models | ForEach-Object { $_.name })
}

function Test-ModelEndpoint([string]$Name, [string[]]$Installed) {
  $hit = $Installed | Where-Object { $_ -eq $Name -or $_ -eq "${Name}:latest" }
  if ($hit) { Add-Result "model:$Name" 'pass' 'installed (presence only; inference not run)'; return $true }
  Add-Result "model:$Name" 'warn' "not installed - not pulled automatically (run: ollama pull $Name)"; return $false
}

function Invoke-OllamaKeepAlive {
  # Health ping only: lists loaded models. Does NOT load/warm any model.
  $p = Invoke-Probe "$OllamaUrl/api/ps"
  if ($p.ok) {
    $loaded = @(($p.body | ConvertFrom-Json).models | ForEach-Object { $_.name })
    Add-Result 'ollama-loaded' 'pass' ("loaded now: " + ($(if ($loaded.Count) { $loaded -join ', ' } else { 'none' })))
  } else { Add-Result 'ollama-loaded' 'warn' 'could not read /api/ps' }
}

function Test-Ngrok {
  $p = Invoke-Probe "$TunnelUrl/api/version" $script:TunnelHeaders 10
  if ($p.ok -and $p.body -match '"version"') { Add-Result 'ngrok-tunnel' 'pass' "online -> Ollama answered via $TunnelUrl"; return $true }
  if ($p.code -eq 401) { Add-Result 'ngrok-tunnel' 'pass' 'online and protected (401 without login; use -PromptTunnelLogin to test through it)'; return $true }
  if ($p.code -eq 404 -or $p.body -match 'ERR_NGROK_3200') { Add-Result 'ngrok-tunnel' 'fail' 'offline (ngrok 404 / ERR_NGROK_3200)'; return $false }
  Add-Result 'ngrok-tunnel' 'fail' "unexpected response code=$($p.code)"; return $false
}

function Test-Handshake([string]$Name, [string]$Url, [string]$Expect) {
  $p = Invoke-Probe $Url
  if ($p.ok -and (-not $Expect -or $p.body -match [regex]::Escape($Expect))) { Add-Result $Name 'pass' "$Url answered"; return $true }
  Add-Result $Name 'warn' "$Url not answering (optional service)"; return $false
}

function Invoke-AutoRemediation([string]$Target) {
  switch ($Target) {
    'Ollama' {
      if (Get-Process -Name 'ollama*' -ErrorAction SilentlyContinue) { Add-Result 'repair:ollama' 'warn' 'ollama process exists but API not answering; left untouched'; return }
      if (Confirm-Step 'Ollama is not running. Start "ollama serve" in a new window?') {
        Start-Process -FilePath 'ollama' -ArgumentList 'serve' -WindowStyle Minimized
        Start-Sleep 5; [void](Test-Ollama)
      } else { Add-Result 'repair:ollama' 'warn' 'skipped (Inspect mode or declined)' }
    }
    'Ngrok' {
      if (Get-Process -Name 'ngrok' -ErrorAction SilentlyContinue) { Add-Result 'repair:ngrok' 'warn' 'an ngrok process already exists; not starting another or killing it'; return }
      if (-not (Test-Path $NgrokPath)) { Add-Result 'repair:ngrok' 'fail' "ngrok not found at $NgrokPath (pass -NgrokPath)"; return }
      $host11434 = ([uri]$OllamaUrl).Authority
      if (Confirm-Step "Start the existing named tunnel $TunnelUrl -> $host11434 ?") {
        Start-Process -FilePath $NgrokPath -ArgumentList @('http', ([uri]$OllamaUrl).Port, '--url', $TunnelUrl, "--host-header=$host11434")
        Start-Sleep 8; [void](Test-Ngrok)
      } else { Add-Result 'repair:ngrok' 'warn' 'skipped (Inspect mode or declined)' }
    }
  }
}

function Write-HealthReport {
  $dir = Split-Path $ReportPath
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $report = [pscustomobject]@{ tool='AiSwami-Endpoint-Validation'; version='1.0.0'; action=$Action; results=$script:Results }
  $report | ConvertTo-Json -Depth 5 | Set-Content -Path $ReportPath -Encoding UTF8
  $fail = @($script:Results | Where-Object status -eq 'fail').Count
  $warn = @($script:Results | Where-Object status -eq 'warn').Count
  Write-Host ""; Write-Host "Report: $ReportPath  (fail=$fail warn=$warn pass=$(@($script:Results | Where-Object status -eq 'pass').Count))"
}

function Invoke-AISwamiValidation {
  $script:Results.Clear()
  Write-Host "`n=== Ai Swami endpoint validation ($Action) $(Get-Date -Format s) ==="
  [void](Test-Handshake 'pc-resource-service' "$ResourceServiceUrl/health" 'ai-swami-pc-resource')
  [void](Test-Handshake 'searxng' "$SearxngUrl/" '')

  $ollamaOk = Test-Ollama
  if ($ollamaOk) {
    $installed = Get-InstalledModels
    foreach ($m in $Models) { [void](Test-ModelEndpoint $m $installed) }
    Invoke-OllamaKeepAlive
  } else { Invoke-AutoRemediation 'Ollama' }

  if (-not (Test-Ngrok)) { Invoke-AutoRemediation 'Ngrok' }

  Write-HealthReport
  Write-Host "Validation Complete`n"
}

Set-TunnelLogin
if ($Action -eq 'KeepAlive') {
  Write-Host "Keep-alive: read-only checks every $IntervalMinutes min. Ctrl+C to stop."
  while ($true) { Invoke-AISwamiValidation; Start-Sleep -Seconds ($IntervalMinutes * 60) }
} else {
  Invoke-AISwamiValidation
}
$script:TunnelHeaders.Remove('Authorization')
