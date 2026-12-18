# Art styles: retro (PS1, PS2, pixel-art 3D, 2D pixel art)

Settings per style for Godot 4.8. Format, shared pipelines (A / B / C), post order, outlines, AA rules, import presets
and stepped animation: `art-styles.md`. Names are checked by `scripts/check_art_style_settings.gd`.

## PS1 / PSX

**Renderer: Compatibility.** The look needs only a vertex shader, depth fog and one canvas pass; Compatibility has the
lowest base cost and runs on web and old GPUs. Nothing it lacks (SSR, SDFGI, TAA, volumetric fog) belongs in the look.
Forward+ or Mobile give the same picture if the project needs them for other reasons.

```settings
[project]
rendering/renderer/rendering_method = "gl_compatibility"
display/window/size/viewport_width = 320          ; 320x240 (4:3); 426x240 for 16:9
display/window/size/viewport_height = 240
display/window/stretch/mode = "viewport"          ; pipeline A: UI on the same grid
display/window/stretch/aspect = "keep"
display/window/stretch/scale_mode = "integer"
rendering/textures/canvas_textures/default_texture_filter = 0   ; Nearest
rendering/anti_aliasing/quality/msaa_3d = 0
rendering/anti_aliasing/quality/screen_space_aa = 0
rendering/anti_aliasing/quality/use_taa = false
rendering/shading/overrides/force_vertex_shading = true          ; Gouraud on built-in materials too
rendering/textures/default_filters/anisotropic_filtering_level = 0
[Environment]
background_mode = BG_COLOR
background_color = Color(0.08, 0.07, 0.1, 1)
tonemap_mode = TONE_MAPPER_LINEAR
glow_enabled = false
ssao_enabled = false
ambient_light_source = AMBIENT_SOURCE_COLOR
ambient_light_color = Color(0.45, 0.45, 0.5, 1)
fog_enabled = true
fog_mode = FOG_MODE_DEPTH
fog_light_color = Color(0.08, 0.07, 0.1, 1)       ; same as the background: geometry dissolves into it
fog_depth_begin = 8.0
fog_depth_end = 40.0                              ; draw distance; Camera3D.far just beyond it
[BaseMaterial3D]                                  ; props that skip the shader below
shading_mode = SHADING_MODE_PER_VERTEX
texture_filter = TEXTURE_FILTER_NEAREST
specular_mode = SPECULAR_DISABLED
vertex_color_use_as_albedo = true                 ; prelit vertex colours carry most of the lighting
[texture import]
compress/mode = 0
mipmaps/generate = false
detect_3d/compress_to = 0
```

- **Viewport:** pipeline A at 320x240. For native-res UI over a PSX world use pipeline C with `stretch_shrink` 4 (at
  1080p: 480x270).
- **Lights:** one DirectionalLight3D and a few OmniLight3D, `Light3D.shadow_enabled` = false. Baked vertex colours do
  the shading; a blob shadow (a Decal or an unshaded quad with a radial texture) sits under characters.
- **Textures:** 64-128 px, 15-bit-friendly palettes, Lossless, no mipmaps, nearest.
- **Post:** the dither canvas pass from `art-styles.md` with `grid` = 320x240 and `levels` = 32 (15-bit colour).
- **Animation:** clips at 15 fps held poses (`art-styles.md`, stepped animation); optional
  `physics/common/physics_ticks_per_second` = 30 with `physics/common/physics_interpolation` = false for 30 Hz motion.

Vertex snapping and affine texture warp:

```glsl
shader_type spatial;
render_mode vertex_lighting, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 albedo : source_color = vec4(1.0);
uniform vec2 snap_grid = vec2(320.0, 240.0);   // vertex grid: the internal resolution; lower = more wobble
uniform float affine = 1.0;                    // 0 = perspective-correct, 1 = full PS1 warp

varying vec3 affine_uv;   // (UV * w, w): perspective-correct interpolation of both, divided, gives screen-linear UV

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (clip.w > 0.0) {   // vertices behind the camera are left alone
		vec2 half_grid = snap_grid * 0.5;
		clip.xy = round(clip.xy / clip.w * half_grid) / half_grid * clip.w;
	}
	POSITION = clip;
	affine_uv = vec3(UV * clip.w, clip.w);
}

void fragment() {
	vec2 uv = mix(UV, affine_uv.xy / affine_uv.z, affine);
	ALBEDO = texture(albedo_tex, uv).rgb * albedo.rgb * COLOR.rgb;
}
```

Sharp edges:

- Affine warp swims hard on large polygons close to the camera. Subdivide floors and walls (PS1 games did), or set
  `affine` lower on those materials.
- The snap uses the camera projection, so it also runs in the shadow pass with the light's projection; another reason
  to keep shadow maps off.
- Nearest without mipmaps shimmers at distance: authentic; the depth fog hides it.
- `rendering/shading/overrides/force_vertex_shading` disables every `light()` function in the project; a toon
  character in a PSX world needs it off (`art-styles.md`, mixing styles).
- Compatibility draws at most `rendering/limits/opengl/max_lights_per_object` lights per mesh (default 8) and renders
  shadowed lights in extra passes.

Performance: 320x240 is 1/27 of the pixels of 1080p, so fragment cost is near zero; vertex and draw-call cost are
unchanged. The canvas pass is one full-screen draw at 320x240.

## PS2 / early 2000s

**Renderer: Mobile** (glow, MSAA, depth fog, lightmaps, low base cost). Compatibility for web, with pipeline A at
640x480 instead of scaling.

```settings
[project]
rendering/renderer/rendering_method = "mobile"
rendering/scaling_3d/mode = 0                     ; Bilinear: the soft SD / CRT image
rendering/scaling_3d/scale = 0.5                  ; ~540p internal at 1080p; 0.444 = 480p
rendering/anti_aliasing/quality/msaa_3d = 0       ; jaggies were the norm; 1 (2x) for a remaster feel
rendering/lights_and_shadows/directional_shadow/size = 1024
rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality = 0   ; Hard
[Environment]
tonemap_mode = TONE_MAPPER_LINEAR
glow_enabled = true
glow_bloom = 0.15                                 ; the era's soft "dreamy" bloom
glow_hdr_threshold = 0.8                          ; stay <= 1.0: Mobile's RGB10A2 buffer has little headroom
glow_blend_mode = GLOW_BLEND_MODE_SCREEN
fog_enabled = true
fog_mode = FOG_MODE_DEPTH
fog_depth_begin = 20.0
fog_depth_end = 120.0
ambient_light_source = AMBIENT_SOURCE_COLOR
adjustment_enabled = true
adjustment_saturation = 1.1
[BaseMaterial3D]
texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
shading_mode = SHADING_MODE_PER_VERTEX            ; world; characters may stay per pixel
diffuse_mode = DIFFUSE_LAMBERT
specular_mode = SPECULAR_DISABLED
vertex_color_use_as_albedo = true
[texture import]
compress/mode = 2                                 ; VRAM Compressed: block artefacts are period-correct
mipmaps/generate = true
```

- **Viewport:** pipeline B, Bilinear; the softness is the look. For a crisp "emulator upscale" use 5 (Nearest) and an
  integer scale.
- **Lights:** static levels baked with `LightmapGI` (baking needs a Forward+ / Mobile capable GPU; Compatibility can
  display baked lightmaps) or prelit vertex colours; characters lit per pixel by one DirectionalLight3D; shadows as
  blob decals, or one hard directional map with `DirectionalLight3D.directional_shadow_mode` =
  `DirectionalLight3D.SHADOW_ORTHOGONAL` over a short `DirectionalLight3D.directional_shadow_max_distance`.
- **Textures:** 128-256 px, linear with mipmaps; sphere-map chrome on cars, armour and water (below).
- **Animation:** 30 fps clips, interpolated.

Sphere-map ("matcap") reflection, the period chrome:

```glsl
shader_type spatial;
render_mode specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D sphere_map : source_color, filter_linear;   // a painted chrome / environment ball
uniform float reflectivity = 0.5;

void fragment() {
	ALBEDO = texture(albedo_tex, UV).rgb * COLOR.rgb;
	vec2 suv = NORMAL.xy * vec2(0.5, -0.5) + 0.5;   // view-space normal to sphere-map UV
	EMISSION = texture(sphere_map, suv).rgb * reflectivity;
}
```

Sharp edges: Mobile has no SSAO, SSR or SDFGI (period-correct anyway); Compatibility's RGBA8 buffer clips at 1.0, so
glow there needs `Environment.glow_hdr_threshold` below 1.0; bilinear upscale plus MSAA 0 shows crawling edges on thin
geometry, which is the era.

Performance: half-scale 3D is a quarter of the pixels; per-vertex world shading and baked light keep the light loop
small; glow is the main post cost.

## Pixel-art 3D

**Renderer: Forward+** (1 px outlines from the normal-roughness buffer, crisp shadows). Pipeline C with an orthographic
camera snapped to the texel grid; the upscaled image moves by the sub-texel remainder, so motion stays smooth while every
frame is pixel-exact.

```settings
[project]
rendering/renderer/rendering_method = "forward_plus"
rendering/textures/canvas_textures/default_texture_filter = 0   ; Nearest
rendering/anti_aliasing/quality/msaa_3d = 0
rendering/anti_aliasing/quality/screen_space_aa = 0
rendering/anti_aliasing/quality/use_taa = false
rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality = 0   ; Hard
rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality = 0
rendering/textures/default_filters/use_nearest_mipmap_filter = true
physics/common/physics_interpolation = true
[SubViewportContainer]
stretch = true
stretch_shrink = 3                                ; 640x360 at 1080p; 4 at 1440p
texture_filter = TEXTURE_FILTER_NEAREST
[Camera3D]
projection = PROJECTION_ORTHOGONAL
size = 11.25                                      ; metres of view height: 360 px / 11.25 m = 32 px per metre
[Environment]
tonemap_mode = TONE_MAPPER_LINEAR
glow_enabled = false
ssao_enabled = false                              ; SSAO noise reads as dirt at this resolution
ambient_light_source = AMBIENT_SOURCE_COLOR
[DirectionalLight3D]
shadow_enabled = true
directional_shadow_mode = SHADOW_ORTHOGONAL       ; stable texels for a small orthographic view
directional_shadow_max_distance = 30.0            ; shadow texels smaller than screen texels
light_angular_distance = 0.0
shadow_blur = 0.0
[BaseMaterial3D]
texture_filter = TEXTURE_FILTER_NEAREST
diffuse_mode = DIFFUSE_TOON                       ; or the ramp light() from art-styles-stylised.md (2-3 bands)
specular_mode = SPECULAR_DISABLED
[Sprite3D]
pixel_size = 0.03125                              ; 1 / 32: sprite texels match the 32 px/m world
billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
alpha_cut = ALPHA_CUT_DISCARD                     ; writes depth: no sorting trouble, gets outlines
[texture import]
compress/mode = 0
mipmaps/generate = false
detect_3d/compress_to = 0
```

Texel density: author textures at the screen density (32 texels per metre here), so one texel is one screen pixel at
the default zoom. Outlines: the depth + normal edge pass (`art-styles.md`) in the SubViewport, 1 px at 640x360.

Snapped camera rig (make the container one texel larger than the screen on each side so the shift never shows an
edge):

```gdscript
extends Node3D
## Pixel-perfect orthographic camera rig. Follows the target, snaps itself to the low-res texel grid in camera
## axes, and shifts the upscaled image by the remainder. Its Camera3D child keeps a fixed local offset.

@export var camera: Camera3D
@export var viewport: SubViewport
@export var container: SubViewportContainer
@export var target: Node3D


func _process(_delta: float) -> void:
	var texel := camera.size / float(viewport.size.y)   # metres per low-res pixel (keep_aspect = KEEP_HEIGHT)
	var cam_basis := camera.global_basis
	var local := cam_basis.inverse() * target.global_position
	var snapped := (local / texel).round() * texel
	global_position = cam_basis * snapped
	var err := (local - snapped) / texel                 # remainder in low-res pixels, -0.5..0.5
	var s := float(container.stretch_shrink)
	container.position = Vector2(-err.x, err.y) * s - Vector2.ONE * s
```

Sharp edges:

- Only orthographic cameras can be pixel-exact (a perspective texel size changes with depth).
- Free camera rotation makes texels crawl; rotate in fixed steps (e.g. 45°) or accept it during the turn.
- Moving objects drawn at sub-texel positions wobble by a pixel against the snapped world; snap their visual node (not
  the physics body) to the same grid in camera axes.
- Pipeline B with Nearest is simpler but has no remainder shift: the view moves in 3-pixel jumps.
- Hard shadows step in shadow-map texels; keep `DirectionalLight3D.directional_shadow_max_distance` short.

Performance: 640x360 is 1/9 of the pixels of 1080p; the edge pass at that size is cheap; Forward+ base cost remains.

## 2D pixel art

**Renderer: Compatibility** (2D needs nothing more; widest hardware and web).

```settings
[project]
rendering/renderer/rendering_method = "gl_compatibility"
display/window/size/viewport_width = 320          ; 320x180 and 640x360 divide 1080p, 1440p and 2160p exactly
display/window/size/viewport_height = 180
display/window/size/window_width_override = 1280
display/window/size/window_height_override = 720
display/window/stretch/mode = "viewport"
display/window/stretch/aspect = "keep"            ; "expand" shows more level on wider screens
display/window/stretch/scale_mode = "integer"
rendering/textures/canvas_textures/default_texture_filter = 0   ; Nearest
rendering/2d/snap/snap_2d_transforms_to_pixel = true
rendering/2d/snap/snap_2d_vertices_to_pixel = true
rendering/anti_aliasing/quality/msaa_2d = 0
physics/common/physics_interpolation = true
[texture import]
compress/mode = 0
mipmaps/generate = false
```

`display/window/stretch/mode`:

- **"viewport"**: renders at the art resolution, then scales. Everything sits on the art grid: rotated and scaled
  sprites stay pixelated, UI and text are art-res, the camera moves in whole art pixels. The default for pixel art.
- **"canvas_items"**: renders at window resolution with the canvas scaled. Sprites rotate and scale smoothly ("mixels"),
  text is sharp, the camera scrolls by sub-pixels. Breaks the grid; use it only when that is the intent, or for a
  hi-res UI over a pixel world.

Other points:

- The two `rendering/2d/snap/*` settings round positions and vertices to whole pixels of the viewport being drawn (art
  pixels in "viewport" mode); without them, sprites at fractional positions sample between texels and show uneven
  pixels.
- `physics/common/physics_interpolation` keeps motion smooth at high refresh rates; positions still snap.
- Smooth camera scrolling in "viewport" mode: draw the world in a SubViewport one pixel larger on each side and shift it
  by the sub-pixel remainder, as in the pixel-art 3D rig.
- SubViewports default to Linear canvas filtering (`art-styles.md`, pipeline C); set Nearest on each.
- `Camera2D.position_smoothing_enabled` with snapping makes the camera settle in pixel steps; fine at speed, visible
  when slow.

Performance: trivial at any resolution; the 2D batcher keeps draw calls low when sprites share textures (atlases).
