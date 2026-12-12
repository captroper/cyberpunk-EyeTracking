VRScanner 1.4.13 - framing refinement and acquisition timing
Requires the compiled/tested 1.4.12 source (camera helper trial).
Apply scanner-framing-refinement.patch from the repository root.
Only scanner_hud.rs changes. No Lua/INI changes. Keep xr_scanner_details=-650.0,350.0,1.000.
For the logged TV, RAM/name move down 90 widget units, list right 100, data up 100, description unchanged. Data horizontal offset unchanged. NPCs unchanged. Geometry and anchor calculations unchanged. Skip braindance RTTI query when no anchor token is active.
Success logs include geometry_us and apply_us: synchronous elapsed microseconds for geometry (including resource request calls) and immediate widget application/scheduling, respectively. Retry logs include geometry_us. These do not measure asynchronous streaming work, cleanup, later scheduled reapplications, per-frame overhead or GPU frame times. Keep the center probe for this test. Windows compilation and in-game layout/performance not tested here.
Validation: git apply and reversal checked against the reconstructed 1.4.12 scanner_hud.rs (git blob 209ed9f); 15 logged bounds replayed with equivalent Python formula; all description offsets unchanged. Rollback: reverse this patch and restore the pre-refinement DLL backup.
