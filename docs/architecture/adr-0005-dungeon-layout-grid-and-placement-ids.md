# ADR-0005: Dungeon Layout Grid and Placement IDs

## Status

Accepted

> Recorded after the fact (reverse-documentation of M08 as built). The decision itself was made and confirmed
> during M08: "Dungeon kit (M08, Claude's calls)" and Kayed's free-building and built-rooms decisions in
> `docs/design/DECISIONS.md` (2026-12-02), and the M08 review resolution (`docs/reviews/M08_codex_review.md`).

## Date

2026-12-02

## Last Verified

2026-12-02 (against the code on branch `claude/original-3d-action-rpg-v081uu` and Godot 4.7.2)

## Decision Makers

Kayed (creative director: free building, built rooms, blueprints); Claude (lead developer: the grid and kit,
the id format, the review fixes); Codex review of M08 (findings #1, #4, #5, #8).

## Summary

Dungeon sections must be built, tested for shortcuts and soft-locks, and changed by free player building that is
saved forever. Sections are data on a 2 m grid built into geometry by a code kit, and every player-built structure
is saved as a short text placement id (`ladder@b>t`, `bridge@floorEnd>floorEnd`, `<room>@cell>rockcell`) that is
treated as untrusted and validated against the layout before anything is built.

## Engine Compatibility

| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7.2 (Compatibility renderer) |
| **Domain** | Core (level data, persistence), with Physics (static collision) |
| **Layer** | Feature |
| **Knowledge Risk** | LOW — only long-standing core types and nodes are used (see below) |
| **References Consulted** | `docs/engine-reference/godot/VERSION.md`, `docs/engine-reference/godot/breaking-changes.md` (Physics rows) |
| **Post-Cutoff APIs Used** | None |
| **Verification Required** | (1) `project.godot` does not pin a 3D physics engine; the merged `StaticBody3D` box colliders, the stair ramp colliders and the fall guard's ray and capsule queries must keep passing `tests/dungeon/` on 4.7.2 with whichever engine is active. (2) Render budget with every room built, on the GTX 980 target (M08 review #10, still to be measured). |

APIs used by this decision: `RefCounted`, `Dictionary`, `Array`, `Vector2i`, `Rect2i`, `Vector3`, `String`
(`get_slice`, `split`, `is_valid_int`), GDScript `match` with `when` guards (Godot 4.3+), `StaticBody3D`,
`CollisionShape3D`, `BoxShape3D`, `BoxMesh`, `MeshInstance3D`, `PhysicsRayQueryParameters3D`,
`PhysicsShapeQueryParameters3D`, `CapsuleShape3D`, `Tween`, `Label3D`, `OmniLight3D`. No scene files per piece.

## ADR Dependencies

| Field | Value |
|-------|-------|
| **Depends On** | ADR-0003 (`adr-0003-save-schema-and-migrations.md`): `world.built` lives in the versioned save; the v7 key and the v9 legacy-id migration follow its rules |
| **Enables** | Later layers and sections (M28–M33) on the same layout and id format; art kits on the same grid (M38); dungeon structures from crafting recipes (M20) |
| **Blocks** | None (already implemented) |
| **Ordering Note** | Any new placement kind or id shape needs a save migration under ADR-0003 if old saves could hold an older shape |

## Context

### Problem Statement
M08 had to deliver a Layer 1 section where Humaid builds permanent shortcuts and rest places. Three needs pulled
together: (a) the layout must be checkable by tests (no soft-locks; shortcuts really shorten the way back);
(b) after Kayed's first playtest, building had to be free ("build anywhere valid, like ladders on any wall"),
so the set of possible structures is large and not authored site by site; (c) whatever is built is saved for
good, and the save file is outside our control.

### Current State (before this decision)
The first M08 build used fixed build sites with fixed ids (`l1a_bridge`, `l1a_ladder`, `l1a_rest`,
`l1a_brace`). The first free-building version stored bridges by their first and last pit cell and replayed saved
ids without checking them. The M08 review found that a malformed bridge id hung loading, and that replay trusted
bad ladders, overlaps, shared walls and duplicate rooms (#1); that a one-cell bridge lost its direction and height
(#4); that ladders crossed solid rails (#5); and that early M08 saves lost their paid structures (#8).

### Constraints
- GTX 980, Compatibility renderer: geometry should be merged, not thousands of small nodes.
- Grey-box now, art kits later (M38) without redoing levels.
- Saves are versioned and migrated (ADR-0003); a hand-edited or damaged save must never crash or soft-lock.
- Tests run headless in GUT; layout checks must not need the scene tree.

### Requirements
- Path tests over the layout data (`path_length`) prove reachability and shortcut gains.
- Build mode lists every valid spot of a kind and picks the one ahead of Humaid.
- One textual id per structure, stable across save/load, rebuildable to the same piece.
- Rooms: one door per wall face, one room of each kind per area.

## Decision

1. **Sections are data on a 2 m grid.** `DungeonLayout` (pure `RefCounted`) holds cells (FLOOR with height, PIT,
   STAIR with `lo`/`hi`/`dir`), bridge and rubble overlays, ladders and rails. Anything not added is rock.
   A section script (e.g. `Layer1SectionALayout.build()`) fills it with metre rectangles on the grid.
2. **A code kit builds the geometry.** `DungeonKit.build(layout, parent)` makes merged floor slabs, rock blocks,
   stair steps over smooth ramp colliders and rails. There are no per-piece `.tscn` kit scenes. Player structures
   are built by `DungeonStructures.make(layout, id)`, the same for a fresh build, a loaded save and a build-mode ghost.
3. **Placement ids.** Every free-built structure is one string in `world.built[<section scene path>]`:
   - `ladder@bx,bz>tx,tz` — bottom cell b, top cell t; neighbours; both FLOOR (not rubble); top not under a bridge;
     height difference 1.5–5 m. A ladder opens the rail on its edge (`opened_rails`).
   - `bridge@fx,fz>tx,tz` — the two FLOOR ends of a straight gap of 1–3 PIT cells, levels within 0.3 m, f before t
     in grid order. Storing the floor ends makes axis and height explicit even for a one-cell gap.
   - `<room>@cx,cz>rx,rz` — a room door: floor cell c and the neighbouring rock cell r it is cut into. `<room>` is
     one of `door` (safe room; name kept for old saves), `pit`, `shelter`, `maqha`, `store`.
   The fixed canal rubble keeps a plain build id (`l1a_brace`) through the `Buildable` component.
4. **Saved ids are untrusted.** `canonical_placement(id)` parses and validates an id against the layout and returns
   its canonical form or `""`; old pit-end bridge ids are converted. `can_place(id)` adds occupancy (already placed,
   overlapping bridge, wall face taken, room kind taken). `apply_placements(ids)` applies a list in order, skips
   anything non-text, invalid, duplicate or conflicting, and **returns only the accepted canonical ids**; the
   section builds geometry only from that list, after validation. All loops are bounded (cell coordinates beyond
   ±10000 are refused; bridge walks are capped at 3 cells).
5. **Legacy ids migrate (save v9).** `l1a_bridge` → `bridge@0,-7>0,-3`, `l1a_ladder` → `ladder@5,-3>4,-3`,
   `l1a_rest` → refunded (2 coral stone, 1 old timber; its wall cannot be guessed), `l1a_brace` kept.

### Architecture Diagram

```
Layer1SectionALayout.build() ──► DungeonLayout (cells, overlays, rails; pure data)
                                     │            ▲
   WorldState.built[scene] ──────────┤ apply_placements(saved) → accepted canonical ids
                                     │
                     DungeonKit.build(layout)          tests: path_length / *_spots / can_place
                                     │
          accepted ids ──► DungeonStructures.make(layout, id) ──► ladder / bridge / room door (+ PocketRoom)
                                     ▲
   BuildMode: choose_spot → ghost → confirm: can_place → BuildRules.pay → apply_placements([id])
                                                     → WorldState.mark_built(scene, id)
```

### Key Interfaces
- `DungeonLayout.parse_placement(id) -> Dictionary` (`{kind, a, b}` or `{}`)
- `DungeonLayout.canonical_placement(id) -> String`
- `DungeonLayout.can_place(id) -> bool`
- `DungeonLayout.apply_placements(ids: Array) -> Array[String]`
- `DungeonLayout.ladder_spots()`, `bridge_spots()`, `door_spots(room)`, `choose_spot(kind, pos, facing)`
- `DungeonLayout.path_length(from, to, built) -> int` (−1 if unreachable)
- `DungeonKit.build(layout, parent) -> Dictionary` (rail bodies by rail key)
- `DungeonStructures.make(layout, id) -> Node3D`
- `SaveMigrations._v8_to_v9` (legacy ids)

### Implementation Guidelines
- Section geometry must come from a `DungeonLayout` through the kit; do not hand-place floor or rock pieces.
- Every saved placement must pass through `apply_placements` before any geometry is built from it; never spawn a
  structure from a raw saved string.
- Build mode must recheck `can_place` at confirm and must apply the placement before recording it; it must never
  keep materials for a placement the layout refused.
- New placement kinds must define a canonical form, a validity rule in `canonical_placement`, an occupancy rule in
  `apply_placements`/`can_place`, and a test with malformed input.
- Changing an id shape must come with a save migration (ADR-0003) and a legacy-fixture test.
- Shortcut and reachability claims must be proved with `path_length` tests on the layout data.

## Alternatives Considered

### Alternative 1: Kit pieces as `.tscn` scenes placed by hand
- **Description**: The original M08 task wording: a modular kit of scene files (floor, wall, stairs) assembled per section in the editor.
- **Pros**: Visual editing; familiar Godot workflow.
- **Cons**: Grid, materials and merging spread over many files; no data for path tests; many nodes per section.
- **Estimated Effort**: Similar to build, higher to keep consistent.
- **Rejection Reason**: Generated pieces keep the grid, materials and merging in one place, and the same data is walked by tests (M08 doc, DECISIONS "Dungeon kit"). Art kits (M38) replace the boxes on the same grid.

### Alternative 2: Fixed build sites with fixed ids
- **Description**: The first M08 build: authored sites (`l1a_bridge`, `l1a_ladder`, `l1a_rest`, `l1a_brace`) that are built or not.
- **Pros**: Simple to save (a flag per site); easy to tune.
- **Cons**: Not free; Kayed asked for building "any valid place".
- **Estimated Effort**: Lower.
- **Rejection Reason**: Superseded by Kayed's free-building decision (playtest 1). Only the rubble stays a fixed site, because the rubble is where it is.

### Alternative 3: Trust saved ids and replay them
- **Description**: The first free-building version rebuilt whatever ids the save held.
- **Pros**: Less code.
- **Cons**: A malformed bridge id hung loading; bad ladders, overlaps, shared walls and duplicate rooms were rebuilt (review #1, reproduced).
- **Estimated Effort**: Lower.
- **Rejection Reason**: Saves are untrusted input; validation plus occupancy checks are required.

### Alternative 4: Store bridges by their pit cells
- **Description**: `bridge@firstPit>lastPit`.
- **Pros**: Names exactly the cells the deck covers.
- **Cons**: A one-cell bridge has no axis, and the deck height is not implied (review #4, reproduced).
- **Estimated Effort**: Same.
- **Rejection Reason**: Floor ends carry axis and height; old pit-end ids are converted by `canonical_placement`.

### Alternative 5: Save geometry or full structure records instead of ids
- **Description**: Persist positions, sizes and kinds of built pieces.
- **Pros**: No re-derivation.
- **Cons**: Larger saves, harder to validate, breaks when the kit or art changes.
- **Estimated Effort**: Higher.
- **Rejection Reason**: Not considered further in the docs; the id is derivable from the grid and cheap to validate `[inferred — confirm]`.

## Consequences

### Positive
- Layout, reachability and shortcut gains are unit-tested without a scene tree (`tests/logic/test_dungeon_layout.gd`).
- A damaged or hand-edited save cannot hang loading or spawn impossible structures (`tests/dungeon/test_m08_review.gd`).
- One code path builds fresh, loaded and ghost structures, so the ghost is exactly what will be built.
- Art kits can replace the grey boxes later without touching layouts or saves.

### Negative
- Levels are written as code (metre rectangles), not drawn in the editor.
- Every new structure kind costs a validity rule, an occupancy rule and a migration plan.
- Ids are tied to grid coordinates: moving a section's cells can invalidate saved placements (they are then dropped, not migrated, unless a migration is written).

### Neutral
- The safe room keeps the id prefix `door` for old saves.
- Rubble cells never count as floor for placements, even after bracing.

## Risks
- **Layout edits silently drop placements.** Mitigation: any change to a shipped section's cells needs a migration and a legacy-save test (ADR-0003).
- **Spot lists grow with section size.** Mitigation: spot lists are cached per kind and invalidated when placements change (review #10).
- **Render cost with all rooms built** on the GTX 980 is unmeasured. Mitigation: measure with the TOOLING perf HUD.

## GDD Requirements Addressed

| GDD System | Requirement | How This ADR Addresses It |
|------------|-------------|--------------------------|
| dungeon-building.md | R1: the section is data on a 2 m grid; shortcuts must shorten the way back (AC3, AC6) | `DungeonLayout` + `path_length` tests over the data |
| dungeon-building.md | R3/R4/R5: free building at any valid spot; ladder, bridge and door validity; one door per wall, one room of each kind per area | Placement ids, `*_spots`, `canonical_placement`, `can_place`, `apply_placements` |
| dungeon-building.md | R11: built structures are permanent and saved; saved ids are untrusted | `world.built` ids validated before building; accepted ids only |
| dungeon-building.md | Edge cases: legacy fixed-site saves | v9 migration of `l1a_*` ids |
| GDD.md §6 | "What you build stays"; built from reusable modular kits per layer | Permanent ids; code kit on a shared grid |

## Performance Implications
- **CPU**: Spot lists computed once per kind and cached; breadth-first paths only in tests.
- **Memory**: Small dictionaries per section; merged slabs keep node counts low.
- **Load Time**: Validation is linear in saved ids with bounded loops.
- **Network**: None.

## Migration Plan
Already applied: save v9 (`SaveMigrations._v8_to_v9`) converts the first M08 build's fixed-site ids. Old pit-end
bridge ids are converted at load by `canonical_placement`.

**Rollback plan**: Not planned. Reverting to fixed sites would need a migration back from placement ids.

## Validation Criteria
- `tests/logic/test_dungeon_layout.gd` (spots, round trip, shortcut gains, reachability) passes.
- `tests/dungeon/test_m08_review.gd`: malformed and conflicting placements dropped, section with garbage still
  loads, one-cell bridge keeps axis and height, ladder removes its rail, v8 legacy ids migrate.
- `bash tools/check.sh` green.

## Related
- ADR-0003 `adr-0003-save-schema-and-migrations.md` (depends on)
- ADR-0001 `adr-0001-scene-router-battle-handoff.md` and ADR-0002 `adr-0002-input-and-pause-ownership.md` (build mode and travel ownership use them)
- `design/gdd/dungeon-building.md`
- Code: `scripts/logic/dungeon_layout.gd`, `scripts/dungeon/dungeon_kit.gd`, `scripts/dungeon/dungeon_structures.gd`,
  `scripts/dungeon/build_mode.gd`, `scripts/dungeon/layer1_section_a.gd`, `scripts/logic/save_migrations.gd`
