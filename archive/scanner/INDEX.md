# Historical scanner experiment archive

**Evidence only; do not install these files or apply patches blindly.** Each directory is an isolated historical ZIP snapshot, preserving relative paths and member bytes except two recorded privacy substitutions. Original ZIPs are retained separately by the project owner. See manifest.json for byte counts and SHA256 values. Many patches depend on previous experimental patches, not upstream HEAD. Original READMEs describe prerequisites and intended tests; they are not proof of subsequent live test success. The 0.2.9 migration packages are missing from this collection.

The recovered working-source snapshots are commits 29f68323fe9a2a825a1670dbbd8ae021797d59b3 (0.2.8.5) and 229d291749f0700a6fa8cf2514950f899f307844 (0.2.9). The historical cleanup script is non-idempotent and must not be used on the recovered cleaned tree. No archived script was executed during review. Privacy review was pattern-based plus README/script inspection; not a formal security or license audit.

## Source provenance

- 1.4.7 cleanup init.lua matches installed Lua SHA256 F8591F69307FDB20DFBEDE1F33919F6F394B8EA80142CB17883AB4CE0254911E.
- 1.4 reading-assist Settings.reds matches installed Redscript SHA256 4CE52A106B959DA9ACFC0B2C6B954D83BF03EDC3A29BBF45C8840A8275CA7406.
- 1.4.7 parallax-trial init.lua matches the cleanup script's expected input SHA256 7BEEDA66A4FF1AF16401D13566476B7C428BC17ACC46E6D81E4789A01421BBD5.
- This proves script provenance, not a byte-identical DLL rebuild.

## Packages

| Directory | Members | Original README / notes |
|---|---:|---|
| [VRScanner-1.2-eye-tracking](VRScanner-1.2-eye-tracking/) | 4 | [README.txt](VRScanner-1.2-eye-tracking/README.txt) |
| [VRScanner-1.3-gaze-visuals](VRScanner-1.3-gaze-visuals/) | 3 | [VRScanner-1.3-README.txt](VRScanner-1.3-gaze-visuals/VRScanner-1.3-README.txt) |
| [VRScanner-1.4-reading-assist](VRScanner-1.4-reading-assist/) | 4 | [README.txt](VRScanner-1.4-reading-assist/README.txt) |
| [VRScanner-1.4.1-anchor-diagnostics](VRScanner-1.4.1-anchor-diagnostics/) | 3 | [README.txt](VRScanner-1.4.1-anchor-diagnostics/README.txt) |
| [VRScanner-1.4.10-adaptive-framing-trial](VRScanner-1.4.10-adaptive-framing-trial/) | 2 | [README.txt](VRScanner-1.4.10-adaptive-framing-trial/README.txt) |
| [VRScanner-1.4.11-mesh-streaming-trial](VRScanner-1.4.11-mesh-streaming-trial/) | 2 | [README.txt](VRScanner-1.4.11-mesh-streaming-trial/README.txt) |
| [VRScanner-1.4.12-camera-helper-trial](VRScanner-1.4.12-camera-helper-trial/) | 2 | [README.txt](VRScanner-1.4.12-camera-helper-trial/README.txt) |
| [VRScanner-1.4.13-framing-refinement](VRScanner-1.4.13-framing-refinement/) | 2 | [README.txt](VRScanner-1.4.13-framing-refinement/README.txt) |
| [VRScanner-1.4.14-spacing-only-trial](VRScanner-1.4.14-spacing-only-trial/) | 2 | [README.txt](VRScanner-1.4.14-spacing-only-trial/README.txt) |
| [VRScanner-1.4.2-quickhack-anchor](VRScanner-1.4.2-quickhack-anchor/) | 2 | [README.txt](VRScanner-1.4.2-quickhack-anchor/README.txt) |
| [VRScanner-1.4.3-target-anchor](VRScanner-1.4.3-target-anchor/) | 3 | [README.txt](VRScanner-1.4.3-target-anchor/README.txt) |
| [VRScanner-1.4.4-entity-anchor](VRScanner-1.4.4-entity-anchor/) | 2 | [VRScanner-1.4.4-README.txt](VRScanner-1.4.4-entity-anchor/VRScanner-1.4.4-README.txt) |
| [VRScanner-1.4.4-projection-diagnostics](VRScanner-1.4.4-projection-diagnostics/) | 2 | [VRScanner-projection-diagnostics.txt](VRScanner-1.4.4-projection-diagnostics/VRScanner-projection-diagnostics.txt) |
| [VRScanner-1.4.6-depth-trial](VRScanner-1.4.6-depth-trial/) | 3 | [README.txt](VRScanner-1.4.6-depth-trial/README.txt) |
| [VRScanner-1.4.7-cleanup-and-migration-prep](VRScanner-1.4.7-cleanup-and-migration-prep/) | 5 | [README.txt](VRScanner-1.4.7-cleanup-and-migration-prep/README.txt) |
| [VRScanner-1.4.7-parallax-trial](VRScanner-1.4.7-parallax-trial/) | 3 | [README.txt](VRScanner-1.4.7-parallax-trial/README.txt) |
| [VRScanner-1.4.8-canvas-center-probe](VRScanner-1.4.8-canvas-center-probe/) | 2 | [README.txt](VRScanner-1.4.8-canvas-center-probe/README.txt) |
| [VRScanner-1.4.9-device-layout-trial](VRScanner-1.4.9-device-layout-trial/) | 2 | [README.txt](VRScanner-1.4.9-device-layout-trial/README.txt) |
| [VRScanner-Alignment-Probe](VRScanner-Alignment-Probe/) | 1 |  |
| [VRScanner-angular-test](VRScanner-angular-test/) | 3 | [VRScanner-angular-test-README.txt](VRScanner-angular-test/VRScanner-angular-test-README.txt) |
| [VRScanner-boundary-measurement](VRScanner-boundary-measurement/) | 2 | [VRScanner-Boundary-README.txt](VRScanner-boundary-measurement/VRScanner-Boundary-README.txt) |
| [VRScanner-cached-orientation](VRScanner-cached-orientation/) | 4 | [README.txt](VRScanner-cached-orientation/README.txt) |
| [VRScanner-clean-1.0](VRScanner-clean-1.0/) | 3 | [VRScanner-Clean-README.txt](VRScanner-clean-1.0/VRScanner-Clean-README.txt) |
| [VRScanner-compact-panels-v2](VRScanner-compact-panels-v2/) | 2 | [VRScanner-compact-panels-v2-README.txt](VRScanner-compact-panels-v2/VRScanner-compact-panels-v2-README.txt) |
| [VRScanner-fixed-ray-test](VRScanner-fixed-ray-test/) | 3 | [VRScanner-FixedRay-README.txt](VRScanner-fixed-ray-test/VRScanner-FixedRay-README.txt) |
| [VRScanner-HUD-Inventory](VRScanner-HUD-Inventory/) | 2 | [VRScanner-HUD-Inventory-README.txt](VRScanner-HUD-Inventory/VRScanner-HUD-Inventory-README.txt) |
| [VRScanner-layout-alignment](VRScanner-layout-alignment/) | 2 | [VRScanner-LayoutAlignment-README.txt](VRScanner-layout-alignment/VRScanner-LayoutAlignment-README.txt) |
| [VRScanner-native-compact-layout](VRScanner-native-compact-layout/) | 2 | [README.txt](VRScanner-native-compact-layout/README.txt) |
| [VRScanner-native-lookat](VRScanner-native-lookat/) | 2 | [README.txt](VRScanner-native-lookat/README.txt) |
| [VRScanner-native-source-patch](VRScanner-native-source-patch/) | 4 | [README.txt](VRScanner-native-source-patch/README.txt) |
| [VRScanner-native-trace](VRScanner-native-trace/) | 4 | [README.txt](VRScanner-native-trace/README.txt) |
| [VRScanner-quickhack-description-layout](VRScanner-quickhack-description-layout/) | 2 | [VRScanner-quickhack-layout-README.txt](VRScanner-quickhack-description-layout/VRScanner-quickhack-layout-README.txt) |
| [VRScanner-restored-visual-projection](VRScanner-restored-visual-projection/) | 2 | [VRScanner-Restored-Visual-README.txt](VRScanner-restored-visual-projection/VRScanner-Restored-Visual-README.txt) |
| [VRScanner-selection-probe](VRScanner-selection-probe/) | 2 | [VRScannerSelectionProbe-README.txt](VRScanner-selection-probe/VRScannerSelectionProbe-README.txt) |
| [VRScanner-unified-HUD](VRScanner-unified-HUD/) | 2 | [VRScanner-UnifiedHUD-README.txt](VRScanner-unified-HUD/VRScanner-UnifiedHUD-README.txt) |
| [VRScanner-world-stable-aim](VRScanner-world-stable-aim/) | 3 | [VRScanner-WorldStable-README.txt](VRScanner-world-stable-aim/VRScanner-WorldStable-README.txt) |
