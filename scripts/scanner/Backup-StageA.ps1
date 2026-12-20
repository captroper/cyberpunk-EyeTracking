# Stage A: privately preserve mod files, config and saves. No base game archive/executable copy,
# no deployment, no Steam/Vortex changes, no automatic restore, no upload.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$Game,
    [Parameter(Mandatory=$true)][string]$Destination,
    [string]$Saves = (Join-Path $env:USERPROFILE 'Saved Games\CD Projekt Red\Cyberpunk 2077')
)
$ErrorActionPreference = 'Stop'
if (Get-Process -Name Cyberpunk2077,REDlauncher,Vortex -ErrorAction SilentlyContinue) {
    throw 'Close Cyberpunk, REDlauncher and Vortex before taking the snapshot.'
}
$gameRoot = (Resolve-Path -LiteralPath $Game).ProviderPath.TrimEnd('\')
$saveRoot = (Resolve-Path -LiteralPath $Saves).ProviderPath.TrimEnd('\')
$dest = [IO.Path]::GetFullPath($Destination).TrimEnd('\')
function Within([string]$Path,[string]$Root) {
    return ($Path.Equals($Root,[StringComparison]::OrdinalIgnoreCase) -or $Path.StartsWith($Root+'\',[StringComparison]::OrdinalIgnoreCase))
}
if ((Within $dest $gameRoot) -or (Within $dest $saveRoot) -or (Within $gameRoot $dest) -or (Within $saveRoot $dest)) {
    throw 'Backup must be a separate directory, outside the game and save trees.'
}
if (Test-Path -LiteralPath $dest) { throw 'Backup destination already exists.' }
$exe = Join-Path $gameRoot 'bin\x64\Cyberpunk2077.exe'
if (!(Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Game executable not found.' }
if (!(Get-ChildItem -LiteralPath $saveRoot -Force | Select-Object -First 1)) { throw 'Save folder is empty; check -Saves.' }
$expected = [ordered]@{
    'cyberpunkvrport\cyberpunkvrport.dll'='E6DDBA6249F82B8322021E4A911AC4A24F5CDF44D803193D590CD65B2DFDE224'
    'bin\x64\plugins\cyber_engine_tweaks\mods\VRInteractionPointer\init.lua'='F8591F69307FDB20DFBEDE1F33919F6F394B8EA80142CB17883AB4CE0254911E'
    'r6\scripts\VRInteractionPointer\Settings.reds'='4CE52A106B959DA9ACFC0B2C6B954D83BF03EDC3A29BBF45C8840A8275CA7406'
}
# Mixed config trees may contain some small vanilla files. Keep for reference only, not blanket restore.
$paths = @('cyberpunkvrport','red4ext','bin\x64\plugins','archive\pc\mod','mods',
    'r6\scripts','r6\tweaks','r6\config','r6\cache\modded','r6\audioware',
    'engine\config','bin\x64\winmm.dll','bin\x64\version.dll','bin\x64\XINPUT9_1_0.dll',
    'bin\x64\powrprof.dll','bin\x64\dinput8.dll','bin\x64\dxgi.dll','bin\x64\d3d11.dll',
    'bin\x64\d3d12.dll','bin\x64\winhttp.dll','bin\x64\dsound.dll','bin\x64\dbghelp.dll',
    'bin\x64\ReShade.ini','bin\x64\ReShadePreset.ini','bin\x64\reshade-shaders',
    'bin\x64\optiscaler.ini','bin\x64\OptiScaler.dll','bin\x64\OptiScaler',
    'bin\x64\nvngx.dll','bin\x64\nvngx.ini','bin\x64\nvngx_dlss.dll',
    'bin\x64\nvngx_dlssg.dll','bin\x64\nvngx_dlssd.dll','bin\x64\dlssg_to_fsr3_amd_is_better.dll',
    'vortex.deployment.json','bin\x64\vortex.deployment.json','r6\vortex.deployment.json',
    'archive\pc\vortex.deployment.json')
$items = New-Object 'System.Collections.Generic.List[object]'
function AddTree([string]$Source,[string]$Rel) {
    $item = Get-Item -LiteralPath $Source -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw "Reparse point in backup scope ($Rel); inspect separately before upgrading. Vortex hardlinks are supported."
    }
    if ($item.PSIsContainer) {
        foreach ($child in Get-ChildItem -LiteralPath $item.FullName -Force) {
            AddTree $child.FullName (Join-Path $Rel $child.Name)
        }
    } else {
        $items.Add([pscustomobject]@{source=$item.FullName; relative=$Rel; bytes=[int64]$item.Length})
    }
}
foreach ($p in $paths) {
    $source = Join-Path $gameRoot $p
    if (Test-Path -LiteralPath $source) { AddTree $source (Join-Path 'game-overlay' $p) }
}
AddTree $saveRoot 'saves'
$settings = Join-Path $env:LOCALAPPDATA 'CD Projekt Red\Cyberpunk 2077'
if (Test-Path -LiteralPath $settings) { AddTree $settings 'user-settings' }
$dupes = @($items | Group-Object relative | Where-Object Count -gt 1)
if ($dupes.Count) { throw 'Duplicate backup targets; no backup created.' }
$total = [int64](($items | Measure-Object bytes -Sum).Sum)
$drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($dest))
if ($drive.AvailableFreeSpace -lt ($total + 64MB)) { throw 'Not enough free space for the selective backup.' }
New-Item -ItemType Directory -Path $dest | Out-Null
$records = New-Object 'System.Collections.Generic.List[object]'
foreach ($entry in $items) {
    $target = Join-Path $dest $entry.relative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
    $before = (Get-FileHash -LiteralPath $entry.source -Algorithm SHA256).Hash
    Copy-Item -LiteralPath $entry.source -Destination $target
    $copied = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
    $after = (Get-FileHash -LiteralPath $entry.source -Algorithm SHA256).Hash
    if ($copied -ne $before -or $after -ne $before) {
        throw "Copy verification failed ($($entry.relative)); backup incomplete."
    }
    $records.Add([pscustomobject]@{path=$entry.relative;bytes=$entry.bytes;sha256=$copied})
}
if (Get-Process -Name Cyberpunk2077,REDlauncher,Vortex -ErrorAction SilentlyContinue) {
    throw 'Game or mod manager started during snapshot; repeat with all closed.'
}
# Compare historical scanner identities; mismatch is reported, never overwritten.
$baselineOK = $true
Write-Output '===== SCANNER BASELINE ====='
foreach ($p in $expected.Keys) {
    $file = Join-Path $dest (Join-Path 'game-overlay' $p)
    $hash = if (Test-Path -LiteralPath $file -PathType Leaf) { (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash } else { 'MISSING' }
    $match = $hash -eq $expected[$p]
    if (!$match) { $baselineOK = $false }
    Write-Output "$p | $hash | matches historical: $match"
}
$steamApps = Split-Path -Parent (Split-Path -Parent $gameRoot)
$acf = Join-Path $steamApps 'appmanifest_1091500.acf'
$build = 'unknown'
if (Test-Path -LiteralPath $acf -PathType Leaf) {
    $raw = [IO.File]::ReadAllText($acf)
    $m = [regex]::Match($raw,'"buildid"\s+"(\d+)"')
    if ($m.Success) { $build = $m.Groups[1].Value }
}
# Inventory top-level paths and plugin names locally; no absolute source paths or log contents in stdout.
$inventory = @(
    foreach ($p in @('.','bin\x64','red4ext\plugins','bin\x64\plugins','r6\scripts','r6\tweaks','archive\pc\mod','mods')) {
        $folder = Join-Path $gameRoot $p
        if (Test-Path -LiteralPath $folder -PathType Container) {
            foreach ($f in Get-ChildItem -LiteralPath $folder -Force) {
                [pscustomobject]@{parent=$p;name=$f.Name;directory=$f.PSIsContainer}
            }
        }
    }
)
$manifest = [ordered]@{
    schema=1; status='selective_backup_verified'; created=(Get-Date -Format o)
    steam_build_id=$build; game_exe_file_version=(Get-Item -LiteralPath $exe).VersionInfo.FileVersion
    game_exe_sha256=(Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash
    historical_scanner_match=$baselineOK; files=@($records.ToArray()); inventory=$inventory
}
$manifest | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $dest 'manifest.json') -Encoding UTF8
Write-Output '===== STAGE A SUMMARY ====='
Write-Output "Steam build ID: $build"
Write-Output "Game EXE version: $($manifest.game_exe_file_version)"
Write-Output "Verified backup files: $($records.Count)"
Write-Output ('Verified backup GiB: {0:N3}' -f ($total/1GB))
Write-Output "Historical scanner hashes match: $baselineOK"
Write-Output '===== MOD INVENTORY (REVIEW BEFORE SHARING) ====='
foreach ($entry in $inventory | Where-Object { $_.parent -notin '.', 'bin\x64' }) {
    Write-Output "$($entry.parent) | $($entry.name)"
}
Write-Output '===== TOP-LEVEL FILES FOR MANUAL MOD REVIEW ====='
foreach ($entry in $inventory | Where-Object { $_.parent -in '.', 'bin\x64' }) {
    Write-Output "$($entry.parent) | $($entry.name)"
}
Write-Output 'BACKUP VERIFIED. Manifest is private. No game files changed.'
Write-Output 'Do not switch Steam branch until inventory review and rollback route are confirmed.'
