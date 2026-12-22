---
name: godot-cli-testing
description: "Run, test and capture a Godot 4 project as an agent: the Godot MCP (script_check, game_run, live nodes) when the project has it, the command line otherwise and for headless check scripts; headless -s tests with PASS/FAIL, --fixed-fps determinism, scripted capture scenes with a shots file and GPU timings, Movie Maker for video, numeric metrics against reference images, interleaved GPU perf A/B, soak tests, parallel regression runs, the windowed-run focus warning, PowerShell and encoding traps. Use whenever an agent runs, tests or captures a Godot project."
---

# Running Godot as an agent

Two ways in. **The Godot MCP** when the project's `opencode.json` has a `godot` block (`references/godot-mcp.md`):
`script_check` is the script check, `game_run` and the live-node tools run the game. **The command line** when it has
none, and always for headless check scripts and import / export. Kinds of run:

| Run | How | Window | Use |
|---|---|---|---|
| **Script check** | MCP `script_check({})`, or `--headless --path <project> --import` and grep the log | none | after every script edit |
| **Headless test** | `--headless --path <project> [--fixed-fps 60] --script <tools>/test_x.gd [-- args]`; pass = a line ending in `: OK` or `PASS` | none | logic, contracts, data, behaviour; the default check |
| **Import / export** | `--headless --path <project> --import` / `--export-release` / `--export-pack` | none | after new assets; builds |
| **Scripted capture** | a capture scene and a shots file (`references/scripted-captures.md`) | **yes** | repeatable pictures, GPU time per shot |
| **Movie Maker** | `--write-movie` | **yes** | video, frame-perfect sequences |
| **Game run** | MCP `game_run` / `game_screenshot` | **yes** | a quick look, live nodes |

Commands, flags and the script shape: `references/cli-reference.md`.

## Rules

1. **Headless first.** Everything that is not a picture or a frame time is a headless test. A long behaviour runs in a
   headless script with `--fixed-fps 60` (simulated time runs faster than real time). Exit code -1073741819 at
   teardown is a known harmless crash: read the result lines, not the code.
2. **Windowed runs steal focus.** Every windowed Godot run opens a focusable window that can pull the owner out of a
   fullscreen game; window-guard scripts and no-focus settings did not stop it. Run windowed only when the owner asked
   or the brief's result is a picture; get many shots from one launch, and say how many launches you ran. On a GPU
   shared by several agents expect very slow frames. Capture game windows only, never the screen.
3. **Independent runs start together.** Headless scripts of one commit are started at the same time, never queued one
   behind another. A run that builds nothing may use its own folder; where the machine enforces one job per checkout,
   each run gets its own detached worktree (`git worktree add --detach <dir> <commit>`), removed after. The exception
   is a run that truly shares a file it writes (the same `user://` file, the same import cache): give it its own path
   or run it alone. Perf measurements run alone (`references/perf-ab.md`).
4. **Heavy jobs** (cargo builds, release exports) go through the machine's queue when the project or the brief
   names one, kept in the foreground. Do not search the disk for a queue nobody named.
5. **Tests never write `res://` content or the player's `user://` files.** Temp paths, `persist = false`, throw-away
   instances, outputs in `tools/<area>/out/` (gitignored). A test once overwrote and deleted a real scene.
6. **Determinism:** `--fixed-fps 60` for anything that simulates time; seed every RNG before deferred spawns; wait in
   frames (`await process_frame`) or physics frames, never wall-clock seconds.
7. **Autoloads in `-s` scripts:** reach them with `root.get_node("Name")`; never use the autoload's global identifier
   statically in a `-s` script.
8. **Small results.** Print `PASS` / `FAIL` lines and one summary line; exit code 1 on any failure. Report counts and the
   failing lines, not whole logs.
9. **Stop only processes you started**, by PID, never by window title or image name.

## Routing

| The task | Load |
|---|---|
| The Godot MCP: tools, orders, errors, setup | `references/godot-mcp.md` |
| Flags, the SceneTree script shape, user args, exit codes | `references/cli-reference.md` |
| Writing a headless test (assertions, fixtures, main-scene tests, determinism) | `references/headless-tests.md` |
| Repeatable pictures: capture scene, shots file, `report.json` | `references/scripted-captures.md` |
| Video, frame-perfect sequences, Movie Maker | `references/movie-maker-shots.md` |
| Contact sheets, numeric metrics against reference images, written verdicts | `references/metrics-and-references.md` |
| GPU / CPU timing, interleaved A/B on a shared GPU | `references/perf-ab.md` (more in the `godot-performance` skill) |
| Soak test, regression runs | `workflows/soak-and-regression.md` |
| PowerShell, process, encoding and Windows traps | `references/windows-powershell.md` |

## Minimal check (what a coder runs by default)

1. `script_check({})` (MCP) or `--headless --path <project> --import` after new scripts, `class_name` changes or
   assets; grep the output for `ERROR|SCRIPT ERROR|Parse Error`.
2. The area's headless tests once (or the regression runner with `-Only <names>`).
3. Nothing windowed unless the brief allows it.
