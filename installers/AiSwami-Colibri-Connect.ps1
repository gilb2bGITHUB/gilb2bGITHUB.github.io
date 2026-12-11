# Ai Swami comprehensive Colibri PC connector · Windows PowerShell 5.1+
# Inspect first. Local Colibri stays on 127.0.0.1:8000; only the protected
# token-authenticated bridge on 127.0.0.1:8001 can be forwarded publicly.
# No installs, model pulls, arbitrary header forwarding, paid fallback, OAuth
# changes, provider credentials, Ollama changes or existing-process replacement.
[CmdletBinding()]
param(
  [ValidateSet('Check','ConnectLocal','ConnectPublic','Verify')]
  [string]$Action = 'Check',
  [string]$PythonPath = '',
  [string]$Model = '',
  [string]$Prompt = 'What is 2 plus 2? Answer briefly.',
  [string]$PublicUrl = '',
  [string]$StatePath = (Join-Path $env:LOCALAPPDATA 'AiSwami\Colibri\connection-state.json'),
  [string]$ReportPath = (Join-Path $env:LOCALAPPDATA 'AiSwami\Colibri\last-connection-report.json'),
  [switch]$TestAnswer,
  [switch]$ProtectedExposureApproved
)
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'
$bridgeLauncher = Join-Path $PSScriptRoot 'AiSwami-Colibri-Bridge.ps1'
$bridgePython = Join-Path $PSScriptRoot 'AiSwami-Colibri-Bridge.py'
$localBridge = 'http://127.0.0.1:8001'
foreach ($required in @($bridgeLauncher, $bridgePython)) {
  if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
    throw 'Keep AiSwami-Colibri-Connect.ps1, AiSwami-Colibri-Bridge.ps1 and AiSwami-Colibri-Bridge.py in the same folder.'
  }
}
if ([string]::IsNullOrWhiteSpace($Prompt) -or $Prompt.Length -gt 4000) {
  throw 'Prompt must contain 1–4000 characters. It is used only for the optional local answer check.'
}
if ($Model.Length -gt 256) { throw 'Model name must not exceed 256 characters.' }
if ([IO.Path]::GetFullPath($ReportPath) -eq [IO.Path]::GetFullPath($StatePath)) {
  throw 'ReportPath and StatePath must be different files.'
}
if ($Action -eq 'ConnectPublic') {
  if (-not $ProtectedExposureApproved) {
    throw 'ConnectPublic requires -ProtectedExposureApproved. Nothing was started or exposed.'
  }
  if ([string]::IsNullOrWhiteSpace($PublicUrl)) {
    throw 'ConnectPublic requires your reserved root HTTPS -PublicUrl. Nothing was started or exposed.'
  }
}

function Set-BridgeTokenInProcess {
  $existing = [string]$env:COLIBRI_BRIDGE_TOKEN
  if ($existing.Length -ge 32) { return }
  if ($existing.Length -gt 0) {
    throw 'COLIBRI_BRIDGE_TOKEN is too short. Use a private random value of at least 32 characters.'
  }
  $secure = Read-Host 'Enter the private Colibri bridge token (32+ characters; input hidden)' -AsSecureString
  $pointer = [IntPtr]::Zero
  try {
    $pointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($pointer)
    if ($plain.Length -lt 32) { throw 'The private bridge token must contain at least 32 characters.' }
    $env:COLIBRI_BRIDGE_TOKEN = $plain
  } finally {
    if ($pointer -ne [IntPtr]::Zero) { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($pointer) }
    $secure.Dispose()
  }
}
function Get-LocalCatalog {
  $catalog = Invoke-RestMethod -Uri ($localBridge + '/v1/models') `
    -Headers @{ Authorization = ('Bearer ' + [string]$env:COLIBRI_BRIDGE_TOKEN); Accept = 'application/json' } `
    -TimeoutSec 15
  if (@($catalog.PSObject.Properties.Name) -notcontains 'data' -or $null -eq $catalog.data) {
    throw 'The protected bridge did not return a model catalog.'
  }
  $ids = @($catalog.data | ForEach-Object {
    if (@($_.PSObject.Properties.Name) -contains 'id' -and $_.id -is [string] -and $_.id.Length -gt 0) { $_.id }
  })
  if ($ids.Count -eq 0) { throw 'Colibri returned no exact models. No inference was attempted.' }
  return $ids
}
function Test-ExactLocalAnswer([string[]]$CatalogModels) {
  $selected = $Model
  if (-not $selected) {
    if ($CatalogModels.Count -ne 1) {
      throw ('Several models are available. Re-run with -Model and one exact catalog name: ' + ($CatalogModels -join ', '))
    }
    $selected = $CatalogModels[0]
  }
  $match = @($CatalogModels | Where-Object { [string]::Equals($_, $selected, [System.StringComparison]::Ordinal) })
  if ($match.Count -ne 1) { throw 'The requested model is not an exact member of the live local catalog.' }
  $body = @{
    model = $selected
    messages = @(@{ role = 'user'; content = $Prompt })
    max_tokens = 64
    stream = $false
  } | ConvertTo-Json -Depth 6 -Compress
  $answer = Invoke-RestMethod -Method Post -Uri ($localBridge + '/v1/chat/completions') `
    -Headers @{ Authorization = ('Bearer ' + [string]$env:COLIBRI_BRIDGE_TOKEN); Accept = 'application/json' } `
    -ContentType 'application/json' -Body $body -TimeoutSec 120
  $answerProperties = @($answer.PSObject.Properties.Name)
  if ($answerProperties -notcontains 'model' -or $answerProperties -notcontains 'choices') {
    throw 'The local answer did not contain verifiable model and choice fields.'
  }
  if (-not [string]::Equals([string]$answer.model, $selected, [System.StringComparison]::Ordinal)) {
    throw 'The answering model did not exactly match the requested model.'
  }
  $choices = @($answer.choices)
  if ($choices.Count -lt 1) { throw 'The exact local model returned no choices.' }
  $choice = $choices[0]
  if (@($choice.PSObject.Properties.Name) -notcontains 'message' -or $null -eq $choice.message -or
      @($choice.message.PSObject.Properties.Name) -notcontains 'content' -or
      $choice.message.content -isnot [string] -or [string]::IsNullOrWhiteSpace($choice.message.content)) {
    throw 'The exact local model returned no text answer.'
  }
  $finish = $null
  if (@($choice.PSObject.Properties.Name) -contains 'finish_reason') { $finish = $choice.finish_reason }
  return [pscustomobject]@{
    Model = $selected
    Text = $choice.message.content
    FinishReason = $finish
    InferenceVerified = $true
  }
}
function Save-SecretFreeReport([bool]$CatalogVerified, [int]$ModelCount, $Inference) {
  $report = [ordered]@{
    schemaVersion = 1
    service = 'ai-swami-colibri-guided-connector'
    action = $Action
    checkedAt = [DateTime]::UtcNow.ToString('o')
    localBridge = $localBridge
    publicOrigin = $(if ($Action -eq 'ConnectPublic') { $PublicUrl } else { $null })
    catalogVerified = $CatalogVerified
    modelCount = $ModelCount
    inferenceVerified = [bool]($null -ne $Inference -and $Inference.InferenceVerified)
    inferenceRoute = $(if ($null -ne $Inference) { 'loopback-protected-bridge' } else { $null })
    model = $(if ($null -ne $Inference) { $Inference.Model } else { $null })
    finishReason = $(if ($null -ne $Inference) { $Inference.FinishReason } else { $null })
    paidProviderFallback = $false
    externalProviderCalled = $false
    billingScope = 'Local model path only. User-owned external billing is unchanged and requires a separate verified personal connection.'
    costScope = 'No external model/provider API call was made by this script; PC, network and hosting costs are not measured.'
  }
  $directory = Split-Path -Parent $ReportPath
  if (-not (Test-Path -LiteralPath $directory -PathType Container)) {
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
  }
  $temporary = $ReportPath + '.' + $PID + '.tmp'
  [IO.File]::WriteAllText($temporary, ($report | ConvertTo-Json -Depth 5), [Text.UTF8Encoding]::new($false))
  Move-Item -LiteralPath $temporary -Destination $ReportPath -Force
}

if ($Action -eq 'Check') {
  if ($TestAnswer) { throw 'Check is inspection-only. Use Verify with the bridge already running to test one local answer.' }
  & $bridgeLauncher -Action Check -PythonPath $PythonPath -StatePath $StatePath
  Write-Host 'Inspection complete. No token was requested and no service, tunnel, model or billing setting was changed.'
  Write-Host 'Local Colibri avoids provider inference charges; ordinary PC, network and hosting costs are not measured.'
  return
}

Set-BridgeTokenInProcess
if ($Action -eq 'ConnectLocal') {
  & $bridgeLauncher -Action StartBridge -PythonPath $PythonPath -StatePath $StatePath
} elseif ($Action -eq 'ConnectPublic') {
  & $bridgeLauncher -Action StartTunnel -PythonPath $PythonPath -StatePath $StatePath `
    -PublicUrl $PublicUrl -ProtectedExposureApproved
}

$catalogModels = @(Get-LocalCatalog)
$inference = $null
if ($TestAnswer -or $Action -eq 'Verify') {
  if ($Action -ne 'Verify' -and -not $TestAnswer) { throw 'Local inference requires -TestAnswer.' }
  Write-Host 'Sending one bounded question to the exact local Colibri model. No cloud or paid fallback is available.'
  $inference = Test-ExactLocalAnswer $catalogModels
}
Save-SecretFreeReport $true $catalogModels.Count $inference

Write-Host ('Verified protected local catalog: ' + $catalogModels.Count + ' exact model(s).')
if ($null -ne $inference) {
  Write-Host ('Verified answering model: ' + $inference.Model)
  Write-Host ('Local answer: ' + $inference.Text)
  if ($inference.FinishReason -eq 'length') { Write-Host 'The answer reached its test-output limit; run a normal Local Chat request for a longer answer.' }
}
Write-Host ('Secret-free report saved at: ' + $ReportPath)
Write-Host 'No external provider, OAuth service, OpenRouter route or paid model fallback was called.'
Write-Host 'Per-user external billing remains separate: signed-in users need their own verified provider connection and authorization.'
if ($Action -eq 'ConnectPublic') {
  Write-Host 'Finish in Ai Swami Project Settings → Secrets: COLIBRI_URL = your verified public origin; COLIBRI_TOKEN = the same private bridge token.'
  Write-Host 'Then open /local-chat → My PC (Colibri) → Load models → Send. Catalog access alone is not cloud-to-PC inference proof.'
} else {
  Write-Host 'Ai Swami cloud cannot reach loopback directly. Use ConnectPublic only after approving protected forwarding, then register its verified secrets.'
}
