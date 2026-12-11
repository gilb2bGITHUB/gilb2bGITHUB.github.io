# Windows PowerShell 5.1+. No administrator requirement; no driver, registry or tunnel changes.
[CmdletBinding()]
param(
    [ValidateSet('Inspect','Install','Start','EnableStartup')][string]$Action = 'Inspect',
    [ValidatePattern('^Ubuntu(?:-[0-9.]+)?$')][string]$Distro = 'Ubuntu',
    [string]$Model = '',
    [string]$VllmVersion = '',
    [ValidateRange(1,64)][int]$TensorParallel = 1,
    [ValidateRange(1024,32768)][int]$MaxModelLen = 2048,
    [switch]$LibraryOnly
)
$ErrorActionPreference = 'Stop'

function Assert-ModelIdentifier {
    param([string]$Value)
    # Explicit Hub repository only; no shell fragments, remote Python or automatic model choice.
    if ($Value -notmatch '^[A-Za-z0-9][A-Za-z0-9_.-]*/[A-Za-z0-9][A-Za-z0-9_.-]*$') {
        throw 'Enter an explicit Hugging Face owner/model identifier. No model was selected for you.'
    }
}
function Assert-ParallelSize {
    param([int]$Requested, [int]$Detected)
    if ($Detected -lt 1 -or $Requested -lt 1 -or $Requested -gt $Detected) {
        throw 'Tensor parallel size must not exceed the number of GPUs actually visible inside WSL.'
    }
}
function Confirm-Exact {
    param([string]$Phrase)
    if ((Read-Host "Type $Phrase to approve") -cne $Phrase) { throw 'Cancelled; this action was not performed.' }
}
function Invoke-WslScript {
    param([string]$Script)
    $Script.Replace("`r",'') | & wsl.exe -d $Distro --exec bash -s
    if ($LASTEXITCODE -ne 0) { throw "WSL action failed ($LASTEXITCODE). No success is assumed; any existing services were preserved." }
}
function Assert-PortAvailable {
    # Refuse to replace any Windows or WSL listener, including non-vLLM services.
    if (Get-NetTCPConnection -State Listen -LocalPort 8000 -ErrorAction SilentlyContinue) {
        throw 'Port 8000 already has a Windows listener. It was preserved; do not start a second server.'
    }
    Invoke-WslScript @'
set -eu
python3 - <<'PY'
import socket
with socket.socket() as s:
    try:
        s.bind(('127.0.0.1', 8000))
    except OSError:
        raise SystemExit('Port 8000 is occupied in WSL; existing listener preserved.')
PY
'@
}
if ($LibraryOnly) { return }
if ($env:OS -ne 'Windows_NT') { throw 'Run this wrapper on Windows. No installation was attempted.' }
if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) {
    throw 'WSL is missing. Review Microsoft WSL setup separately; this script does not install or reboot Windows.'
}
# WSL must already be configured for this Windows user (never SYSTEM).
$distros = ((& wsl.exe --list --quiet) -join "`n").Replace([string][char]0,'')
if ($LASTEXITCODE -ne 0 -or -not (($distros -split "`n" | ForEach-Object { $_.Trim() }) -contains $Distro)) {
    throw 'The selected Ubuntu distribution is not registered for this Windows user. Complete WSL setup first.'
}
$probe = @(& wsl.exe -d $Distro --exec bash -c 'set -eu; command -v python3 >/dev/null; nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader,nounits')
if ($LASTEXITCODE -ne 0 -or $probe.Count -eq 0) { throw 'WSL GPU/Python check failed. No dependencies, drivers or services were changed.' }
$gpuRows = @($probe | Where-Object { $_ -match '^.+,\s*[0-9]+,\s*[0-9.]+' })
Assert-ParallelSize $TensorParallel $gpuRows.Count
Write-Host 'GPUs actually visible inside WSL (name, VRAM MB, driver):'
$gpuRows | ForEach-Object { Write-Host $_ }
Write-Host 'GPU presence is not proof of vLLM compatibility, model fit, inference, or public tunnel reachability.'
if ($Action -eq 'Inspect') {
    Write-Host 'Inspection complete. No packages, settings, models, startup entries, Ollama or ngrok processes were changed.'
    return
}
$UserDir = Join-Path $env:LOCALAPPDATA 'AiSwami\vLLM-Sidecar'
$SavedWrapper = Join-Path $UserDir 'AiSwami-vLLM-Preservation-First.ps1'
if ($Action -eq 'Install') {
    if (-not $Model) { $Model = Read-Host 'Exact model repository you have chosen and are authorized to download (owner/model)' }
    Assert-ModelIdentifier $Model
    if (-not $VllmVersion) { $VllmVersion = Read-Host 'Exact compatible vLLM release to install (for example major.minor.patch; no automatic latest)' }
    if ($VllmVersion -notmatch '^\d+\.\d+\.\d+(?:\.post\d+)?$') { throw 'An explicit numeric vLLM release is required.' }
    if (Test-Path -LiteralPath $UserDir) { throw 'The dedicated Windows sidecar directory already exists and was preserved.' }
    Invoke-WslScript @'
set -eu
test ! -e "$HOME/.local/share/ai-swami/vllm-sidecar" || { echo 'Dedicated Linux sidecar already exists; preserved.' >&2; exit 1; }
python3 - <<'PY'
import sys
if not (3, 11) <= sys.version_info[:2] <= (3, 14):
    raise SystemExit('Python 3.11-3.14 required for this wrapper; no Python upgrade attempted.')
PY
python3 -m venv --help >/dev/null
PYTHONPATH='' python3 -c 'import ensurepip'
'@
    Write-Host "Proposed isolated install: vLLM $VllmVersion; explicit model $Model; $TensorParallel GPU(s); context $MaxModelLen."
    Write-Host 'Packages will be downloaded now. Starting later can download large model weights and use VRAM shared with Ollama.'
    Write-Host 'Check model license, storage, release compatibility and free VRAM first. No automatic model substitution or trust-remote-code.'
    Confirm-Exact 'INSTALL ISOLATED VLLM'
    $config = @{ model=$Model; tensor_parallel=$TensorParallel; max_model_len=$MaxModelLen; version=$VllmVersion } | ConvertTo-Json -Compress
    $config64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($config))
    $installScript = @'
set -eu
umask 077
ROOT="$HOME/.local/share/ai-swami/vllm-sidecar"
test ! -e "$ROOT" || { echo 'Sidecar appeared; preserving it.' >&2; exit 1; }
mkdir -p "$(dirname "$ROOT")"
mkdir "$ROOT"
python3 -m venv "$ROOT/venv"
"$ROOT/venv/bin/python" -m pip install 'vllm==__VERSION__'
"$ROOT/venv/bin/python" - <<'PY'
import torch
if not torch.cuda.is_available():
    raise SystemExit('PyTorch CUDA unavailable; install incomplete. No server/startup created.')
for i in range(torch.cuda.device_count()):
    if torch.cuda.get_device_capability(i) < (7, 5):
        raise SystemExit('Compute capability below wrapper requirement 7.5; no server started.')
print('PyTorch GPU check passed; model fit and inference remain unverified.')
PY
printf '%s' '__CONFIG64__' | base64 --decode > "$ROOT/config.json"
cat > "$ROOT/launch.py" <<'PY'
import json, os, socket, sys
from pathlib import Path
import torch
root = Path(__file__).resolve().parent
c = json.loads((root / 'config.json').read_text())
if not torch.cuda.is_available() or not 1 <= c['tensor_parallel'] <= torch.cuda.device_count():
    raise SystemExit('GPU count/CUDA changed; no server started.')
with socket.socket() as s:
    try:
        s.bind(('127.0.0.1', 8000))
    except OSError:
        raise SystemExit('Port 8000 already occupied; listener preserved.')
os.environ['HF_HOME'] = str(root / 'model-cache')
# Use separate args, not a shell; no remote model code or global environment changes.
os.execv(str(root / 'venv/bin/vllm'), [str(root / 'venv/bin/vllm'), 'serve', c['model'],
    '--host', '127.0.0.1', '--port', '8000',
    '--tensor-parallel-size', str(c['tensor_parallel']),
    '--max-model-len', str(c['max_model_len']), '--gpu-memory-utilization', '0.70'])
PY
echo 'Isolated files installed. Server NOT started; model NOT downloaded or tested.'
'@
    Invoke-WslScript ($installScript.Replace('__VERSION__',$VllmVersion).Replace('__CONFIG64__',$config64))
    New-Item -ItemType Directory -Path $UserDir | Out-Null
    Copy-Item -LiteralPath $PSCommandPath -Destination $SavedWrapper
    Write-Host 'Install step complete. Use -Action Start for separately approved startup. No automatic sign-in launch configured.'
    return
}
if ($Action -eq 'Start') {
    Assert-PortAvailable
    Invoke-WslScript 'set -eu; test -x "$HOME/.local/share/ai-swami/vllm-sidecar/venv/bin/vllm"; test -f "$HOME/.local/share/ai-swami/vllm-sidecar/launch.py"'
    Write-Host 'This may download your chosen model and use GPU memory alongside Ollama. Existing services will not be stopped.'
    Confirm-Exact 'START LOCAL VLLM'
    Write-Host 'Keep this window open. Wait for server readiness; separately test http://localhost:8000/v1/models and inference.'
    Invoke-WslScript 'set -eu; exec "$HOME/.local/share/ai-swami/vllm-sidecar/venv/bin/python" "$HOME/.local/share/ai-swami/vllm-sidecar/launch.py"'
    return
}
if (-not (Test-Path -LiteralPath $SavedWrapper -PathType Leaf)) { throw 'Install the isolated sidecar first; no startup entry was created.' }
$ShortcutPath = Join-Path ([Environment]::GetFolderPath('Startup')) 'Ai Swami vLLM approval.lnk'
if (Test-Path -LiteralPath $ShortcutPath) { throw 'Existing startup shortcut preserved.' }
Write-Host 'Optional per-user sign-in shortcut: opens an approval window; never starts inference without START LOCAL VLLM.'
Confirm-Exact 'ENABLE VLLM SIGNIN PROMPT'
$Shell = New-Object -ComObject WScript.Shell
$Shortcut = $Shell.CreateShortcut($ShortcutPath)
$Shortcut.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$Shortcut.Arguments = "-NoProfile -NoExit -File `"$SavedWrapper`" -Action Start -Distro $Distro"
$Shortcut.WorkingDirectory = $UserDir
$Shortcut.Save()
Write-Host 'Per-user sign-in approval shortcut created. No SYSTEM task, policy bypass or unattended inference.'