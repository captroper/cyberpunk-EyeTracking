# Architecture and source map

This is a recovered map of the 0.2.8.5 development environment, not a verified map of current upstream main. Confirm paths and symbols against the pinned local source.

| Layer | Known location / symbol | Responsibility |
|---|---|---|
| Native registration | rust/crates/cvr-ffi/src/natives.rs; src/Natives/Registration.cpp | Native function exposure to scripts |
| Native scanner HUD | rust/crates/cvr-ffi/src/mechanics/scanner_hud.rs | Scanner HUD mechanics |
| Custom eye-pointer native code | rust/crates/cvr-ffi/src/mechanics/eye_pointer.rs (referenced by development repo registration; inspect file) | Eye interaction/menu native bridge |
| CET scanner | installed bin/x64/plugins/cyber_engine_tweaks/mods/VRInteractionPointer/init.lua | Mode selection, eye/controller ray, visual and companion placement, target acquisition, reading anchor |
| Redscript | installed r6/scripts/VRInteractionPointer/Settings.reds | Compact Mod Settings fields |
| Legacy Redscript | r6/scripts/CyberpunkVRPort_ScannerHud/vrport_scanner_hud.reds.legacy | Disabled legacy file; do not enable blindly |
| Native binary | installed cyberpunkvrport/cyberpunkvrport.dll | Custom native port |
| Port settings/log | cyberpunkvrport/config/vrport.ini; cyberpunkvrport/log/cyberpunkvrport.log | Runtime config and native diagnostics |
| Game mod settings | red4ext/plugins/mod_settings/user.ini | User settings; replace scanner section only |

## Targeting and placement
The Lua code explicitly separates world aim from visual placement. Relevant symbols observed in installed cleanup: eyeRay, gazeVisual, placementStep, VRScannerAim, VRScannerHudAnchorAt, VRInteractionGaze, VRReachHold, VRReachAim, VRInteractionEyeMenuSettings, VRInteractionMenuOpen. Native availability is version-dependent; inspect actual registrations before editing. Angular mode 3 is selected internally when enabled. Do not assume removed experimental keys are still consumed.

The 1.4.7 parallax correction nearly eliminated head-motion drift (small roll drift acceptable). The 1.4.8 center probe aligned with TV/NPC targets; object-dependent panel spacing remains different from target projection. Preserve anchor/projection/parallax; a global panel offset is not a universal solution. Exact math and changes must be recovered from diffs before implementation claims.

## Frame cadence
rust/crates/cvr-gpu/src/framegen_core.rs: display_hz(), target_game_hz(), PresentationPeriod; rust/crates/cvr-render/src/xr_frame_loop.rs: shared slots 225 (display Hz), 226 (game target); rust/crates/cvr-ffi/src/mechanics/vrik.rs: sync_game_fps_lock(). At 90 Hz target is 90 without active pacing and 45 with active two-frame generation pacing. The native setting synchronization checks every 250 ms and caches the last applied target; xr_fps_cap does not gate target_game_hz in inspected 0.2.8.5 source. Do not change this behavior to resolve a driver reporting the wrong frequency.
