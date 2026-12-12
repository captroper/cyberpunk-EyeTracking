# Scanner development history (reconstructed, not original commit history)

Historical labels and available archive names are known from user reports and local inventory. Dates refer to observed development/archives, not fabricated commit dates.

| Version | Archive / change | Outcome |
|---|---|---|
| Early native work | scanner-native.patch; native, lookat, pose and trace DLL variants | Native scanner aim experiments; source/artifact mapping pending |
| 1.4 | VRScanner-1.4-reading-assist.zip | Entity-centered reading assist; exact package contents pending |
| 1.4.7 | VRScanner-1.4.7-parallax-trial.zip | User reported near elimination of drift; preserve |
| 1.4.8 | VRScanner-1.4.8-canvas-center-probe.zip | Probe aligned to TV/NPCs; diagnostic, not intended final UI |
| 1.4.9 | VRScanner-1.4.9-device-layout-trial.zip | Device-specific layout experiment; reverted |
| 1.4.10 | VRScanner-1.4.10-adaptive-framing-trial.zip | Adaptive framing; not retained |
| 1.4.11 | VRScanner-1.4.11-mesh-streaming-trial.zip | Mesh streaming; not retained |
| 1.4.12 | VRScanner-1.4.12-camera-helper-trial.zip | Camera helper; not retained |
| 1.4.13 | VRScanner-1.4.13-framing-refinement.zip | Framing refinement; not retained |
| 1.4.14 | VRScanner-1.4.14-spacing-only-trial.zip | Spacing-only experiment; not retained |
| 1.4.7 cleanup | VRScanner-1.4.7-cleanup-and-migration-prep.zip | Returned to compact settings, entity anchoring and parallax; experimental framing removed |
| 0.2.9 migration | VRScanner-029-migration-candidate.zip; VRScanner-029-CET-only.zip; VRScanner-029-desktop-settings.zip | Cyberpunk 2.51 / port 0.2.9 attempted; rolled back to 2.5 / 0.2.8.5; preserve separately, not stable |
| 2026-12-12 recovery | Legacy DLL/Lua/Settings.reds hash matches; restored settings; restarted headset | User reports working game again; detailed live validation and source import pending |

## Decisions
- Keep source history and failed experiments independently recoverable; archive unverified snapshots rather than claiming they were original commits.
- Do not revive adaptive framing, mesh streaming, camera helper or diagnostic cross by default. Object-dependent spacing remains a future issue; no claim that a single offset solves it.
- Use the stable baseline before migration. Preserve compatible gameplay mods separately; do not publish their files.
- Restore driver refresh instead of patching FPS limiter (see TROUBLESHOOTING.md).

## Append-only test/decision template
Date, source SHA, package hash, upstream base, environment, exact change and files, expected behavior, actual result/evidence, status, risks, rollback.
