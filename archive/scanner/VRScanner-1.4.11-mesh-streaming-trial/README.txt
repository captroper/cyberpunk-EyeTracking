VRScanner 1.4.11 - mesh streaming trial
Incremental patch for the compiled 1.4.10 source tree, not 1.4.8.

The 1.4.10 logs confirmed device classification but no loaded resource tokens.
This patch uses the existing TokenRef::find/load_async APIs and holds pending
strong references across up to six attempts spaced 350 ms apart. Up to 32
mesh requests per selection. No synchronous waiting for resource completion.
Reject missing, failed, invalid or partial mesh geometry; baseline layout
remains until all valid bounds are available. Requests are released on
completion, terminal failure, timeout, anchor change or target change.

No change to adaptive offset formula, NPC layout, anchor or renderer.
Keep the 1.4.10 Lua and INI and the magenta diagnostic marker.

Apply scanner-mesh-streaming.patch from the repository root using git apply.
Use your existing Windows Release build. Replace only the game DLL after
backing up the installed 1.4.10 DLL. Inspect [scanner-framing] lines after
holding a device selected for at least three seconds. Log contains mesh
path hashes and token lookup/load status, pending retries, and final bounds.

Validation: inspected exact resource API and reconstructed 1.4.10 source;
patch application and reverse checks passed, git diff --check passed.
Not compiled or run in Windows/Cyberpunk. No guarantee the selected device
uses valid loadable CMesh paths; the new diagnostics help distinguish failures.
