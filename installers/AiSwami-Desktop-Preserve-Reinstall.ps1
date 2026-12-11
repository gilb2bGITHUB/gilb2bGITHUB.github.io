#Requires -Version 5.1
# Additive Desktop launcher refresh. Never calls the legacy clean reinstall.
[CmdletBinding(SupportsShouldProcess=$true)]
param(
  [ValidateSet('Inspect','SelfTest','Reinstall','EnableResident')][string]$Action = 'Inspect',
  [string]$NgrokConfig = '',
  [ValidatePattern('^[a-zA-Z0-9_-]*$')][string]$TunnelName = '',
  [switch]$ProtectedTunnelApproved,
  [switch]$Approved,
  [switch]$LibraryOnly
)
$ErrorActionPreference = 'Stop'
function Get-PreserveDecision([string]$Requested, [bool]$Consent) {
  if ($Requested -eq 'Inspect' -or $Requested -eq 'SelfTest') { return 'read-only' }
  if (-not $Consent) { return 'approval-required' }
  return 'additive-only'
}
function Test-PreserveTunnel([bool]$AnySetting, [bool]$Consent, [bool]$Named, [bool]$FileExists) {
  return (-not $AnySetting) -or ($Consent -and $Named -and $FileExists)
}
if ($LibraryOnly) { return }
if ($Action -eq 'SelfTest') {
  $checks = 0
  for ($i=0; $i -lt 101; $i++) {
    if ((Get-PreserveDecision 'Reinstall' $false) -ne 'approval-required') { throw 'Consent gate failed' }
    $checks++
  }
  if (Test-PreserveTunnel $true $false $true $true) { throw 'Tunnel consent gate failed' }
  $checks++
  [pscustomobject]@{ Checks=$checks; Passed=$checks; Scope='Pure policy only; no Windows reinstall, startup, inference or tunnel execution' } | ConvertTo-Json
  return
}
if ($env:OS -ne 'Windows_NT') { throw 'Desktop refresh requires Windows. SelfTest is portable.' }
$base = Join-Path $env:LOCALAPPDATA 'AiSwami'
if ($Action -eq 'Inspect') {
  $online = $false
  try { $v = Invoke-RestMethod 'http://127.0.0.1:11434/api/version' -TimeoutSec 4; $online = [bool]$v.version } catch { }
  [pscustomobject]@{ OllamaReachable=$online; ExistingDesktop=(Test-Path $base); ResidentScript=(Test-Path (Join-Path $base 'Resident\AiSwami-PC-Resident.ps1')); ChangesApplied=$false; Note='Saved registrations follow your signed-in account; model services stay on their original device. No inference or public reachability implied.' } | ConvertTo-Json
  return
}
if ((Get-PreserveDecision $Action ([bool]$Approved)) -eq 'approval-required') { throw 'Inspect and SelfTest first; an explicit -Approved is required for changes.' }
if ($Action -eq 'EnableResident') {
  $any = [bool]($NgrokConfig -or $TunnelName -or $ProtectedTunnelApproved)
  $configExists = $false
  if ($NgrokConfig) { $configExists = Test-Path -LiteralPath $NgrokConfig -PathType Leaf }
  if (-not (Test-PreserveTunnel $any ([bool]$ProtectedTunnelApproved) ([bool]$TunnelName) ([bool]$configExists))) { throw 'Reuse only an existing explicitly approved protected named ngrok tunnel.' }
  $resident = Join-Path $PSScriptRoot 'AiSwami-PC-Resident.ps1'
  if (-not (Test-Path -LiteralPath $resident -PathType Leaf)) { throw 'Download AiSwami-PC-Resident.ps1 beside this script and inspect it first.' }
  $existing = Join-Path ([Environment]::GetFolderPath('Startup')) 'AiSwami-PC-Resident.lnk'
  if (Test-Path $existing) { Write-Host 'Existing resident startup preserved; no settings overwritten.'; return }
  if ($PSCmdlet.ShouldProcess('Current user Startup', 'Enable existing preservation-first resident supervisor')) {
    & $resident -Action Install -NgrokConfig $NgrokConfig -TunnelName $TunnelName -ProtectedTunnelApproved:$ProtectedTunnelApproved
  }
  return
}
$edge = @((Join-Path ${env:ProgramFiles(x86)} 'Microsoft\Edge\Application\msedge.exe'), (Join-Path $env:ProgramFiles 'Microsoft\Edge\Application\msedge.exe')) | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $edge) { throw 'Microsoft Edge is not installed. Existing services/configuration remain untouched.' }
# A separate shortcut keeps the original launcher, data, recovery machinery and icon unchanged.
$shortcutPath = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Ai Swami Connected.lnk'
if ($PSCmdlet.ShouldProcess($shortcutPath, 'Create or refresh additional Desktop launcher')) {
  if (Test-Path $shortcutPath) { Copy-Item -LiteralPath $shortcutPath -Destination ($shortcutPath + '.' + (Get-Date -Format 'yyyyMMddHHmmss') + '.bak') }
  $shell = New-Object -ComObject WScript.Shell
  $shortcut = $shell.CreateShortcut($shortcutPath)
  $shortcut.TargetPath = $edge
  $shortcut.Arguments = '--app=https://aiswamiai.com'
  $icon = Join-Path $base 'icons\ai-swami.ico'
  if (Test-Path $icon) { $shortcut.IconLocation = $icon }
  $shortcut.Save()
  Write-Host 'Additional Desktop launcher refreshed. Sign in with the same account for saved registrations. Existing app, browser profiles, models, services and ngrok settings remain unchanged.'
}