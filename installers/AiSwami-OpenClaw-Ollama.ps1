# Ai Swami - Wire OpenClaw to your local Ollama (NRL-2026-0928-OCLAW)
# Follows OpenClaw's documented Ollama provider: native URL, no /v1,
# "ollama-local" marker for loopback hosts (docs.openclaw.ai/providers/ollama).
# Prints a JSON report you can paste into Ai Swami. Never fakes a result.
param([string]$Model = "qwen2.5:7b", [string]$OllamaUrl = "http://127.0.0.1:11434", [int]$Rounds = 10)
$ErrorActionPreference = "Continue"
$report = [ordered]@{ nrl = "NRL-2026-0928-OCLAW"; model = $Model; ollamaUrl = $OllamaUrl; rounds = $Rounds; checks = @() }
function Add-Check($name, $ok, $detail) { $script:report.checks += [ordered]@{ name = $name; ok = [bool]$ok; detail = "$detail" } }

# 1. Ollama reachable + model present
try { $tags = Invoke-RestMethod "$OllamaUrl/api/tags" -TimeoutSec 5
  $names = @($tags.models | ForEach-Object { $_.name })
  Add-Check "ollama-reachable" $true ($names -join ", ")
  if ($names -notcontains $Model) { & ollama pull $Model | Out-Null }
} catch { Add-Check "ollama-reachable" $false $_.Exception.Message }

# 2. OpenClaw installed
$oc = Get-Command openclaw -ErrorAction SilentlyContinue
Add-Check "openclaw-installed" ([bool]$oc) ($(if ($oc) { $oc.Source } else { "run: npm i -g openclaw" }))

# 3. Point OpenClaw at local Ollama (implicit discovery)
[Environment]::SetEnvironmentVariable("OLLAMA_API_KEY", "ollama-local", "User"); $env:OLLAMA_API_KEY = "ollama-local"
if ($oc) {
  # --refresh asks Ollama directly, so the check works even when the OpenClaw gateway is stopped.
  $list = (& openclaw models list --refresh 2>&1 | Out-String)
  Add-Check "openclaw-sees-ollama" ($list -match [regex]::Escape("ollama/$Model")) ($list.Trim() -split "`n" | Select-Object -First 5)
  $set = (& openclaw models set "ollama/$Model" 2>&1 | Out-String)
  Add-Check "openclaw-default-model" ($LASTEXITCODE -eq 0) $set.Trim()
}

# 4. N real round-trips through the same native endpoint OpenClaw uses
$pass = 0
for ($i = 1; $i -le $Rounds; $i++) {
  try { $body = @{ model = $Model; stream = $false; messages = @(@{ role = "user"; content = "Reply with exactly: ok $i" }) } | ConvertTo-Json -Depth 5
    $r = Invoke-RestMethod "$OllamaUrl/api/chat" -Method Post -Body $body -ContentType "application/json" -TimeoutSec 180
    if ($r.message.content -match "ok\s*$i") { $pass++ }
  } catch {}
}
Add-Check "chat-roundtrips" ($pass -eq $Rounds) "$pass/$Rounds"
$report.passed = $pass
$json = $report | ConvertTo-Json -Depth 6
$json | Tee-Object "$env:TEMP\openclaw-ollama-report.json"
try { $json | Set-Clipboard; Write-Host "`nReport copied - paste it into Ai Swami chat." } catch {}
