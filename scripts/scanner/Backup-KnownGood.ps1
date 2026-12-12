# Preserve the exact known-good scanner components; no game writes or network uploads.
param(
    [Parameter(Mandatory=$true)][string]$Game,
    [Parameter(Mandatory=$true)][string]$Destination
)
$ErrorActionPreference = 'Stop'
if (Get-Process Cyberpunk2077 -ErrorAction SilentlyContinue) { throw 'Close Cyberpunk first.' }
if (Test-Path -LiteralPath $Destination) { throw 'Choose a new destination directory.' }
$gameRoot = (Resolve-Path -LiteralPath $Game).Path.TrimEnd('\')
$dest = [IO.Path]::GetFullPath($Destination).TrimEnd('\')
if ($dest -eq $gameRoot -or $dest.StartsWith($gameRoot + '\',[StringComparison]::OrdinalIgnoreCase)) { throw 'Destination must be outside the game.' }
$files = @(
    @{ path='cyberpunkvrport/cyberpunkvrport.dll'; sha256='E6DDBA6249F82B8322021E4A911AC4A24F5CDF44D803193D590CD65B2DFDE224' },
    @{ path='bin/x64/plugins/cyber_engine_tweaks/mods/VRInteractionPointer/init.lua'; sha256='F8591F69307FDB20DFBEDE1F33919F6F394B8EA80142CB17883AB4CE0254911E' },
    @{ path='r6/scripts/VRInteractionPointer/Settings.reds'; sha256='4CE52A106B959DA9ACFC0B2C6B954D83BF03EDC3A29BBF45C8840A8275CA7406' }
)
foreach ($f in $files) {
    $source = Join-Path $gameRoot $f.path
    if ((Get-FileHash -LiteralPath $source -Algorithm SHA256).Hash -ne $f.sha256) { throw "Baseline mismatch: $($f.path)" }
}
New-Item -ItemType Directory -Path $dest | Out-Null
foreach ($f in $files) {
    $target = Join-Path $dest $f.path
    New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
    Copy-Item -LiteralPath (Join-Path $gameRoot $f.path) -Destination $target
    if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $f.sha256) { throw "Backup mismatch: $($f.path)" }
    Write-Output "VERIFIED $($f.path) $($f.sha256)"
}
$manifest = [ordered]@{
    schema_version=1; status='known_good_installed_components_private_backup'
    game_version='2.5'; port_version='0.2.8.5'; scanner_version='1.4.7-cleanup'
    recovered_source_commit='29f68323fe9a2a825a1670dbbd8ae021797d59b3'
    source_to_binary_reproduction_verified=$false
    files=$files
}
$manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $dest 'manifest.json') -Encoding UTF8
$zip = $dest + '.zip'
if (Test-Path -LiteralPath $zip) { throw 'Backup ZIP already exists; directory copy is intact.' }
Compress-Archive -Path (Join-Path $dest '*') -DestinationPath $zip -CompressionLevel Optimal
Add-Type -AssemblyName System.IO.Compression.FileSystem
$z = [IO.Compression.ZipFile]::OpenRead($zip)
try {
    foreach ($f in $files) {
        $entry = @($z.Entries | Where-Object { $_.FullName.Replace('\','/') -eq $f.path })
        if ($entry.Count -ne 1) { throw "Missing or duplicate ZIP entry: $($f.path)" }
        $stream = $entry[0].Open()
        try { $hash = (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash }
        finally { $stream.Dispose() }
        if ($hash -ne $f.sha256) { throw "ZIP member mismatch: $($f.path)" }
    }
} finally { $z.Dispose() }
Write-Output "ZIP SHA256: $((Get-FileHash -LiteralPath $zip).Hash)"
Write-Output "Verified private backup: $zip"
Write-Output 'Copy the ZIP to independent storage. Do not publish until binary redistribution and embedded paths are reviewed.'
