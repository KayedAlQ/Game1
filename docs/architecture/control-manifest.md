# Control Manifest

> **Engine**: Godot 4.7.2 (Compatibility renderer, OpenGL 3.3), GDScript, GUT 9.7.1
> **Last Updated**: 2026-12-02
> **Manifest Version**: 2026-12-02
> **ADRs Covered**: ADR-0001, ADR-0002, ADR-0003, ADR-0004, ADR-0005
> **Status**: Active — regenerate with `/create-control-manifest update` when ADRs change

`Manifest Version` is the date this manifest was generated. Stories embed it when
they are written, and `/story-readiness` compares a story's version with this one
to find stories written against old rules. It always equals `Last Updated`: the
same date, for different readers.

This manifest is a programmer's quick reference taken from the Accepted ADRs, the
coding standards (`.claude/docs/coding-standards.md`), the project rules in
`CLAUDE.md` ("This project: The Echoes Beneath"), `project.yaml` and the engine
reference docs (`docs/engine-reference/godot/`). For the reason behind a rule, read
its source.

Source keys:
- **ADR-0001** Scene router and battle hand-off · **ADR-0002** Input and pause ownership ·
  **ADR-0003** Save schema and migrations · **ADR-0004** Calendar single time path ·
  **ADR-0005** Dungeon layout grid and placement ids (all `docs/architecture/adr-000N-*.md`)
- **CS** = `.claude/docs/coding-standards.md` · **CLAUDE.md** = "This project" section ·
  **DEP** = `docs/engine-reference/godot/deprecated-apis.md` ·
  **CBP** = `docs/engine-reference/godot/current-best-practices.md` · **BC** = `breaking-changes.md`

---

## Foundation Layer Rules

*Applies to: scene management (`SceneRouter`), input/pause ownership (`InputMode`, `PauseLock`),
save/load (`SaveService`, `SaveMigrations`, `StateSchema`, `GameState`), engine start-up*

### Required Patterns

**Scene changes and hand-offs (SceneRouter)**
- **Every scene change goes through `SceneRouter`** (`fade_to`, `start_battle`, `resume_saved`, `force_to`) — source: ADR-0001 (Implementation Guidelines)
- **One transition at a time**: while `is_transitioning()`, `fade_to()` returns `false`, `start_battle()` returns `0`, `resume_saved()` returns `&"busy"`; scenes and menus block input and refuse Load meanwhile — source: ADR-0001 §1
- **Callers handle refusal**: `start_battle() == 0` or `fade_to() == false` must give control back to the player — source: ADR-0001 (Implementation Guidelines)
- **Battle tokens**: the battle scene calls `take_pending_battle()` on ready and passes that same token to `finish_battle(result, token)`; a stale/unknown token is ignored with a warning — source: ADR-0001 §2 and Guidelines
- **Return point consumed once**: field scenes call `take_return(scene_file_path)` on ready — source: ADR-0001 §3
- **Freeze before hand-off**: a scene freezes field input and enemies (`DungeonField._begin_handoff()`) before asking SceneRouter for a hand-off, and unfreezes (`_end_handoff()`) on refusal or `transition_failed` — source: ADR-0001 Guidelines; ADR-0002 §3 and Guidelines
- **Safe-spot menu emits `town_requested` before closing**, so the dungeon is frozen during the fade — source: ADR-0002 §3
- **On `go_to()` failure inside a transition**, both hand-off records are cleared and `transition_failed(scene_path)` is emitted; `DungeonField` ends its freeze, releases the engaged enemy and shows "Couldn't leave this area." — source: ADR-0001 §4
- **Any scene a save may point at is added to `FIELD_SCENES`**; `resume_saved()` accepts only a known, existing field scene with a 3-element position, else falls back to `TOWN_SCENE` — source: ADR-0001 §5 and Guidelines
- **`force_to` is used only for terminal transitions** (game over) — source: ADR-0001 §6 and Guidelines; ADR-0004 §3

**Input and pause ownership**
- **A modal pushes an InputMode token** (`InputMode.push(mode) -> int`) and, if it pauses, **acquires a PauseLock token**; it releases exactly those tokens on close and in teardown — source: ADR-0002 Guidelines
- **Release by token, not by position**: `InputMode.release(token)` removes exactly that entry; double/unknown release is harmless — source: ADR-0002 §1–2
- **The battle scene pushes `BATTLE` in `_ready` and releases in `_exit_tree`**; battle input is processed only when `InputMode.current() == BATTLE` — source: ADR-0002 §1
- **Anything that moves Humaid outside normal walking uses `begin_travel(owner)` / `end_travel(owner)`** and handles refusal (`begin_travel` fails while `is_busy()`) — source: ADR-0002 §4 and Guidelines
- **A scene that owns a bag sets `InventoryScreen.can_open`**; subclasses with extra menus report them via `_any_menu_open()`; `may_open()` = explore ∧ ¬paused ∧ ¬transitioning ∧ `can_open.call()` — source: ADR-0002 §5 and Guidelines
- **On open the bag takes a PauseLock token and a MENU token and releases mouse capture** — source: ADR-0002 §5

**Saves (envelope, migration, validation)**
- **Schema version lives only on the envelope** `{schema_version, game_version, saved_at, state}`, never in `GameState.data` — source: ADR-0003 §1 and Guidelines
- **Any new `GameState` key (or changed meaning of saved data) ⇒ bump `SaveMigrations.CURRENT`, add a `_vN_to_vN+1` step, extend `StateSchema.validate` and `defaults()`, and add a test that migrates from the previous version and asserts the result validates** — source: CLAUDE.md (Saves); ADR-0003 §6 and Guidelines
- **Migration steps only add or convert**: add missing keys with defaults, never overwrite present data, preserve unknown payload fields; a data fix is its own version — source: ADR-0003 §3 and Guidelines
- **Decode pipeline is parse → detect → migrate → sanitise (`from_json`) → `StateSchema.validate`**; only a fully valid state replaces `GameState.data`, then `EventBus.state_loaded` fires; the same decode serves `load`, `peek` and `list_slots` — source: ADR-0003 §4
- **Treat saves as untrusted**: validation checks types and ranges of every system key; systems that replay saved ids re-validate them — source: ADR-0003 §5
- **Migrations never silently drop player items**: route excess to `storage` or refund removed content (only unregistered item ids may be dropped) — source: ADR-0003 §7 and Guidelines
- **Crash-safe writes**: staged file → verify by re-reading → rotate valid primary to `.bak` → promote → clean; load falls back primary → newest staging → `.bak` and reports recovery — source: ADR-0003 §8
- **Check the `bool` returned by `FileAccess.store_string()`** (4.4 change) — source: ADR-0003 Engine Compatibility; BC
- **Serialise with `JSON.stringify(data, "\t", false, true)` (full precision) and parse with `JSON.new()` + `parse()`** (quiet on bad input) — source: ADR-0003 Engine Compatibility

### Forbidden Approaches
- **Never call `change_scene_to_file` from a scene** — bypasses the one-transition rule — source: ADR-0001 Guidelines
- **Never let the last request win / redirect a running transition** — produced double transitions and live input mid-fade (M06 #1) — source: ADR-0001 Alt 1
- **Never use untokened, overwritable hand-off dictionaries** — no way to tell which battle a result belongs to — source: ADR-0001 Alt 2
- **Never trust the saved scene path on load** — saves are untrusted; fall back to town — source: ADR-0001 Alt 3
- **Never use `force_to` (or the test hook `clear_handoff()`) to win a race or for ordinary navigation** — clears unrelated hand-offs silently — source: ADR-0001 Alt 4 and Guidelines
- **Never use a plain push/pop mode stack or pop InputMode by position** — out-of-order teardown strands a mode (M05 #7) — source: ADR-0002 Alt 1 and Guidelines
- **Never set `SceneTree.paused` directly outside `PauseLock`** — closing one menu unpaused the tree under another (M06 #3) — source: ADR-0002 Alt 2 and Guidelines
- **Never let movers (ladders, room doors) toggle `input_enabled` independently** — re-enabled input mid-fade (M08 #3) — source: ADR-0002 Alt 3
- **Never let the bag open on the global input mode alone** — took pause/input during hand-off or travel (M09 #6) — source: ADR-0002 Alt 4
- **Never load whatever parses and default keys at use sites** — scattered shape checks, late crashes (M04 #2) — source: ADR-0003 Alt 1
- **Never keep a version key inside the state** — two version authorities — source: ADR-0003 Alt 2
- **Never use Godot binary/`Resource` saves (`store_var`, `.tres`)** — the plan fixed human-readable JSON — source: ADR-0003 Alt 3
- **Never treat an unrecognised file as a legacy save**; refuse UNKNOWN and versions above `CURRENT` — source: ADR-0003 §2 and Guidelines
- **Never edit an existing migration step's behaviour for already-shipped versions** — source: ADR-0003 Guidelines
- **Never replace `GameState.data` with anything that has not passed sanitise + validate** — source: ADR-0003 Guidelines

### Performance Guardrails
- **SceneRouter**: one tween per transition, one full-screen `ColorRect`; each transition adds 2 × `FADE_TIME` (0.25 s) — source: ADR-0001
- **InputMode / PauseLock**: negligible CPU/memory — source: ADR-0002
- **Save/load**: deep copies during sanitise/migrate; up to three candidate decodes per slot on load; sanitise bounds — depth ≤ 32, |int| ≤ 2^53 − 1, finite floats, text keys — source: ADR-0003 §4 and Performance Implications

---

## Core Layer Rules

*Applies to: core gameplay loop, the calendar/time system, main player systems, physics, collision*

### Required Patterns
- **Every change of time goes through `Calendar._move_to(new_day, new_slot)`**; new time sources call an existing `Calendar` entry point (`advance_slot`, `advance_day`/`sleep`, `return_from_dungeon`, `spend`, `skip_days`, `debug_jump_to`) — source: ADR-0004 §1 and Guidelines
- **`_move_to` order**: refuse if latched → no-op on same day/slot (no signal) → write → if the day changed, decide the deadline first → emit `EventBus.day_advanced(day)` then `EventBus.slot_changed(slot)` → autosave on a week start if eligible — source: ADR-0004 §1
- **Multi-day skips step one day at a time** — source: ADR-0004 §1 and Guidelines
- **A missed moon is latched** (`_failed`, reason `&"moon"`, `moon_missed` emitted once); the latch clears only on `EventBus.state_loaded`, a successful `rewind`, or `clear_failure`; `can_do` refuses everything while latched — source: ADR-0004 §2
- **A new game-over route uses `SceneRouter.force_to`** — source: ADR-0004 Guidelines
- **The game-over reason is consumed once** via `take_game_over_reason()`; the battle sets `&"defeat"` on a field defeat — source: ADR-0004 §4
- **Checkpoints are vetted**: write only when `can_checkpoint()` passes (not latched, not overdue, no transition in flight; `autosave` → `ERR_UNAVAILABLE` otherwise) — source: ADR-0004 §5
- **Offer a checkpoint only through `rewind_point()`** (`SaveService.peek(0)`, same chapter, not overdue) — source: ADR-0004 §5 and Guidelines
- **`rewind()` returns `ERR_BUSY` / `ERR_FILE_NOT_FOUND` / the load error without touching live state**; on OK clears latch and reason, then `SceneRouter.resume_saved()` — source: ADR-0004 §6
- **Field scenes call `Calendar.ensure_rewind_point()` only after the player is placed** (it waits for `transition_finished`) — source: ADR-0004 §5 and Guidelines
- **Chapter ids come from the `Chapters.PATHS` registry**; the deadline and `moon_done_<id>` flag use the registry id — source: ADR-0004 §7

### Forbidden Approaches
- **Never write `GameState.data["calendar"]` day/slot outside `Calendar._move_to`** (loads and migrations excepted) — source: ADR-0004 Guidelines
- **Never let each entry point change time and emit its own signals** — inconsistent signal order, listeners ran before the deadline check (M07 #5) — source: ADR-0004 Alt 1
- **Never jump n days at once and save at the end** — wrong rewind point (M07 #4) — source: ADR-0004 Alt 2
- **Never re-check the deadline without a latch** — repeatable game over and side effects (M07 #3) — source: ADR-0004 Alt 3
- **Never offer slot 0 because its primary file exists; never read slot 0's primary file directly** — source: ADR-0004 Alt 4 and Guidelines
- **Never assume `day_advanced` fires on a missed day** — it never does — source: ADR-0004 Guidelines
- **Never use `force_to` for ordinary navigation** — source: ADR-0004 Guidelines; ADR-0001

### Performance Guardrails
- **Calendar**: one dictionary write and up to two signals per slot/day; `peek(0)` decodes slot 0 when the game-over scene opens and when field scenes enter — source: ADR-0004

---

## Feature Layer Rules

*Applies to: dungeon layout and free-building (`DungeonLayout`, `DungeonKit`, `DungeonStructures`, `BuildMode`), secondary mechanics, AI*

### Required Patterns
- **Section geometry comes from a `DungeonLayout` (2 m grid, pure `RefCounted` data) through `DungeonKit.build(layout, parent)`** — source: ADR-0005 §1–2 and Guidelines
- **Player structures are built by `DungeonStructures.make(layout, id)`** — the same path for fresh build, loaded save and build-mode ghost — source: ADR-0005 §2
- **Every free-built structure is one canonical placement id in `world.built[<section scene path>]`** (`ladder@bx,bz>tx,tz`, `bridge@fx,fz>tx,tz`, `<room>@cx,cz>rx,rz` with room ∈ `door|pit|shelter|maqha|store`); the fixed canal rubble keeps `l1a_brace` — source: ADR-0005 §3
- **Every saved placement passes through `apply_placements`** (which returns only accepted canonical ids) **before any geometry is built from it** — source: ADR-0005 §4 and Guidelines
- **Bound every loop over saved data**: refuse cell coordinates beyond ±10000; cap bridge walks at 3 cells — source: ADR-0005 §4
- **Build mode rechecks `can_place` at confirm and applies the placement before recording it** (`apply_placements([id])` → `WorldState.mark_built`); it never keeps materials for a refused placement — source: ADR-0005 Guidelines and diagram
- **A new placement kind defines a canonical form, a validity rule in `canonical_placement`, an occupancy rule in `apply_placements`/`can_place`, and a test with malformed input** — source: ADR-0005 Guidelines
- **Changing an id shape comes with a save migration (ADR-0003 rules) and a legacy-fixture test** — source: ADR-0005 Guidelines; ADR-0003; CLAUDE.md (Saves)
- **Shortcut and reachability claims are proved with `path_length` tests on the layout data** — source: ADR-0005 Guidelines

### Forbidden Approaches
- **Never hand-place floor or rock pieces, and never build per-piece `.tscn` kit scenes** — grid, materials and merging must stay in one place and be walkable by tests — source: ADR-0005 Guidelines and Alt 1
- **Never return to fixed build sites with fixed ids** (except the rubble) — superseded by Kayed's free-building decision — source: ADR-0005 Alt 2
- **Never spawn a structure from a raw saved string / replay saved ids unvalidated** — a malformed id hung loading (M08 #1) — source: ADR-0005 Alt 3 and Guidelines
- **Never store bridges by their pit cells** — a one-cell bridge has no axis or height; store floor ends — source: ADR-0005 Alt 4
- **Never persist geometry or full structure records instead of ids** — larger, harder to validate, breaks when the kit changes (rejection marked `[inferred — confirm]` in the ADR) — source: ADR-0005 Alt 5

### Performance Guardrails
- **Dungeon layout**: spot lists computed once per kind and cached; breadth-first paths only in tests; validation linear in saved ids with bounded loops; merged slabs keep node counts low — source: ADR-0005
- **Render budget with every room built on the GTX 980 target is not yet measured** (M08 review #10) — treat as an open guardrail — source: ADR-0005 Engine Compatibility

---

## Presentation Layer Rules

*Applies to: rendering, audio, UI, VFX, shaders, animations, all player-facing text and art*

No Accepted ADR is assigned to the Presentation layer. The rules below come from
presentation-facing parts of the Foundation ADRs, the coding standards, CLAUDE.md
and the engine reference.

### Required Patterns
- **The fade overlay is a `CanvasLayer` (`layer = 120`) + `ColorRect` with `MOUSE_FILTER_IGNORE`, running with `PROCESS_MODE_ALWAYS`** so fades run while the tree is paused — source: ADR-0001 Engine Compatibility
- **Menus and the bag run with `PROCESS_MODE_ALWAYS`** (they operate while paused) — source: ADR-0002 Engine Compatibility
- **Menus and modals block input during a router transition** (`SceneRouter.is_transitioning()`) — source: ADR-0001 §1
- **UI changes are verified with screenshots; every player-observable change is launched and observed, with a retained screenshot in `production/qa/evidence/`** (Visual/Feel and UI stories are BLOCKING) — source: CS (Verification-driven development, "A parse check is not a run", Test Evidence table)
- **Cultural care**: the Emirati setting is treated with respect; no religious places/practices as horror; no Orientalist clichés; Maitha's "vessel" look is degrading, never sexy — run `.claude/skills/cultural-care` before writing or reviewing story text, dialogue, art prompts, levels, enemies, items or UI flavour text — source: CLAUDE.md (Cultural care)
- **Material from existing games is studied for technique only, never copied** — source: CLAUDE.md (Cultural care)
- **`CanvasItem` lines draw without an antialiasing feather in 4.7**; widen lines that relied on the old look (applies to HUD `_draw` code) — source: CBP (Rendering 4.7); ADR-0004 Engine Compatibility (HUD `Control._draw`)
- **When using `AudioStreamPlayer3D` with `audio_bus_override` areas, set `area_mask` to layer 1** (default is now 0) — source: CBP (Physics 4.7)

### Forbidden Approaches
- **Never depict religious places or practices as horror, use Orientalist clichés, or sexualise Maitha's "vessel" look** — source: CLAUDE.md (Cultural care)
- **Never copy material from existing games** — source: CLAUDE.md (Cultural care)
- **Never close a UI story without a retained screenshot** — a captured-and-discarded screenshot is an assertion, not evidence — source: CS (Testing Standards)

---

## Global Rules (All Layers)

### Naming Conventions
| Element | Convention | Example | Source |
|---------|-----------|---------|--------|
| Classes | PascalCase | `SceneRouter`, `DungeonLayout` | `naming.classes` in project.yaml |
| Variables | snake_case | `return_scene`, `_pending_battle` | `naming.variables` in project.yaml |
| Signals/Events | snake_case (past tense) | `transition_failed`, `day_advanced`, `state_loaded` | `naming.signals` in project.yaml |
| Files | snake_case | `scene_router.gd`, `save_migrations.gd` | `naming.files` in project.yaml |
| Scenes | snake_case | `game_over.tscn`, `battle.tscn` | `naming.scenes` in project.yaml |
| Constants | UPPER_SNAKE_CASE | `CURRENT`, `FIELD_SCENES`, `FADE_TIME` | `naming.constants` in project.yaml |

### Performance Budgets
| Target | Value | Source |
|--------|-------|--------|
| Framerate | 60 fps | `performance.target_framerate` in project.yaml |
| Frame budget | 16.6 ms | `performance.frame_budget_ms` in project.yaml |
| Draw calls | 500 | `performance.draw_call_limit` in project.yaml |
| Memory ceiling | 4096 MB | `performance.memory_ceiling_mb` in project.yaml |
| Target hardware | GTX 980, Compatibility renderer (OpenGL 3.3) | CLAUDE.md (Technology Stack); `engine.rendering` in project.yaml |

### Approved Libraries / Addons
- **GUT 9.7.1** — approved for automated tests — source: CLAUDE.md (Technology Stack)
- `technical-preferences.md` lists no approved libraries ("None configured yet"); no other addon is approved by a source this manifest reads.

### Forbidden APIs (Godot 4.7.2)
These APIs are deprecated or renamed in the pinned version and apply to this 3D GDScript project.
Source: `docs/engine-reference/godot/deprecated-apis.md` (DEP).
- `yield()` → use `await signal` (4.0)
- String-based `connect("signal", obj, "method")` → `signal.connect(callable)` / typed connections (4.0)
- `instance()` / `PackedScene.instance()` → `instantiate()` (4.0)
- `get_world()` → `get_world_3d()` (4.0)
- `OS.get_ticks_msec()` → `Time.get_ticks_msec()` (4.0)
- `VisibilityNotifier3D` → `VisibleOnScreenNotifier3D` (4.0)
- `duplicate()` for nested resources → `duplicate_deep()` (4.5)
- `$NodePath` in `_process()` → cached `@onready var` reference
- Untyped `Array` / `Dictionary` where a type is known → `Array[Type]` / typed variables (see Unresolved note on ADR interfaces returning `Dictionary`)
- `event.device == 0` to detect mouse or keyboard → `event is InputEventMouse` / `InputEventKey`, or `InputEvent.DEVICE_ID_MOUSE` / `DEVICE_ID_KEYBOARD` (4.7)
- `Texture2D` in `Shader.set_default_texture_parameter()` / `get_default_texture_parameter()` → `Texture` (4.4) — when setting shader default textures
- When using `Navigation3D` → `NavigationServer3D` (4.0)
- When using `Skeleton3D`: signal `bone_pose_updated` → `skeleton_updated` (4.3)
- When using `AnimationPlayer`: `method_call_mode` → `AnimationMixer.callback_mode_method`; `playback_active` → `AnimationMixer.active` (4.3)
- When using `RichTextLabel`: `ImageUpdateMask.UPDATE_WIDTH_IN_PERCENT` → `UPDATE_WIDTH_UNIT`; `add_image()`/`update_image()` `width_in_percent`/`height_in_percent` → `width_unit`/`height_unit` (4.7)
- When using `Control.accessibility_live`: `DisplayServer.AccessibilityLiveMode` → `AccessibilityServer.AccessibilityLiveMode` (4.7)
- When using `AudioEffectSpectrumAnalyzer`: `tap_back_pos` is removed (4.7)
- Installing addons from the AssetLib tab → the editor's Asset Store workspace (4.7)

### Engine Behaviour to Respect (Godot 4.7.2)
- An override of a typed method inherits its return type and needs an explicit `return` — source: CBP (GDScript 4.7)
- Writing one element of a packed array no longer calls the property's setter; assign the whole array when the setter must run — source: CBP (GDScript 4.7)
- Lambdas capture locals by value; share state through a Dictionary/Array/object — source: CBP (GDScript 4.5+)
- `rg --type gdscript` is a hard error; filter GDScript with `--glob "*.gd"` — source: CBP (Tooling)
- `--check-only` and `--import` are not parse checks; use `.claude/scripts/godot-parse-check.gd` — source: CBP (Command Line)

### Cross-Cutting Constraints
- **The gate is `bash tools/check.sh`; it must be green, and is never piped through grep/tail in the same command that commits** — source: CLAUDE.md (Milestone loop)
- **Test-first: write tests before adding gameplay systems; every implementation has a way to prove it works** — source: CS (Verification-driven development); CLAUDE.md (Milestone loop)
- **Logic stories need a passing automated unit test in `tests/unit/[system]/`; Integration stories an integration test or documented playtest** — source: CS (Test Evidence table)
- **Tests are deterministic and isolated** (no random seeds, no time-dependent assertions, own setup/teardown, no order dependence); fixtures use constant files or factory functions — source: CS (Automated Test Rules)
- **Never disable or skip failing tests to make the gate pass** — source: CS (CI/CD Rules)
- **Public APIs carry doc comments** — source: CS
- **Gameplay values are data-driven (external config), never hardcoded** — source: CS
- **Public methods are unit-testable; prefer dependency injection over singletons** — source: CS (see Unresolved: autoload ADRs)
- **Saves and saved ids are untrusted input in every layer that reads them** — source: ADR-0001 Alt 3; ADR-0003 §5; ADR-0005 §4
- **Any new `GameState` key ⇒ bump `SaveMigrations.CURRENT` + migration + validation + test** — source: CLAUDE.md (Saves); ADR-0003 §6
- **Commits/pushes only on `claude/original-3d-action-rpg-v081uu`, only on the user's instruction; never force-push; commits end with the session attribution lines; no model ids anywhere else** — source: CLAUDE.md (Git); CLAUDE.md (Collaboration Protocol)
- **Commit messages use Conventional Commits (`feat:`, `fix:`, …) and reference the design doc or task/story id** — source: CS
- **Architecture decisions are recorded as ADRs in `docs/architecture/`** (critical ADRs only at `modes.rigor: standard`) — source: CS

### Unresolved (left out or flagged — confirm before relying on them)
- **3D physics engine.** DEP lists "GodotPhysics3D for new projects → Jolt Physics 3D". `project.yaml` says `engine.physics: Godot Physics 3D`, but `project.godot` pins no 3D physics engine (ADR-0005 Engine Compatibility, verification item 1). Which engine is active on 4.7.2 is not stated by any source, so no rule is written; the CBP Jolt-only notes (`WorldBoundaryShape3D` `plane.d` sign flip, `SoftBody3D` mass) apply only if Jolt is active.
- **`Compositor` + `CompositorEffect`** (DEP patterns) — left out: the project uses the Compatibility renderer and no source here says whether Compositor is available there.
- **Untyped `Dictionary` vs ADR interfaces.** DEP forbids untyped `Dictionary` where a type is known, while ADR-0001/0003/0004/0005 interfaces return plain `Dictionary` (`take_pending_battle()`, `take_return()`, `peek()`, `parse_placement()`). The ADR interfaces stand; the DEP rule is scoped to new code.
- **Left out as not applicable** (2D-only or editor-importer-only): `TileMap`, `VisibilityNotifier2D`, `YSort`, `Navigation2D`, `EditorSceneFormatImporterFBX`, `EditorSceneFormatImporter.IMPORT_*`.
- **CI test command.** CS names a gdUnit4 command for Godot CI; this project uses GUT 9.7.1 and `bash tools/check.sh` (CLAUDE.md, which wins per the "This project" section). The gdUnit4 command is not adopted here.

---

*Generated by `/create-control-manifest` on 2026-12-02. TD-MANIFEST skipped — Lean mode.*
