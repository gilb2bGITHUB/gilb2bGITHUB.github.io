# AiSwami-Fleet-Deploy.ps1 — push the Ai Swami desktop install/reinstall to
# ALL USERS on this PC and to other Windows PCs on your network.
# Wraps the existing AiSwami-Install-PowerShell.ps1 (unchanged) — nothing is removed.
#
# Examples (elevated PowerShell):
#   .\AiSwami-Fleet-Deploy.ps1 -AllUsers -Reinstall
#   .\AiSwami-Fleet-Deploy.ps1 -ComputerName PC1,PC2 -Reinstall -Credential (Get-Credential)
#   .\AiSwami-Fleet-Deploy.ps1 -ComputerListFile .\pcs.txt -AllUsers -Reinstall
#   .\AiSwami-Fleet-Deploy.ps1 -AllUsers -MsiPath .\AiSwamiStack-1.2.0.57-x64.msi   # also installs the AI PC stack
#
# Remote PCs must have PowerShell Remoting enabled (Enable-PSRemoting) and you
# need admin rights on them. Machines that can't be reached are listed as such.
#Requires -RunAsAdministrator
[CmdletBinding()]
param(
  [string[]]$ComputerName,
  [string]$ComputerListFile,
  [switch]$AllUsers,
  [switch]$Reinstall,
  [switch]$RepairOnly,
  [string]$MsiPath,
  [pscredential]$Credential,
  [string]$InstallerUrl = 'https://aiswami.ai/installers/AiSwami-Install-PowerShell.ps1'
)
$ErrorActionPreference = 'Stop'
$report = [System.Collections.Generic.List[object]]::new()

$perUser = {
  param($Url, $Reinstall, $RepairOnly, $AllUsers)
  $args2 = @(); if ($Reinstall) { $args2 += '-Reinstall' }; if ($RepairOnly) { $args2 += '-RepairOnly' }; $args2 += '-Silent'
  $script = (Invoke-RestMethod $Url)
  $out = @()
  if ($AllUsers) {
    # Per-user installer: run it once per real profile via a one-shot scheduled task
    # that fires at that user's next logon (their own HKCU / %LOCALAPPDATA%).
    $path = "$env:ProgramData\AiSwami\AiSwami-Install-PowerShell.ps1"
    New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
    Set-Content -Path $path -Value $script -Encoding UTF8
    $profiles = Get-CimInstance Win32_UserProfile | Where-Object { -not $_.Special -and $_.LocalPath -like '*\Users\*' }
    foreach ($p in $profiles) {
      try {
        $sid = New-Object Security.Principal.SecurityIdentifier $p.SID
        $user = $sid.Translate([Security.Principal.NTAccount]).Value
        $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$path`" $($args2 -join ' ')"
        $trigger = New-ScheduledTaskTrigger -AtLogOn -User $user
        $name = "AiSwamiInstall-$($user -replace '[\\ ]','_')"
        Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -User $user -RunLevel Limited -Force | Out-Null
        $out += "queued for $user (runs at next sign-in)"
      } catch { $out += "skipped profile $($p.LocalPath): $($_.Exception.Message)" }
    }
    # Also add the launcher shortcut to the Public desktop so new users see it.
    $pub = "$env:PUBLIC\Desktop\Ai Swami.url"
    Set-Content $pub "[InternetShortcut]`r`nURL=https://aiswami.ai/"
    $out += "public desktop shortcut written"
  } else {
    & ([scriptblock]::Create($script)) @args2
    $out += "installed for current user ($env:USERNAME)"
  }
  $out
}

$msiBlock = {
  param([byte[]]$Bytes, $Name)
  $p = Join-Path $env:TEMP $Name
  [IO.File]::WriteAllBytes($p, $Bytes)
  $proc = Start-Process msiexec.exe -ArgumentList "/i `"$p`" /qn /norestart ALLUSERS=1 /l*v `"$env:TEMP\AiSwamiStack-msi.log`"" -Wait -PassThru
  "msi exit code $($proc.ExitCode) (0 = success, 3010 = success, reboot needed)"
}

$targets = @()
if ($ComputerListFile) { $targets += Get-Content $ComputerListFile | Where-Object { $_.Trim() -and -not $_.StartsWith('#') } }
if ($ComputerName) { $targets += $ComputerName }
$msiBytes = if ($MsiPath) { [IO.File]::ReadAllBytes((Resolve-Path $MsiPath)) } else { $null }
$msiName = if ($MsiPath) { Split-Path -Leaf $MsiPath } else { $null }

if (-not $targets) {
  $r = & $perUser $InstallerUrl $Reinstall $RepairOnly $AllUsers
  if ($msiBytes) { $r += & $msiBlock $msiBytes $msiName }
  $report.Add([pscustomobject]@{ Computer = $env:COMPUTERNAME; Status = 'done'; Detail = ($r -join '; ') })
} else {
  foreach ($c in $targets) {
    try {
      $sp = @{ ComputerName = $c; ErrorAction = 'Stop' }; if ($Credential) { $sp.Credential = $Credential }
      $s = New-PSSession @sp
      $r = Invoke-Command -Session $s -ScriptBlock $perUser -ArgumentList $InstallerUrl, $Reinstall, $RepairOnly, $AllUsers
      if ($msiBytes) { $r += Invoke-Command -Session $s -ScriptBlock $msiBlock -ArgumentList $msiBytes, $msiName }
      Remove-PSSession $s
      $report.Add([pscustomobject]@{ Computer = $c; Status = 'done'; Detail = ($r -join '; ') })
    } catch {
      $report.Add([pscustomobject]@{ Computer = $c; Status = 'unreachable'; Detail = $_.Exception.Message })
    }
  }
}
$report | Format-Table -AutoSize -Wrap
$csv = Join-Path $env:ProgramData "AiSwami\fleet-deploy-$(Get-Date -Format yyyyMMdd-HHmmss).csv"
New-Item -ItemType Directory -Force (Split-Path $csv) | Out-Null
$report | Export-Csv $csv -NoTypeInformation
Write-Host "Report: $csv"
