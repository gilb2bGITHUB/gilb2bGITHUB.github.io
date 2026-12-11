# Run locally in Windows PowerShell 5.1+. No scanning, downloads or service changes.
[CmdletBinding()]
param([string]$ColibriRoot = '', [string]$PythonPath = '', [switch]$TestAnswer, [switch]$CheckMcp)
$ErrorActionPreference = 'Stop'
$inspector = Join-Path $PSScriptRoot 'AiSwami-Colibri-Inspect.py'
if (-not (Test-Path -LiteralPath $inspector -PathType Leaf)) { throw 'Place AiSwami-Colibri-Inspect.py beside this script.' }
$python = Get-Command py -ErrorAction SilentlyContinue
$prefix = @('-3')
if (-not $python) { $python = Get-Command python -ErrorAction SilentlyContinue; $prefix = @() }
if ($PythonPath) {
  if (-not (Test-Path -LiteralPath $PythonPath -PathType Leaf)) { throw 'PythonPath must name your installed python.exe.' }
  $python = Get-Command (Resolve-Path -LiteralPath $PythonPath).Path
  $prefix = @()
}
if (-not $python) { throw 'Python 3.10+ is needed; no package will be installed automatically.' }
$arguments = $prefix + @($inspector)
if (($TestAnswer -or $CheckMcp) -and -not $ColibriRoot) { throw 'Select your trusted ColibriRoot before optional checks.' }
if ($ColibriRoot) {
  $root = (Resolve-Path -LiteralPath $ColibriRoot).Path
  if ((Read-Host 'Run only the read-only status command from this existing trusted Colibri installation? [y/N]') -ne 'y') { return }
  $arguments += @('--colibri-root', $root)
}
if ($TestAnswer) {
  if ((Read-Host 'Send one local Colibri question? This may load model memory; no cloud fallback. [y/N]') -ne 'y') { return }
  $arguments += '--test-answer'
}
if ($CheckMcp) {
  if ((Read-Host 'Start a temporary local Colibri MCP inspection process for initialize/tools-list only? [y/N]') -ne 'y') { return }
  $arguments += '--check-mcp'
}
& $python.Source @arguments
if ($LASTEXITCODE -ne 0) { throw 'Local inspection did not finish; services were not changed.' }