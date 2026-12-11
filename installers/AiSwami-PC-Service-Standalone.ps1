# AiSwami-PC-Service-Standalone.ps1 — self-contained Ai Swami PC resource service + secure tunnel.
# Needs only Windows PowerShell 5.1+ (built into Windows 10/11). No .NET SDK or project folder.
# Endpoints match mcp-resource-service: /health /hardware /profiles/validate /profiles /render /games /image-bridge
# /image-bridge: adapts to this PC. Uses a local Stable Diffusion WebUI (A1111 / Forge / SD.Next, incl. DirectML builds on AMD/Intel)
# at -SdUrl if running; size/steps scale to detected GPU memory. No local SD -> 503 and Ai Swami uses its cloud image lane.
param(
  [int]$Port = 5080,
  [ValidateSet('cloudflared','ngrok','none')][string]$Tunnel = 'cloudflared',
  [string]$Token = '',
  [string]$DataFolder = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'AiSwami\GameProfiles'),
  [switch]$NoAutoLaunch,
  [string]$SdUrl = 'http://127.0.0.1:7860'
)
$ErrorActionPreference = 'Stop'
$Version = '0.6.1-standalone'
$FpsSteps = 30,45,60,90,120
$Genres = 'fps','third-person-action','open-world-rpg','racing','platformer-3d','survival-craft','flight-sim','sports','puzzle-3d','moba-arena','space-combat'
$AllowedHosts = 'localhost','127.0.0.1','aiswami.ai','www.aiswami.ai','aiswamiai.com','www.aiswamiai.com'
New-Item -ItemType Directory -Force (Join-Path $DataFolder 'profiles'),(Join-Path $DataFolder 'games'),(Join-Path $DataFolder 'shared') | Out-Null


function Get-ImageLane {
  $gpu = $null; $vramGb = 0; $os = [Environment]::OSVersion.Platform.ToString()
  try { $g = Get-CimInstance Win32_VideoController | Sort-Object AdapterRAM -Descending | Select-Object -First 1
        $gpu = $g.Name; $vramGb = [math]::Round(([double]$g.AdapterRAM)/1GB,1) } catch {}
  $device = if ($gpu -match 'NVIDIA') { 'cuda' } elseif ($gpu -match 'AMD|Radeon|Intel|Arc') { 'directml' } else { 'cpu' }
  # AdapterRAM caps at 4 GB on many drivers; treat 4 GB as "at least 4".
  $tier = if ($device -eq 'cpu') { @{w=512;h=512;steps=12} } elseif ($vramGb -ge 8) { @{w=1024;h=1024;steps=28} } elseif ($vramGb -ge 4) { @{w=768;h=768;steps=22} } else { @{w=512;h=512;steps=18} }
  $sd = $false; try { $r = Invoke-RestMethod -Uri "$SdUrl/sdapi/v1/options" -TimeoutSec 2; $sd = $true } catch {}
  @{ ok=$true; available=$sd; backend=$(if ($sd) {'sd-webui'} else {$null}); sdUrl=$SdUrl; os=$os; gpu=$gpu; vramGb=$vramGb; device=$device; defaults=$tier
     note=$(if ($sd) {'Local Stable Diffusion found; images render on this PC.'} else {'No local Stable Diffusion WebUI running (start it with --api). Cloud lane will be used.'}) }
}

function Test-Profile($p) {
  $e = @()
  if ($null -eq $p) { return @('profile must be an object') }
  function N($v) { try { [int][math]::Round([double]$v) } catch { [int]::MinValue } }
  if ($FpsSteps -notcontains (N $p.targetFps)) { $e += 'targetFps must be 30/45/60/90/120' }
  foreach ($r in @(@('latencyBudgetMs',12,50),@('inputPredictionMs',8,30),@('progressiveSpawnBudget',8,40),@('networkTickHz',4,8))) {
    $v = N $p.($r[0]); if ($v -lt $r[1] -or $v -gt $r[2]) { $e += "$($r[0]) must be $($r[1])-$($r[2])" } }
  if ((N $p.maxPlayers) -ne 8) { $e += 'maxPlayers must be 8' }
  if ($Genres -notcontains [string]$p.genre) { $e += 'unknown genre' }
  return ,$e
}
function New-Id { (Get-Date).ToUniversalTime().ToString('yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0,8) }
function Run-Quiet($exe, $argList) { try { $o = & $exe @argList 2>$null; if ($LASTEXITCODE -eq 0) { ($o -join "`n").Trim() } } catch { $null } }
# IPU7 camera-chip check (Linux only, via PowerShell 7 'pwsh'). Reads PCI ids from /sys; never loads drivers.
function Get-Ipu7 {
  $r = @{ checked=$false; platform=$(if ($IsLinux) { 'linux' } else { 'not-linux' }); present=$false; variant=$null; pciAddress=$null; driverLoaded=$false; firmwarePresent=$false }
  if (-not $IsLinux) { return $r }
  $r.checked = $true
  $ids = @{ '0x645d'='IPU7'; '0xb05d'='IPU7.5'; '0xd719'='IPU8' }
  foreach ($d in (Get-ChildItem '/sys/bus/pci/devices' -ErrorAction SilentlyContinue)) {
    try {
      $v = (Get-Content (Join-Path $d.FullName 'vendor') -ErrorAction Stop).Trim()
      $id = (Get-Content (Join-Path $d.FullName 'device') -ErrorAction Stop).Trim()
      if ($v -eq '0x8086' -and $ids.ContainsKey($id)) { $r.present=$true; $r.variant=$ids[$id]; $r.pciAddress=$d.Name; break }
    } catch { }
  }
  $r.driverLoaded = (Test-Path '/sys/module/intel_ipu7') -or (Test-Path '/sys/module/intel_ipu7_isys')
  $r.firmwarePresent = @('/lib/firmware/intel/ipu/ipu7_fw.bin','/lib/firmware/intel/ipu/ipu7ptl_fw.bin','/lib/firmware/intel/ipu/ipu8_fw.bin') | Where-Object { Test-Path "$_*" } | Select-Object -First 1 | ForEach-Object { $true }
  $r.firmwarePresent = [bool]$r.firmwarePresent
  return $r
}
function Get-Hardware {
  $gpu = Run-Quiet 'nvidia-smi' @('--query-gpu=name,memory.total','--format=csv,noheader')
  $ov = Run-Quiet 'python' @('-c','from openvino import Core;print(",".join(Core().available_devices))')
  $dev = @(); if ($ov) { $dev = @($ov.Split(',') | Where-Object { $_ }) }
  $ipu7 = Get-Ipu7
  @{ ok=$true; cpuCores=[Environment]::ProcessorCount; nvidiaGpu=$gpu; openvinoDevices=$dev
     npu=[bool]($dev | Where-Object { $_ -like 'NPU*' }); igpu=[bool]($dev | Where-Object { $_ -like 'GPU*' })
     xpu=$false; ipu=([bool]($dev | Where-Object { $_ -like 'IPU*' }) -or $ipu7.present); vpu=[bool]($dev | Where-Object { $_ -like 'VPU*' -or $_ -like 'MYRIAD*' }); hpu=$false
     ipu7=$ipu7 }
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$Port/")
$listener.Start()
Write-Host "Ai Swami PC service listening on http://localhost:$Port (data: $DataFolder)" -ForegroundColor Green

$tunnelUrl = $null
if ($Tunnel -ne 'none') {
  if ($Tunnel -eq 'ngrok') {
    if (-not (Get-Command ngrok -ErrorAction SilentlyContinue)) { throw 'Install ngrok and configure its auth token first.' }
    Start-Process ngrok -ArgumentList @('http',"$Port") -WindowStyle Minimized
    Start-Sleep 4
    $tunnelUrl = ((Invoke-RestMethod 'http://127.0.0.1:4040/api/tunnels').tunnels | Where-Object { $_.public_url -like 'https*' } | Select-Object -First 1 -ExpandProperty public_url)
  } else {
    if (-not (Get-Command cloudflared -ErrorAction SilentlyContinue)) { throw 'Install Cloudflare Tunnel with: winget install -e --id Cloudflare.cloudflared' }
    $log = Join-Path $env:TEMP 'aiswami-pc-service-cloudflared.log'; Remove-Item $log -ErrorAction SilentlyContinue
    Start-Process cloudflared -ArgumentList @('tunnel','--url',"http://localhost:$Port",'--http-host-header',"localhost:$Port",'--logfile',$log) -WindowStyle Minimized
    for ($i=0; $i -lt 30 -and -not $tunnelUrl; $i++) { Start-Sleep 1; if (Test-Path $log) { $tunnelUrl = (Select-String -Path $log -Pattern 'https://[a-z0-9-]+\.trycloudflare\.com' | Select-Object -First 1).Matches.Value } }
  }
  if ($tunnelUrl) { Write-Host "Register this HTTPS address in Game Maker > Your PC service: $tunnelUrl" -ForegroundColor Cyan }
  else { Write-Warning 'The tunnel did not report an address; the service still works on this PC at localhost.' }
}
Write-Host 'Press Ctrl+C to stop.'

try {
  while ($listener.IsListening) {
    $ctx = $listener.GetContext(); $req = $ctx.Request; $res = $ctx.Response
    $status = 200; $out = $null
    try {
      $origin = $req.Headers['Origin']
      if ($origin) { try { $h = ([uri]$origin).Host; if ($AllowedHosts -contains $h -or $h.EndsWith('.lovable.app')) {
        $res.Headers['Access-Control-Allow-Origin'] = $origin; $res.Headers['Vary'] = 'Origin'
        $res.Headers['Access-Control-Allow-Headers'] = 'Content-Type, X-Service-Token'; $res.Headers['Access-Control-Allow-Methods'] = 'GET, POST, OPTIONS'
        if ($req.Headers['Access-Control-Request-Private-Network']) { $res.Headers['Access-Control-Allow-Private-Network'] = 'true' } } } catch {} }
      $path = $req.Url.AbsolutePath.TrimEnd('/'); if (-not $path) { $path = '/' }
      $body = $null
      if ($req.HttpMethod -eq 'POST') {
        if ($req.ContentLength64 -gt 12000000) { throw [System.IO.InvalidDataException]'body too large' }
        $raw = (New-Object System.IO.StreamReader($req.InputStream, [Text.Encoding]::UTF8)).ReadToEnd()
        if ($raw) { $body = $raw | ConvertFrom-Json }
      }
      $authOk = (-not $Token) -or ($req.Headers['X-Service-Token'] -eq $Token)
      switch ("$($req.HttpMethod) $path") {
        { $_ -like 'OPTIONS *' } { $status = 204; break }
        'GET /health' { $out = @{ ok=$true; service='ai-swami-pc-resource'; version=$Version; dataFolder=$DataFolder }; break }
        'GET /hardware' { $out = Get-Hardware; break }
        'POST /profiles/validate' { $e = Test-Profile $body.profile; $out = @{ ok=($e.Count -eq 0); errors=$e }; break }
        { $_ -in 'POST /profiles','POST /render','POST /games' } {
          if (-not $authOk) { $status = 401; $out = @{ ok=$false; error='service_token_required' }; break }
          $e = Test-Profile $body.profile
          if ($e.Count -gt 0) { $status = 422; $out = @{ ok=$false; errors=$e }; break }
          if ($path -eq '/profiles') {
            $id = New-Id; $file = Join-Path $DataFolder "profiles\$id.json"
            [IO.File]::WriteAllText($file, ($body | ConvertTo-Json -Depth 20)); $out = @{ ok=$true; id=$id; file=$file }; break }
          $html = [string]$body.html
          if (-not $html -or [Text.Encoding]::UTF8.GetByteCount($html) -gt 1500000) { $status = 413; $out = @{ ok=$false; error='html missing or over 1.5 MB' }; break }
          if ($path -eq '/games') {
            $sid = (([string]$body.sharedId) -replace '[^A-Za-z0-9-]','');
            if ($sid.Length -gt 40) { $sid = $sid.Substring(0,40) }; if (-not $sid) { $sid = New-Id }
            $file = Join-Path $DataFolder "shared\$sid.html"; [IO.File]::WriteAllText($file, $html); $out = @{ ok=$true; file=$file }; break }
          $id = New-Id; $file = Join-Path $DataFolder "games\$id.html"
          # Render-proof beacon: after real frames are drawn on this PC, report GPU name + fps back to this service.
          $beacon = "<script>(function(){var id='$id',u='http://localhost:$Port/render-ack/'+id,n=0,t0=0,sent=0;function gpu(){try{var c=document.querySelector('canvas');var g=c&&(c.getContext('webgl2')||c.getContext('webgl'));if(!g){g=document.createElement('canvas').getContext('webgl')}var e=g&&g.getExtension('WEBGL_debug_renderer_info');return g?(e?g.getParameter(e.UNMASKED_RENDERER_WEBGL):g.getParameter(g.RENDERER)):null}catch(x){return null}}function f(ts){if(!t0)t0=ts;n++;if(!sent&&ts-t0>2000){sent=1;var c=document.querySelector('canvas');fetch(u,{method:'POST',mode:'no-cors',headers:{'Content-Type':'text/plain'},body:JSON.stringify({frames:n,fps:Math.round(n*1000/(ts-t0)),gpu:gpu(),canvas:c?c.width+'x'+c.height:null,at:new Date().toISOString()})}).catch(function(){});return}requestAnimationFrame(f)}requestAnimationFrame(f)})();</script>"
          if ($html -match '</body>') { $html = $html -replace '</body>', ($beacon + '</body>') } else { $html = $html + $beacon }
          [IO.File]::WriteAllText($file, $html)
          $launched = $false; $launchError = $null
          if (-not $NoAutoLaunch) { try { Start-Process $file; $launched = $true } catch { $launchError = $_.Exception.Message } }
          $out = @{ ok=$true; id=$id; file=$file; launched=$launched; launchError=$launchError
                    note=$(if ($launched) { "Opened in this PC's default browser (rendered by this PC's GPU)." } else { 'Saved; not opened.' }) }
          break }
        { $_ -like 'POST /render-ack/*' } {
          $rid = ($path.Substring(12) -replace '[^A-Za-z0-9-]',''); $ackFile = Join-Path $DataFolder "games\$rid.ack.json"
          if ($rid -and (Test-Path (Join-Path $DataFolder "games\$rid.html")) -and $raw.Length -lt 4000) { [IO.File]::WriteAllText($ackFile, $raw) }
          $status = 204; break }
        { $_ -like 'GET /render-status/*' } {
          $rid = ($path.Substring(15) -replace '[^A-Za-z0-9-]',''); $ackFile = Join-Path $DataFolder "games\$rid.ack.json"
          if (Test-Path $ackFile) { $out = @{ ok=$true; rendered=$true; report=(Get-Content $ackFile -Raw | ConvertFrom-Json) } } else { $out = @{ ok=$true; rendered=$false } }
          break }
        'GET /image-bridge' { $out = Get-ImageLane; break }
        'POST /image-bridge' {
          if (-not $authOk) { $status = 401; $out = @{ ok=$false; error='service_token_required' }; break }
          $lane = Get-ImageLane
          if (-not $lane.available) { $status = 503; $out = @{ ok=$false; error='no_local_image_backend'; lane=$lane }; break }
          $prompt = [string]$body.prompt
          if (-not $prompt -or $prompt.Length -gt 4000) { $status = 422; $out = @{ ok=$false; error='prompt missing or over 4000 chars' }; break }
          $w = [int]$lane.defaults.w; $h = [int]$lane.defaults.h; $steps = [int]$lane.defaults.steps
          if ($body.width) { $w = [math]::Min([int]$body.width, $w) }; if ($body.height) { $h = [math]::Min([int]$body.height, $h) }
          $t0 = Get-Date
          $init = [string]$body.init_image
          if ($init) {
            # Image-to-image (post-production): keep the source composition, low denoise.
            $b64 = $init -replace '^data:image/[a-zA-Z0-9.+-]+;base64,',''
            $den = if ($body.strength) { [math]::Max(0.1,[math]::Min(0.8,[double]$body.strength)) } else { 0.35 }
            $payload = @{ prompt=$prompt; init_images=@($b64); denoising_strength=$den; width=$w; height=$h; steps=$steps; cfg_scale=6.5 } | ConvertTo-Json -Depth 4
            $r = Invoke-RestMethod -Uri "$SdUrl/sdapi/v1/img2img" -Method Post -ContentType 'application/json' -Body $payload -TimeoutSec 170
          } else {
            $payload = @{ prompt=$prompt; negative_prompt=[string]$body.negative_prompt; width=$w; height=$h; steps=$steps; cfg_scale=6.5 } | ConvertTo-Json
            $r = Invoke-RestMethod -Uri "$SdUrl/sdapi/v1/txt2img" -Method Post -ContentType 'application/json' -Body $payload -TimeoutSec 170
          }
          $img = $r.images | Select-Object -First 1
          if (-not $img) { $status = 502; $out = @{ ok=$false; error='local backend returned no image' }; break }
          $out = @{ ok=$true; image="data:image/png;base64,$img"; backend='sd-webui'; mode=$(if ($init) {'img2img'} else {'txt2img'}); device=$lane.device; gpu=$lane.gpu; width=$w; height=$h; steps=$steps; ms=[int]((Get-Date)-$t0).TotalMilliseconds }
          break }
        { $_ -in 'POST /openvino/generate','POST /openclaw/helper' } { $status = 503; $out = @{ ok=$false; error='not available in the standalone service; use the full mcp-resource-service' }; break }
        default { $status = 404; $out = @{ ok=$false; error='not_found' } }
      }
    } catch { $status = 400; $out = @{ ok=$false; error=$_.Exception.Message } }
    $res.StatusCode = $status
    if ($null -ne $out) {
      $bytes = [Text.Encoding]::UTF8.GetBytes(($out | ConvertTo-Json -Depth 10 -Compress))
      $res.ContentType = 'application/json; charset=utf-8'; $res.ContentLength64 = $bytes.Length; $res.OutputStream.Write($bytes,0,$bytes.Length)
    }
    $res.Close()
  }
} finally { $listener.Stop() }
