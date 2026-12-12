# Build, package, install and validate

## Recovery before build
Run scripts/scanner/Inventory.ps1 locally and review output before sharing. Inventory is not backup: retain local repositories, including uncommitted and ignored files, downloaded archives and game backups. No blanket git add, reset, clean, stash, force push or upstream merge until reviewed. Inspect git diff, staged diff, untracked paths, submodule status and submodule changes. A Git bundle alone does not preserve dirty/untracked files.

## Build
Known historical environment: Windows, VS2022 Community, MSVC Rust 1.93.0, CMake, recursive submodules. The original Finalize-Scanner.ps1 in the 1.4.7 cleanup package confirms this historical command, run from the repository's rust directory:

```powershell
cargo xtask build --config Release --plugin-only --build-dir 'build\scanner-vs2022' --vs-instance '<absolute VS2022 Community installation directory>'
```

The script locates the resulting DLL relative to the repository root at `build/scanner-vs2022/bin/red4ext/plugins/cyberpunkvrport/Release/cyberpunkvrport.dll`, and installs it at `cyberpunkvrport/cyberpunkvrport.dll` relative to the game root. The historical cleanup script is evidence, not a safe installer to rerun; it applies a non-idempotent rollback patch to the already modified 1.4.14 tree. Do not repeat it. This recovers the command and output path, not independent proof of reproducibility. Verify toolchain, build dependency state and package integration on an isolated checkout. Upstream CONTRIBUTING.md describes upstream build/test entry points; verify against pinned revision. Record the upstream commit, local commit, submodule SHAs, compiler/CMake/Rust versions, flags, build log and SHA256 of package/DLL. Do not claim byte-identical reproduction unless tested.

## Install
Stage in a separate directory, inspect manifest, close game and back up exact files to be replaced. Confirm target game/port/mod framework versions; verify expected source and destination paths and hashes. Install matched DLL/Lua/Redscript components together. Preserve non-scanner config and user saves. Prefer a scoped merge of scanner settings. Verify resulting file hashes. Do not install historical test packages over working build.

## Test gates
1. Static: inspect diffs, native registration and Lua/Redscript compatibility; run existing relevant upstream tests, document exact commands and results.
2. Build: compile Release, record artifact identity and errors.
3. Desktop: game starts and scripts compile; examine fresh port and CET logs for missing natives, runtime errors, framework compatibility. Distinguish desktop success from VR validation.
4. VR (batch one session): verify SteamVR/headset 90 Hz and port locks 90 without FG, 45 with FG once pacing ready; TV and NPC selection using eye/controller as appropriate; reticle alignment, scan indicators, target retention, movement/head-roll parallax, ordinary menus and interactions, scanner open/close cleanup. Compare TV/NPC panel placement. Record results separately, with exact installed hashes. Preserve normal gameplay and check existing mod compatibility without replacing saves.
5. Rollback: close game, restore backed-up files and scoped config, verify hashes and startup.

Never use an old capture/log as proof of new changes. Do not publish proprietary game files, unrelated mods or full local configs/logs. Publish source and reviewed redistributable packages only.

## Recovery automation
Use scripts/scanner/Backup-KnownGood.ps1 to copy and verify the three exact installed components into a private backup directory and ZIP. The package is an overlay for the matching existing game/framework installation, not a standalone mod. Keep an independent copy. Do not publish the binary without checking embedded debug paths, linked dependency licenses and redistribution obligations; the upstream MIT license does not resolve every dependency's terms.

Use scripts/scanner/Build-Isolated.ps1 with a new checkout directory. It defaults to the exact recovered source commit, VS2022 Community and historical Rust 1.93.0 MSVC, initializes recursive submodules, runs the original xtask build and reports the DLL hash. Scripts are reviewed but not yet executed on Windows. A differing hash is not by itself proof of behavioral mismatch. Record build output and then run desktop/VR test gates before deployment. No automatic deployment.
