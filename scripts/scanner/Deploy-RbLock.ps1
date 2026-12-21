# Install or roll back only the three RB-lock overlay files, preserving working Stage C.
# All machine-specific locations and expected build hashes are supplied locally.
[CmdletBinding()]
param(
    [ValidateSet('Install','Rollback')][string]$Action = 'Install',
    [Parameter(Mandatory=$true)][string]$Game,
    [Parameter(Mandatory=$true)][string]$Backup,
    [string]$Overlay,
    [string]$StageCBackup,
    [string]$ExpectedCandidateDllSha256,
    [string]$ExpectedCandidateLuaSha256,
    [string]$ExpectedCandidateSettingsSha256
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$Baseline = 'de3cf9575d6a570f0f253eb238f5830d9493635f'
$Candidate = 'd65e4a4c705141caa139113f5202520367b1fa13'
$Dll = 'cyberpunkvrport\cyberpunkvrport.dll'
$Lua = 'bin\x64\plugins\cyber_engine_tweaks\mods\VRInteractionPointer\init.lua'
$Settings = 'r6\scripts\VRInteractionPointer\Settings.reds'
$Loader = 'bin\x64\XINPUT9_1_0.dll'
$Paths = @($Dll,$Lua,$Settings)
$Expected = @{}
$Expected[$Dll] = $ExpectedCandidateDllSha256
$Expected[$Lua] = $ExpectedCandidateLuaSha256
$Expected[$Settings] = $ExpectedCandidateSettingsSha256

function Full([string]$Path) { [IO.Path]::GetFullPath($Path).TrimEnd('\') }
function Within([string]$Child,[string]$Parent) {
    $Child.Equals($Parent,[StringComparison]::OrdinalIgnoreCase) -or
    $Child.StartsWith($Parent + '\',[StringComparison]::OrdinalIgnoreCase)
}
function Hash([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}
function Assert-HashString([string]$Value) {
    if ($Value -notmatch '^[0-9A-Fa-f]{64}$') { throw 'A required SHA256 is missing or invalid.' }
}
function State([string]$Path) {
    if (!(Test-Path -LiteralPath $Path)) { return $null }
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Expected regular file, not a directory or symbolic link: $Path"
    }
    Hash $Path
}
function Assert-Hash([string]$Path,[string]$Sha) {
    Assert-HashString $Sha
    if ((State $Path) -ne $Sha) { throw "File missing or SHA256 mismatch: $Path" }
}
function Assert-GameClosed {
    if (Get-Process -Name Cyberpunk2077 -ErrorAction SilentlyContinue) { throw 'Close Cyberpunk 2077 before continuing.' }
}
function Write-Verified([string]$Source,[string]$Target,[string]$Sha) {
    Assert-Hash $Source $Sha
    $parent = Split-Path -Parent $Target
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    $id = [Guid]::NewGuid().ToString('N')
    $tmp = Join-Path $parent ('.scanner-new-' + $id)
    $old = Join-Path $parent ('.scanner-old-' + $id)
    try {
        Copy-Item -LiteralPath $Source -Destination $tmp
        Assert-Hash $tmp $Sha
        # Replace the directory entry rather than writing through a Vortex hardlink.
        if ($null -ne (State $Target)) {
            [IO.File]::Replace($tmp,$Target,$old)
        } else {
            [IO.File]::Move($tmp,$Target)
        }
        Assert-Hash $Target $Sha
    } finally {
        foreach ($scratch in @($tmp,$old)) {
            if (Test-Path -LiteralPath $scratch -PathType Leaf) {
                Remove-Item -LiteralPath $scratch -Force
            }
        }
    }
}
function Verify-Backup($Entries) {
    if (@($Entries).Count -ne $Paths.Count) { throw 'Unexpected backup file count.' }
    foreach ($rel in $Paths) {
        $match = @($Entries | Where-Object { $_.Path -ceq $rel })
        if ($match.Count -ne 1) { throw "Missing or duplicate backup entry: $rel" }
        $entry = $match[0]
        Assert-HashString $entry.CandidateSha256
        if ($entry.Existed -ne $true) { throw "Expected existing Stage C file: $rel" }
        Assert-Hash (Join-Path $Backup ('original\' + $rel)) $entry.OriginalSha256
    }
}
function Restore-Entries($Entries) {
    foreach ($entry in $Entries) {
        $target = Join-Path $Game $entry.Path
        $current = State $target
        if ($entry.Existed -ne $true) { throw "Refusing to restore an unexpected absent-file entry: $($entry.Path)" }
        if ($current -ne $entry.OriginalSha256) {
            Write-Verified (Join-Path $Backup ('original\' + $entry.Path)) $target $entry.OriginalSha256
        }
        if ((State $target) -ne $entry.OriginalSha256) { throw "Rollback verification failed: $target" }
    }
}

$Game = Full $Game
$Backup = Full $Backup
if (!(Test-Path -LiteralPath (Join-Path $Game 'bin\x64\Cyberpunk2077.exe') -PathType Leaf)) { throw 'Game path is invalid.' }
if ((Within $Backup $Game) -or (Within $Game $Backup)) { throw 'Backup must be outside the game tree.' }
Assert-GameClosed
$Manifest = Join-Path $Backup 'rollback.json'

if ($Action -eq 'Rollback') {
    if (!(Test-Path -LiteralPath $Manifest -PathType Leaf)) { throw 'Verified-install rollback manifest not found.' }
    $record = Get-Content -LiteralPath $Manifest -Raw | ConvertFrom-Json
    if ($record.Schema -ne 1 -or $record.Candidate -ne $Candidate -or $record.Baseline -ne $Baseline -or $record.Game -ne $Game) {
        throw 'Rollback manifest is for a different candidate or game location.'
    }
    $entries = @($record.Files)
    Verify-Backup $entries
    Assert-Hash (Join-Path $Game $Loader) $record.StockLoaderSha256
    # Preflight ALL destinations before restoring. Do not clobber later user changes.
    foreach ($entry in $entries) {
        $current = State (Join-Path $Game $entry.Path)
        if ($current -ne $entry.CandidateSha256 -and $current -ne $entry.OriginalSha256) {
            throw "Unexpected current file state; no rollback performed: $($entry.Path)"
        }
    }
    Assert-GameClosed
    Restore-Entries $entries
    Assert-Hash (Join-Path $Game $Loader) $record.StockLoaderSha256
    Write-Host '===== STAGE C ROLLBACK VERIFIED ====='
    Write-Host "Backup retained: $Backup"
    return
}

if ([string]::IsNullOrWhiteSpace($Overlay)) { throw 'Install requires the RB-lock scanner-overlay directory.' }
$Overlay = Full $Overlay
if ((Within $Overlay $Game) -or (Within $Game $Overlay) -or
    (Within $Backup $Overlay) -or (Within $Overlay $Backup)) {
    throw 'Game, overlay and backup trees must not overlap.'
}
if (Test-Path -LiteralPath $Backup) { throw 'Use a new backup directory; existing backups are never overwritten.' }

# Verify the exact previous Stage C install (all three files + stock loader)
# from its private rollback manifest, without copying/restoring its old backups.
if ([string]::IsNullOrWhiteSpace($StageCBackup)) { throw 'Install requires the existing Stage C backup directory.' }
$StageCBackup = Full $StageCBackup
if ((Within $StageCBackup $Game) -or (Within $Game $StageCBackup) -or
    (Within $StageCBackup $Backup) -or (Within $Backup $StageCBackup) -or
    (Within $StageCBackup $Overlay) -or (Within $Overlay $StageCBackup)) {
    throw 'The existing Stage C backup must be separate from the game, overlay and new backup.'
}
$baselineRecord = Get-Content -LiteralPath (Join-Path $StageCBackup 'rollback.json') -Raw | ConvertFrom-Json
if ($baselineRecord.Schema -ne 1 -or $baselineRecord.Candidate -ne $Baseline -or $baselineRecord.Game -ne $Game) {
    throw 'Expected the verified Stage C install manifest for this game.'
}
$baselineFiles = @($baselineRecord.Files)
if ($baselineFiles.Count -ne $Paths.Count) { throw 'Unexpected Stage C manifest file count.' }
$before = @{}
foreach ($rel in $Paths) {
    $row = @($baselineFiles | Where-Object { $_.Path -ceq $rel })
    if ($row.Count -ne 1) { throw "Missing or duplicate Stage C manifest entry: $rel" }
    $before[$rel] = $row[0].CandidateSha256
    Assert-Hash (Join-Path $Game $rel) $before[$rel]
}
$ExpectedStockLoaderSha256 = $baselineRecord.StockLoaderSha256
Assert-Hash (Join-Path $Game $Loader) $ExpectedStockLoaderSha256
$buildManifest = Join-Path (Split-Path -Parent $Overlay) 'scanner-overlay-manifest.csv'
$buildRows = @(Import-Csv -LiteralPath $buildManifest)
if ($buildRows.Count -ne $Paths.Count) { throw 'Unexpected stage manifest file count.' }
$entries = @()
foreach ($rel in $Paths) {
    $row = @($buildRows | Where-Object { $_.Path -ceq $rel })
    if ($row.Count -ne 1 -or $row[0].SHA256 -ne $Expected[$rel]) { throw "Unexpected staged manifest entry: $rel" }
    $source = Join-Path $Overlay $rel
    Assert-Hash $source $Expected[$rel]
    if ((Get-Item -LiteralPath $source).Length -ne [long]$row[0].Length) { throw "Staged size differs: $rel" }
    $prior = State (Join-Path $Game $rel)
    if ($prior -ne $before[$rel]) { throw "Stage C file changed during preflight: $rel" }
    $entries += [PSCustomObject]@{
        Path = $rel
        Existed = ($null -ne $prior)
        OriginalSha256 = $prior
        CandidateSha256 = $Expected[$rel]
    }
}
New-Item -ItemType Directory -Path $Backup | Out-Null
foreach ($entry in $entries) {
    if ($entry.Existed) {
        $dest = Join-Path $Backup ('original\' + $entry.Path)
        Write-Verified (Join-Path $Game $entry.Path) $dest $entry.OriginalSha256
    }
}
Verify-Backup $entries
$record = [PSCustomObject]@{
    Schema = 1
    Candidate = $Candidate
    Baseline = $Baseline
    Game = $Game
    StockLoaderSha256 = $ExpectedStockLoaderSha256
    Files = $entries
}
$record | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $Manifest -Encoding UTF8
$onDisk = Get-Content -LiteralPath $Manifest -Raw | ConvertFrom-Json
Verify-Backup @($onDisk.Files)
Write-Host "BACKUP VERIFIED: $Backup"
# Recheck after the backup in case anything changed during copying.
Assert-GameClosed
Assert-Hash (Join-Path $Game $Loader) $ExpectedStockLoaderSha256
foreach ($entry in $entries) {
    if ((State (Join-Path $Game $entry.Path)) -ne $entry.OriginalSha256) {
        throw "Installed file changed during backup: $($entry.Path)"
    }
}

$attempted = @()
try {
    foreach ($entry in $entries) {
        Assert-GameClosed
        $attempted += $entry
        Write-Verified (Join-Path $Overlay $entry.Path) (Join-Path $Game $entry.Path) $entry.CandidateSha256
    }
    Assert-Hash (Join-Path $Game $Loader) $ExpectedStockLoaderSha256
    foreach ($entry in $entries) { Assert-Hash (Join-Path $Game $entry.Path) $entry.CandidateSha256 }
} catch {
    $failure = $_
    Write-Warning 'Install failed; attempting to restore only the files already attempted.'
    try {
        Assert-GameClosed
        Restore-Entries $attempted
        Write-Warning 'Pre-install files restored and verified.'
    } catch {
        Write-Warning "Automatic restore incomplete. Keep the verified backup: $Backup. Restore error: $_"
    }
    throw $failure
}
Write-Host '===== RB LOCK INSTALL SUMMARY ====='
Write-Host "Candidate: $Candidate"
Write-Host "Stage C backup: $Backup"
foreach ($entry in $entries) {
    Write-Host "$($entry.Path) | $($entry.CandidateSha256) | prior file existed: $($entry.Existed)"
}
Write-Host "Stock loader unchanged: $ExpectedStockLoaderSha256"
Write-Host 'PASS: Stage C backup verified; exactly three RB-lock candidate files installed and verified.'
Write-Host 'No Steam, Vortex, loader, save, or global config changes. Game not launched.'
