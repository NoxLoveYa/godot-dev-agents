---
name: godot-asset-pipeline
description: "Assets into Godot 4: the model routes (Blockbench MCP, procedural Python generators, Blender through the blender agent, CC0 assets; no preferred order), glTF scene import options, patching .glb.import (animation loop modes, LOD generation, extracted texture compression), animation and node naming, CC0 sourcing through the Poly Haven API and others, licences and credits, Git LFS, export include filters and the export smoke test. Use when a design needs models, textures, sounds or data files, or an export drops them."
---

# Asset pipeline (Godot 4)

`gd-modeller` plans each asset from `workflows/asset-brief.md`, builds it or hands a Blender build to the `blender`
agent, then imports and checks it.

## Rules

1. **Route per asset, no preferred order:** the tool the brief or the project names, else the one that fits.
   **Blockbench MCP** suits voxel, blocky and low-poly models (`references/blockbench-route.md`); a **procedural
   Python generator** suits parametric shapes, families of variants and anything regenerated with new numbers
   (`references/procedural-generators.md`); **Blender**, through the `blender` agent, suits hand-shaped meshes,
   sculpts and retopology (`references/blender-route.md`); a CC0 library asset when one fits. Write the route and why
   into the plan.
2. **Generators are deterministic** (fixed seeds, byte-identical reruns), parametric (numbers as constants at the top),
   and own their output files; nobody hand-edits generated files.
3. **Import settings are code:** `.glb.import` patches applied by a script after the first import, then a second import
   (`references/gltf-import.md`). Never rely on clicks in the import dock that nobody can repeat.
4. **Every asset has a contract** checked headless (node names, surfaces, bone count and names, animation names /
   lengths / loop modes, AABB, triangle count) and a render the builder looks at.
5. **Licences before use:** source URL, author, licence, edits recorded per file; CC0 / PD first; CC BY with the full
   attribution line; never NC / ND / unknown (`references/sourcing-and-licences.md`).
6. **Binaries in Git LFS**; raw downloads outside the project and gitignored.
7. **Exports carry data files** (`include_filter`) and pass the smoke test (`references/export.md`).

## Routing

| The task | Load |
|---|---|
| Import options, `.import` patching, loop modes, LODs, texture compression, naming suffixes | `references/gltf-import.md` |
| Blockbench MCP models: scripts, cube spec, atlas, group names, import traps | `references/blockbench-route.md` |
| Writing a generator: SDF / marching cubes / lathe, UVs, baked textures, skeleton, skin, animations, GLB writer | `references/procedural-generators.md` |
| Blender builds: the Godot side of the hand-off to the `blender` agent, naming, import patch | `references/blender-route.md` |
| Poly Haven / ambientCG / OpenGameArt / Internet Archive, licences, credits, Git LFS | `references/sourcing-and-licences.md` |
| Export filters, `ResourceLoader.list_directory`, smoke test | `references/export.md` |
| Planning and building one asset | `workflows/asset-brief.md` |
| Regenerate and re-import an asset | `workflows/regen-and-import.md` |
