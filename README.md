# godot-dev-agents

OpenCode / OpenChamber agents and skills for building a Godot 4 game. Pick `gd-orchestrator` in the agent list and
prompt as usual. It is the [opencode-agents](https://github.com/NoxLoveYa/opencode-agents) Orchestrator plus Godot
rules: it sends look, world, sound, video and asset work to the Godot specialists below, and everything else (code,
design, review, git, web, writing) to the opencode-agents workers. The skills are the knowledge base every agent
loads: Godot architecture, the Godot MCP and headless testing, realistic rendering, performance, the asset pipeline and
the multi-agent workflow.

| Work | Agent | Model, effort |
|------|-------|---------------|
| Dispatch, planning, contracts, briefs, checking results | `gd-orchestrator` (primary) | Opus 5.6, high |
| Look development: shaders, lighting, Environment, post, water / sky / foliage, matching reference images | `gd-look` | Opus 5.6, high |
| World assembly: terrain, scatter / MultiMesh vegetation, placing scenes, layout checks | `gd-world` | Opus 5.6, high |
| Sound: CC0 / PD sourcing with licences, processing, buses, ambience mixers, credits | `gd-audio` | Sonnet 5.6, high |
| Trailers, showcase clips, in-game cinematics (Movie Maker + ffmpeg) | `gd-video` | Opus 5.6, high |
| Assets, Godot side: engine spec, the build hand-off (Blender builds to the `blender` agent), glTF import settings, checks in Godot, credits | `gd-modeller` | Opus 5.6, high |
| Code (GDScript, shaders, tools, tests, Rust GDExtension), design, review, git, web, writing | opencode-agents: `dev`, `frontend`, `design`, `audit`, `chores`, `web`, `writer` | see that repo |

The Godot pack ships only the specialists; generic roles come from opencode-agents, so the two packs never drift
apart. Briefs to `dev` and `audit` name the Godot skills to load.

## Skills

| Skill | What it holds |
|---|---|
| `godot-game` | hub: project layout, scenes / signals / autoloads / resources, GDScript style, architecture patterns, UI and gamepad, saving, audio, Jolt physics, GDExtension in Rust, sharp edges, export checklist, an `AGENTS.md` skeleton for your project |
| `godot-cli-testing` | the Godot MCP (script check, live runs, node reads and writes), headless `-s` tests, `--fixed-fps` determinism, scripted capture scenes, Movie Maker, metrics against reference images, GPU A/B, parallel runs, PowerShell and encoding traps |
| `godot-rendering-look` | Engine settings per art style (PSX, PS2, low-poly, toon / anime, pixel art, hand-painted, voxel, stylised realistic) checked on 4.8; Forward+ realism: Environment, physical-atmosphere sky with volumetric clouds, water, foliage and vegetation at scale, weather and seasons, the look-dev loop |
| `godot-performance` | budgets, profiling, measured lessons, quality presets and live scaling, CPU patterns |
| `godot-asset-pipeline` | the Blockbench MCP route, procedural generators in Python / numpy, the headless Blender route, glTF import and `.import` patching, CC0 sourcing, licences and credits, Git LFS, exports |
| `godot-agent-workflow` | design doc, contracts package, parallel waves in worktrees with file ownership, integration, polish, audit; brief templates per role; a worked example |

## Install

```powershell
git clone --recurse-submodules https://github.com/NoxLoveYa/godot-dev-agents.git
./install.ps1                                    # the opencode-agents pack, for every project
./install.ps1 -Project <path-to-your-godot-project>      # and, for that project: the gd-* agents and the Godot skills
```

The first line installs the opencode-agents pack from the `opencode-agents` submodule into `~/.config/opencode/`, and
removes global copies of this pack an older version installed. `-Project` (one folder or several, each with a
`project.godot`) copies the gd-* agents into `<project>/.opencode/agents/` and the skills into
`<project>/.opencode/skills/`, and lists both in the project's `.git/info/exclude` so they are never committed.
Outside a set-up project the Godot agents and skills stay off, so they cost no context in your other projects. The
installed `gd-orchestrator.md` is built from the opencode-agents Orchestrator and the Godot section of
`agents/gd-orchestrator.md`. After a `git pull` here, run `-Project` again. To take a newer opencode-agents, run
`git submodule update --remote opencode-agents`, commit the new pointer, and install again.

Then give your project its rules: copy `skills/godot-game/templates/AGENTS.md` to the repo root and fill it in, or keep
the same facts in OpenChamber project notes. They name the engine version, the Godot executable (ideally from an
environment variable such as `GODOT_EXE`), the check scripts, the run flags and the release rules.

Reload the project in OpenChamber (or restart OpenCode), then pick `gd-orchestrator`.

## Models

Every agent uses the Claude Agent provider (`claude-agent/opus`, `claude-agent/sonnet`); the part after `#` is the
effort. On another provider, change the `model:` line in each file (`opencode models` lists the ids).

## MCP servers

- **Godot MCP** ([orebron/godot-mcp](https://github.com/orebron/godot-mcp): a binary plus the `addons/godot_mcp`
  editor plugin from the same release), set per project in `opencode.json`. It gives the script check, live runs,
  screenshots and node reads and writes; scene and project-setting edits need the editor plugin connected. Setup and
  use: `skills/godot-cli-testing/references/godot-mcp.md`.
- **Blockbench MCP** and **Blender** (run headless, no MCP): optional; no tool is preferred, the brief or the project picks. See
  `godot-asset-pipeline`.
- Blender builds go to the `blender` agent of
  [blender-dev-agents](https://github.com/NoxLoveYa/blender-dev-agents): install it once and `gd-modeller` calls it as
  a subagent. Pick `blender` yourself to learn Blender or work in it directly.

## Windowed runs can steal focus

Every Godot run without `--headless` (captures, Movie Maker, frame-time measures) opens a focusable window that can
pull you out of a fullscreen game. The agents prefer `--headless`, batch windowed runs, and the orchestrator asks you
before work that opens Godot windows.

## Credits and inspiration

- The structure, rules and tone follow the author's [`roblox-studio-dev-agents`](https://github.com/NoxLoveYa/roblox-studio-dev-agents) pack.
- Blender technique and styles: the author's [`blender-dev-agents`](https://github.com/NoxLoveYa/blender-dev-agents) pack.
- Volumetric clouds: Andrew Schneider, "The Real-time Volumetric Cloudscapes of Horizon Zero Dawn" (SIGGRAPH 2015 /
  2017, Guerrilla Games "Nubis").
- Sky and atmosphere: Sébastien Hillaire, "Physically Based Sky, Atmosphere and Cloud Rendering in Frostbite" (2016)
  and "A Scalable and Production Ready Sky and Atmosphere Rendering Technique" (EGSR 2020).
- Godot sky and cloud techniques: clayjohn's Godot demos (the amortised octahedral cloud map of
  godot-volumetric-cloud-demo-v2, MIT); only ideas are described here.
- Asset sources named in the skills: Poly Haven, ambientCG, OpenGameArt, Internet Archive, Freesound, NASA SVS.

## Licence

MIT, see `LICENSE`.
