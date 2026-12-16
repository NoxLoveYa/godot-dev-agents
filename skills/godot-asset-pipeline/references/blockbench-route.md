# Blockbench route (Blockbench MCP): voxel and low-poly models

First choice for blocky, low-poly and voxel assets, and for anything an artist will open and tweak. Output is a `.glb`
(texture embedded, no animations) plus a `.bbmodel`.

## Reach

Code Mode: `tools.blockbench.*` (about 109 tools; list them with `search`). The Blockbench desktop app must be open.
Mostly used:

- `risky_eval({code})` runs JavaScript inside Blockbench. **Send code without comments.**
- Checks: `create_offscreen_view`, `set_camera_angle({view, position, target})`, `capture_screenshot({view, max_size})`.

## Project scripts (`tools/blockbench/`)

| File | Role |
|---|---|
| `lib.js` | a global (`window.<NS> = {build, rng, line}`). `build(spec, dirs)` packs every cube face into one texture atlas (from 64 px, doubled until it fits), paints 1 texel per unit with pattern painters, makes cubes and groups, writes the files, returns `{name, cubes, atlas}` |
| `models.js` | shared helpers, the registry `window.<NS>_MODELS = {name: () => spec}`, `window.<NS>_BUILD(names, dirs)` |
| `models_<theme>.js` | `Object.assign(window.<NS>_MODELS, {...})`: one function per model |

Load order: `lib`, `models`, the themed files; each file's text goes in through `risky_eval`. Then build:
`risky_eval({code: "<NS>_BUILD(['name'], {glb: '<project>/art/models', bbmodel: '<project>/art/blockbench'})"})`.
Output: `art/models/<name>.glb` and `art/blockbench/<name>.bbmodel`. A new model is one function in a themed file, so
rebuilding is one call and the asset is reviewable as code. Never edit the lib or another agent's themed file during a
wave.

## Cube spec

`{n, from: [x,y,z], to: [x,y,z], c: "#hex", p: pattern, amp, rot, origin, g: group, edge}`.
Patterns: noise, wood, leaf, stone, planks, shingle, brick, bark, glass, cloth (extend them in `lib.js`).

## Units and axes

1 unit = 1/16 m = one voxel = one texel. Y up. The model faces -Z (Godot's `look_at` forward). The origin is the
game's pivot (on the ground under the body, or the base centre).

## Group names drive the import script

A glTF import script (`art/models/blockbench_import.gd`, set on the `.glb.import` as `import_script/path`) reads names:

| Name | Effect |
|---|---|
| each top-level group | merges to one mesh (one draw call) |
| `foliage*` | wind shader |
| `glow*` | emissive |
| `water*` | semi-transparent |
| `part_*` | keeps a Node3D at its pivot, to animate in code |
| cubes named `tint*` | a second, recolourable surface |

Conventions are the project's: write the table in its tools README and keep it in step with the import script.

## Traps

- **Import suffixes.** Never end a node or group name with a Godot import suffix: `_wheel`, `_col`, `_colonly`,
  `_convcol`, `_navmesh`, `_occ`, `_rigid`, `_loop`, `_vehicle`. `part_wheel` became a `VehicleWheel3D`.
- **Duplicate names.** Groups and cubes need different names, and no two nodes the same name, or the importer renames
  them.
- **Async texture.** `Texture.fromDataURL` is async: `build` must await it before it exports.
- **Stale editor imports.** The open Godot editor may miss a new `.glb`; the headless import below fixes it.

## After a new `.glb`: fix the imports

1. `<godot-exe> --headless --path <project> --import`.
2. A `tools/blockbench/fix_imports.ps1` that, per `.glb.import`: sets `import_script/path` to the import script and
   `gltf/embedded_image_handling=3` (crisp, uncompressed embedded textures); deletes
   `.godot/imported/<glb>-*.md5` to force a reimport; removes stale `*_0.png`; runs `--headless --import` again.
3. The contract check (`gltf-import.md`, `../SKILL.md` rule 4).

## Checks

1. The build's return value: cube count and atlas size match the plan.
2. A Blockbench offscreen view at the planned angles (side, top, three-quarter, close-up).
3. An in-game capture (`godot-cli-testing`, `references/scripted-captures.md`) in the game's materials and light.
4. The headless import is clean and the contract script passes.
