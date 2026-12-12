VR Scanner angular configuration experiment (for native trace DLL)

Install: close game, back up current VRInteractionPointer/init.lua and Settings.reds; extract into game root and overwrite those two files. No DLL changes.
Mod Settings > VR Interaction Pointer > Scanner angle test:
0 original values (default), 1 scanner look-at yaw/pitch widened to at least 60, 2 scanner aim-assist firstPassAngleRange pitch/yaw widened to at least 90, 3 both.
Close scanner before changing settings, wait a few seconds, reopen. Keep legacy reach off, all other existing settings unchanged. Test mode 1, then 2 if needed, then 3 if useful.
Log: bin/x64/plugins/cyber_engine_tweaks/mods/VRInteractionPointer/scanner-angular-test.log. Values are verified by reading back TweakDB; this does not prove the native scanner consumes them. No disk database changes. Restores on mode change, disable targeting mode, or shutdown (best effort). Full game restart clears runtime changes. If no effect, cached engine config or different filter may be responsible.
Rollback: set test mode 0, close game, restore both backed-up files.
