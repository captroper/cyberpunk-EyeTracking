VRScanner 1.4.7 cleanup and 0.2.9 migration preparation

Run Finalize-Scanner.ps1 with the game closed. It expects the 1.4.14 source,
1.4.7 Lua, and the Pre-CenterProbe DLL backup. The combined patch removes
all 1.4.8-1.4.14 changes and the 1.4.7 projection/parallax sampling only.
It retains the working anchor and parallax calculation, settings and offsets.
It backs up the current DLL, Lua, INI, settings, source delta and untracked
files before restoring the original 1.4.7 DLL. It builds the cleaned source
and installs the cleaned DLL and Lua only after a successful build.
Do not repeat the rollback after it has been applied. If any check fails,
stop and report the output. The scripts have not been executed on Windows.

Prepare-Migration.ps1 clones the exact 0.2.9 tag into a separate repo (no
submodules initially), exports the cleaned local source changes and the new
Rust source for inspection, and packages the inputs for migration. It does
not upgrade the game, replace the upstream mod or install anything in it.
Review the exported archive before sharing; it includes changed source and
untracked nonignored files from the development repo, not the whole game.

Keep the current game installation until the migration is ready and a full
backup of the game and saves has been made. No headset test is necessary
for these steps. Further source cleanup is deferred to migration review.
