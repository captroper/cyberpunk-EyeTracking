Replaces only vrport_scanner_hud.reds, based on the prior description layout patch.
Slot 1 moves the scanning child of scannerDetailsGameController, not the root whose capture follows it. Slot 4 moves RAM and target name together, preserving authored target-name offset (0,-482). Slot 6 uses the explicit network_scan/scanner/description_text_container path. No changes to DLL, gaze or reticle.
Suggested initial settings (preserve scale):
xr_scanner_details=-500.0,0.0,1.000
xr_scanner_memory=0.0,150.0,1.000
xr_scanner_desc=0.0,-200.0,1.000
Other slots unchanged. Back up existing script before replacing. REDscript compile and in-game layout untested.
