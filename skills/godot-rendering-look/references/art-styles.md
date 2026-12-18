# Art styles: engine settings per look (Godot 4.8)

Which renderer, project settings, viewport setup, Environment, lights, materials, shaders and import options give each
common look, so a project can be set up in a style without new research. Every name in these files (each `settings`
block, each backticked setting path, `Class.member` and import key, each shader and GDScript block) passes
`scripts/check_art_style_settings.gd` on Godot 4.8 stable ([Checking the names](#checking-the-names)). Behaviour
marked **(verified)** is tested by that script; unmarked behaviour comes from the 4.8 docs and common practice and was
not measured in a running game; **(unverified)** marks the less certain claims. Values are starting points: tune them
against the reference image (`workflows/look-dev-loop.md`).

## Files

| Styles | File |
|---|---|
| PS1 / PSX, PS2 / early 2000s, pixel-art 3D, 2D pixel art | `art-styles-retro.md` |
| Flat-shaded low-poly, cel / toon / anime, hand-painted, voxel, stylised realistic | `art-styles-stylised.md` |
| Shared parts: low-res pipelines, post order, outlines, AA and filtering, import presets, stepped animation, mixing styles | this file |

The realistic Forward+ baseline (AgX, SDFGI, volumetric fog, TAA) is `environment-and-light.md`.

## Pick table

| Style | Renderer | Resolution | Light | Post |
|---|---|---|---|---|
| PS1 / PSX | Compatibility | 320x240 whole window | per-vertex, prelit vertex colours, no shadow maps | dither + 15-bit colour (canvas pass) |
| PS2 / early 2000s | Mobile | 3D at ~0.5 scale, bilinear | vertex colours + lightmaps, blob shadows | glow, depth fog |
| Flat-shaded low-poly | Forward+ | native, MSAA 4x | soft shadows, SSAO, optional SDFGI | AgX, depth / height fog |
| Cel / toon / anime | Forward+ | native, MSAA 4x | ramp in `light()`, crisp shadows, flat ambient | outlines, Linear tonemap |
| Pixel-art 3D | Forward+ | 640x360 SubViewport, x3, snapped ortho camera | toon bands, hard shadows | 1 px depth / normal outlines |
| Hand-painted | Mobile or Forward+ | native, MSAA | painted into albedo, wrap diffuse, soft shadows | soft glow, height fog, saturation |
| Voxel | Forward+ (Mobile without GI) | native, MSAA | baked vertex AO, PSSM shadows, optional SDFGI | depth fog at the view distance |
| 2D pixel art | Compatibility | 320x180 or 640x360 viewport stretch | 2D | none |
| Stylised realistic | Forward+ | native, TAA | realistic baseline | saturation, glow, tinted fog |

## Reading the `settings` blocks

```settings
[project]                    ; project.godot keys; enum settings take the number the comment names
rendering/scaling_3d/mode = 5        ; Nearest
[Environment]                ; properties of that class (inherited ones too); UPPER_CASE values are its constants
tonemap_mode = TONE_MAPPER_LINEAR
[texture import]             ; keys under [params] of a .png.import ([scene import]: .glb.import)
compress/mode = 0            ; Lossless
```

Write project settings with a script or `project.godot`, class properties in the scene or the owning script, import
keys with an idempotent `.import` patch (`godot-asset-pipeline/references/gltf-import.md`).

## Low-res pipelines

Three ways to render at a low internal resolution and upscale with sharp pixels.

**A. Whole window (simplest, all renderers).** The root viewport renders at the art resolution, UI included:

```settings
[project]
display/window/size/viewport_width = 320
display/window/size/viewport_height = 240
display/window/stretch/mode = "viewport"
display/window/stretch/aspect = "keep"          ; "expand" shows more world on wider screens
display/window/stretch/scale_mode = "integer"   ; whole-number upscale, black bars for the rest
rendering/textures/canvas_textures/default_texture_filter = 0   ; Nearest
```

UI is low-res too (pixel fonts at their native size). Canvas post shaders run on the art-resolution image.

**B. 3D only, by scale (UI native).** `rendering/scaling_3d/mode` = 5 (Nearest, present in 4.8) or 0 (Bilinear, soft),
`rendering/scaling_3d/scale` = 1/N with N an integer divisor of the window height (0.25 at 1080p = 480x270). Per
viewport and live: `Viewport.scaling_3d_mode`, `Viewport.scaling_3d_scale`. No sub-pixel camera smoothing; a canvas post
runs at window resolution, so quantise `SCREEN_UV` to the internal grid in the shader. Compatibility support for
these modes is unverified: use A or C there.

**C. SubViewport (UI native, sub-pixel camera smoothing, post on the low-res image).**

```text
Main (Node)
├── SubViewportContainer   full rect, stretch on, stretch_shrink = N, texture_filter Nearest
│   └── SubViewport        size follows the container / N
│       └── World (Node3D) Camera3D, WorldEnvironment, level
└── UI (CanvasLayer)       native resolution
```

```settings
[SubViewportContainer]
stretch = true
stretch_shrink = 3                          ; 1920x1080 / 3 = 640x360
texture_filter = TEXTURE_FILTER_NEAREST     ; default is Parent Node (the project canvas filter)
```

- Project AA settings apply to the root viewport only. A SubViewport has its own `Viewport.msaa_3d`,
  `Viewport.screen_space_aa`, `Viewport.use_taa` (default off **(verified)**) and `Viewport.positional_shadow_atlas_size`
  (default 2048 **(verified)**).
- `Viewport.canvas_item_default_texture_filter` defaults to Linear in a SubViewport **(verified)**, not to the project
  setting: set `Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST` for 2D drawn inside it.
- A canvas material on the container runs on the tonemapped low-res image: the place for dither and palette passes.

## Post order: where each pass goes

Forward+ / Mobile frame: opaque, sky, transparent pass (spatial full-screen quads reading `hint_screen_texture` /
`hint_depth_texture` run here, on the linear HDR image), `CompositorEffect` callbacks (all run before built-in post;
`CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT` is the last), glow, tonemap, adjustments
(`Environment.adjustment_brightness`, `Environment.adjustment_contrast`, `Environment.adjustment_saturation`,
`Environment.adjustment_color_correction`), then the 2D canvas. Canvas_item shaders reading `hint_screen_texture` see
the tonemapped, sRGB-encoded image.

- **Palette, colour-depth reduction, dither, posterise, CRT: canvas pass** (a ColorRect on a CanvasLayer above the 3D,
  or the SubViewportContainer's material). In a spatial quad, glow and the tonemapper run after it and put
  off-palette colours back.
- **Outlines, depth effects, anything needing depth or normals: spatial pass** (depth and normals exist only there).
- `Environment.adjustment_color_correction` takes a 1D gradient or a 3D LUT and runs after tonemap: a cheap grade, but
  the LUT is filtered, so it does not give hard palette steps (unverified).

Dither and colour-depth pass (canvas_item, after tonemap). `grid` = the internal resolution, so one dither cell is one
art pixel in every pipeline:

```glsl
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 grid = vec2(320.0, 240.0);   // internal resolution
uniform float levels = 32.0;              // per channel: 32 = 15-bit colour (PS1), 8 = harsh
uniform float dither = 1.0;               // 0 = plain banding

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec2 cell = floor(SCREEN_UV * grid);
	vec3 c = texture(screen_tex, (cell + 0.5) / grid).rgb;
	ivec2 p = ivec2(mod(cell, 4.0));
	float d = (BAYER[p.y * 4 + p.x] / 16.0 - 0.5) * dither;
	COLOR = vec4(floor(c * (levels - 1.0) + 0.5 + d) / (levels - 1.0), 1.0);
}
```

For a fixed palette, replace the last line with a nearest-colour search over a palette uniform array (8-32 entries is
cheap at low resolution).

## Outlines

| Way | Width | Inner lines | Renderers | Cost |
|---|---|---|---|---|
| Inverted hull, `BaseMaterial3D.grow` in a `Material.next_pass` | world units (thins with distance) | no | all | second draw of each outlined mesh |
| Stencil preset `BaseMaterial3D.STENCIL_MODE_OUTLINE` (4.5+, experimental) | `BaseMaterial3D.stencil_outline_thickness` | no | Forward+ / Mobile (Compatibility unverified) | second draw |
| Hull shader below | constant screen pixels | no | all | second draw |
| Depth + normal edge post (below) | 1 px at render resolution | yes | normals Forward+ only; depth-only edges everywhere | ~9 depth / normal reads per pixel |

Hull material without code:

```settings
[BaseMaterial3D]
shading_mode = SHADING_MODE_UNSHADED
cull_mode = CULL_FRONT
grow = true
grow_amount = 0.02          ; metres; 0.005-0.03 for a 1.7 m character
albedo_color = Color(0.05, 0.03, 0.05, 1)
```

- Set it as `Material.next_pass` of the main material. A stencil preset owns `Material.next_pass`: add other passes with
  `GeometryInstance3D.material_overlay` instead.
- Hard edges (split normals) open gaps in any hull. Use smooth normals, or bake smoothed outline normals into a spare
  attribute (vertex colour or UV2) in the DCC and push along that.

Hull with constant pixel width (use as `Material.next_pass`):

```glsl
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled;

uniform vec4 outline_color : source_color = vec4(0.05, 0.03, 0.05, 1.0);
uniform float width_px = 2.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 n = (PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xy;
	clip.xy += normalize(n + vec2(1e-6)) * width_px * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
```

Depth + normal edges on a 2x2 QuadMesh in front of the camera (huge `GeometryInstance3D.extra_cull_margin`). Forward+
only because of `hint_normal_roughness_texture`; on Mobile / Compatibility drop the normal term:

```glsl
shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, skip_vertex_transform;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D nr_tex : hint_normal_roughness_texture, filter_nearest;
uniform vec4 line_color : source_color = vec4(0.05, 0.03, 0.05, 1.0);
uniform float depth_edge = 0.04;    // relative depth jump
uniform float normal_edge = 0.4;    // 1 - cos(angle)

const vec2 DIRS[4] = vec2[](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0));

float view_depth(vec2 uv, mat4 inv_proj) {
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, texture(depth_tex, uv).r, 1.0);
	return -v.z / v.w;
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);   // reverse-Z near plane (4.3+)
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float d = view_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 n = texture(nr_tex, SCREEN_UV).xyz * 2.0 - 1.0;
	float dd = 0.0;
	float nd = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 uv = SCREEN_UV + DIRS[i] * px;
		dd = max(dd, (view_depth(uv, INV_PROJECTION_MATRIX) - d) / d);   // only the far side draws: 1 px lines
		nd = max(nd, 1.0 - dot(n, texture(nr_tex, uv).xyz * 2.0 - 1.0));
	}
	ALBEDO = line_color.rgb;
	ALPHA = max(step(depth_edge, dd), step(normal_edge, nd));
}
```

## AA and texture filtering for crisp styles

- **MSAA** (`rendering/anti_aliasing/quality/msaa_3d`) smooths geometry edges only, not texture interiors. Good for
  toon, low-poly, voxel at native resolution; off in low-res pipelines (it makes in-between colours on the art grid).
- **TAA** (`rendering/anti_aliasing/quality/use_taa`) and FSR 2: off for PSX, pixel art, toon. Jitter plus history
  smears nearest texels, vertex-snapped geometry and thin outlines.
- **FXAA / SMAA** (`rendering/anti_aliasing/quality/screen_space_aa`): blur texel edges and 1 px outlines; off for pixel
  styles.
- **Nearest filters:** `BaseMaterial3D.TEXTURE_FILTER_NEAREST` ignores mipmaps, so distant and grazing surfaces
  shimmer (authentic PS1, hidden by fog). `BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS` keeps texels sharp up
  close and calm far away; with `rendering/textures/default_filters/use_nearest_mipmap_filter` = true it also steps
  between mip levels instead of blending. The anisotropic variants follow
  `rendering/textures/default_filters/anisotropic_filtering_level`.
- 3D filtering is per material (`BaseMaterial3D.texture_filter`, default Linear Mipmaps) or per sampler in shaders
  (`filter_nearest`, `filter_nearest_mipmap`, `filter_nearest_mipmap_anisotropic`); there is no project-wide 3D
  default. `rendering/textures/canvas_textures/default_texture_filter` is 2D only.
- Mipmaps only exist if the texture imported with `mipmaps/generate` = true.

## Import presets

Exact texels (PSX, pixel art, voxel tiles, palette textures):

```settings
[texture import]
compress/mode = 0             ; Lossless; VRAM block compression (2) smears texel edges and palette colours
mipmaps/generate = false      ; true when the material uses a *_WITH_MIPMAPS filter (voxel, distant pixel textures)
detect_3d/compress_to = 0     ; Disabled: keeps the editor from switching it to VRAM Compressed on first 3D use
```

`detect_3d/compress_to` = 0 alone does not undo a switch that already happened: set `compress/mode` too.

Painted, realistic and stylised-realistic textures:

```settings
[texture import]
compress/mode = 2             ; VRAM Compressed
compress/high_quality = true  ; BC7 / ASTC: soft painted gradients band under BC1 / ETC2
mipmaps/generate = true
```

glTF behaviour on 4.8 **(verified)**:

- A sampler with NEAREST filters imports as `BaseMaterial3D.texture_filter` = `BaseMaterial3D.TEXTURE_FILTER_NEAREST`.
  Blender writes NEAREST when the Image Texture node's interpolation is Closest (unverified).
- A mesh with vertex colours (COLOR_0) imports with `BaseMaterial3D.vertex_color_use_as_albedo` = true.
- Embedded textures extract next to the `.glb` as Lossless with `mipmaps/generate` = true; patch them with the preset
  above.

Scene import for low-poly, toon and retro models:

```settings
[scene import]
meshes/generate_lods = false          ; auto LODs collapse 300-triangle silhouettes and pop
meshes/ensure_tangents = false        ; no normal maps in the style
meshes/force_disable_compression = true   ; only if custom (anime) normals or UVs show blocky errors
animation/fps = 30                    ; bake rate; stepped playback is a separate choice (below)
materials/extract = 1                 ; Extract Once: materials become editable .tres for the style
```

## Stepped animation and motion feel

- `animation/fps` (scene import) only sets the bake rate; playback still interpolates, so clips stay smooth.
- Held poses ("on twos", 12-15 fps): drive the player by hand (below), or set each track's interpolation to
  `Animation.INTERPOLATION_NEAREST` in an import script (`import_script/path`).
- `physics/common/physics_interpolation` smooths node transforms between physics ticks at high refresh rates; it does
  not touch skeletal clips. On for pixel art (positions still snap to pixels); off plus
  `physics/common/physics_ticks_per_second` = 30 gives authentic 30 Hz object motion for PS1.

```gdscript
extends Node
## Plays an AnimationPlayer with held poses: it advances in steps of 1 / step_hz while the game runs at full rate.

@export var player: AnimationPlayer
@export var step_hz := 12.0

var _acc := 0.0


func _ready() -> void:
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL


func _process(delta: float) -> void:
	_acc += delta
	var step := 1.0 / step_hz
	if _acc >= step:
		var n := floorf(_acc / step)
		player.advance(n * step)
		_acc -= n * step
```

## Mixing styles

- **Y2K anime low-poly** (PSX-era bodies, anime faces): Forward+, pipeline C at 480x270 or 640x360; Lossless nearest
  textures; flat-faceted low-poly bodies; nearly unlit (ramp `light()` with two bands and ambient high enough that the
  shadow band is a tint, or `BaseMaterial3D.SHADING_MODE_UNSHADED` with shade painted in); `Environment.tonemap_mode` =
  `Environment.TONE_MAPPER_LINEAR`; pixel-width hull outlines on characters; dither / palette canvas pass after
  tonemap; vertex snap on the world at a coarse grid, weaker or none on faces (snap wobble on a close-up face reads as
  a bug).
- `vertex_lighting` (and `rendering/shading/overrides/force_vertex_shading`) skips `light()`: a cel character cannot be
  vertex-lit. Choose per material, and keep the project override off when any material needs `light()`.
- One tonemapper, one post chain and one texel density for the whole screen (e.g. 64 texels per metre for PSX
  characters, props and world alike); a hero model at four times the density of the set reads as pasted in.
- Style switches per object go through shader uniforms (`instance uniform` for per-instance values), not separate
  pipelines.

## Checking the names

From an empty temp project (the script writes small test assets and runs `--import` there; never point it at a real
project):

```powershell
$t = "$env:TEMP\art_style_check"; New-Item -ItemType Directory -Force $t | Out-Null
Set-Content "$t\project.godot" "config_version=5"
Start-Process -Wait -NoNewWindow -PassThru -FilePath "<godot-exe>" -ArgumentList '--headless', '--path', $t, '--script', '<skills>\godot-rendering-look\scripts\check_art_style_settings.gd'
```

It prints PASS / FAIL per name and the behaviour checks marked (verified) above, and quits with 1 on any FAIL. An exit
code of -1073741819 after the last line is a known teardown crash on Windows. Re-run it after editing these files or
changing the engine version; drop or fix any name that fails.
