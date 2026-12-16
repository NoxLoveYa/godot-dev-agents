# Scripted captures (the preferred way to get repeatable pictures)

A capture scene reads a shots file, places the camera and world state per shot, saves one PNG per shot and writes a
report with timings. One launch gives many shots. Use it before Movie Maker (`movie-maker-shots.md`, for video and
frame-perfect sequences) and before `game_screenshot` (a quick look only).

Why: the same camera and time of day before and after a change, many shots per launch, GPU time per shot, and no hold
on the single `game_run` slot of the Godot MCP.

## Command

```powershell
& tools\lookdev\capture.ps1 -Shots <shots.json> -Out <dir> [-TimeoutSeconds 240] [-Resolution 1600x900]
```

The script starts `<godot-exe> --path <project> --resolution 1600x900 res://tools/lookdev/capture.tscn -- --mute --shots=<file> --out=<dir>`
as its own windowed process and kills it **by PID** on timeout. It reads the exe from `GODOT_EXE`; the default is the
High preset. Graphical captures run at 1600x900 High, muted; checks without graphics use `--resolution 960x540` with
the project's low preset.

## Shots file

```json
[{"name": "noon_dock", "time": 12.5, "pos": [3, 1.3, 13.5], "look": [11.5, 3.2, 20.5], "fov": 60}]
```

Optional keys: `preset`, `wait` (extra frames to settle), `reduce_motion`, `sequence: {frames, interval}` (writes
`<name>_00.png`, `<name>_01.png` ...), `follow: {...}` (follow an actor). Add the project's own state keys (season,
weather) in the same shape.

## Output

`<out>/<name>.png` and `<out>/report.json`: build time, and per shot `fps`, `gpu_ms`, `cpu_ms`, draw calls. Compare
cost by `gpu_ms`; fps is capped by the display.

## Writing a capture scene

- A scene outside the shipped game (`tools/lookdev/`) that instantiates the main scene or a module, parses `--shots=`
  and `--out=` after `--`, and loops: set state, place the camera, wait the settle frames (90+ for SDFGI, TAA and
  temporal fog), save the viewport image, record the timings.
- Sister scenes per feature (avatar, grass, fish, menu) share the shots format.
- Create the output folder inside the script; never write under `res://`.
- Mute audio (`--mute` handled by the scene) so a run is silent.

## Reporting honestly

Say when a run was muted (sounds never heard) and when only stills were checked (shimmer and motion never seen).
Capture game windows only, never the screen.
