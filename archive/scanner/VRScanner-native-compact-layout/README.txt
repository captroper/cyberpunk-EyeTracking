Native compact scanner layout, incremental source patch for the Rust 0.2.8.5 scanner development branch.
Changes only rust/crates/cvr-ffi/src/mechanics/scanner_hud.rs. No changes to targeting, gaze, or HUD compositor.
Slot 1 targets Root/scanning; slot 4 moves top_panel and scanner_container together, preserving the latter's authored -482 Y; slot 6 targets Root/network_scan preserving its authored 1700 Y. The existing delayed reapply and editor use the new mapping.
Restore/archive earlier experimental REDscript scanner layout module before runtime testing; the Rust build lists that module as ported.
Suggested INI values: details=-500,0,1; memory=0,100,1; scripts=250,0,1; desc=0,-400,1. Preserve other values and reset the general HUD Scanner data position separately to zero before testing.
Patch application checked against the supplied Rust source. Windows compilation and runtime behavior untested.
