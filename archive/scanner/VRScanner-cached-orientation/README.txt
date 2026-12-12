VR Scanner cached orientation experiment
Incremental patch for 0.2.8.5 with scanner-native.patch and scanner-trace.patch already applied.
Apply scanner-pose.patch from repository root, then build using existing Windows build directory.
Install game-files contents into game root along with newly built standalone cyberpunkvrport DLL.
The new Mod Settings toggle defaults off. Set Scanner angle test to 0, legacy reach off, target from reticle on; compare cached orientation off vs on. No changes to original TweakDB files.
The new native VRScannerAimPose uses the same expiring request as VRScannerAim, but enables cached orientation writes. Writes are confined to the existing owned targeting state and only after successful frustum override. On the next targeting update for the same state, the previous quaternion is restored if ownership and exact written values match. The engine then updates normally. No rendering transform hook is changed. Runtime consumers of the cached orientation are not fully known; stop if unexpected camera or gameplay behavior occurs.
Native log: cyberpunkvrport/log/cyberpunkvrport.log, filter [scanner-native]. Pose-specific lines include alignment and restores. Lua log: VRInteractionPointer/scanner-native-diagnostics.log, includes pose toggle and native availability. Preserve previous DLL, init.lua, Settings.reds before replacement; restore all three to revert.
Patch application and Lua syntax checked; quaternion composition tested numerically. Not compiled or runtime tested in this environment.
