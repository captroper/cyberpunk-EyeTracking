VRScanner 1.4.10 — adaptive device framing trial

SOURCE BASE: 1.4.9 device-layout patch still applied in the development repo.
This patch replaces that data-only trial. It does not require the 1.4.9 DLL to be installed.
The 1.4.8 center cross and 1.4.7 parallax correction remain in place.

Changes:
- For an active entity-depth scanner anchor, read enabled rigid mesh component boxes on the selected Device using the port's existing component offsets and already loaded mesh resource tokens. Project mesh corners relative to the existing UI_Interaction slot in an upright target-facing coordinate system.
- Compute bounded translations for data (slot 1), RAM and target name (slot 4 and its mate), list (slot 5), and selected quickhack description (slot 6), using projected extents and a first-pass empirical conversion to authored widget units. This is NOT a pixel-accurate collision/visible-widget-bounds solver.
- Freeze translations once calculated for a selection; reset on selection or anchor change. If reliable geometry is unavailable, fall back to existing configuration. NPCs and other non-devices retain their existing layout. Braindance is excluded. No new resource loading requests. No changes to target selection, retention, anchor projection, parallax equations, scales or user settings.
- Logs: [scanner-framing] entity ID, token, mesh count, tangent bounds [left, top, right, bottom] (Y down), offsets by original slot index, or fallback reason. Non-devices log baseline. Geometry and device types have not been verified in the running game. Rigid mesh boxes can include hidden geometry; large/invalid boxes are rejected.

Compile from the 1.4.9 development source:
  git apply --check --ignore-whitespace scanner-adaptive-framing.patch
  git apply --ignore-whitespace scanner-adaptive-framing.patch
Use the existing VS2022 cargo xtask build command. DLL only; no Lua/REDscript/INI changes.
Keep xr_scanner_details=-650.0,350.0,1.000 and other current settings.

Validation: patch apply/reverse checks against the reconstructed 1.4.9 source and 10,000 Python-equivalent formula checks. Rust/Windows compilation and in-game alignment remain untested.
