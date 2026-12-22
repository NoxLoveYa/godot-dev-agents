# Asset plan and build checklist (one agent: gd-modeller)

`gd-modeller` plans each asset and builds it, or hands a Blender build to the `blender` agent with this plan as its
spec. The plan is written first (in the asset's notes or the report), so the owner or the orchestrator can check the
numbers. A brief from the orchestrator may
carry some of these lines already: keep them, fill the rest. One plan per asset (or clip); independent assets are
built in parallel, one per live app and the rest headless.

## 1. Plan

```
# Asset: <id> (<one-line idea>)

Route: <Blockbench script | generator script | Blender (the blender agent) | library asset + edits>, because <why>.
       No preferred order: the brief's or the project's tool, else the one that fits.
Goal: <what it is in the game, where it is seen, from how far>.

Frame
- Units metres, +Y up (glTF), facing <-Z>, origin <on the ground under the body | at the base centre>.
  (Blockbench: 1 unit = 1/16 m.)
- Bind pose: <pose>.

Shape (numbers)
- Overall: length <m>, height <m>, width <m>.
- Profile / sections: <table of stations: position, half-width, half-height> or <SDF parts: name, centre, radii, blend>
  or <cube list with groups>.
- Details that must read at <distance>: <list>.
- Never: <the faults to avoid: stacked cylinders, mirrored seams, floating parts, ...>.

Budget
- Triangles: <n> (LOD0); LODs: <none | n levels with ratios>.
- Textures: <2048> albedo / normal / ORM, <VRAM compressed>; Blockbench: one atlas.

Materials
- <slot>: <albedo idea, roughness, double-sided?, alpha scissor?>.

Rig and animation (if any)
- Bones (names exactly): <list>. Animations: <name> <length s> <loop | once>, <what moves>.
- Names the game code looks up: <node names, groups such as part_*, foliage*>.

Files
- Writes: <art/models/id.glb>, <tools/.../generate_id.py | tools/blockbench/models_<theme>.js>, <patch_import.py>.
- Reads only: <shared kit / lib / common writer>. Never edits: <shared files>.

Import
- `.glb.import`: loop modes <...>, `meshes/generate_lods=<false>`; extracted textures `compress/mode=2`, normal map
  flagged; Blockbench: the import script and `fix_imports` step.

Credits: <none (procedural) | source, author, licence per file>.
```

## 2. Build

1. Build the asset by the route. Rebuild is one call or one command (`workflows/regen-and-import.md`).
2. Import, patch, import again; the log has no ERROR / WARNING lines.
3. Headless contract check: node layout, bone names and count, animations with lengths and loop modes, AABB, triangle
   count. Two generator runs give identical bytes.
4. Renders: side, top, three-quarter, close-up of <edge>, low side view for <gaps>; in the route's own viewport, then in
   Godot with the game's materials and light (capture scene).
5. Credits rows (or `docs/credits_pending/<id>.md` during a wave).

## 3. Report

Paths, the contract output, the renders, credits rows, and a **"did not go as briefed"** list first. A number you could
not hold is a failed check: say so, do not round it away. You do not commit; the orchestrator does.
