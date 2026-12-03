param([string]$TeamSpeakPath, [string]$BackupRoot)

$ErrorActionPreference = 'Stop'
$addonRoot = Split-Path -Parent $MyInvocation.MyCommand.Path

if (-not $TeamSpeakPath) {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Programs\TeamSpeak'),
        (Join-Path $env:ProgramFiles 'TeamSpeak')
    )
    if (${env:ProgramFiles(x86)}) {
        $candidates += Join-Path ${env:ProgramFiles(x86)} 'TeamSpeak'
    }
    $TeamSpeakPath = $candidates | Where-Object {
        Test-Path -LiteralPath (Join-Path $_ 'html\client_ui\main.js')
    } | Select-Object -First 1
}
if (-not $TeamSpeakPath) {
    throw 'TeamSpeak 6 was not found. Pass -TeamSpeakPath to choose its installation directory.'
}
$TeamSpeakPath = (Resolve-Path -LiteralPath $TeamSpeakPath).Path
$indexPath = Join-Path $TeamSpeakPath 'html\client_ui\index.html'
$exePath = Join-Path $TeamSpeakPath 'TeamSpeak.exe'

$addon = Get-Content -LiteralPath (Join-Path $addonRoot 'addon.json') -Raw | ConvertFrom-Json
$expectedMarker = "ADDON_START v2 $($addon.id) $($addon.version) "

$needsInstall = $true
if (Test-Path -LiteralPath $indexPath -PathType Leaf) {
    $index = [System.IO.File]::ReadAllText($indexPath, [System.Text.Encoding]::UTF8)
    if ($index.IndexOf($expectedMarker, [StringComparison]::Ordinal) -ge 0) {
        $needsInstall = $false
    }
}

if ($needsInstall) {
    Write-Host 'TeamSpeak update detected (or addon not installed). Applying Volume Unlock...'
    $installArgs = @{ TeamSpeakPath = $TeamSpeakPath }
    if ($BackupRoot) { $installArgs.BackupRoot = $BackupRoot }
    & (Join-Path $addonRoot 'Install-Volume-Unlock.ps1') @installArgs
} else {
    Start-Process -FilePath $exePath -WindowStyle Normal
}
