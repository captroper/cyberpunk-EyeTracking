VRInteractionPointer 1.0 - scanner milestone cleanup
Requires the installed, tested scanner LookAt DLL (do NOT replace it).
Back up the working Lua, REDscript settings, DLL and diagnostic folders before installing.
Extract this archive at the Cyberpunk 2077 game root, overwriting init.lua and Settings.reds.
No manual setting changes normally required; retained settings use the same class and field names. Verify your saved values persist (mode, hand, moving reticle, gain, vertical gain, offsets, travel range, wrist rotation). Defaults: scanner only, right hand, moving reticle on, gain 6, vertical 1, offsets 0, range 1.5, wrist only on. Mode 2 remains the existing unvalidated ordinary-interaction prototype, not a finished feature.
Always uses the world-stable point, angular projection, unified indicators, scanner angle mode 3, normal scanner native (no cached-pose override), no legacy reach in scanner, no fixed-ray lock, 3840x2160 projection basis. Angle flats are restored on disable/shutdown. No new Lua diagnostic files or periodic reports. DLL diagnostics still exist until next native build.
The old settings and full original Lua are recoverable from your backup. Restore both together on rollback. Separate probe mods can be moved outside the game directory.
Test scanner open/close, stationary hand while rotating head, switching targets deliberately, scan progress, quickhacks, disable/re-enable. Lua syntax verified; runtime and REDscript compilation not tested here.
