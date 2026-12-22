---
name: godot-agent-workflow
description: "Run a Godot project with the gd-orchestrator and its agents: design doc with requirements, contracts and ownership tables, work packages with exact file ownership and acceptance checks, parallel waves in git worktrees, an integration package, polish, audit and acceptance; brief templates per agent and a worked example from a realistic pond game. Use when planning a feature or system across agents, writing briefs, or splitting work into packages."
---

# Running a Godot project with agents

The `gd-orchestrator` plans, dispatches and checks; agents build. This is the method that let a dozen agent sessions
build a day / night cycle, weather, seasons, a living pond, audio and a performance pass in one Godot project without
overwriting each other. Each rule is here because breaking it cost a pass.

## The roster

| Agent | Owns |
|---|---|
| `gd-orchestrator` (primary) | plans, writes briefs, dispatches, checks, merges, commits |
| `gd-look` | shaders and lighting as art, Environment, water / sky / foliage, captures against a reference |
| `gd-world` | terrain, scatter, placing scenes |
| `gd-audio` | sound sourcing, processing, buses |
| `gd-video` | trailers, cinematics |
| `gd-modeller` | the Godot side of each asset: engine spec, build hand-off (Blender builds go to `blender`), import, measured checks |
| `dev` | code: GDScript, shaders that are code, Rust GDExtension, tests |
| `frontend` | code judged by its look outside the gd-* scopes: menu and HUD styling, UI motion, a website |
| `design`, `audit`, `chores`, `web`, `writer` | design docs; review of a diff or repo; commits, merges, doc rewrites; research and fetching; prose |

`dev`, `frontend`, `design`, `audit`, `chores`, `web` and `writer` come from the opencode-agents pack; the `gd-*` agents
are Godot specialists.

## The flow

```
owner's words ─► design doc ─► contracts package (WP-A) ─► parallel wave (WP-B..E) ─► integration package (WP-F)
                    │                                              │                         │
                    └─ owner approves                              └─ each: own files,       └─ merges credits, notes,
                                                                     worktree, acceptance,     shared files; full
                                                                     report                    acceptance + perf
                                         ─► polish rounds ─► audit (audit) ─► fixes ─► owner hand test
```

1. **Design doc** (`references/design-doc-template.md`, written by `design`): recommendation first; requirements from
   the owner (R1..), constraints found in the project (C1..), architecture with process order, **contracts** (APIs,
   signals, groups, node paths, data formats, global shader uniforms with defaults and writers), the **ownership table
   of engine fields**, look targets with numeric checks, budgets, work packages, risks, open questions with defaults.
   The owner approves it (docs-only change).
2. **Contracts package first** (`dev`). Declares every global uniform, stub includes, the module loader, API skeletons
   and tooling (test harness, capture scene, metrics, perf probe), so the wave's shaders and scripts compile against
   the final names. Its acceptance includes a "no-op" shot proving the stubs changed nothing.
3. **Parallel wave.** Packages with **disjoint file ownership** (`references/work-package-template.md`). Nobody edits the
   main scene, `project.godot` (except named keys), the Settings autoload, `export_presets.cfg`, the bus layout or
   `CREDITS.md`: those files merge badly, so each has one owner per wave. Credits go to
   `docs/credits_pending/<WP>.md`; a change needed in another package's file is a note in the report.
4. **Integration package** (after the wave): merges credits and notes, edits the shared files (settings keys, presets,
   option rows, bus layout, removing fallbacks), runs the full acceptance set, the performance matrix and a soak.
5. **Polish rounds**: one look or feel issue per brief (`gd-look`), before / after pairs, the owner judges pictures.
6. **Audit** (`audit`, one pass) of the wave's diff or the repo; all findings go to one new `dev` brief.
7. **Docs write-back** (`chores`) runs with each build: the design doc gets a "Built" block per package (date, what
   differs and why, measured numbers); at the end of a round, fold results into live docs and lessons into skills.

## Rules

- **One brief, one session**, never resumed; follow-ups are new sessions with rebuilt briefs carrying what the earlier
  sessions returned.
- **Code-writing packages get their own git worktree and branch** (as the opencode-agents Orchestrator does); the
  orchestrator merges them. File ownership and contracts-first still hold: a worktree does not make two packages
  editing `project.godot`, the main scene or the bus layout merge cleanly, so each shared file has one owner per wave.
- **Agents never commit in a shared checkout.** Every agent reports its own files; the orchestrator (or `chores` on its
  steps) commits each agent's files selectively. Re-read a shared file (the design doc) right before editing it; temp
  files go outside the repo.
- **Independent runs start together** (headless scripts of one commit, regression tests); a run that builds nothing may
  use its own folder; where one job per checkout is enforced, each run gets its own detached worktree. Heavy jobs
  (cargo, exports) go through the machine's heavy queue. Windowed runs (captures, perf, video) can steal the owner's
  focus: get many shots from one launch and clear the launches with the owner first; timing runs go alone.
- **Interfaces are numbers:** where two packages meet (a depth-based colour contract between water and plants, a
  shelf height, a camera position), the design gives exact numbers and says who measures on whose built result.
- **Acceptance = headless test + pictures vs references + budget.** Each package's acceptance lists its headless
  checks with thresholds, its named shots with metric checks and a contact verdict, and its perf delta against the
  recorded baseline (perf only when the owner set a budget). A report says when a run was muted or only stills were
  checked.
- **The owner tests by hand** at the end of each package: a numbered checklist (what to press, where to look, what to
  listen for).
- **Stop only processes you started**, by PID; start servers on your own port.

## Routing

| The task | Load |
|---|---|
| Write the design doc | `references/design-doc-template.md` |
| Cut work packages | `references/work-package-template.md` |
| Write a brief for an agent | `references/brief-templates.md` |
| See a full example | `references/example-pond-project.md` |
| Engine knowledge | `godot-game` and its routing |
