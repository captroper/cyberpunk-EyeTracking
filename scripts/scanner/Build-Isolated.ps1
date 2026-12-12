# Isolated native build; never deploys to the game.
param(
    [Parameter(Mandatory=$true)][string]$Repository,
    [string]$Revision = '29f68323fe9a2a825a1670dbbd8ae021797d59b3',
    [string]$VsInstance = 'C:\Program Files\Microsoft Visual Studio\2022\Community',
    [string]$RustToolchain = '1.93.0-x86_64-pc-windows-msvc'
)
$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $Repository) { throw 'Use a new checkout directory.' }
if (!(Test-Path -LiteralPath $VsInstance -PathType Container)) { throw 'Visual Studio instance not found.' }
function Run([string]$Program,[string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program failed with exit $LASTEXITCODE" }
}
Run git @('clone','--branch','scanner/stable','--single-branch','https://github.com/captroper/cyberpunk-EyeTracking.git',$Repository)
Run git @('-C',$Repository,'checkout','--detach',$Revision)
Run git @('-C',$Repository,'submodule','update','--init','--recursive')
Run git @('-C',$Repository,'submodule','status','--recursive')
$envBefore = $env:RUSTUP_TOOLCHAIN
$env:RUSTUP_TOOLCHAIN = $RustToolchain
Push-Location (Join-Path $Repository 'rust')
try {
    Run rustc @('--version','--verbose')
    Run cargo @('--version')
    Run cmake @('--version')
    Run cargo @('xtask','build','--config','Release','--plugin-only','--build-dir','build\scanner-vs2022','--vs-instance',$VsInstance)
} finally {
    Pop-Location
    $env:RUSTUP_TOOLCHAIN = $envBefore
}
$dll = Join-Path $Repository 'build/scanner-vs2022/bin/red4ext/plugins/cyberpunkvrport/Release/cyberpunkvrport.dll'
$hash = (Get-FileHash -LiteralPath $dll -Algorithm SHA256).Hash
Write-Output "SOURCE: $Revision"
Write-Output "DLL: $dll"
Write-Output "SHA256: $hash"
Write-Output "Matches historical DLL: $($hash -eq 'E6DDBA6249F82B8322021E4A911AC4A24F5CDF44D803193D590CD65B2DFDE224')"
Write-Output 'Build only; no installation or live validation performed.'
