# Project state — 2026-12-12

**Status: user-reported working restored installation; source snapshots published; fresh compilation passed; runtime validation pending.** The default branch is the documentation entry point, based on upstream 0.2.9; scanner/stable is the active 0.2.8.5 recovered source branch. Neither is a verified binary release. Do not tag this commit as a working 1.4.7 release. The fork is a derivative of dariulone/cyberpunk-vr-port (MIT). Retain upstream license and attribution.

## Goal
Support world-space scanner targeting using eye tracking or a right-hand controller, with responsive visual alignment, useful target acquisition outside the former head-look box, readable entity-centered scanner panels, and ordinary menus/interaction preserved.

## Baseline
See baseline.json. Cyberpunk 2.5 (reported build 3.0.5813403), upstream port 0.2.8.5, scanner 1.4.7 cleanup. Upstream base commit confirmed by local inventory: 50d005d9b7ebc5b84e8a1c8892eef413eafcf67f. CET 1.38.1 / RED4ext 1.31.1 reported. The installed port DLL and Lua were verified to match the legacy archive before the last successful VR test; Settings.reds also matched. The user subsequently restarted Steam Frame and reported everything working in game; subsequent local inventory confirmed identical hashes and retained scanner settings; a detailed live test matrix remains pending.

## Recovery checklist
- [x] Restore original game/port and verify three legacy file hashes.
- [x] Restore scanner settings section (not unrelated Mod Settings).
- [x] Identify 72/36 FPS regression as runtime-reported 72 Hz; user resolved stuck headset performance mode by restarting headset.
- [x] Inventory all three local Git repositories (HEAD, upstream ancestry, submodules, branches, worktree changes, untracked files, build recipes).
- [x] Inventory saved ZIP filenames/hashes and two backup DLLs; capture post-test hashes and settings.
- [x] Inventory member names for 36 historical scanner ZIPs. See [ARCHIVE_CATALOG.md](ARCHIVE_CATALOG.md).
- [x] Inspect all 36 submitted ZIPs (93 text members), recover historical build command and matching script provenance; review for personal information.
- [x] Publish 36 historical archives (93 members) on [archive/scanner-experiments](https://github.com/captroper/cyberpunk-EyeTracking/tree/3969381b86e0709d852ffb5b1c5077913bded902/archive/scanner); remote manifest counts verified.
- [ ] Locate three missing migration packages and recover remaining native DLL variants.
- [ ] Preserve the installed known-good DLL and matching scripts in a verified release or independent private backup, subject to redistribution review.
- [x] Stage independent clones of enumerated changed/new source, review patches and publish recovered source. Full ignored files, build outputs and historical packages still require separate backup.
- [x] Publish recovered source branches: [0.2.8.5](https://github.com/captroper/cyberpunk-EyeTracking/commit/29f68323fe9a2a825a1670dbbd8ae021797d59b3), [0.2.9](https://github.com/captroper/cyberpunk-EyeTracking/commit/229d291749f0700a6fa8cf2514950f899f307844). See [SOURCE_MAP.md](SOURCE_MAP.md).
- [x] Create scanner/stable from the exact recovered 0.2.8.5 source snapshot and prepare isolated build procedure.
- [x] Fresh isolated compilation of recovered source passed; see [BUILD_VALIDATION.md](BUILD_VALIDATION.md).
- [ ] Validate rebuilt DLL/package; historical binary differs by SHA256. Preserve experiment snapshots and migration separately.
- [ ] Verify desktop startup and targeted VR tests; tag only validated source/package, with checksums. Confirm gameplay mod compatibility separately, especially FreeRunner 1.1.0/custom progression (not part of this fork).

## Open engineering questions
Exact source-to-installed-DLL relationship and packaging provenance remain unverified; original historical build invocation is recovered (BUILD_AND_TEST.md). Recovered native snapshots and post-restart settings are recorded in SOURCE_MAP.md and baseline.json. The old log contained a transient VRLobbyActive nil error; it has not been established as the root cause of any persistent targeting failure. Do not patch on that evidence alone.

## Migration planning — 2026-12-18
Core frameworks now have 2.51-compatible versions. See [MIGRATION_0.3.1.5.md](MIGRATION_0.3.1.5.md) for pinned target, dependency evidence, source comparison, isolated test stages and the right-bumper manual scanner lock backlog. This is a plan, not a change to the active baseline or a verified new release. FreeRunner/InkXL compatibility and the rebuilt baseline's runtime equivalence remain pending.
