VRScanner 1.4.14 - spacing-only trial
Apply to the 1.4.13 DEVELOPMENT SOURCE, even if the game DLL has been restored to 1.4.12.
Keeps 1.4.13 framing_offsets exactly. Restores tick_framing byte-for-byte to 1.4.12, including braindance gate and original diagnostics/apply ordering. Removes 1.4.13 timing instrumentation. No new behavior otherwise; no Lua/INI changes. Diagnostic cross stays for this final test.
Verified against reconstructed source and distributed 1.4.13 patch: forward/reverse application, whitespace, and source comparison. Windows build/game tests not performed. Regression cause not confirmed.
