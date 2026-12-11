# AiSwami-Guid-Generator.ps1
# Generates cryptographically strong GUIDs (version 4) on this local device.
# Read-only, makes no network calls, starts no services, changes nothing.
#
# Usage:
#   .\AiSwami-Guid-Generator.ps1              # one GUID
#   .\AiSwami-Guid-Generator.ps1 -Count 10    # ten GUIDs, one per line
#   .\AiSwami-Guid-Generator.ps1 -Count 5 -Uppercase
#
# If PowerShell blocks the script, run first:
#   Unblock-File .\AiSwami-Guid-Generator.ps1

param(
    [ValidateRange(1, 1000)]
    [int]$Count = 1,

    [switch]$Uppercase
)

$results = for ($i = 0; $i -lt $Count; $i++) {
    $guid = [Guid]::NewGuid().ToString()
    if ($Uppercase) { $guid = $guid.ToUpperInvariant() }
    $guid
}

$results | ForEach-Object { Write-Output $_ }
