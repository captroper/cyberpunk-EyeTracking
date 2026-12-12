VRScanner fixed-ray diagnostic
Requires the existing cached-orientation DLL. No native compilation.
Back up init.lua and Settings.reds first. Extract into the game root.
Default off. Use Mod Settings > VR Interaction Pointer > Lock scanner ray after selection (diagnostic).
With scanner active, hold one object selected for at least 3 seconds, then turn head slowly without moving controller.
The exact requested world point is frozen after 1.5 seconds of stable selection. The visible reticle remains live.
Close scanner to release; no blackboard or entity changes.
Log: VRInteractionPointer/scanner-fixed-ray.log. Restore the two backed-up files to uninstall.
Lua syntax checked; game runtime untested.
