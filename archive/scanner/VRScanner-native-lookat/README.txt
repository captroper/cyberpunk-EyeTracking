VRScanner unified native look-at experiment
Requires all previous native patches, including scanner-pose.patch (scanner_aim_point returns (point, pose)).
Apply scanner-lookat.patch in repository root using git apply --check --ignore-whitespace then git apply --ignore-whitespace.
Only story_attention.rs changes. Rebuild with the existing VS2022 command. No Lua or REDscript changes.
Automatic while a fresh scanner request exists: reorient the local player's native look-at transform using the stock turn_toward function, preserving scripted attention and device/remote camera guards.
Legacy reach remains independent; scanner requests expire normally. Log marker: [scanner-lookat].
Experimental: patch application checked against supplied 0.2.8.5 source; not compiled or game tested here.
Rollback source: git apply -R --ignore-whitespace scanner-lookat.patch. Restore the pre-installation DLL for runtime rollback.
