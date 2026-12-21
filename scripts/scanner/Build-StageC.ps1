# Stage C build/verification only. Never deploys to the game or writes its files.
[CmdletBinding()]
param(
    [string]$Destination = (Join-Path $env:USERPROFILE ('cvr-stageC-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))),
    [Parameter(Mandatory=$true)][string]$Game,
    [Parameter(Mandatory=$true)][string]$VsInstance,
    [ValidateSet('Visual Studio 17 2022','Visual Studio 18 2026')]
    [string]$Generator = 'Visual Studio 17 2022'
)
$ErrorActionPreference = 'Stop'
$Upstream = '6f55ff22e11f22ce450e43591b39360f1de39443'
$StockBuild = 'cf0c1f8fa9dcb00cd9bb967e64f8b7c8e4c92d9b'
$Candidate = 'de3cf9575d6a570f0f253eb238f5830d9493635f'
$Branch = 'scanner/migration-0.3.1.5'
$Url = 'https://github.com/captroper/cyberpunk-EyeTracking.git'
$Rust = '1.93.0-x86_64-pc-windows-msvc'
$BuildDir = 'build\stage-c-release'
$DllRel = 'build\stage-c-release\bin\red4ext\plugins\cyberpunkvrport\Release\cyberpunkvrport.dll'
$InstalledDll = Join-Path $Game 'cyberpunkvrport\cyberpunkvrport.dll'
$InstalledLoader = Join-Path $Game 'bin\x64\XINPUT9_1_0.dll'
if (Test-Path -LiteralPath $Destination) { throw 'Use a new destination; no existing build will be overwritten.' }
if (!(Test-Path -LiteralPath $VsInstance -PathType Container)) { throw "Visual Studio instance not found: $VsInstance" }
foreach ($p in @($InstalledDll,$InstalledLoader)) {
    if (!(Test-Path -LiteralPath $p -PathType Leaf)) { throw "Stock VR file missing: $p" }
}
$Destination = [IO.Path]::GetFullPath($Destination)
$GameFull = [IO.Path]::GetFullPath($Game).TrimEnd('\')
if ($Destination.Equals($GameFull,[StringComparison]::OrdinalIgnoreCase) -or
    $Destination.StartsWith($GameFull + '\',[StringComparison]::OrdinalIgnoreCase)) {
    throw 'Build outside the game directory.'
}
function Run([string]$Program,[string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program failed with exit $LASTEXITCODE" }
}
function Verify-Head([string]$Repo,[string]$Expected) {
    $head = (& git -C $Repo rev-parse HEAD)
    if ($LASTEXITCODE -ne 0 -or $head -ne $Expected) { throw "Unexpected HEAD in $Repo" }
    $dirty = (& git -C $Repo status --porcelain --untracked-files=no)
    if ($LASTEXITCODE -ne 0 -or $dirty) { throw "Tracked source changes in $Repo : $dirty" }
}
function Prepare([string]$Repo,[string]$Expected) {
    Run git @('-C',$Repo,'submodule','update','--init','--recursive')
    Run git @('-C',$Repo,'submodule','status','--recursive')
    Verify-Head $Repo $Expected
}
function Build-Native([string]$Repo,[string]$Expected) {
    Verify-Head $Repo $Expected
    Push-Location (Join-Path $Repo 'rust')
    try {
        Run rustc @('--version','--verbose')
        Run cargo @('--version')
        Run cmake @('--version')
        Run cargo @('xtask','build','--config','Release','--plugin-only','--build-dir',$BuildDir,'--vs-instance',$VsInstance)
    } finally { Pop-Location }
    Verify-Head $Repo $Expected
    if (!(Test-Path -LiteralPath (Join-Path $Repo $DllRel) -PathType Leaf)) { throw "Expected DLL missing in $Repo" }
}
function Hash([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash }

New-Item -ItemType Directory -Path $Destination | Out-Null
$CandidateRepo = Join-Path $Destination 'candidate'
$StockRepo = Join-Path $Destination 'stock'
$Stage = Join-Path $Destination 'scanner-overlay'
$Log = Join-Path $Destination 'stage-c-build.log'
$oldRust = $env:RUSTUP_TOOLCHAIN
$oldGenerator = $env:CVR_CMAKE_GENERATOR
Start-Transcript -LiteralPath $Log | Out-Null
try {
    $stockInstalledHash = Hash $InstalledDll
    $stockLoaderHash = Hash $InstalledLoader
    $env:RUSTUP_TOOLCHAIN = $Rust
    $env:CVR_CMAKE_GENERATOR = $Generator
    Run git @('clone','--no-checkout','--single-branch','--branch',$Branch,$Url,$CandidateRepo)
    Run git @('-C',$CandidateRepo,'checkout','--detach',$Candidate)
    Run git @('-C',$CandidateRepo,'merge-base','--is-ancestor',$StockBuild,$Candidate)
    Run git @('-C',$CandidateRepo,'merge-base','--is-ancestor',$Upstream,$StockBuild)
    Run git @('-C',$CandidateRepo,'worktree','add','--detach',$StockRepo,$StockBuild)

    Write-Host '===== C1: STOCK 0.3.1.5 RUNTIME SOURCE (BUILD-TOOL OVERRIDE ONLY) ====='
    Prepare $StockRepo $StockBuild
    Build-Native $StockRepo $StockBuild
    $stockBuiltHash = Hash (Join-Path $StockRepo $DllRel)
    Write-Host "STOCK BUILD PASSED: $stockBuiltHash"

    Write-Host '===== C2: SCANNER CANDIDATE TEST AND RELEASE BUILD ====='
    Prepare $CandidateRepo $Candidate
    Push-Location (Join-Path $CandidateRepo 'rust')
    try { Run cargo @('test','-p','cvr-xr','eye_gaze::tests') }
    finally { Pop-Location }
    Build-Native $CandidateRepo $Candidate

    $sources = @(
        @{ Source = (Join-Path $CandidateRepo $DllRel); Relative = 'cyberpunkvrport\cyberpunkvrport.dll' },
        @{ Source = (Join-Path $CandidateRepo 'mods\cet\VRInteractionPointer\init.lua'); Relative = 'bin\x64\plugins\cyber_engine_tweaks\mods\VRInteractionPointer\init.lua' },
        @{ Source = (Join-Path $CandidateRepo 'mods\redscript\VRInteractionPointer\Settings.reds'); Relative = 'r6\scripts\VRInteractionPointer\Settings.reds' }
    )
    $manifest = @()
    foreach ($item in $sources) {
        $out = Join-Path $Stage $item.Relative
        New-Item -ItemType Directory -Path (Split-Path -Parent $out) -Force | Out-Null
        Copy-Item -LiteralPath $item.Source -Destination $out
        $sha = Hash $out
        if ($sha -ne (Hash $item.Source)) { throw 'Staged copy failed hash verification.' }
        $manifest += [PSCustomObject]@{ Path=$item.Relative; Length=(Get-Item -LiteralPath $out).Length; SHA256=$sha }
    }
    if ((Hash $InstalledDll) -ne $stockInstalledHash -or (Hash $InstalledLoader) -ne $stockLoaderHash) {
        throw 'Installed stock VR DLL or loader changed during the build; do not deploy.'
    }
    $manifest | Export-Csv -LiteralPath (Join-Path $Destination 'scanner-overlay-manifest.csv') -NoTypeInformation
    Write-Host '===== STAGE C BUILD SUMMARY ====='
    Write-Host "Upstream: $Upstream"
    Write-Host "Stock build-only revision: $StockBuild"
    Write-Host "Candidate: $Candidate"
    Write-Host "Installed stock DLL SHA256: $stockInstalledHash"
    Write-Host "Installed stock loader SHA256: $stockLoaderHash"
    Write-Host "Stock compiled DLL SHA256: $stockBuiltHash"
    Write-Host "Candidate overlay: $Stage"
    foreach ($file in $manifest) { Write-Host "$($file.Path) | $($file.Length) | $($file.SHA256)" }
    Write-Host 'PASS: tests, both Release builds, three staged file hashes, stock DLL/loader unchanged.'
    Write-Host 'STOP HERE. No installation, Vortex changes, game launch or live validation performed.'
} finally {
    $env:RUSTUP_TOOLCHAIN = $oldRust
    $env:CVR_CMAKE_GENERATOR = $oldGenerator
    Stop-Transcript | Out-Null
}
