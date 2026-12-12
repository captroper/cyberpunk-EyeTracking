# Agent instructions — scanner and eye-tracking fork

Read in this order:
1. [PROJECT_STATE.md](PROJECT_STATE.md): current baseline, exact evidence and open tasks.
2. [ARCHITECTURE.md](ARCHITECTURE.md): native/Lua/Redscript/HUD boundaries.
3. [HISTORY.md](HISTORY.md), [SOURCE_MAP.md](SOURCE_MAP.md), and [ARCHIVE_CATALOG.md](ARCHIVE_CATALOG.md): experiments, actual source contracts, and historical package inventory; avoid repeating discarded work.
4. [BUILD_AND_TEST.md](BUILD_AND_TEST.md): safe build, install, rollback and validation.
5. [TROUBLESHOOTING.md](TROUBLESHOOTING.md): known failures.
6. [baseline.json](baseline.json): machine-readable reference, not a deployable configuration.

## Non-negotiable workflow
- Read upstream AGENTS.md and CONTRIBUTING.md at the actual target revision. Work from a pinned upstream commit, not an unverified moving main.
- Keep targeting, visual reticle, entity-centered HUD anchoring and panel layout separate. Preserve tested parallax/projection math unless the requested change explicitly requires it.
- Prefer compact original Mod Settings menus; do not force CET keyboard input in VR. Keep eye and controller modes distinct.
- Preserve automatic FPS cadence, in-port OFA/NVIDIA generation and the user's DLSS settings. Do not hardcode 90 Hz or remove the limiter to hide a runtime problem.
- Back up installed DLL, Lua, Redscript and relevant configuration before changes. Verify hashes, stage builds outside the game, never overwrite without a rollback path. Do not touch saves, Vortex deployment, unrelated mods or the entire mod_settings/user.ini.
- Minimize headset sessions: static review, compile, desktop startup and logs first; batch targeted live checks. No live claim without dated evidence.
- Record every meaningful change in HISTORY.md or a dated decision/test record: objective, exact commit, affected files, design, rejected alternatives, test result, remaining risk, rollback.
- Label evidence: VERIFIED_FILE (hash/source/log), USER_REPORTED (live observation), HISTORICAL (reconstructed), UNVERIFIED. Never present inferred history as original Git commits.
- No personal filesystem paths, account identifiers, raw logs, saves, credentials, proprietary game files, or unrelated mod assets in public history. Check dependencies and release asset redistribution licenses.
- Do not commit generated build trees or binaries to regular Git history; use reviewed release artifacts plus hashes where licensing permits.
