# Ai Swami · Fast Image Pipeline check (NRL-2026-1016-FAST-IMG)
# Times the latency-first image model (gpt-image-2.5-flare) and the Gemini 3 Pro
# Image fallback from YOUR PC, so you can see the speedup yourself.
# Usage:  $env:LOVABLE_API_KEY="..."; .\AiSwami-FastImage-Pipeline.ps1 [-Runs 3]
param(
  [int]$Runs = 3,
  [string]$Prompt = "small test icon of a blue cube, flat style"
)
$ErrorActionPreference = "Stop"
if (-not $env:LOVABLE_API_KEY) { Write-Error "Set `$env:LOVABLE_API_KEY first."; exit 1 }
$headers = @{ Authorization = "Bearer $($env:LOVABLE_API_KEY)"; "Content-Type" = "application/json" }

function Test-Lane($name, $url, $body) {
  $times = @()
  for ($i = 1; $i -le $Runs; $i++) {
    $sw = [Diagnostics.Stopwatch]::StartNew()
    try {
      $r = Invoke-RestMethod -Uri $url -Method Post -Headers $headers -Body ($body | ConvertTo-Json -Depth 6) -TimeoutSec 90
      $sw.Stop()
      $ok = ($null -ne $r.data[0].b64_json) -or ($null -ne $r.choices[0].message.images[0].image_url.url)
      $times += $sw.ElapsedMilliseconds
      Write-Host ("{0} run {1}: {2} ms  ok={3}" -f $name, $i, $sw.ElapsedMilliseconds, $ok)
    } catch {
      $sw.Stop()
      Write-Host ("{0} run {1}: FAILED after {2} ms — {3}" -f $name, $i, $sw.ElapsedMilliseconds, $_.Exception.Message)
    }
  }
  if ($times.Count -gt 0) {
    $avg = ($times | Measure-Object -Average).Average
    Write-Host ("{0} average: {1:N0} ms over {2} run(s)" -f $name, $avg, $times.Count) -ForegroundColor Green
  }
}

Write-Host "=== Fast lane: openai/gpt-image-2.5-flare ===" -ForegroundColor Cyan
Test-Lane "flare" "https://ai.gateway.lovable.dev/v1/images/generations" @{
  model = "openai/gpt-image-2.5-flare"; prompt = $Prompt; quality = "low"; size = "1024x1024"
}

Write-Host "`n=== Fallback lane: google/gemini-3-pro-image ===" -ForegroundColor Cyan
Test-Lane "gemini" "https://ai.gateway.lovable.dev/v1/chat/completions" @{
  model = "google/gemini-3-pro-image"
  messages = @(@{ role = "user"; content = $Prompt })
  modalities = @("image", "text")
}

Write-Host "`nDone. The app tries flare first and falls back to gemini automatically." -ForegroundColor Green
