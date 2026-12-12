VRScanner layout alignment test
Install over the World-Stable Aim version. Close game and back up init.lua first.
Only init.lua is replaced; no settings or DLL modifications.
World-stable visual mode moves the original scanner widgets using layout margins,
retaining the native scale, hierarchy and animations. Legacy visual mode remains
unchanged. If margin calls fail, the mod restores its margins and falls back to
its previous translation method. All native targeting publication is unchanged.
Test both unselected and selected scanner states with head rotation. If still
misaligned, capture a screenshot plus pointer-diagnostics.log and scanner-alignment.log.
