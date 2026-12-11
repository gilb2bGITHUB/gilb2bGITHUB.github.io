<#
.SYNOPSIS
  Ai Swami embedding lane check: nomic-embed-text (primary) -> embeddinggemma-2 (secondary).
.DESCRIPTION
  Inspect-first. Confirms local Ollama answers, lists installed models, optionally pulls missing
  embedding models (asks first), then requests a real embedding from each model locally and,
  if you give the tunnel address, through the public tunnel too.
  Does NOT change ngrok, firewall, services, ports, or any other model. Prints no secrets.
.EXAMPLE
  .\AiSwami-Embedding-Lane-Check.ps1
  .\AiSwami-Embedding-Lane-Check.ps1 -TunnelUrl https://spotted-starring-frayed.ngrok-free.dev
#>
param(
  [string]$LocalUrl = "http://localhost:11434",
  [string]$TunnelUrl = "",
  [switch]$PullMissing
)
$ErrorActionPreference = "Stop"
$Chain = @("nomic-embed-text", "embeddinggemma-2")
$Text  = "The sky is blue because of Rayleigh scattering"
$results = @()

function Test-Embed([string]$base, [string]$model, [hashtable]$headers) {
  $body = @{ model = $model; input = $Text } | ConvertTo-Json
  $sw = [Diagnostics.Stopwatch]::StartNew()
  try {
    $r = Invoke-RestMethod -Uri "$base/api/embed" -Method Post -Body $body -ContentType "application/json" -Headers $headers -TimeoutSec 60
    $sw.Stop()
    $dims = if ($r.embeddings) { $r.embeddings[0].Count } else { 0 }
    return [pscustomobject]@{ Address = $base; Model = $model; Ok = ($dims -gt 0); Dimensions = $dims; Ms = $sw.ElapsedMilliseconds; Note = "" }
  } catch {
    $sw.Stop()
    return [pscustomobject]@{ Address = $base; Model = $model; Ok = $false; Dimensions = 0; Ms = $sw.ElapsedMilliseconds; Note = $_.Exception.Message }
  }
}

Write-Host "== 1. Local Ollama ==" -ForegroundColor Cyan
try { $v = Invoke-RestMethod "$LocalUrl/api/version" -TimeoutSec 5; Write-Host "Ollama $($v.version) is running." -ForegroundColor Green }
catch { Write-Host "Ollama is not answering at $LocalUrl. Start the Ollama app, then re-run." -ForegroundColor Red; exit 1 }

$installed = (Invoke-RestMethod "$LocalUrl/api/tags" -TimeoutSec 10).models.name
Write-Host "== 2. Embedding models ==" -ForegroundColor Cyan
foreach ($m in $Chain) {
  $has = $installed | Where-Object { $_ -eq $m -or $_ -like "$m`:*" }
  if ($has) { Write-Host "Installed: $m" -ForegroundColor Green; continue }
  Write-Host "Missing: $m" -ForegroundColor Yellow
  $ok = $PullMissing -or ((Read-Host "Download $m now? (y/N)") -eq "y")
  if ($ok) { & ollama pull $m } else { Write-Host "Skipped $m." }
}

Write-Host "== 3. Real embedding on this PC ==" -ForegroundColor Cyan
foreach ($m in $Chain) { $results += Test-Embed $LocalUrl $m @{} }

if ($TunnelUrl) {
  Write-Host "== 4. Same check through the public tunnel ==" -ForegroundColor Cyan
  $h = @{ "ngrok-skip-browser-warning" = "1" }
  $user = Read-Host "Tunnel login username (blank if none)"
  if ($user) {
    $sec = Read-Host "Tunnel login password" -AsSecureString
    $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
    $h["Authorization"] = "Basic " + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("$user`:$plain"))
    $plain = $null
  }
  foreach ($m in $Chain) { $results += Test-Embed $TunnelUrl.TrimEnd('/') $m $h }
}

Write-Host "== Results ==" -ForegroundColor Cyan
$results | Format-Table Address, Model, Ok, Dimensions, Ms, Note -AutoSize
$primary = $results | Where-Object { $_.Model -eq $Chain[0] -and $_.Ok } | Select-Object -First 1
$second  = $results | Where-Object { $_.Model -eq $Chain[1] -and $_.Ok } | Select-Object -First 1
if ($primary) { Write-Host "Primary lane ready ($($Chain[0]))." -ForegroundColor Green }
elseif ($second) { Write-Host "Primary failed; Ai Swami will fall back to $($Chain[1])." -ForegroundColor Yellow }
else { Write-Host "No embedding lane works yet. Ai Swami will use cloud Ollama instead." -ForegroundColor Red }
Write-Host "Send these results back to Ai Swami chat to confirm the live connection (no passwords are shown above)."
