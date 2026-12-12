# Read-only inventory. Review output for sensitive filenames before sharing.
param(
    [string]$Game = 'F:\SteamLibrary\steamapps\common\Cyberpunk 2077',
    [string]$Backup = 'F:\VRScanner-GameBackups',
    [string]$Root = $env:USERPROFILE
)
$ErrorActionPreference = 'Stop'
$repos = @('cyberpunk-vr-port','cyberpunk-vr-scanner-dev','cyberpunk-vr-scanner-029')
function GitInfo([string]$Repo, [string[]]$Arguments) {
    & git --no-pager -C $Repo @Arguments
    if ($LASTEXITCODE -ne 0) { Write-Warning "Git exit code: $LASTEXITCODE" }
}
foreach ($name in $repos) {
    $repo = Join-Path $Root $name
    if (!(Test-Path (Join-Path $repo '.git'))) { Write-Warning "Missing $name"; continue }
    Write-Output "===== $name ====="
    GitInfo $repo @('rev-parse','HEAD')
    GitInfo $repo @('describe','--tags','--always','--dirty')
    GitInfo $repo @('branch','-avv','--no-abbrev')
    GitInfo $repo @('status','--short','--untracked-files=all')
    GitInfo $repo @('diff','--stat')
    GitInfo $repo @('diff','--cached','--stat')
    GitInfo $repo @('submodule','status','--recursive')
    GitInfo $repo @('log','-8','--oneline','--decorate')
    Write-Output 'Remote names (URLs intentionally omitted):'
    GitInfo $repo @('remote')
    Write-Output 'Build caches (selected non-path fields):'
    Get-ChildItem $repo -Directory -Filter 'build*' | ForEach-Object {
        Get-ChildItem $_.FullName -Recurse -File -Filter CMakeCache.txt -ErrorAction SilentlyContinue | ForEach-Object {
            Write-Output $_.FullName.Substring($repo.Length)
            Select-String -Path $_.FullName -Pattern '^CMAKE_(GENERATOR|BUILD_TYPE|GENERATOR_PLATFORM):|^CVR_.*:BOOL=' | ForEach-Object { $_.Line }
        }
    }
}
Write-Output '===== INSTALLED COMPONENT HASHES ====='
foreach ($rel in @('cyberpunkvrport\cyberpunkvrport.dll','bin\x64\plugins\cyber_engine_tweaks\mods\VRInteractionPointer\init.lua','r6\scripts\VRInteractionPointer\Settings.reds')) {
    $p = Join-Path $Game $rel
    if (Test-Path $p) { Write-Output "$rel | $((Get-FileHash $p).Hash) | $((Get-Item $p).Length) bytes" }
}
Write-Output '===== INSTALLED SCANNER SETTINGS ====='
$ini = Join-Path $Game 'red4ext\plugins\mod_settings\user.ini'
if (Test-Path $ini) {
    $match = [regex]::Match([IO.File]::ReadAllText($ini),'(?ms)^\[VRInteractionPointerSettings\][ \t]*\r?\n.*?(?=^\[|\z)')
    if ($match.Success) { Write-Output $match.Value }
}
Write-Output '===== PORT PACING SETTINGS ====='
$ini = Join-Path $Game 'cyberpunkvrport\config\vrport.ini'
if (Test-Path $ini) {
    Select-String -Path $ini -Pattern '^xr_(framegen|framegen_pace|framegen_backend|framegen_cadence_lock|fps_cap)\s*=' | ForEach-Object { $_.Line }
}
Write-Output '===== DOWNLOADED ARCHIVES / PATCHES ====='
Get-ChildItem (Join-Path $Root 'Downloads') -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'scanner|cyberpunk|VRInteraction|vrport' -and $_.Extension -in '.zip','.patch','.dll' } | ForEach-Object {
    Write-Output "$($_.Name) | $($_.Length) bytes | $((Get-FileHash $_.FullName).Hash)"
}
Write-Output '===== BACKUP DLLS ====='
if (Test-Path $Backup) {
    Get-ChildItem $Backup -Recurse -File -Filter 'cyberpunkvrport*.dll' | ForEach-Object {
        Write-Output "$($_.FullName.Substring($Backup.Length)) | $($_.Length) bytes | $((Get-FileHash $_.FullName).Hash)"
    }
}
Write-Output '===== COMPLETE ====='
