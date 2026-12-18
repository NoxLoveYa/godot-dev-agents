# Art styles: stylised (low-poly, toon, hand-painted, voxel, stylised realistic)

Settings per style for Godot 4.8. Format, shared pipelines, post order, outlines, AA rules, import presets and stepped
animation: `art-styles.md`. Names are checked by `scripts/check_art_style_settings.gd`.

## Flat-shaded low-poly

**Renderer: Forward+.** Soft shadows, SSAO and optional SDFGI give flat colour fields their depth; Mobile works without
SSAO and GI. Native resolution with MSAA: clean facet edges are the look.

```settings
[project]
rendering/renderer/rendering_method = "forward_plus"
rendering/anti_aliasing/quality/msaa_3d = 2       ; 4x; cheap on low triangle counts
rendering/anti_aliasing/quality/use_taa = false   ; MSAA is enough on clean geometry; TAA softens facets
rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality = 3   ; Soft Medium
[Environment]
background_mode = BG_SKY                          ; ProceduralSkyMaterial gradient
tonemap_mode = TONE_MAPPER_AGX
ambient_light_source = AMBIENT_SOURCE_SKY
ssao_enabled = true
glow_enabled = true
glow_bloom = 0.02
fog_enabled = true
fog_mode = FOG_MODE_DEPTH                         ; distance gradient into the sky colour
fog_depth_begin = 30.0
fog_depth_end = 250.0
[BaseMaterial3D]
vertex_color_use_as_albedo = true                 ; models coloured by vertex colour; else a palette texture
roughness = 1.0
specular_mode = SPECULAR_DISABLED                 ; or keep it with a low metallic_specular
[scene import]
meshes/generate_lods = false
meshes/ensure_tangents = false
```

- **Flat normals, preferred:** author them (Blender Shade Flat or split edges); glTF keeps per-face normals, every
  material works, no shader cost.
- **Flat normals, no mesh change:** derive them per pixel (below). Costs derivatives per pixel and ignores the mesh's
  normals.
- **Palette texture instead of vertex colours:** one small Lossless texture of colour swatches, UVs collapsed to swatch
  centres, `BaseMaterial3D.TEXTURE_FILTER_NEAREST`, no mipmaps (any mip level blends neighbouring swatches).
- **Light:** one DirectionalLight3D with soft shadows, sky ambient; optional SDFGI (`environment-and-light.md`) for
  coloured bounce.

```glsl
shader_type spatial;

uniform vec4 albedo : source_color = vec4(1.0);

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = faceforward(n, VERTEX, n);   // face the camera whatever the screen-axis sign convention
	ALBEDO = albedo.rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
}
```

Sharp edges: engine auto-LOD (`meshes/generate_lods`) collapses low-poly silhouettes and pops; AgX pulls bright,
saturated palettes toward pastel, so use `Environment.TONE_MAPPER_FILMIC` or Linear with lit values at most 1.0 when
the palette must hold exactly; derived flat normals do not match the shadow pass, which can add acne (raise
`Light3D.shadow_normal_bias`).

Performance: low triangle counts leave the budget to shadows and SSAO; MSAA 4x is cheap here.

## Cel / toon / anime

**Renderer: Forward+** for depth + normal outlines on the environment. Mobile works with hull or stencil outlines only.

```settings
[project]
rendering/renderer/rendering_method = "forward_plus"
rendering/anti_aliasing/quality/msaa_3d = 2       ; 4x: clean outline and band edges
rendering/anti_aliasing/quality/use_taa = false   ; TAA ghosts hard bands and thin outlines
rendering/lights_and_shadows/directional_shadow/size = 4096
rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality = 1   ; Soft Very Low: crisp, not stepped
[Environment]
tonemap_mode = TONE_MAPPER_LINEAR                 ; ramps and albedo show as authored
ambient_light_source = AMBIENT_SOURCE_COLOR       ; shadow side = one flat tint
ambient_light_color = Color(0.55, 0.5, 0.65, 1)
ambient_light_energy = 0.4
ssao_enabled = false                              ; soft gradients fight flat bands
sdfgi_enabled = false
glow_enabled = true
glow_hdr_threshold = 1.0                          ; only emissive and specular highlights bloom
[DirectionalLight3D]
light_energy = 0.75                               ; key + ambient ~ 1: lit side = albedo, no clipping
shadow_enabled = true
directional_shadow_mode = SHADOW_PARALLEL_4_SPLITS
[BaseMaterial3D]                                  ; quick toon without a shader
diffuse_mode = DIFFUSE_TOON                       ; hard cut; roughness sets the edge softness
specular_mode = SPECULAR_TOON
rim_enabled = true
[scene import]
meshes/generate_lods = false
meshes/force_disable_compression = true           ; only if edited face normals show blocky errors
```

Ramp in `light()` (bands and colours from a texture the artist owns):

```glsl
shader_type spatial;

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_nearest;
uniform sampler2D ramp : source_color, filter_nearest, repeat_disable;   // GradientTexture1D, constant interpolation
uniform float spec_size = 0.92;     // 0..1, higher = smaller hard highlight
uniform float spec_strength = 0.4;

void fragment() {
	ALBEDO = albedo.rgb * texture(albedo_tex, UV).rgb;
}

void light() {
	float ndl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;   // ATTENUATION carries the shadow
	DIFFUSE_LIGHT += texture(ramp, vec2(ndl, 0.5)).rgb * LIGHT_COLOR / PI;
	float spec = step(spec_size, dot(reflect(-LIGHT, NORMAL), VIEW)) * step(0.5, ndl);
	SPECULAR_LIGHT += spec * spec_strength * LIGHT_COLOR / PI;
}
```

- **Ramp:** a GradientTexture1D (width 64-256) whose `Gradient.interpolation_mode` is
  `Gradient.GRADIENT_INTERPOLATE_CONSTANT`; two stops = two bands.
- **Outlines:** hull (pixel-width shader or `BaseMaterial3D.grow`) on characters, depth + normal edge pass for the
  environment (`art-styles.md`, outlines).
- **Anime faces:** edit face normals in the DCC (transfer from a sphere or ellipsoid) so the nose and cheeks do not
  cast hard bands; Godot imports custom normals as authored. Face shadows from a painted shadow map (an SDF threshold
  texture keyed by light direction) are a custom `light()` extension.
- **Hair and eyes:** hair cards with `BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR`; eyes unshaded.

Sharp edges:

- `light()` does not run under `vertex_lighting` or `rendering/shading/overrides/force_vertex_shading`.
- With Linear tonemapping anything lit above 1.0 clips to flat white: keep key energy plus ambient near 1 and put
  brightness into glow and emission.
- Self-shadowing on smooth curved faces becomes hard stripes: raise `Light3D.shadow_normal_bias`, or let faces skip
  receiving (`BaseMaterial3D.disable_receive_shadows`).
- Mobile and Compatibility have no normal-roughness buffer: outlines there are hull, stencil or depth-only.

Performance: a custom `light()` costs about what the built-in one does (it runs per light per pixel); hull outlines
draw each outlined mesh twice; the edge pass reads ~9 textures per pixel.

## Hand-painted / painterly

**Renderer: Mobile or Forward+;** Compatibility when materials are unshaded. Two approaches:

- **Painted light (WoW-like):** light and AO painted into albedo; `BaseMaterial3D.SHADING_MODE_UNSHADED`, or lit very
  softly with `BaseMaterial3D.DIFFUSE_LAMBERT_WRAP`, high ambient and light, low-opacity shadows.
- **Painterly screen:** normal lighting, then a Kuwahara or brush-stroke filter on the whole image. A Kuwahara of
  radius r reads 4(r+1)² texels per pixel (r = 4: 100), so run it at reduced resolution (pipeline B or C) or keep it
  for stills and menus.

```settings
[project]
rendering/anti_aliasing/quality/msaa_3d = 2
rendering/textures/default_filters/anisotropic_filtering_level = 3   ; 8x: painted ground at grazing angles
rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality = 4   ; Soft High
[Environment]
tonemap_mode = TONE_MAPPER_FILMIC
ambient_light_source = AMBIENT_SOURCE_SKY
ambient_light_energy = 1.2
glow_enabled = true
glow_bloom = 0.05
fog_enabled = true
fog_height_density = 0.05                         ; layered depth: hills fade into haze
adjustment_enabled = true
adjustment_saturation = 1.15
[Light3D]
shadow_opacity = 0.5                              ; lifted, painterly shadows
[BaseMaterial3D]
texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
diffuse_mode = DIFFUSE_LAMBERT_WRAP
specular_mode = SPECULAR_DISABLED
uv1_triplanar = true                              ; rocks and terrain without UV seams
[texture import]
compress/mode = 2
compress/high_quality = true                      ; BC7: painted gradients band under BC1
mipmaps/generate = true
```

Sharp edges: normal maps and PBR specular pull the look toward realistic (keep `BaseMaterial3D.normal_enabled` off,
or use soft, large-scale normals only); mipmaps blur fine brushwork at distance, so paint larger strokes;
`BaseMaterial3D.uv1_triplanar` samples each texture three times; painted light conflicts with a moving sun, so pick
one.

Performance: unshaded or wrap-lit materials with shadows on one light are cheap; the painterly filter is the cost.

## Voxel

**Renderer: Forward+** (SDFGI suits blocky worlds); Mobile without GI.

```settings
[project]
rendering/anti_aliasing/quality/msaa_3d = 2
rendering/anti_aliasing/quality/use_taa = false   ; TAA smears nearest texels in motion
rendering/textures/default_filters/use_nearest_mipmap_filter = true
rendering/textures/default_filters/anisotropic_filtering_level = 4   ; 16x
rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality = 1
[Environment]
tonemap_mode = TONE_MAPPER_AGX
ssao_enabled = false                              ; baked vertex AO instead (below)
sdfgi_enabled = true                              ; optional
fog_enabled = true
fog_mode = FOG_MODE_DEPTH
fog_depth_end = 160.0                             ; = view distance: hides chunk streaming
[DirectionalLight3D]
directional_shadow_mode = SHADOW_PARALLEL_4_SPLITS
directional_shadow_max_distance = 100.0
[BaseMaterial3D]
texture_filter = TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
vertex_color_use_as_albedo = true                 ; baked AO x tint
specular_mode = SPECULAR_DISABLED
[texture import]
compress/mode = 0
mipmaps/generate = true
detect_3d/compress_to = 0
```

- **Block textures:** a texture atlas bleeds between tiles at lower mip levels. Use a Texture2DArray (one layer per block
  face; import the tile strip as a 2D array texture) sampled in a ShaderMaterial; greedy-meshed quads then repeat a
  tile by UVs beyond 1.
- **Ambient occlusion:** per vertex from the three neighbours of each corner (two sides and the corner: 4 levels, 0 when
  both sides are solid), stored in vertex colour; flip the quad diagonal when the corner values are anisotropic
  (0fps, "Ambient occlusion for Minecraft-like worlds"). Crisper than SSAO and free at runtime.
- **Light:** one sun with PSSM shadows; SDFGI for caves and bounce if the budget allows.

```glsl
shader_type spatial;
render_mode specular_disabled;

uniform sampler2DArray blocks : source_color, filter_nearest_mipmap_anisotropic, repeat_enable;

varying flat float layer;

void vertex() {
	layer = UV2.x;   // block layer index, written into UV2.x by the mesher
}

void fragment() {
	ALBEDO = texture(blocks, vec3(UV, layer)).rgb * COLOR.rgb;   // UV in block units; COLOR = baked AO
}
```

Sharp edges: plain `BaseMaterial3D.TEXTURE_FILTER_NEAREST` moirés on distant ground; greedy meshing must only merge
quads with equal AO; SSAO halos at chunk seams; SDFGI re-voxelises as chunks stream in (cascade cost:
`environment-and-light.md`).

Performance: one material for the whole world keeps draw calls to one per chunk; chunk size (16³ or 32³) trades rebuild
time against draw calls; collision per chunk.

## Stylised realistic

Start from the realistic baseline (`environment-and-light.md`, Forward+, AgX, SDFGI, TAA). Only the deltas:

```settings
[Environment]
adjustment_enabled = true
adjustment_saturation = 1.2
adjustment_contrast = 1.05
tonemap_agx_contrast = 1.5                        ; punchier AgX (default 1.25)
glow_bloom = 0.12
glow_hdr_threshold = 0.9
ssao_intensity = 2.5                              ; cartoon contact shadows
[Light3D]
shadow_opacity = 0.85                             ; lifted shadows
[BaseMaterial3D]
rim_enabled = true                                ; characters
diffuse_mode = DIFFUSE_LAMBERT_WRAP               ; foliage
```

- Albedo hand-tuned: brighter, cleaner, less texture noise; roughness maps simplified; normal maps soft and large-scale.
- Fog and sky colours a step more saturated (`Environment.fog_light_color` tinted toward the sky hue).
- Everything else (GI, TAA, foliage, water) as in the realistic references.
