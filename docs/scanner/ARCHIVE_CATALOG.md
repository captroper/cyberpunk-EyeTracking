# Historical archive catalog — 2026-12-12

Source: user-run ZIP central-directory listing, sorted by local last-write time. The 36 entries below are observed filenames and member summaries, not yet inspected source content. Phase names are editorial groupings, not verified ancestry. The historical source members were subsequently published in the archive branch; see below.

Lua refers to VRInteractionPointer/init.lua unless otherwise noted. Native patches may be incremental and must not be applied blindly. Preserve each archive separately with original relative paths and member bytes. Inspect original READMEs and patch contexts to establish dependencies; do not infer base commits from names.

## Early targeting and diagnostics

| Archive | Observed member types |
|---|---|
| VRScanner-native-source-patch.zip | scanner-native.patch; Lua; Settings.reds; README |
| VRScanner-native-trace.zip | scanner-trace.patch; Lua; Settings.reds; README |
| VRScanner-selection-probe.zip | separate VRScannerSelectionProbe Lua; README |
| VRScanner-angular-test.zip | Lua; Settings.reds; README |
| VRScanner-cached-orientation.zip | scanner-pose.patch; Lua; Settings.reds; README |
| VRScanner-boundary-measurement.zip | Lua; README |
| VRScanner-fixed-ray-test.zip | Lua; Settings.reds; README |
| VRScanner-HUD-Inventory.zip | separate VRScannerHudInventory Lua; README |
| VRScanner-unified-HUD.zip | Lua; README |
| VRScanner-native-lookat.zip | scanner-lookat.patch; README |
| VRScanner-world-stable-aim.zip | Lua; Settings.reds; README |
| VRScanner-Alignment-Probe.zip | separate VRScannerAlignmentProbe Lua |
| VRScanner-layout-alignment.zip | Lua; README |
| VRScanner-restored-visual-projection.zip | Lua; README |

## Clean implementation and eye tracking

| Archive | Observed member types |
|---|---|
| VRScanner-clean-1.0.zip | Lua; Settings.reds; README |
| VRScanner-1.2-eye-tracking.zip | eye-input.patch; Lua; Settings.reds; README |
| VRScanner-1.3-gaze-visuals.zip | Lua; Settings.reds; README |

## Quickhack and HUD layout

| Archive | Observed member types |
|---|---|
| VRScanner-quickhack-description-layout.zip | vrport_scanner_hud.reds; README |
| VRScanner-compact-panels-v2.zip | vrport_scanner_hud.reds; README |
| VRScanner-native-compact-layout.zip | scanner-layout.patch; README |

## Reading assistance and anchoring

| Archive | Observed member types |
|---|---|
| VRScanner-1.4-reading-assist.zip | scanner-reading.patch; Lua; Settings.reds; README |
| VRScanner-1.4.1-anchor-diagnostics.zip | scanner-anchor-fix.patch; Lua; README |
| VRScanner-1.4.2-quickhack-anchor.zip | scanner-quickhack-anchor.patch; README |
| VRScanner-1.4.3-target-anchor.zip | scanner-target-anchor.patch; Lua; README |
| VRScanner-1.4.4-entity-anchor.zip | Lua; README |
| VRScanner-1.4.4-projection-diagnostics.zip | Lua; diagnostic TXT |
| VRScanner-1.4.6-depth-trial.zip | scanner-depth-trial.patch; Lua; README |
| VRScanner-1.4.7-parallax-trial.zip | scanner-parallax-trial.patch; Lua; README |

## Experimental refinements

| Archive | Observed member types |
|---|---|
| VRScanner-1.4.8-canvas-center-probe.zip | scanner-canvas-center-probe.patch; README |
| VRScanner-1.4.9-device-layout-trial.zip | scanner-device-layout.patch; README |
| VRScanner-1.4.10-adaptive-framing-trial.zip | scanner-adaptive-framing.patch; README |
| VRScanner-1.4.11-mesh-streaming-trial.zip | scanner-mesh-streaming.patch; README |
| VRScanner-1.4.12-camera-helper-trial.zip | scanner-camera-helper.patch; README |
| VRScanner-1.4.13-framing-refinement.zip | scanner-framing-refinement.patch; README |
| VRScanner-1.4.14-spacing-only-trial.zip | scanner-spacing-only.patch; README |

## Cleanup and migration preparation

| Archive | Observed member types |
|---|---|
| VRScanner-1.4.7-cleanup-and-migration-prep.zip | Finalize-Scanner.ps1; Prepare-Migration.ps1; README.txt; init.lua (30088 bytes); rollback-and-cleanup.patch |

## Separately inventoried migration packages
The earlier inventory recorded hashes for VRScanner-029-CET-only.zip, VRScanner-029-desktop-settings.zip and VRScanner-029-migration-candidate.zip (see RECOVERY_INVENTORY.md). They were absent from the latest 36-archive listing; locate them again, do not assume deleted. Total known distinct custom ZIP names: 39. Upstream binary distribution archives are separate, not part of this source import.

## Import procedure
1. Collect existing custom ZIP files into a local review bundle without executing any scripts or modifying game files.
2. Record archive and member SHA256, byte size, original relative path; validate entries against path traversal, duplicate names and unexpectedly large files.
3. Inspect member contents for secrets, personal machine paths, logs and third-party material before public publication. Redact private data in searchable copies if necessary, preserving original hashes and noting changes; never publish raw personal transcripts.
4. Store reviewed text files by original archive name in an isolated history branch/directory, with a manifest and permanent links. Avoid polluting production paths. Verify exact source and README dependencies before reconstructing commits.
5. Record the cleanup script and package relationship to the installed DLL and matching Lua/Redscript. Archive hashes alone do not establish reproducible builds.

## Inspection results
All 36 ZIPs were opened from the uploaded review bundle: 93 UTF-8 text members, 879,289 uncompressed member bytes. Pattern scan found no apparent secrets, personal identifiers, logs, or embedded binaries; two cleanup scripts contain a local game installation path, which is replaced in the public copies with a placeholder. Original and public member SHA256 values are recorded in the prepared archive manifest. The 3 migration ZIPs are still absent. No archived script was executed. Source and third-party licensing has not been independently audited. Archive publication confirmed at commit 3969381b86e0709d852ffb5b1c5077913bded902. The remote manifest lists 36 archives and 93 members.

Confirmed by SHA256: cleanup init.lua exactly matches the installed Lua (F8591F69307FDB20DFBEDE1F33919F6F394B8EA80142CB17883AB4CE0254911E); 1.4 reading-assist Settings.reds exactly matches installed Redscript (4CE52A106B959DA9ACFC0B2C6B954D83BF03EDC3A29BBF45C8840A8275CA7406). The cleanup script checks its input Lua against the 1.4.7 parallax-trial member (7BEEDA66A4FF1AF16401D13566476B7C428BC17ACC46E6D81E4789A01421BBD5). This provides direct provenance for the scripts but not for the installed DLL.

## Published archive
[Browse reviewed historical source](https://github.com/captroper/cyberpunk-EyeTracking/tree/3969381b86e0709d852ffb5b1c5077913bded902/archive/scanner) · [Integrity manifest](https://github.com/captroper/cyberpunk-EyeTracking/blob/3969381b86e0709d852ffb5b1c5077913bded902/archive/scanner/manifest.json). Remote branch head and manifest counts verified. The three migration ZIPs remain missing.
