# Ai Swami - run gemma4:26b on this PC with a memory-safe setup.
# Fixes "llama-server reported out-of-memory ... failed to allocate buffer" by
# shrinking the context window and quantising the KV cache, then retrying with
# fewer GPU layers if needed. Nothing is uploaded; everything runs locally.
# Usage:  powershell -ExecutionPolicy Bypass -File .\AiSwami-Gemma4-26b.ps1
param(
  [int]$Context = 2048,
  [string]$Prompt = ""
)
$ErrorActionPreference = "Continue"
$base = "gemma4:26b"
$lite = "gemma4-26b-aiswami"

if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) { Write-Host "Ollama is not installed or not on PATH." -ForegroundColor Red; exit 1 }

$os = Get-CimInstance Win32_OperatingSystem
$freeGB = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
$totalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
Write-Host "RAM free: $freeGB GB of $totalGB GB"
if ($freeGB -lt 16) { Write-Host "Under 16 GB free - close browsers/games first for best results." -ForegroundColor Yellow }

# 1. Restart Ollama with memory-saving settings (user scope, no admin needed).
Write-Host "Restarting Ollama with memory-saving settings..."
Get-Process "ollama*" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 2
$env:OLLAMA_FLASH_ATTENTION = "1"
$env:OLLAMA_KV_CACHE_TYPE   = "q8_0"
$env:OLLAMA_CONTEXT_LENGTH  = "$Context"
$env:OLLAMA_MAX_LOADED_MODELS = "1"
$env:OLLAMA_NUM_PARALLEL    = "1"
foreach ($k in "OLLAMA_FLASH_ATTENTION","OLLAMA_KV_CACHE_TYPE","OLLAMA_CONTEXT_LENGTH","OLLAMA_MAX_LOADED_MODELS","OLLAMA_NUM_PARALLEL") {
  [Environment]::SetEnvironmentVariable($k, (Get-Item "env:$k").Value, "User")
}
Start-Process ollama -ArgumentList "serve" -WindowStyle Minimized
for ($i=0; $i -lt 20; $i++) { try { Invoke-RestMethod http://localhost:11434/api/tags -TimeoutSec 2 | Out-Null; break } catch { Start-Sleep 1 } }

ollama pull $base

# 2. Try smaller context first, then fewer GPU layers.
$attempts = @(@{gpu=$null}, @{gpu=20}, @{gpu=10}, @{gpu=0})
foreach ($a in $attempts) {
  $mf = "FROM $base`nPARAMETER num_ctx $Context"
  if ($null -ne $a.gpu) { $mf += "`nPARAMETER num_gpu $($a.gpu)" }
  $file = Join-Path $env:TEMP "Modelfile.gemma4-aiswami"
  Set-Content -Path $file -Value $mf -Encoding ASCII
  ollama create $lite -f $file | Out-Null
  $label = if ($null -ne $a.gpu) { "$($a.gpu) GPU layers" } else { "auto GPU layers" }
  Write-Host "Loading $lite (context $Context, $label)..."
  try {
    $body = @{ model=$lite; prompt="Say ready."; stream=$false } | ConvertTo-Json
    $r = Invoke-RestMethod http://localhost:11434/api/generate -Method Post -Body $body -ContentType "application/json" -TimeoutSec 300
    Write-Host "Loaded OK: $($r.response)" -ForegroundColor Green
    Write-Host "Ai Swami can now use model name: $lite  (tell the assistant it's ready)"
    if ($Prompt) { ollama run $lite $Prompt } else { ollama run $lite }
    exit 0
  } catch { Write-Host "Not enough memory with $label - trying fewer." -ForegroundColor Yellow }
}
Write-Host "gemma4:26b still does not fit in this PC's memory. Use qwen2.5:7b or gilb2b/aiswamiai.com instead." -ForegroundColor Red
exit 2
