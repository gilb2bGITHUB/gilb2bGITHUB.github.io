# Read-only Windows prerequisite checks; never installs, kills processes or opens tunnels.
param([switch]$CheckLocal)
$ErrorActionPreference = 'Stop'
$tools = @{}
foreach ($name in @('ollama','openclaw','docker','dotnet','node','python','cloudflared','ngrok')) {
  $tools[$name] = [bool](Get-Command $name -ErrorAction SilentlyContinue)
}
$checks = @()
if ($CheckLocal) {
  foreach ($target in @(
    @{Port=11434; Path='/api/version'; Kind='ollama'},
    @{Port=5080; Path='/health'; Kind='service'},
    @{Port=5080; Path='/image-bridge'; Kind='image'},
    @{Port=7860; Path='/sdapi/v1/options'; Kind='sd'}
  )) {
    $ok = $false
    try {
      $r = Invoke-WebRequest -Uri "http://127.0.0.1:$($target.Port)$($target.Path)" -UseBasicParsing -TimeoutSec 3 -MaximumRedirection 0
      $d = $r.Content | ConvertFrom-Json
      $ok = switch ($target.Kind) {
        'ollama' { [bool]$d.version }
        'service' { $d.ok -eq $true -and $d.service -eq 'ai-swami-pc-resource' }
        'image' { $d.available -eq $true }
        'sd' { $null -ne $d.sd_model_checkpoint }
      }
    } catch { $ok = $false }
    $checks += @{port=$target.Port; path=$target.Path; ok=[bool]$ok}
  }
}
@{ os=[Environment]::OSVersion.Platform.ToString(); powershell=$PSVersionTable.PSVersion.ToString(); installed=$tools; checks=$checks; inference='not-tested'; gpuExecution='not-tested'; cloudKeys='not-read' } | ConvertTo-Json -Depth 6