# Troubleshooting

## 72 FPS / 36 FPS instead of 90 / 45
2026-12-12: SteamVR Cyberpunk app preference was 90 Hz; global preference 120 Hz. VRLink driver reported 71.999428 Hz, compositor updated HMD frequency to 72 Hz, and the port locked 72 or 36 depending on pacing. Both legacy and 0.2.9 backup logs showed the problem. User identified a Steam Frame performance mode that remained active despite UI saying off. Restarting headset resolved it; user reports normal gameplay. Do not hardcode FPS or remove sync_game_fps_lock. Check actual driver/compositor logs rather than merely requested preference. xr_fps_cap=0 and saved game limit 90 were deliberate troubleshooting edits, not proof of config corruption.

## TV no longer selectable after rollback
DLL and Lua matched legacy backups; Redscript matched as well. Scanner settings had eyeTracking=false, wristOnly=true and retentionDegrees=18; older extended settings were absent. Restored the scanner-only settings section (eyeTracking=true, wristOnly=false, retentionDegrees=6). Cleanup uses compact Redscript with some formerly configurable behavior internal; extra legacy settings may be ignored. User reported game working after headset restart; exact causal attribution for TV selection is not established. Do not reintroduce test builds or edit native code based on this alone.

## Missing VRLobbyActive
Historical Lua update error at init.lua:549, before ray calculation. Native exists in inspected upstream/dev source registration, but availability in running CET environment needs fresh verification. Could be initialization timing or native/script mismatch. Check fresh log and function availability, registration and framework versions; do not suppress required menu safety checks without a verified replacement.

## Rainbow peripheral flicker
Historical user report: disabling DLSS version override resolved flashing rainbow edges with foveated rendering. Avoid overriding DLSS blindly. Preserve known working DLSS Performance and in-port OFA + NVIDIA settings.

## Git pager
Use git --no-pager for diagnostic output. If less opens, press q. Do not repeatedly press Enter.
