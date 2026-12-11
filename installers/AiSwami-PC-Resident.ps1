# Windows PowerShell 5.1+. No installs, keys, model pulls, warmups or process kills.
[CmdletBinding()]
param(
  [ValidateSet('Run','Install','Status','Remove')][string]$Action = 'Status',
  [string]$NgrokConfig = '',
  [ValidatePattern('^[a-zA-Z0-9_-]*$')][string]$TunnelName = '',
  [switch]$ProtectedTunnelApproved,
  [switch]$LibraryOnly
)
$ErrorActionPreference = 'Stop'
function Test-ResidentOllama {
  try { $r = Invoke-RestMethod 'http://127.0.0.1:11434/api/version' -TimeoutSec 4; return [bool]$r.version } catch { return $false }
}
function Get-ResidentDecision([bool]$Healthy, [bool]$ProcessExists, [bool]$Installed) {
  if ($Healthy) { return 'reuse' }
  if ($ProcessExists) { return 'wait' }
  if ($Installed) { return 'start' }
  return 'missing'
}
function Get-ResidentTunnelDecision([bool]$Approved, [bool]$Configured, [bool]$Existing, [bool]$Owned, [bool]$Exited) {
  if (-not $Approved -or -not $Configured) { return 'disabled' }
  if ($Owned -and -not $Exited) { return 'reuse' }
  if ($Existing) { return 'preserve' }
  return 'start'
}
if ($LibraryOnly) { return }
if ($env:OS -ne 'Windows_NT') { throw 'This resident startup option requires Windows. Use the Python doctor on other systems.' }
$homeDir = Join-Path $env:LOCALAPPDATA 'AiSwami\Resident'
$configPath = Join-Path $homeDir 'resident.json'
$installedScript = Join-Path $homeDir 'AiSwami-PC-Resident.ps1'
$startup = Join-Path ([Environment]::GetFolderPath('Startup')) 'AiSwami-PC-Resident.lnk'
if ($Action -eq 'Status') {
  [pscustomobject]@{ StartupEnabled = (Test-Path $startup); OllamaReachable = (Test-ResidentOllama); Note = 'Service readiness only; inference, public access and other providers need separate verification.' } | ConvertTo-Json
  return
}
if ($Action -eq 'Remove') {
  if (Test-Path $startup) { Remove-Item -LiteralPath $startup }
  Write-Host 'Removed only Ai Swami resident sign-in startup. Running services were left untouched.'
  return
}
if ($Action -eq 'Install') {
  if ($NgrokConfig -or $TunnelName -or $ProtectedTunnelApproved) {
    if (-not $ProtectedTunnelApproved -or -not $TunnelName -or -not (Test-Path -LiteralPath $NgrokConfig -PathType Leaf)) {
      throw 'Tunnel startup requires an existing ngrok config, named tunnel and explicit ProtectedTunnelApproved. Configure authentication/access restrictions first.'
    }
    $NgrokConfig = (Resolve-Path -LiteralPath $NgrokConfig).Path
  }
  New-Item -ItemType Directory -Path $homeDir -Force | Out-Null
  if ($PSCommandPath -ne $installedScript) { Copy-Item -LiteralPath $PSCommandPath -Destination $installedScript -Force }
  # This file holds paths/consent only, never authentication material.
  @{ NgrokConfig = $NgrokConfig; TunnelName = $TunnelName; ProtectedTunnelApproved = [bool]$ProtectedTunnelApproved } | ConvertTo-Json | Set-Content -LiteralPath $configPath -Encoding UTF8
  $shell = New-Object -ComObject WScript.Shell
  $shortcut = $shell.CreateShortcut($startup)
  $shortcut.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
  $shortcut.Arguments = '-NoProfile -File "' + $installedScript + '" -Action Run'
  $shortcut.WorkingDirectory = $homeDir
  $shortcut.WindowStyle = 7
  $shortcut.Save()
  Write-Host 'Enabled per-user sign-in startup. Run the installed script with -Action Run now, or sign out/in. No execution-policy bypass was added.'
  return
}
$config = if (Test-Path $configPath) { Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json } else { $null }
$mutex = New-Object Threading.Mutex($false, 'Local\AiSwami-PC-Resident')
$locked = $false
try {
  try { $locked = $mutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $locked = $true }
  if (-not $locked) { Write-Host 'Resident supervisor already running; no duplicate started.'; return }
  $ownedTunnel = $null
  $delay = 30
  while ($true) {
    $ollama = Get-Command ollama -ErrorAction SilentlyContinue
    $decision = Get-ResidentDecision (Test-ResidentOllama) ([bool](Get-Process -Name ollama -ErrorAction SilentlyContinue)) ([bool]$ollama)
    if ($decision -eq 'start') {
      # Applies only to a newly started child; never change the user's global environment.
      $previousHost = $env:OLLAMA_HOST
      try { $env:OLLAMA_HOST = '127.0.0.1:11434'; Start-Process -FilePath $ollama.Source -ArgumentList 'serve' -WindowStyle Minimized | Out-Null }
      finally { $env:OLLAMA_HOST = $previousHost }
    }
    $ngrok = Get-Command ngrok -ErrorAction SilentlyContinue
    $existing = [bool](Get-Process -Name ngrok -ErrorAction SilentlyContinue)
    $configured = [bool]($config -and $config.TunnelName -and $config.NgrokConfig -and (Test-Path -LiteralPath $config.NgrokConfig -PathType Leaf) -and $ngrok)
    $approved = [bool]($config -and $config.ProtectedTunnelApproved)
    $exited = if ($ownedTunnel) { $ownedTunnel.HasExited } else { $false }
    $tunnelDecision = Get-ResidentTunnelDecision $approved $configured $existing ([bool]$ownedTunnel) $exited
    if ($decision -eq 'reuse' -and $tunnelDecision -eq 'start') {
      # Reuse only an operator-configured named tunnel; no raw unauthenticated http tunnel.
      $ownedTunnel = Start-Process -FilePath $ngrok.Source -ArgumentList @('start', $config.TunnelName, '--config', ('"' + $config.NgrokConfig + '"')) -WindowStyle Minimized -PassThru
      $delay = [Math]::Min(300, $delay * 2)
    }
    Write-Host ('{0} Ollama={1}; tunnel={2}. No inference or GPU residency implied.' -f (Get-Date -Format T), $decision, $tunnelDecision)
    Start-Sleep -Seconds $delay
  }
} finally {
  if ($locked) { $mutex.ReleaseMutex() }
  $mutex.Dispose()
  # Leave all service processes alive, including children. Never kill another tunnel.
}