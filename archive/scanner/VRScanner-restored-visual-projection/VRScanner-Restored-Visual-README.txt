VRScanner - restored visual projection (v4)

Only init.lua is replaced. This is based on the world-stable aim release, not the experimental margin-layout variant. Both native hooks, actual target point construction, publication, fixed-ray diagnostic, and exact companion widgets remain unchanged. Earlier visual projection (gain, angular option, original range) is restored. Projection calibration is used only by the old inverse targeting mode, not stable mode.

Required manual settings: World-stable scanner targeting ON; fixed-ray diagnostic OFF; Linear angular reticle movement ON; Reticle gain 6.0. Preserve other settings. Calibration can remain 1.0 or 9.0; it is not used by stable targeting or visual placement in this build.

Back up current init.lua, then extract to game root. To rollback, restore backed-up init.lua. No DLL or redscript update required.

Test hand stationary while rotating head and compare reticle position relative to the same world object. Test intentional hand-driven target changes. Runtime not tested.
