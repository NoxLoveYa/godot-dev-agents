# Brief templates per agent

Every brief is self-contained (the agent has never seen the thread). The agents already carry the rules for waiting on
long commands and for **one brief, one session**: do not paste them. The agent never commits in a shared checkout; code-writing briefs run in their own worktree and branch.

## Common header

```
Goal: <one or two sentences>.
Project: <project> (Godot <version>, <renderer>). Read first: AGENTS.md (or the project notes, quoted here), <design doc §§>, <tools/<area>/README.md>.
Godot: <godot-exe> (env GODOT_EXE); Godot MCP: <yes | no>. Headless unless this brief allows windowed runs.
Workspace: <own worktree <dir> on branch <name> | the shared checkout>.
Owns: <files you may create or edit>. Reads only: <files>. Never edits: <shared files>.
Contracts to keep: <node paths, groups, signals, method names, globals, data formats>.
Decisions already made: <list; do not reopen>.
Done when: <the check, with its command and expected output>.
Report: files changed (one line each), check output (decisive lines), notes for files you do not own, open items.
```

## dev (GDScript, shaders that are code, Rust GDExtension, tests)

```
<header>
Change: <the feature, with the design numbers it uses and where they live (a const table, a resource)>.
Tests: add <test_x.gd> cases: <case: setup, expected value and bound>; run with --fixed-fps 60, seeded.
Minimal check only: script_check (or --import) clean, <tests> once. No windowed runs, captures or perf measures.
```

- A bug: the owner's report verbatim, the reproduction idea, "at most 5 attempts, running log".
- A performance task the owner asked for: their words quoted, the views, the preset, the method (interleaved A/B,
  variants that remove things), the budget.
- Rust: the crate, the build script, "the machine's queue for cargo (its command); never restart the owner's editor".

## frontend (menu and HUD styling, UI motion, a website)

```
<header>
Look: <references, the owner's words, palette, "never" list>. Finished and polished, not a first draft.
Screens and states: <list: normal, hover, focus, disabled, empty, long text, each interface scale>.
Input: <mouse, keyboard, gamepad focus order>. Logic it calls and must not change: <signals, methods>.
Windowed runs allowed: <no | yes, about <n> launches (owner cleared: "<their words>")>.
```

## gd-look

```
<header>
Reference: <tools/ref/x.jpg> (or the checklist <file>). Must show: <items>.
Numeric checks: <metrics.py check names and bounds>.
Shots: <shots.json names: camera, time, season, weather>, quality <n>, wait frames <120+>.
Windowed runs allowed: yes, about <n> launches (owner cleared: "<their words>"). Many shots per launch.
You own: <shaders, look table rows, exports>. You do not write: <fields other owners hold>.
Report: shots, contact sheets, metrics table with gpu_ms, verdict per must-show item, what still misses and why.
```

## gd-modeller

```
<header>
Assets: <list with one line each: role in the game, seen from where, size, budget>.
Tool: <only when the owner or the project named one; else gd-modeller picks and says why. Blender builds go to the blender agent>.
Art direction: <quoted from the project or the owner: references, palette, "never" list>. Import: <loop modes, LODs, texture compression>.
Contracts: <bone names, animation names, node and group names the code uses>.
Plan first (workflows/asset-brief.md in godot-asset-pipeline), then build and check.
Report: per asset: the "did not go as briefed" list, paths, contract output, renders, credits rows.
```

## gd-world

```
<header>
Generator: <tools/env/gen_x.py> knobs to change: <knob: old -> new>. Determinism: two runs identical.
Placement contracts: <files other modules read and their fields>.
Checks: generator counts within <±15%> of <table>; headless world check; plan pictures.
```

## gd-audio

```
<header>
Layers and events: <list with the state that drives each>. Levels: <targets per layer>.
Licences allowed: CC0 / PD<, CC BY with attribution>. Credits file: docs/credits_pending/<X>.md.
Bus layout: <owned by this brief | read only>. Headless test: <weights per scene state, delays>.
```

## gd-video

```
<header>
Purpose: <pitch | store trailer | devlog clip>. Length: <s>. Must show: <beats>. Music: <original | CC0 track>.
Windowed recording allowed: yes, about <n> min of capture (owner cleared). Game windows only.
Director scripts live in: <tools/video/>. No gameplay code changes.
```

## audit

```
Scope: <diff of WP-B..E | branch | whole repo>. Rules to judge against: AGENTS.md, <design doc ownership tables>.
Focus: <correctness, contracts, export risks, per-frame cost, tests>. One pass; findings ranked with path:line.
```

## chores (commits, merges, doc write-back)

```
Steps (in order, exactly):
1. <command or edit with the exact lines; or: merge branch <name> into <base>>
2. git add <paths>; git commit -m '<message>'
Report each command's output (decisive lines) and the commit hash. Stop and report on any failure.
```

## web, writer, design

- `web`: the question, what a good answer holds (versions, licences, links), where to write the result. No personal
  or project names in requests to outside services.
- `writer`: the text's reader, purpose, length, source facts; write with the write / edit tools (encoding).
- `design`: the owner's words, the constraints found, the template to fill (`design-doc-template.md`), open questions
  with defaults.
