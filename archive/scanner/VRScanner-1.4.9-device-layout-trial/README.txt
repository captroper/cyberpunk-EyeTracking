VRScanner 1.4.9 device data panel layout trial
Apply after 1.4.8. Native scanner_hud.rs only. Keeps the magenta marker.
Preserve xr_scanner_details=-650.0,350.0,1.000 and all other settings.
Adds +200 authored Y units only for ScannerObjectType.DEVICE, with no extra offset for PUPPET or other types, missing RTTI or braindance. The scanner type notification reapplies the layout after the game's update.
The offset is experimental and not measured from a bounding box. Does not move the quickhack list, description, or RAM/name. No Lua changes.
Patch application checked on baseline scanner_hud.rs plus compact-layout and 1.4.1 patches. Native compilation and in-game behavior are not tested.
Log: [scanner-device-layout] type=... extra_y=...
