# Stage C — 0.3.1.5 scanner source candidate

Status (2026-12-20): WINDOWS BUILD GATE PASSED (USER_REPORTED). Initial game launch and gaze targeting pass (USER_REPORTED); automatic retention also passes (USER_REPORTED); full regression remains pending. Stage B stock VR was USER_REPORTED working with FreeRunner/InkXL enabled.

- Upstream pin: 6f55ff22e11f22ce450e43591b39360f1de39443 (game 2.51 / VR 0.3.1.5).
- Build-only compatibility commit: cf0c1f8fa9dcb00cd9bb967e64f8b7c8e4c92d9b (optional CVR_CMAKE_GENERATOR; upstream VS2026 default unchanged).
- Source candidate: de3cf9575d6a570f0f253eb238f5830d9493635f.
- Native reference: recovered 0.2.9 commit 229d291749f0700a6fa8cf2514950f899f307844.
- Script reference: recovered 1.4.7 cleanup commit 29f68323fe9a2a825a1670dbbd8ae021797d59b3.
- The two source commits affect 15 paths only. Preserve scanner/stable, archive refs and the historical rollback files.

## Reconciliation

Three-way merged the 0.2.9 native delta onto target blobs; resolved HUD controller list conflict by adding QuickhacksListGameController to upstream pre-hashed CName array, not replacing the new matching mechanism. Reconciled targeting conflict so a fresh, accepted scanner request can steer scanner broadphase on foot, and the upstream smart gun/perk barrel path is retained as fallback. Preserve upstream camera ownership guards, physical hitscan, menu/input bindings, rendering and HUD resource lifetime. Verify smart gun/perk targeting and shooting in scanner in VR; simultaneous scanner/barrel targeting uses scanner priority for the shared cone as in the old scanner, not confirmed in the new game.

The eye gaze native consumes the XR action-cycle snapshot (cycle.rs samples it independently of foveation); rejects stale, synthetic, invalid or backward gaze. Native aim expires independently of ordinary reach. HUD anchor uses scanner-only masked SURVEILLANCE sprites and the recovered near proxy/depth ratio; camera panels remain unanchored. Keep stable Lua entity retention, independent visual reticle, angular tweak restore, and settings; remove obsolete eye-menu override references. Check bridge availability before activating the scanner or altering angular flats; retry at the settings poll rather than emitting a nil-native error every frame. Keep desktop Mod Settings fallback; whether every setting is visible in the upstream VR bridge needs live confirmation. No scanner XML, new assets, shader, loader, global config, or right-bumper target-lock changes.

Settings defaults preserved (safe opt-in); after install set mode 2, right controller (1), gaze enabled, anchor enabled, retention 6 degrees, moving reticle enabled, hidden gaze reticle, gain 6, gainY 1, range 1.5, offsets zero, wrist-only false if the prior user-scoped settings are not already loaded. Do not import the entire legacy settings INI.

## Validation scope

- VERIFIED_FILE: exact target and recovered blobs; all 15 candidate blobs match local Git hashes. Two manual conflicts resolved. Local subset git diff --check passed; Lua 5.4 loadfile syntax passed (not the CET Lua runtime).
- Added a focused Rust unit test for fresh real gaze, expiry, invalid/test/backward/NaN rejection. Not executed here; Windows MSVC/Rust and game are not available in the source review environment.
- No Redscript compiler, Windows ABI/linker, upstream asset layout, game launch, VR control or performance confirmation yet. Native offsets and symbols derive from the 2.51 target and recovered native delta; compile and actual hook validation required.

## Next steps

1. Run scripts/scanner/Build-StageC.ps1 on Windows with game closed, supplying local -Game and -VsInstance paths (not published in the repository). It reads installed stock DLL/loader hashes; clones into a fresh destination, tests the pinned stock runtime build with only build-generator override, runs eye-gaze unit tests, and builds a separate candidate Release. No game files are copied or changed. The result is a three-file scanner-overlay and private manifest/log. If failure, stop and share the relevant error, not full private logs.
2. Inspect manifest and build identities. Confirm the matching stock VR 0.3.1.5 assets are still in the game. Back up only the installed stock VR DLL and any existing files overwritten by the candidate, not the entire game. Use a separate verified install/rollback step; never deploy if build/tests failed. Steam rollback remains a separate 2.5 route.
3. Stage D tests: desktop startup/scripts/settings before headset, then one batched session covering gaze/controller targeting, stable retention, parallax, quickhacks and layout editing, LB/R3/Y/RT and locomotion, stock menus, ordinary interactions, weapon/perk aim, device cameras, recenter, gaze loss and performance. Keep FreeRunner/InkXL as elected, no other gameplay mods during comparison. Use disposable save; don't overwrite original. If failure, restore stock DLL and remove/restore only candidate additions.
4. Do not promote or implement RB target lock until functionality is verified.

## Windows build gate — 2026-12-20

USER_REPORTED: the pinned Stage C script completed the stock Release build, candidate eye-gaze unit tests and candidate Release build. All three staged files passed hash checks. Installed stock DLL and loader were unchanged throughout. The stock compiled DLL is a distinct local build (not byte-identical to the released stock binary); no claim of reproducible binaries. Candidate native binary: 46,179,328 bytes, SHA256 `49C421BB4F3AF69BDB94803DA2CDA75BBB75DA36503658229B8EF3947F7BC29A`. This is the specific candidate artifact reported, not independent runtime verification. Local paths, private manifest and logs remain local.

The build gate passed on the user's machine; Redscript/CET live startup and VR regression remain pending. Next, with the game closed and stock installation unchanged, use [Deploy-StageC.ps1](https://github.com/captroper/cyberpunk-EyeTracking/blob/ec2b8654a8acb75f4934371e0cf0555732276586/scripts/scanner/Deploy-StageC.ps1). Supply the exact local build manifest directory (scanner-overlay), game and new backup directory, and SHA256s from the user's build summary. The script verifies all five supplied hashes plus the local staged manifest, backs up only the three pre-existing destination files (or records their original absence), replaces only the scanner overlay files, verifies the result and checks the untouched stock loader. It does not copy or change Steam game files, saves, Vortex, the loader, or global settings. The rollback manifest stays private on disk. Rollback is explicit and verifies the backup/current state before restoring existing originals or removing candidate-only additions. Script reviewed and committed; not yet run on Windows.

Do not restore the entire old mod tree, install a different loader, or turn on other gameplay mods while testing. Begin Stage D by checking normal launch, Redscript compile and CET initialization; only then proceed to headset testing. No installation/launch has been reported yet.

## Stage D initial runtime observation — 2026-12-20

USER_REPORTED: the game launches with the migrated three-file scanner candidate, eye targeting is working, and everything else looks good on initial observation. The user reported retention not working in connection with pressing the right bumper. The RB manual toggle is explicitly NOT implemented in this candidate; it was intentionally deferred. Do not interpret this observation as proof of a regression in the pre-existing automatic gaze-angle retention. Automatic reading retention and HUD anchor must be checked independently (stationary head, valid selected object, eye tracking on, retention angle nonzero, look slightly away within the cone, then outside it; test the hidden-reticle anchor independently). No claim of completed regression, saves validated, frame timing/perk compatibility, or verified release. Preserve the now user-reported working candidate and stock rollback; future RB feature should be a separate change with scanner-scoped input ownership and independent enablement/rollback.


## Stage D automatic retention and RB experiment — 2026-12-20
USER_REPORTED: initial 0.3.1.5 candidate launches, gaze targeting works, and automatic gaze-angle retention independently works. User authorizes RB manual lock. Preserve this candidate and original stock rollback; full comprehensive regression/performance not established. Separate scanner/rb-lock-0.3.1.5 source candidate d65e4a4c705141caa139113f5202520367b1fa13 adds scanner-scoped physical Steam Frame RB; [implementation and build gate](https://github.com/captroper/cyberpunk-EyeTracking/blob/a2aa8aecb659da6beffbe6a31c0a75cc4f961314/docs/scanner/RB_LOCK_0.3.1.5.md). Lua 5.4 mock tests passed; native Windows build, unit tests and live verification pending. No game deployment and no full-game backup. The working migration source remains unchanged.
