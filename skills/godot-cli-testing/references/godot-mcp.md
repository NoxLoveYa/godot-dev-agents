# Godot MCP (`godot-mcp` server + `addons/godot_mcp` editor plugin)

Use it when the project's `opencode.json` has a `godot` block. Without it, use the command line
(`cli-reference.md`).

## Reach

Code Mode only: `await tools.godot.<tool>({...})` inside `execute`. `search({namespace: "godot"})` lists the tools
with their signatures. A direct call outside `execute` fails.

## Setup (per project, `<project>/opencode.json`)

```json
{"mcp":{"godot":{"type":"local","command":["<path>/godot-mcp.exe","--project","<project dir>","--godot","<godot-exe>"],"enabled":true,"timeout":60000}}}
```

- `godot-mcp.exe` is the MCP server, not Godot. Never kill it or `godot` by name; stop only the PIDs you started.
- The editor plugin lives in `addons/godot_mcp`; the owner enables it in Project Settings > Plugins. It writes
  `.godot/godot_mcp/bridge.json` while the editor is open.

## Tools that work without the editor plugin

| Tool | Use |
|---|---|
| `project_info({})` | project, Godot path and version, editor connected?, game status. Call it first |
| `script_check({})` | parse-checks every `.gd` with the project's Godot: `{ok, checked, failures:[{path, errors:[{message,line}]}]}`. This is the script check |
| `class_info({name})` | real properties, methods and signals of a built-in or `class_name` class: ask it before you guess an API |
| `project_find({...})` | who uses a file, which nodes have a type; run before you move or delete |
| `game_run({scene?, args?})` | start one windowed game process (one at a time); returns the first output and errors |
| `game_output`, `game_stop` | read the game's log; stop it |
| `game_scene_tree`, `game_node_get({node_path, properties})`, `game_node_set({node_path, properties})` | inspect and change live nodes |
| `game_input`, `game_time` (pause / step), `game_wait` (node, signal, value) | drive and time a running game |
| `game_screenshot({})` | quick look at the running window (not headless) |
| `game_performance` | fps and frame ms |
| `export_build` | release export (long: use the CLI through the heavy queue when the machine has one) |
| `test_run` | only for gdUnit4 or GUT projects |

## Tools that need the editor plugin (bridge.json present)

`scene_*`, `node_*`, `resource_save`, `project_settings_get` / `project_settings_set`, `input_action_set`,
`editor_screenshot`.

Error `Editor not connected: bridge.json does not exist`: the owner toggles Godot MCP off and on in Project Settings >
Plugins. Never restart the owner's editor yourself. Until it is connected, do the work in code (register an input
action at runtime) or edit the file by hand, and only when the editor does not have it open.

## Orders

- **After a script edit:** `script_check({})`, fix until `ok`, then the project's headless check scripts (CLI). Trust
  `failures`, not an exit code: a broken script can still exit 0.
- **Run and look:** `project_info` (if `game.running`, `game_stop`), `game_run({scene, args: ["--mute", ...]})`,
  `game_wait` or `game_scene_tree` until the scene is ready, `game_screenshot({})`, `game_stop({})`.
- **Live node:** `game_scene_tree` for the path, then `game_node_get` / `game_node_set`.
- **Repeatable pictures:** a capture scene (`scripted-captures.md`), not `game_screenshot`: it holds no `game_run` slot.
- **`script_check` failures in files you do not own** mean another agent is mid-edit: report them, do not fix.

## Known errors

| Error | Cause and fix |
|---|---|
| `Editor not connected: bridge.json does not exist` | plugin off or editor closed: see above |
| `game_run` refuses or returns old output | a game already runs: `project_info`, then `game_stop` |
| `script_check` reports a file you never touched | another agent's edit in the same checkout: report it |
| `game_screenshot` fails | the game runs headless: start it windowed |
