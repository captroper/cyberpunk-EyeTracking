# Controlled DLL-only comparison. Never starts the game or replaces the scripts.
param(
    [Parameter(Mandatory=$true)][string]$Game,
    [Parameter(Mandatory=$true)][string]$BackupDirectory,
    [Parameter(Mandatory=$true)][ValidateSet('Test','Restore')][string]$Action,
    [string]$CandidateDll
)
$ErrorActionPreference = 'Stop'
if (Get-Process Cyberpunk2077 -ErrorAction SilentlyContinue) { throw 'Close Cyberpunk before swapping the DLL.' }
$old='E6DDBA6249F82B8322021E4A911AC4A24F5CDF44D803193D590CD65B2DFDE224'
$new='FA0725C589EE01107E4A26D4BC1A6EF20C40A766432F24D71BF671A0E2A4C864'
$files=@(
    @{ path='cyberpunkvrport/cyberpunkvrport.dll'; hash=$old },
    @{ path='bin/x64/plugins/cyber_engine_tweaks/mods/VRInteractionPointer/init.lua'; hash='F8591F69307FDB20DFBEDE1F33919F6F394B8EA80142CB17883AB4CE0254911E' },
    @{ path='r6/scripts/VRInteractionPointer/Settings.reds'; hash='4CE52A106B959DA9ACFC0B2C6B954D83BF03EDC3A29BBF45C8840A8275CA7406' }
)
function AssertHash([string]$Path,[string]$Expected) {
    if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ne $Expected) { throw "Unexpected hash: $Path" }
}
$gameRoot=(Resolve-Path -LiteralPath $Game).Path
$backupRoot=(Resolve-Path -LiteralPath $BackupDirectory).Path.TrimEnd('\')
$target=Join-Path $gameRoot $files[0].path
foreach ($f in $files) { AssertHash (Join-Path $backupRoot $f.path) $f.hash }
if ($Action -eq 'Test') {
    # Verify the independent ZIP member bytes as well, before the first swap.
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $z=[IO.Compression.ZipFile]::OpenRead($backupRoot+'.zip')
    try {
        foreach ($f in $files) {
            $e=@($z.Entries | Where-Object { $_.FullName.Replace('\','/') -eq $f.path })
            if ($e.Count -ne 1) { throw "Missing or duplicate ZIP entry: $($f.path)" }
            $stream=$e[0].Open()
            try { $hash=(Get-FileHash -InputStream $stream -Algorithm SHA256).Hash }
            finally { $stream.Dispose() }
            if ($hash -ne $f.hash) { throw "Backup ZIP hash mismatch: $($f.path)" }
        }
    } finally { $z.Dispose() }
    foreach ($f in $files) { AssertHash (Join-Path $gameRoot $f.path) $f.hash }
    if (!$CandidateDll) { throw 'CandidateDll is required for Test.' }
    $source=$CandidateDll; $expected=$new; $current=$old
} else {
    # Restoration remains possible even if scripts or the ZIP changed during testing.
    $source=Join-Path $backupRoot $files[0].path
    $expected=$old; $current=$new
}
AssertHash $target $current
AssertHash $source $expected
$id=[Guid]::NewGuid().ToString('N')
$temp=$target+'.'+$id+'.tmp'
$receipt=$target+'.'+$id+'.previous'
try {
    Copy-Item -LiteralPath $source -Destination $temp
    AssertHash $temp $expected
    if (Get-Process Cyberpunk2077 -ErrorAction SilentlyContinue) { throw 'Game started during staging; aborting.' }
    AssertHash $target $current
    [IO.File]::Replace($temp,$target,$receipt)
    AssertHash $target $expected
    AssertHash $receipt $current
    Remove-Item -LiteralPath $receipt
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp }
}
Write-Output "ACTION: $Action"
Write-Output "INSTALLED DLL SHA256: $expected"
Write-Output 'Known-good directory hashes verified. No other game component was replaced.'
