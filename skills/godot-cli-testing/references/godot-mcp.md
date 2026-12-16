# Godot MCP (`godot-mcp` server + `addons/godot_mcp` editor plugin)

Use it when the project's `opencode.json` has a `godot` block. Without it, use the command line
(`cli-reference.md`).

## Reach

Code Mode only: `await tools.godot.<tool>({...})` inside `execute`. `search({namespace: "godot"})` lists the tools
with their signatures. A direct call outside `execute` fails.

## Setup

The server is [orebron/godot-mcp](https://github.com/orebron/godot-mcp): one Go binary, Godot 4.4 or newer, no other
runtime. The editor plugin ships with it, in the same repository and release. Setting it up in a project:

1. **Binary**, once per machine: the archive for the OS from the repository's Releases page, or
   `go install github.com/orebron/godot-mcp/cmd/godot-mcp@latest`.
2. **Plugin**, once per project: copy the repository's `addons/godot_mcp/` into `<project>/addons/` (the release also
   has it as `godot_mcp_addon_<version>.zip`). Its `plugin.cfg` version should match the binary's release. Commit it
   with the project; `.godot/` stays ignored.
3. **Enable**: the owner turns on Godot MCP in Project > Project Settings > Plugins. The Output panel then shows
   `Godot MCP: listening on 127.0.0.1:6510`, and the plugin writes `.godot/godot_mcp/bridge.json` (port and token)
   while the editor is open.
4. **Client**: add the server to `<project>/opencode.json`, then reload the project in OpenChamber (or restart
   OpenCode):

   ```json
   {"mcp":{"godot":{"type":"local","command":["<path>/godot-mcp.exe","--project","<project dir>","--godot","<godot-exe>"],"enabled":true,"timeout":60000}}}
   ```

   Without `--godot` the server tries `GODOT_PATH`, then `PATH`, then the usual install folders (Steam included).
   `--tools project,game` (or `GODOT_MCP_TOOLS`) offers only the tools that need no editor. `godot-mcp config
   --project <dir>` prints a Claude-style `.mcp.json` block: take the paths from it, not the format.
5. **Check**: `project_info({})` shows the Godot version and whether the editor is connected.

- `godot-mcp.exe` is the MCP server, not Godot. Never kill it or `godot` by name; stop only the PIDs you started.
- Steps 1, 3 and 4 change the owner's machine or editor: an agent copies the plugin and writes `opencode.json` only
  when the brief says so, and hands the owner step 3 as one exact instruction.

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
action at runtime) or edit the file by hand, and only when the editor does not have it open: the editor's next save
overwrites a scene changed on disk behind it. Editor edits through the MCP go into the editor's undo history, and
there is no undo tool: revert your own change by making the opposite one.

`game_*` tools never need the plugin: `game_run` launches a harness from `.godot/godot_mcp/run/` that adds a bridge
node and dials back to the server, so nothing is added to the project and an exported game never opens a bridge.
`game_run` can also run headless; `game_stop` ends the game and the processes it started.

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
| `nothing answers on 127.0.0.1:<port> (bridge.json may be left over from an editor that crashed)` | the editor crashed or closed without removing `bridge.json`: the owner reopens the editor or toggles the plugin |
| `godot-mcp` tool group missing (`scene_*`, `node_*`) | the server runs with `--tools` or `GODOT_MCP_TOOLS` that leaves the group out |
| Plugin not in Project Settings > Plugins | `addons/godot_mcp/` missing or misplaced: copy it per Setup step 2 |
| `game_run` refuses or returns old output | a game already runs: `project_info`, then `game_stop` |
| `script_check` reports a file you never touched | another agent's edit in the same checkout: report it |
| `game_screenshot` fails | the game runs headless: start it windowed |
