# Build validation — 2026-12-12

Evidence: user-provided Build-Isolated.ps1 console output; sanitized summary only, no raw personal paths published.

- Source: 29f68323fe9a2a825a1670dbbd8ae021797d59b3 (recovered 0.2.8.5)
- Fresh checkout, six recursive submodules matched recorded pins.
- Rust/Cargo 1.93.0 x86_64-pc-windows-msvc; LLVM 21.1.8; CMake 4.4.4; MSVC 19.44.35230.0; MSBuild 17.14.60; Git 2.52.0.windows.1.
- Patched SDK tree c58aadc60a69365affa714e3bda0ec691bff10b6 verified by xtask. DLSS SDK commit 374959484e79a640feaba44c93ac8cfb0a03f5b5.
- Release target cyberpunkvrport_stereo built; xtask additionally built XINPUT9_1_0.dll and nvngx.dll_dlssnr.dll helper because fresh output lacked the loader. Do not deploy those for a DLL-only comparison.
- Native DLL: build/scanner-vs2022/bin/red4ext/plugins/cyberpunkvrport/Release/cyberpunkvrport.dll
- SHA256: FA0725C589EE01107E4A26D4BC1A6EF20C40A766432F24D71BF671A0E2A4C864
- Historical installed DLL SHA256: E6DDBA6249F82B8322021E4A911AC4A24F5CDF44D803193D590CD65B2DFDE224
- Result: build passed; byte identity failed; behavioral equivalence untested. Nonfatal compiler and CMake warnings. No deployment performed. Backup-KnownGood execution not evidenced in this transcript; verify before any swap.
- Next gate: verify backup and installed baseline hashes, replace only the DLL for controlled desktop startup/log inspection, then one batched VR test if desktop passes. Restore historical DLL if any issue. Preserve game settings, saves, loader, helpers and all other mod files.
- Do not tag a verified stable release yet. Do not attempt to make hashes match by arbitrarily changing code; paths, linker metadata and dependency inputs can differ.

## Post-build comparison
Both DLLs are 43,029,504 bytes; original remains installed at its recorded hash, fresh build hash unchanged, Git status clean. Known-good directory and 15,420,153-byte ZIP exist; contents will be reverified before deployment. Equal length is not proof of functional equivalence. Use scripts/scanner/Test-ValidationDll.ps1 for hash-gated test and rollback of this exact candidate. No game launch or other component changes. Desktop and VR results pending. Script has not yet been executed on Windows.
