# Build, package, install and validate

## Recovery before build
Run scripts/scanner/Inventory.ps1 locally and review output before sharing. Inventory is not backup: retain local repositories, including uncommitted and ignored files, downloaded archives and game backups. No blanket git add, reset, clean, stash, force push or upstream merge until reviewed. Inspect git diff, staged diff, untracked paths, submodule status and submodule changes. A Git bundle alone does not preserve dirty/untracked files.

## Build
Known historical environment: Windows, VS2022 Community, MSVC Rust 1.93.0, CMake, recursive submodules. A previous build used build/scanner-vs2022 and Release target cyberpunkvrport_stereo. Exact generator flags, toolchain invocation and artifact path must be recovered from the local build cache and scripts, not guessed. Upstream CONTRIBUTING.md describes upstream build/test entry points; verify against pinned revision. Record the upstream commit, local commit, submodule SHAs, compiler/CMake/Rust versions, flags, build log and SHA256 of package/DLL. Do not claim byte-identical reproduction unless tested.

## Install
Stage in a separate directory, inspect manifest, close game and back up exact files to be replaced. Confirm target game/port/mod framework versions; verify expected source and destination paths and hashes. Install matched DLL/Lua/Redscript components together. Preserve non-scanner config and user saves. Prefer a scoped merge of scanner settings. Verify resulting file hashes. Do not install historical test packages over working build.

## Test gates
1. Static: inspect diffs, native registration and Lua/Redscript compatibility; run existing relevant upstream tests, document exact commands and results.
2. Build: compile Release, record artifact identity and errors.
3. Desktop: game starts and scripts compile; examine fresh port and CET logs for missing natives, runtime errors, framework compatibility. Distinguish desktop success from VR validation.
4. VR (batch one session): verify SteamVR/headset 90 Hz and port locks 90 without FG, 45 with FG once pacing ready; TV and NPC selection using eye/controller as appropriate; reticle alignment, scan indicators, target retention, movement/head-roll parallax, ordinary menus and interactions, scanner open/close cleanup. Compare TV/NPC panel placement. Record results separately, with exact installed hashes. Preserve normal gameplay and check existing mod compatibility without replacing saves.
5. Rollback: close game, restore backed-up files and scoped config, verify hashes and startup.

Never use an old capture/log as proof of new changes. Do not publish proprietary game files, unrelated mods or full local configs/logs. Publish source and reviewed redistributable packages only.
