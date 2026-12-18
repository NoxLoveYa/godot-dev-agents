---
name: godot-rendering-look
description: "Look development in Godot 4: stylised looks per art style (PS1 / PSX, PS2, flat low-poly, cel / toon / anime, pixel-art 3D and 2D, hand-painted, voxel, stylised realistic: renderer, project settings, low-res viewports, Environment, lights, materials, outlines, dither / palette post, import settings, checked on 4.8) and the realistic Forward+ look: Environment (AgX, SDFGI, SSAO, volumetric fog, glow, exposure), custom sky shaders on a baked physical-atmosphere LUT with amortised volumetric clouds, water (refraction, depth absorption, ripple simulation, Snell window, caustics, underwater post), foliage (wind through global uniforms, backlight, alpha scissor / A2C), vegetation at scale (MultiMesh chunks, LOD, visibility ranges, shadow proxies), weather and seasons through global uniforms, and reference-driven iteration. Use for any shader, lighting, art-style or look task."
---

# Rendering and look development (Godot 4)

The realistic references were measured and verified in the reference project on Godot 4.7.2 (Forward+, d3d12,
desktop GPU) unless marked **(unverified)**; performance numbers belong to that machine, re-measure on yours
(`godot-performance`). The art-style references are checked name by name on Godot 4.8 by
`scripts/check_art_style_settings.gd`. Pick the style first: it decides the renderer and most project settings.

## Rules

1. **Reference first.** Every look task starts from a reference image (or a written checklist when there is none),
   its must-show list and numeric checks (`godot-cli-testing/references/metrics-and-references.md`). Accept with
   metrics + contact sheet + written verdict.
2. **One writer per field.** Environment, the key light, camera attributes and shared materials have an ownership
   table in the design; look code never writes another owner's field (e.g. enable flags that Settings owns).
3. **State in globals, look in one director.** Time, weather, season, wetness, snow and wind reach shaders as global
   shader uniforms (`[shader_globals]` with defaults equal to the default start); one director node turns state into
   engine fields through a look table keyed by sun elevation with weather modifiers.
4. **Amortise anything expensive that changes slowly** (clouds, sky radiance, sky captures, GI light updates): a few
   texels or one face per frame, at a lower rate, or only on change.
5. **Opaque where refraction looks through.** Screen-texture refraction only sees what was drawn before it: alpha
   scissor / hash, not alpha blend, for foliage, plants and particles seen through water.
6. **Quality scales by table.** Each expensive feature has a row per quality level, applied live; presets set the level.
7. **Iterate cheaply:** a sky-only or material-only shot scene and runtime override arguments before full-scene shots.

## Routing

| The task | Load |
|---|---|
| Set up or match an art style (renderer, project settings, low-res viewport, Environment, materials, outlines, palette / dither post, import settings, mixing styles) | `references/art-styles.md`, then `references/art-styles-retro.md` (PS1, PS2, pixel-art 3D, 2D pixel art) or `references/art-styles-stylised.md` (low-poly, toon / anime, hand-painted, voxel, stylised realistic) |
| Environment, tonemap, exposure, GI, fog, glow, grade, key light | `references/environment-and-light.md` |
| Sky shader, atmosphere LUT, volumetric clouds, sun / moon / stars, sky capture | `references/sky-and-clouds.md` |
| Water surface, refraction, absorption, ripples, caustics, underwater | `references/water.md` |
| Foliage shaders, wind, translucency, vegetation at scale, LOD, shadow proxies | `references/foliage-and-vegetation.md` |
| Weather FX, wetness, snow, seasons, ice through globals | `references/weather-and-seasons.md` |
| The iteration loop against a reference | `workflows/look-dev-loop.md` |

## Inspiration and method sources

Schneider, "The Real-time Volumetric Cloudscapes of Horizon Zero Dawn" (SIGGRAPH 2015 / 2017, Guerrilla "Nubis");
Hillaire, "Physically Based Sky, Atmosphere and Cloud Rendering in Frostbite" (2016) and "A Scalable and Production
Ready Sky and Atmosphere Rendering Technique" (EGSR 2020); clayjohn's Godot demos (the amortised octahedral cloud map
idea of godot-volumetric-cloud-demo-v2, MIT). Use the ideas; write your own code.
