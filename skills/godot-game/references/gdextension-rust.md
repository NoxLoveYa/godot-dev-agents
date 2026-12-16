# GDExtension in Rust

Native code for hot paths (noise, scatter, simulation) that GDScript is too slow for. Written by `dev`.

## Layout and build

- `rust/` holds the crate; `rust/build.ps1` runs `cargo build --release` and copies the DLL to
  `addons/<ext>/bin/`. The `.gdextension` file in `addons/<ext>/` names the library per platform and the entry symbol.
- No C compiler on the machine (`cl.exe` missing)? A C library cannot be vendored: port it to Rust.
- Cargo builds are heavy: run them through the machine's queue when it has one (OpenChamber `heavy.cjs wait`, then
  `claim -- <command>`, kept in the foreground), with a cap.

## The locked DLL

- The open editor locks the loaded DLL, so the copy fails. The build script **renames the locked DLL aside** first
  (`<name>.dll` -> `<name>.old.<n>.dll`), then copies the new one in. Ignore the renamed files in git.
- New game processes (`game_run`, headless runs) load the new DLL. The open editor keeps the old one until it restarts.
- **Never restart the owner's editor.** Tell the owner the editor still holds the old build.

## Checks

- A headless script that loads the class and asserts known outputs (same input, same bytes) is the contract check.
- A change to the Rust API is a contract change: the GDScript callers and the design doc's contracts change in the
  same package.
