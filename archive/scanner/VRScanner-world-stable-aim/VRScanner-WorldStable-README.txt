VRScanner World-Stable Aim (experimental)
Requires the already installed Native LookAt DLL. No DLL changes.

Close the game. Back up init.lua and Settings.reds before extracting the bin/ and r6/ paths into the game root.
Manual Mod Settings > VR Interaction Pointer:
  World-stable scanner targeting (test): On
  Lock scanner ray after selection (diagnostic): Off
Keep all other settings as they were (scanner angle test 3, cached camera orientation Off, legacy reach Off, move scan arrows On).
The new option defaults On, but verify it manually.

Stable mode uses world-space hand direction when wrist-only or direction-only is selected, otherwise a distant point along the hand ray. The world ray is not reconstructed from the HUD. The unified HUD is projected using Reticle projection calibration, vertical gain and offsets. Reticle gain, linear angular movement, target from reticle and travel range are superseded in stable mode; they retain previous behavior when stable mode is Off. The reticle is allowed to go offscreen; requests behind the camera are not issued when the visual is active. This is not a true hand-origin physics raycast. The game's VR HUD projection and the rig's world direction still need real-world validation.
Rollback by restoring the two backed-up files, or toggle World-stable scanner targeting Off to compare with the existing implementation.
Logs: scanner-fixed-ray.log and pointer-diagnostics.log in the VRInteractionPointer mod folder.
Lua 5.4 syntax check and mocked visual projection across 151 yaw angles passed; CET/REDscript and game runtime not tested.
