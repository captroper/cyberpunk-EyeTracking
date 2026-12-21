# Build the RB-lock experiment in a fresh Git worktree. No game writes or deployment.
[CmdletBinding()]
param(
    [Parameter(Mandatory=$true)][string]$Repository,
    [Parameter(Mandatory=$true)][string]$Game,
    [Parameter(Mandatory=$true)][string]$StageCBackup,
    [Parameter(Mandatory=$true)][string]$VsInstance,
    [string]$Destination = (Join-Path $env:USERPROFILE ('cvr-rbLock-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))),
    [ValidateSet('Visual Studio 17 2022','Visual Studio 18 2026')]
    [string]$Generator = 'Visual Studio 17 2022'
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$Baseline = 'de3cf9575d6a570f0f253eb238f5830d9493635f'
$Revision = 'd65e4a4c705141caa139113f5202520367b1fa13'
$Branch = 'scanner/rb-lock-0.3.1.5'
$Url = 'https://github.com/captroper/cyberpunk-EyeTracking.git'
$DllRel = 'build\rb-lock-release\bin\red4ext\plugins\cyberpunkvrport\Release\cyberpunkvrport.dll'
$Dll = 'cyberpunkvrport\cyberpunkvrport.dll'
$Lua = 'bin\x64\plugins\cyber_engine_tweaks\mods\VRInteractionPointer\init.lua'
$Settings = 'r6\scripts\VRInteractionPointer\Settings.reds'
$Loader = 'bin\x64\XINPUT9_1_0.dll'
$Paths = @($Dll,$Lua,$Settings)

function Full([string]$Path) { [IO.Path]::GetFullPath($Path).TrimEnd('\') }
function Within([string]$Child,[string]$Parent) {
    $Child.Equals($Parent,[StringComparison]::OrdinalIgnoreCase) -or
    $Child.StartsWith($Parent + '\',[StringComparison]::OrdinalIgnoreCase)
}
function Run([string]$Program,[string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program failed with exit $LASTEXITCODE" }
}
function Hash([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash }
function Assert-Hash([string]$Path,[string]$Expected) {
    if ($Expected -notmatch '^[0-9A-Fa-f]{64}$' -or (Hash $Path) -ne $Expected) { throw "SHA256 mismatch: $Path" }
}
function Verify-Source([string]$Repo,[string]$Expected) {
    $head = (& git -C $Repo rev-parse HEAD)
    if ($LASTEXITCODE -ne 0 -or $head -ne $Expected) { throw 'Unexpected Git revision.' }
    $dirty = (& git -C $Repo status --porcelain --untracked-files=no)
    if ($LASTEXITCODE -ne 0 -or $dirty) { throw "Tracked source changes: $dirty" }
}
$Repository = Full $Repository
$Game = Full $Game
$Destination = Full $Destination
$StageCBackup = Full $StageCBackup
if (Get-Process -Name Cyberpunk2077 -ErrorAction SilentlyContinue) { throw 'Close Cyberpunk before building.' }
if (!(Test-Path -LiteralPath $VsInstance -PathType Container)) { throw 'Visual Studio instance not found.' }
if (Test-Path -LiteralPath $Destination) { throw 'Use a new destination; no existing build will be overwritten.' }
if ((Within $Destination $Game) -or (Within $Game $Destination) -or
    (Within $Destination $Repository) -or (Within $Repository $Destination) -or
    (Within $Destination $StageCBackup) -or (Within $StageCBackup $Destination)) {
    throw 'Build, baseline repository, backup and game locations must be separate.'
}
$origin = (& git -C $Repository remote get-url origin)
if ($LASTEXITCODE -ne 0 -or $origin -ne $Url) { throw 'Expected the existing Stage C Git checkout with its original remote.' }
Verify-Source $Repository $Baseline

# The selective Stage C backup contains the installed candidate and stock loader
# identities from the successful installation. Read it locally; do not upload it.
$record = Get-Content -LiteralPath (Join-Path $StageCBackup 'rollback.json') -Raw | ConvertFrom-Json
if ($record.Schema -ne 1 -or $record.Candidate -ne $Baseline -or $record.Game -ne $Game) {
    throw 'Expected the original verified Stage C install manifest for this game.'
}
$old = @{}
if (@($record.Files).Count -ne $Paths.Count) { throw 'Invalid Stage C baseline manifest.' }
foreach ($rel in $Paths) {
    $row = @($record.Files | Where-Object { $_.Path -ceq $rel })
    if ($row.Count -ne 1) { throw "Invalid Stage C baseline entry: $rel" }
    $old[$rel] = $row[0].CandidateSha256
}
$old[$Loader] = $record.StockLoaderSha256
function Verify-Installed {
    foreach ($rel in @($Paths + $Loader)) { Assert-Hash (Join-Path $Game $rel) $old[$rel] }
}
Verify-Installed
New-Item -ItemType Directory -Path $Destination | Out-Null
$Worktree = Join-Path $Destination 'candidate'
$Overlay = Join-Path $Destination 'scanner-overlay'
$oldRust = $env:RUSTUP_TOOLCHAIN
$oldGenerator = $env:CVR_CMAKE_GENERATOR
Start-Transcript -LiteralPath (Join-Path $Destination 'rb-lock-build.log') | Out-Null
try {
    $env:RUSTUP_TOOLCHAIN = '1.93.0-x86_64-pc-windows-msvc'
    $env:CVR_CMAKE_GENERATOR = $Generator
    Run git @('-C',$Repository,'fetch','--no-tags','origin',"refs/heads/$Branch")
    Run git @('-C',$Repository,'merge-base','--is-ancestor',$Baseline,$Revision)
    Run git @('-C',$Repository,'worktree','add','--detach',$Worktree,$Revision)
    Run git @('-C',$Worktree,'submodule','update','--init','--recursive')
    Verify-Source $Worktree $Revision
    Push-Location (Join-Path $Worktree 'rust')
    try {
        Run rustc @('--version','--verbose')
        Run cargo @('--version')
        Run cargo @('test','-p','cvr-input','scanner_lock::tests')
        Run cargo @('xtask','build','--config','Release','--plugin-only','--build-dir','build\rb-lock-release','--vs-instance',$VsInstance)
    } finally { Pop-Location }
    Verify-Source $Worktree $Revision
    Verify-Source $Repository $Baseline
    Verify-Installed
    $sources = @(
        @{ Source = (Join-Path $Worktree $DllRel); Relative = $Dll },
        @{ Source = (Join-Path $Worktree 'mods\cet\VRInteractionPointer\init.lua'); Relative = $Lua },
        @{ Source = (Join-Path $Worktree 'mods\redscript\VRInteractionPointer\Settings.reds'); Relative = $Settings }
    )
    $manifest = @()
    foreach ($item in $sources) {
        $out = Join-Path $Overlay $item.Relative
        New-Item -ItemType Directory -Path (Split-Path -Parent $out) -Force | Out-Null
        Copy-Item -LiteralPath $item.Source -Destination $out
        $sha = Hash $out
        Assert-Hash $item.Source $sha
        $manifest += [PSCustomObject]@{ Path=$item.Relative; Length=(Get-Item -LiteralPath $out).Length; SHA256=$sha }
    }
    $manifest | Export-Csv -LiteralPath (Join-Path $Destination 'scanner-overlay-manifest.csv') -NoTypeInformation
    Verify-Installed
    Write-Host '===== RB LOCK BUILD SUMMARY ====='
    Write-Host "Stage C baseline: $Baseline"
    Write-Host "RB candidate: $Revision"
    Write-Host "Candidate overlay: $Overlay"
    foreach ($file in $manifest) { Write-Host "$($file.Path) | $($file.Length) | $($file.SHA256)" }
    Write-Host 'PASS: native route tests, Release build, staged hashes, and installed Stage C files/loader unchanged.'
    Write-Host 'STOP HERE. No game files, Vortex, saves, or config changed; no live testing performed.'
} finally {
    $env:RUSTUP_TOOLCHAIN = $oldRust
    $env:CVR_CMAKE_GENERATOR = $oldGenerator
    Stop-Transcript | Out-Null
}
