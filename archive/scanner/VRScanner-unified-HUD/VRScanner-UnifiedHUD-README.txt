VRScanner unified HUD - exact sibling movement experiment
Requires the currently installed cached-orientation DLL and Settings.reds from VRScanner-fixed-ray-test.zip.
This archive replaces only VRInteractionPointer/init.lua. Back it up before installing.
Extract into Cyberpunk 2077 with the game closed.
In Mod Settings > VR Interaction Pointer enable the existing move scan indicators option.
Keep scanner angle test 3, cached orientation off, fixed ray off, legacy reach off, and other settings unchanged.
This patch moves the verified zoomMover and distanceHolder siblings with the existing crosshair displacement;
ProgressBarMain and zoomArrowsHolder continue to move as before. It preserves relative offsets and native animations.
It does not change targeting ray math, native engine hooks, TweakDB handling, or Settings.reds.
Diagnostic readbacks: pointer-diagnostics.log, search for [VRScannerHUD].
Rollback: restore your previous init.lua with the game closed.
Syntax checked with Lua 5.4; actual CET/game execution not tested.
