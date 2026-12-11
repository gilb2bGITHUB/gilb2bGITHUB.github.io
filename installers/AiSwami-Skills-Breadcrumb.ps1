# AiSwami-Skills-Breadcrumb.ps1 — NRL-2026-0927-SKILLS
# Saves the Ai Swami skills (skill-creator from Anthropic, deep-research by Ai Swami)
# plus a breadcrumb file to this PC. Works on Windows 7 SP1 (PowerShell 2.0+), 8 / 8.1, 10, 11.
# Also runs under PowerShell 7 on macOS / Linux (pwsh ./AiSwami-Skills-Breadcrumb.ps1).
# Read-only toward the system: writes only to the user's own folder.
param([string]$Site = 'https://aiswami.ai')

$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072 } catch {}  # TLS 1.2 on Win7

if ($env:LOCALAPPDATA) { $root = Join-Path $env:LOCALAPPDATA 'AiSwami\skills' }
else { $root = Join-Path $HOME '.aiswami/skills' }
if (-not (Test-Path $root)) { New-Item -ItemType Directory -Path $root -Force | Out-Null }

$skills = @(
  @{ Name = 'skill-creator'; Path = '/skills/anthropic/skill-creator/SKILL.md'; Origin = 'anthropic-public' },
  @{ Name = 'deep-research'; Path = '/skills/ai-swami/deep-research/SKILL.md'; Origin = 'ai-swami-authored' }
)

$wc = New-Object System.Net.WebClient
$wc.Encoding = [System.Text.Encoding]::UTF8
$lines = @("nrl=NRL-2026-0927-SKILLS", "saved=" + (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ'), "site=$Site")
$sha = [System.Security.Cryptography.SHA256]::Create()

foreach ($s in $skills) {
  $dir = Join-Path $root $s.Name
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $file = Join-Path $dir 'SKILL.md'
  try {
    $wc.DownloadFile($Site + $s.Path, $file)
    $hash = ($sha.ComputeHash([System.IO.File]::ReadAllBytes($file)) | ForEach-Object { $_.ToString('x2') }) -join ''
    $lines += "$($s.Name) origin=$($s.Origin) sha256=$hash status=saved"
    Write-Host "Saved $($s.Name)  sha256=$hash"
  } catch {
    $lines += "$($s.Name) origin=$($s.Origin) status=failed reason=$($_.Exception.Message)"
    Write-Warning "Could not download $($s.Name): $($_.Exception.Message)"
  }
}

$crumb = Join-Path $root 'breadcrumb.txt'
[System.IO.File]::WriteAllLines($crumb, [string[]]$lines)
Write-Host "Breadcrumb: $crumb"
