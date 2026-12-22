# Manual installation — Deluxo V59 (2026-12-22 working snapshot)

This is the exact installed Deluxo payload archived from the working VODKA installation on December 22, 2026. No gameplay changes were made.

## Requirements
- GTA VI Story Mode, Windows x64, game build 1.0.2.1.
- A runner capable of loading VISE, including Luau and runtime streaming/VFS plugins. VODKA is the verified runner; other compatible Windows runners may use the same package but have not been live-tested. Linux native runners are not supported by this Windows ASI snapshot.
- VISE 0.9.0 (tested setup). Vise Forge and original game archive edits are not required.

## Install
1. Exit the game and launcher/runner. Back up existing Deluxo and VISE files.
2. Locate the actual runner executable folder, not the game data folder containing original RPF archives. For VODKA this contains vodka.exe; some runners use bin.
3. If VISE is not installed, install its compatible Windows runner bundle from https://github.com/letilav0/VISE/releases/tag/v0.9.0. A separate tested VISE dependency archive is provided for recovery/reference. Do not blindly overwrite an existing XInput proxy or loader. Use the runner's documented loader installation path.
4. Extract Deluxo-V59-manual-install.zip. Merge its mods, scripts and plugins folders into the runner executable folder, preserving their nested paths. Do not flatten them or replace unrelated mods. Keep the catalog at mods/stream/addon/Sav-Deluxo-V59-Coquette/am_electronics.ztyp and drawables at mods/stream/Sav-Deluxo-V59-Coquette/addon/.
5. Ensure the existing vise-vfs.ini has enabled=true, enable_stream_overrides=true, stream_dir=mods/stream under [vfs]. The tested setup uses allow_rpf_overrides=false. Merge these settings rather than replacing other runner settings.
6. Start the runner normally, load Story Mode, then press Shift+= (the + key) to spawn. B toggles flight; P opens console settings; O opens radio; I opens the station list where supported; arrows operate the active menu. Phone / personal audio depends on game support.
7. Verify vise.log loads the plugins and Deluxo scripts; test spawn in Story Mode. Remove only backed-up obsolete Deluxo duplicates if necessary.

## Source and recovery
- Source/scripts contains the live Luau files, including map libraries.
- Source/radio-bridge contains the C++ bridge, header, tests and licenses; see its README for build commands.
- The editable-model archive contains V59 authoring meshes, wings/cyan-bar Blender files, map source and development scripts. Some generators/tests reference earlier stages and local paths; they are archival, not a turnkey clean-room build recipe.
- SHA256-inventory.csv identifies the exact installed files; SHA256SUMS.txt checks downloadable archives.
- The native radio bridge has build-specific checks. Other runners/builds need separate verification.

## Uninstall
With the game and runner closed, remove only matching Deluxo files listed in the inventory, or restore your previous backups. Do not delete unrelated mods or the runner's existing VISE files. No original game archives are modified.
