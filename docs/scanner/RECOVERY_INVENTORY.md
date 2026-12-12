# Local recovery inventory — 2026-12-12

Evidence: user-run inventory after successful live session. Only selected non-sensitive facts recorded. All files below remain local unless separately imported.

## Source revisions
- Reference 0.2.8.5: 50d005d9b7ebc5b84e8a1c8892eef413eafcf67f, clean tracked tree; submodules not initialized in reference clone.
- Development 0.2.8.5: same base, branch scanner-targeting-experimental, 15 tracked files changed (553 insertions/26 deletions), 1 untracked eye_pointer.rs.
- Migration 0.2.9: d0b863bac1396244467a9dfdf0a5f15b80a8b8e4, detached HEAD, 12 tracked files changed (281 insertions/17 deletions), 1 untracked eye_pointer.rs.
- Both development caches: Visual Studio 17 2022, x64, CVR_RUST_VRIK=ON. Reference has no initialized submodule checkout. Build identity and exact flags not fully verified.
- The recovered native tree may include experiments not represented in the working DLL. Archive branches are snapshots, NOT release branches.

## Common modified or new files
- rust/crates/cvr-ffi/src/hud_natives.rs
- rust/crates/cvr-ffi/src/mechanics.rs
- rust/crates/cvr-ffi/src/mechanics/hud_panel.rs
- rust/crates/cvr-ffi/src/mechanics/scanner_hud.rs
- rust/crates/cvr-ffi/src/natives.rs
- rust/crates/cvr-gpu/src/hud_panel.rs
- rust/crates/cvr-render/src/hud_frame.rs
- rust/crates/cvr-rig/src/vrik/reach.rs
- rust/crates/cvr-rig/src/vrik/story_attention.rs
- rust/crates/cvr-rig/src/vrik/weapon_aim.rs
- rust/crates/cvr-xr/src/eye_gaze.rs
- rust/crates/xtask/src/release.rs
- rust/crates/cvr-ffi/src/mechanics/eye_pointer.rs

## Additional 0.2.8.5 changes
- rust/crates/cvr-ffi/src/mechanics/lobby_holo.rs
- rust/crates/cvr-ffi/src/mechanics/menu_core.rs
- rust/crates/cvr-ffi/src/mechanics/menu_main.rs

## Recursive submodule revisions (both development trees)
- externals/RED4ext.SDK: 26cf86702647c06bae2f1a92cb5affc64ab65d23
- externals/cp2077_debug_draw: 820594cccec185e5f05d1a6a73d8616a1a3064dd
- externals/cp2077_debug_draw/deps/cyberpunk_cmake: 9d97027088e0aa104d51ee1fb8c15647000d70d7
- externals/cp2077_debug_draw/deps/red4ext.sdk: 0ae49f4cc9edcbb18132185e58b99ec9482fa46c
- externals/minhook: d94c64d32ea37bc4f5ee47d580709f70c6fb6080
- externals/wrpuppets-fbt-ik: 39f65bef1f46b0ea945dbd46aafbe4c7aaf89b8d

## Archive integrity manifest

| File | Bytes | SHA256 |
|---|---:|---|
| CyberpunkVRPort-0.2.8.5.zip | 400353804 | 927547C205134FB6C6511586445703CC9273769D224179DEFDCC4F10F18141A6 |
| CyberpunkVRPort-0.2.9.zip | 404344131 | 0E605630FF90D8B22190EC08C6CCB815D206D7C9FF501CF5DC97A613FD6DF4C4 |
| VRScanner-029-CET-only.zip | 9437 | 9A01E1158D010A8BB9B3019F5923715D6C0893BA0DB2E7CC1BA3020A3DCFA6B1 |
| VRScanner-029-desktop-settings.zip | 10689 | 15AD0FD4AC8E3C50E70C962FEA1CDE227BA66E0C5708E215A91485ADE14AB442 |
| VRScanner-029-migration-candidate.zip | 26013 | 02F113B4D1D18E1398483C984E40885AF8665A70E21B5160847C6971A9C06E52 |
| VRScanner-1.4-reading-assist.zip | 12346 | 2470C0BE943C4FCB0C15F3D5BEAF75455695216281AF4A5DCEDC7C038C159B66 |
| VRScanner-1.4.7-parallax-trial.zip | 12887 | 287E2F3E3326FA70D14B809BE0518087ABB48278CF0FC9FBB063116C97A96723 |
| VRScanner-1.4.8-canvas-center-probe.zip | 2037 | 60AE34A98E78BCC4D5F9927E98870B59412B06B7713EC201A728E080CFA9A36D |
| VRScanner-1.4.9-device-layout-trial.zip | 2447 | 16FC86872DCA304673F418E9B19009A773DF1FA8C80C9148278A7767ADD30FC8 |
| VRScanner-1.4.10-adaptive-framing-trial.zip | 6418 | 353466ACA39326EE429FDF6830C195B4BA963659265C9A8234989D803ECEDC52 |
| VRScanner-1.4.11-mesh-streaming-trial.zip | 4794 | B268186A40F39E9A8ED0570E9F47B77E2311B4AA1D6B093F9FBC6799C477A5F0 |
| VRScanner-1.4.12-camera-helper-trial.zip | 1774 | BE0FDE3B866EC1263E0E0250FE6892B33C4E2CF092914ADD72C83C17D282EF0A |
| VRScanner-1.4.13-framing-refinement.zip | 2440 | 97EE9AF080A1587A5F76FAC92816EA2EBC8A0C311F7B7AFC61F82D6401FE6DF7 |
| VRScanner-1.4.14-spacing-only-trial.zip | 1740 | FC94B5DD7D9F78FBD7D6EB36C259C069547F79EB33BD8132F28109FA2D00D079 |
| VRScanner-1.4.7-cleanup-and-migration-prep.zip | 22309 | E5D7599A91BB5B69DB1E539202F328E8B44AB4EDE12BC2B4082B6A058D0A384C |

Backup DLLs: legacy 43,029,504 bytes E6DDBA6249F82B8322021E4A911AC4A24F5CDF44D803193D590CD65B2DFDE224; migration 43,254,272 bytes 1AEB6C065B7323C052CA4C98BAAEAADF34D37D6B0A7AC1BC4C4F96F18A1876B5.

## Recovery workflow
Stage only enumerated modified/new source and two known-good installed scripts in independent local clones using scripts/scanner/Stage-Recovery.ps1. Review staged/committed source for secrets and third-party code before pushing. No game changes. The 0.2.9 scripts and archive contents are not yet reviewed or imported. Do not treat package paths as verified release integration until packaging is inspected.

## Published recovery
Both commits published and verified remotely: 29f68323fe9a2a825a1670dbbd8ae021797d59b3 and 229d291749f0700a6fa8cf2514950f899f307844. See SOURCE_MAP.md. No raw console transcript was committed.
