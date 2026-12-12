# Stage recovered source in independent local repositories. No push or game changes.
param(
    [string]$Root = $env:USERPROFILE,
    [Parameter(Mandatory=$true)][string]$Game,
    [Parameter(Mandatory=$true)][string]$Destination,
    [Parameter(Mandatory=$true)][string]$AuthorName,
    [Parameter(Mandatory=$true)][string]$AuthorEmail,
    [switch]$Resume
)
$ErrorActionPreference = 'Stop'
$fork = 'https://github.com/captroper/cyberpunk-EyeTracking.git'
if ((Test-Path -LiteralPath $Destination) -and !$Resume) { throw "Destination must be a new directory unless -Resume is specified." }
if ($Resume -and !(Test-Path -LiteralPath $Destination -PathType Container)) { throw "Resume directory not found." }
if (Get-Process Cyberpunk2077 -ErrorAction SilentlyContinue) { throw "Close the game before snapshotting." }
function G([string[]]$Command) {
    & git --no-pager @Command
    if ($LASTEXITCODE -ne 0) { throw "Git failed: $($Command -join ' ')" }
}
$common = @(
    'rust/crates/cvr-ffi/src/hud_natives.rs',
    'rust/crates/cvr-ffi/src/mechanics.rs',
    'rust/crates/cvr-ffi/src/mechanics/hud_panel.rs',
    'rust/crates/cvr-ffi/src/mechanics/scanner_hud.rs',
    'rust/crates/cvr-ffi/src/natives.rs',
    'rust/crates/cvr-gpu/src/hud_panel.rs',
    'rust/crates/cvr-render/src/hud_frame.rs',
    'rust/crates/cvr-rig/src/vrik/reach.rs',
    'rust/crates/cvr-rig/src/vrik/story_attention.rs',
    'rust/crates/cvr-rig/src/vrik/weapon_aim.rs',
    'rust/crates/cvr-xr/src/eye_gaze.rs',
    'rust/crates/xtask/src/release.rs',
    'rust/crates/cvr-ffi/src/mechanics/eye_pointer.rs'
)
$extra = @(
    'rust/crates/cvr-ffi/src/mechanics/lobby_holo.rs',
    'rust/crates/cvr-ffi/src/mechanics/menu_core.rs',
    'rust/crates/cvr-ffi/src/mechanics/menu_main.rs'
)
$installed = @(
    @{ Source='bin/x64/plugins/cyber_engine_tweaks/mods/VRInteractionPointer/init.lua'; Target='mods/cet/VRInteractionPointer/init.lua'; Hash='F8591F69307FDB20DFBEDE1F33919F6F394B8EA80142CB17883AB4CE0254911E' },
    @{ Source='r6/scripts/VRInteractionPointer/Settings.reds'; Target='mods/redscript/VRInteractionPointer/Settings.reds'; Hash='4CE52A106B959DA9ACFC0B2C6B954D83BF03EDC3A29BBF45C8840A8275CA7406' }
)
$dll = Join-Path $Game 'cyberpunkvrport/cyberpunkvrport.dll'
if ((Get-FileHash -LiteralPath $dll).Hash -ne 'E6DDBA6249F82B8322021E4A911AC4A24F5CDF44D803193D590CD65B2DFDE224') { throw 'Installed DLL differs from baseline.' }
foreach ($f in $installed) {
    if ((Get-FileHash -LiteralPath (Join-Path $Game $f.Source)).Hash -ne $f.Hash) { throw "Installed script differs: $($f.Source)" }
}
$specs = @(
    @{ Name='cyberpunk-vr-scanner-dev'; Base='50d005d9b7ebc5b84e8a1c8892eef413eafcf67f'; Branch='archive/recovered-0.2.8.5'; Files=($common + $extra); IncludeInstalled=$true },
    @{ Name='cyberpunk-vr-scanner-029'; Base='d0b863bac1396244467a9dfdf0a5f15b80a8b8e4'; Branch='archive/recovered-0.2.9'; Files=$common; IncludeInstalled=$false }
)
# Verify every source before creating any snapshot.
foreach ($spec in $specs) {
    $src = Join-Path $Root $spec.Name
    $head = G @('-C',$src,'rev-parse','HEAD')
    if ($head -ne $spec.Base) { throw "Unexpected HEAD: $($spec.Name)" }
    $actual = @(G @('-C',$src,'diff','--name-only','HEAD','--')) + @(G @('-C',$src,'ls-files','--others','--exclude-standard'))
    if (Compare-Object @($spec.Files | Sort-Object -Unique) @($actual | Sort-Object -Unique)) { throw "Source file set changed: $($spec.Name). Review before importing." }
    foreach ($rel in $spec.Files) {
        if (!(Test-Path -LiteralPath (Join-Path $src $rel) -PathType Leaf)) { throw "Missing source: $rel" }
    }
    $sub = @(G @('-C',$src,'submodule','status','--recursive'))
    if ($sub | Where-Object { $_ -match '^[-+U]' }) { throw "Uninitialized or changed submodule: $($spec.Name)" }
}
if (!$Resume) { New-Item -ItemType Directory -Path $Destination | Out-Null }
foreach ($spec in $specs) {
    $src = Join-Path $Root $spec.Name
    $dst = Join-Path $Destination $spec.Name
    $expected = @($spec.Files)
    if ($spec.IncludeInstalled) { $expected += @($installed | ForEach-Object { $_.Target }) }
    if (Test-Path -LiteralPath $dst) {
        if (!$Resume) { throw "Unexpected destination: $dst" }
        if ((G @('-C',$dst,'branch','--show-current')) -ne $spec.Branch) { throw 'Unexpected recovery branch.' }
        if ((G @('-C',$dst,'remote','get-url','origin')) -ne $fork) { throw 'Unexpected recovery remote.' }
        $head = G @('-C',$dst,'rev-parse','HEAD')
        if ($head -eq $spec.Base) {
            $staged = @(G @('-C',$dst,'diff','--cached','--name-only'))
            if (Compare-Object @($expected | Sort-Object -Unique) @($staged | Sort-Object -Unique)) { throw 'Unexpected staged recovery file set. Review manually.' }
            if (@(G @('-C',$dst,'diff','--name-only')).Count -or @(G @('-C',$dst,'ls-files','--others','--exclude-standard')).Count) { throw 'Unexpected unstaged recovery changes.' }
            foreach ($rel in $spec.Files) {
                if ((Get-FileHash -LiteralPath (Join-Path $src $rel)).Hash -ne (Get-FileHash -LiteralPath (Join-Path $dst $rel)).Hash) { throw "Resume source mismatch: $rel" }
            }
            if ($spec.IncludeInstalled) { foreach ($item in $installed) { if ((Get-FileHash -LiteralPath (Join-Path $dst $item.Target)).Hash -ne $item.Hash) { throw "Resume installed script mismatch: $($item.Target)" } } }
            G @('-C',$dst,'-c',"user.name=$AuthorName",'-c',"user.email=$AuthorEmail",'commit','-m',"archive: recover local scanner source snapshot ($($spec.Branch))")
        } else {
            if ((G @('-C',$dst,'rev-parse','HEAD^')) -ne $spec.Base) { throw 'Unexpected recovered commit parent.' }
            if (@(G @('-C',$dst,'status','--short','--untracked-files=all')).Count) { throw 'Recovered commit worktree is not clean.' }
            $changed = @(G @('-C',$dst,'diff','--name-only',$spec.Base,'HEAD'))
            if (Compare-Object @($expected | Sort-Object -Unique) @($changed | Sort-Object -Unique)) { throw 'Unexpected recovered commit file set.' }
        }
        Write-Output "===== RESUMED: $($spec.Branch) ====="
        G @('-C',$dst,'rev-parse','HEAD')
        continue
    }
    G @('clone','--no-hardlinks','--no-checkout',$src,$dst)
    G @('-C',$dst,'switch','-c',$spec.Branch,$spec.Base)
    G @('-C',$dst,'remote','set-url','origin',$fork)
    $paths = @()
    foreach ($rel in $spec.Files) {
        $from = Join-Path $src $rel
        $to = Join-Path $dst $rel
        New-Item -ItemType Directory -Force -Path (Split-Path $to) | Out-Null
        Copy-Item -LiteralPath $from -Destination $to
        if ((Get-FileHash -LiteralPath $from).Hash -ne (Get-FileHash -LiteralPath $to).Hash) { throw "Copy mismatch: $rel" }
        $paths += $rel
    }
    if ($spec.IncludeInstalled) {
        foreach ($f in $installed) {
            $to = Join-Path $dst $f.Target
            if (Test-Path -LiteralPath $to) { throw "Unexpected existing package path: $($f.Target)" }
            New-Item -ItemType Directory -Force -Path (Split-Path $to) | Out-Null
            Copy-Item -LiteralPath (Join-Path $Game $f.Source) -Destination $to
            if ((Get-FileHash -LiteralPath $to).Hash -ne $f.Hash) { throw "Copy mismatch: $($f.Target)" }
            $paths += $f.Target
        }
    }
    G (@('-C',$dst,'add','--') + $paths)
    $staged = @(G @('-C',$dst,'diff','--cached','--name-only'))
    if (Compare-Object @($paths | Sort-Object -Unique) @($staged | Sort-Object -Unique)) { throw "Unexpected staged file set: $($spec.Name)" }
    Write-Output "===== STAGED: $($spec.Branch) ====="
    G @('-C',$dst,'diff','--cached','--stat')
    # Local commits only; no GitHub network write.
    G @('-C',$dst,'-c',"user.name=$AuthorName",'-c',"user.email=$AuthorEmail",'commit','-m',"archive: recover local scanner source snapshot ($($spec.Branch))")
    G @('-C',$dst,'rev-parse','HEAD')
    G @('-C',$dst,'status','--short')
}
foreach ($spec in $specs) {
    $dst = Join-Path $Destination $spec.Name
    $patch = Join-Path $Destination ($spec.Name + '.patch')
    G @('-C',$dst,'diff','--binary',"--output=$patch",$spec.Base,'HEAD')
    Write-Output "Review patch: $patch"
    G @('-C',$dst,'diff','--stat',$spec.Base,'HEAD')
}
Write-Output "Snapshots staged and committed locally at $Destination. No push performed. Review both commits before publishing."
