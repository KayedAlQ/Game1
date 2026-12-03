# Dungeon Exploration & Building — Design Document

## Changes 2026-12-03

Kayed decided these today (DECISIONS 2026-12-03, "Naming", "Dungeon", "Replacing a town building"). Where
the code still does the old thing, the change is marked **Decided 2026-12-03 — code change pending** below. **All of these were built on 2026-12-03** (gate green, 371 tests).

- **"Blueprints" in the dungeon are now called room sketches.** This document and all future player-facing
  text say "room sketch". The word **blueprints** now means only Al-Muhsin's town layout. Code names
  (`blueprints.gd`, the `blueprint_<kind>` flags, test names) are unchanged; the on-screen text that still
  says "blueprint" was changed — built 2026-12-03.
- **The "Sketch this room" prompt hides the room's name until it is sketched**, the same as the "?????"
  build menu (the prompt currently shows the name). Code change pending.
- **One room of each kind per section** (not per layer). This is what the code already does; the open
  question is closed.
- **Dungeon structures are permanent.** Ladders, bridges, the brace and rooms can never be removed or moved.
  This is what the code already does; the open question is closed. (Town buildings and falaj are different:
  they can be replaced, refunding half — town GDD, not built yet.)

---
**Status**: Implemented (M08)
**Doc type**: Reverse-documented (written from the built code and Kayed's decisions)
**Date**: 2026-12-02
**Verified By**: pending review (Kayed)
**Implementation Status**: Implemented for Layer 1, section A (grey-box). Town building, deeper layers, pulley lifts and the art kit are not yet built (see the markers below).

**Sources**
- Design: `docs/design/GDD.md` §2 (Town building), §6 (Dungeon exploration), §7 (materials), §7b (layers stay open);
  `docs/design/DECISIONS.md` (rows dated 2026-12-02: Dungeon kit, Free building, Built rooms + blueprints,
  No spoilers in the build menu, Full bag); Kayed's decisions override older docs.
- Milestone: `docs/milestones/M08_dungeon_kit.md` (design as built + playtests 1–4);
  review: `docs/reviews/M08_codex_review.md`.
- Code: `scripts/logic/dungeon_layout.gd`, `scripts/logic/build_rules.gd`, `scripts/logic/blueprints.gd`,
  `scripts/logic/people.gd`, `scripts/logic/party.gd`, `scripts/dungeon/dungeon_field.gd`, `scripts/dungeon/dungeon_kit.gd`,
  `scripts/dungeon/build_mode.gd`, `scripts/dungeon/dungeon_structures.gd`, `scripts/dungeon/pocket_room.gd`
  (+ `safe_room.gd`, `pit_room.gd`, `shelter_room.gd`, `maqha_room.gd`, `store_room.gd`), `scripts/dungeon/rooms.gd`,
  `scripts/dungeon/ladder_climb.gd`, `scripts/dungeon/layer1_section_a.gd`, `scripts/dungeon/layer1_section_a_layout.gd`,
  `scripts/components/buildable.gd`, `scripts/data/buildable_def.gd`, `data/buildables/*.tres` (written by
  `tools/make_buildables.gd`), `scripts/logic/save_migrations.gd` (v7–v9).
- Tests: `tests/logic/test_dungeon_layout.gd`, `tests/logic/test_buildables.gd`, `tests/dungeon/test_layer1_section.gd`,
  `tests/dungeon/test_m08_review.gd`, `tests/dungeon/test_every_prompt_reachable.gd`, `tests/dungeon/test_dungeon_stairs.gd`.
- Architecture: `docs/architecture/adr-0005-dungeon-layout-grid-and-placement-ids.md`.
---

> **Reverse-documentation notice.** This document was written after the system was built. It records what the
> code does and what Kayed decided. Statements marked `[inferred — confirm]` are not in code or decisions and
> wait for Kayed's confirmation.

## Summary

Humaid explores a hand-crafted, sunken section of the town under the Well. With salvaged materials he builds
ladders, rope bridges and rooms wherever the layout allows. Everything he builds stays for good, so each trip
down is shorter and safer. Rooms are built through doors in rock walls: a safe room (rest, save, party swap),
a monster pit, a shelter for lost people, a coffee house and a storeroom. Every room kind except the safe room
must first be learned by sketching a hand-made room of that kind in the dungeon.

---

## Overview

**Purpose.** GDD §6 says the layers are explored and "built your way through": Humaid's craft builds permanent
shortcuts, and rest spots are places you build. This system makes the dungeon a place the player changes for
good, and connects the dungeon trip to the material economy (GDD §7).

**Scope.**
- Included: the section layout on a 2 m grid and the code kit that builds its geometry; free build mode
  (B / Y) with a snapping ghost; ladders, rope bridges and the canal brace; five built room kinds behind wall
  doors; room sketches learned by sketching hand-made rooms; the fall guard; climbing out of the Well; lost people (Khalfan
  the potter) and the shelter; party swap in safe rooms; placeholder room signs.
- Excluded (other documents): battles and field enemies (`design/gdd/combat.md`); the calendar, long rests and
  day passing (`design/gdd/calendar.md`); the bag, salvage piles and the storeroom stash rules
  (`design/gdd/inventory-salvage.md`); the save format and migrations (`design/gdd/save.md`, ADR-0003).

**Current implementation.** One grey-box section, Layer 1 section A "the old market street"
(`scenes/dungeon/layer_1/section_a.tscn`). The section is data (`DungeonLayout`); `DungeonKit` builds the floors,
rock, stairs and rails from it; `BuildMode` places structures by placement id; `DungeonStructures` builds the
same piece for a fresh build, a loaded save or a ghost; `PocketRoom` subclasses are the built rooms.

**Design intent.**
- Building is free: any valid spot, not fixed sites (Kayed, M08 playtest 1).
- What you build is permanent and survives long rests; enemies come back, structures do not go away
  (DECISIONS 2026-12-02, M08 design).
- Hand-made rooms stay in the level and teach a room sketch when sketched; this is the team's own take on
  "discover, then build" (DECISIONS 2026-12-02, playtest 2).
- Not yet built (M10+): town building (fixed plots, falaj routing, residents, Al-Muhsin's blueprint overlay ("blueprints" = his town layout only),
  GDD §2) is a separate system. Not yet built (M28–M33): the full Layer 1 and Layers 2–4. Not yet built:
  pulley lifts (GDD §6); dungeon structures from crafting recipes (M20). Not yet built (M38): art kits that
  replace the grey boxes on the same grid.

---

## Player Fantasy

`[inferred — confirm]` The player is Humaid the builder, slowly taming a buried part of his own town. The first
trip down is long, dark and roundabout. Each ladder, bridge and door he adds makes the place a little more his:
the way back gets shorter, there is a warm room to rest in, a pot of coffee, a shelter where a lost neighbour
waits safely. Finding an old room and sketching it should feel like learning from the town's past, and building
one like it should feel like giving something back. Falling is never a punishment: Humaid climbs back out of the
dark and carries on.

---

## Detailed Rules

### R1. The section is data on a 2 m grid
- A section is a `DungeonLayout`. Cell `(cx, cz)` covers x in [2cx, 2cx+2] and z in [2cz, 2cz+2] metres.
  Anything not added is solid rock.
- Cell kinds: **FLOOR** (height h), **PIT** (falls away), **STAIR** (rises along a grid direction from `lo` to `hi`).
- Overlays: **BRIDGE** cells over a pit (walkable at the deck height once built), **RUBBLE** on a floor (blocks until
  braced), **LADDER** edges between a low and a high cell (climbable once built), **RAIL** edges (a low wall on a
  ledge; looks and collision only, never a path).
- Movement between neighbours needs matching heights at the shared edge (within 0.3 m). Stairs connect only
  along their axis (no stepping off the side of a flight). Drops are never paths.
- The kit (`DungeonKit.build`) builds merged floor slabs down to −14 m (cliffs and pit sides are solid faces),
  rock over every non-walkable cell inside the bounds plus one ring, up to 4.5 m; stairs as 4 visual steps per
  cell over a smooth ramp collider; rails 1.1 m high. Rails a ladder has opened are skipped.
- Section design is proved by walking the data: the section can be explored without building, the way back always
  exists, and built shortcuts shorten it (`path_length`, breadth-first over cells).

### R2. Layer 1, section A ("the old market street")
- Entrance plaza with the rope up the Well → street → junction → (first time) the long way round through the
  west alley and down the stairs to the sunken lower street (−3 m).
- Ways back by building: a rope bridge over the junction chasm (M08 doc: way back 108 m → 60 m), or brace the
  canal rubble and put a ladder from the canal up into the junction (108 m → 80 m). These are examples; build
  mode allows any valid spot.
- Hand-made rooms: the old coffee house (a warm dallah, a back door full of sand, abandoned dominoes), the old
  workshop with Khalfan the lost potter, a crawler nest (3 crawlers and a chest), and a storeroom loft 3 m above
  the street that only a built ladder reaches (chest). No room door may be built inside the nest (`no_build`).
- The canal rubble is the only fixed build site (a `Buildable` with id `l1a_brace`).
- A one-time debug supplies crate stands by the entrance (from M08, before salvage arrived in M09).

### R3. Build mode (B / Y)
- Opens only while exploring with free control (no menu, travel, hand-off or pause). Opening pauses the tree
  and pushes the MENU input mode.
- Menu entries in order: Ladder, Rope bridge, then a "Rooms (through a door in a wall)" heading and Safe room,
  Monster pit, Shelter, Coffee house, Storeroom. Each entry reads "Name — cost", or "Name — reason" when it is
  disabled.
- A room entry is disabled with "a room sketch not yet found" or "already built in this area" (built
  2026-12-03; was "a blueprint not yet found").
- **No spoilers:** a room whose room sketch is unknown shows as "?????" with no name and no cost (Kayed).
- Choosing an entry starts placing: a translucent ghost of the real structure snaps to the best valid spot in
  front of Humaid and follows him as he moves. The hint line reads "<action key> build <object> (<cost>) · [B]
  cancel", or explains what to face when there is no spot.
- The action button builds. [B], Esc or pause cancels placing or closes the menu.
- **Confirm rechecks everything at the moment of building** (review #7): room sketch, one room per kind, occupancy,
  Humaid's current pose and hand-offs. The structure is prepared before payment. Payment takes the whole cost or
  nothing. If the layout still refuses after paying, the materials are given back.
- On success the placement id is added to `world.built` for the section, the done text is shown, and the piece
  pops in (a short scale-up).
- The bag cannot be opened while placing.

### R4. Structures
- **Ladder:** on any cliff between two neighbouring FLOOR cells whose heights differ by 1.5–5 m (not on rubble, and
  the top not a bridge cell). Ladders are climbed by interacting: "Climb up" at the foot, "Climb down" at the top
  (no free climbing). A climb takes 0.9 s, controls off, under the field's travel lock. A ladder replaces the rail
  on its edge.
- **Rope bridge:** over any straight gap of 1–3 PIT cells (2–6 m) between two level FLOOR ends (heights within
  0.3 m). The deck is at the near end's floor height. Bridges may not overlap.
- **Brace:** the fixed canal rubble site; once braced, a timber frame stands there and the way is open.
- Ladders and bridges need no room sketch and have no per-area limit.

### R5. Built rooms (through wall doors)
- A room door goes in any rock wall face beside a FLOOR cell (not rubble, not `no_build`). One door per wall face;
  **one room of each kind per section** (Kayed, 2026-12-03: per section, not per layer; code already does this).
- The door leads to a separate room built far outside the map (a "pocket room"), so no enemy can follow.
  Entering and leaving fade the screen and move Humaid under the travel lock. Leaving puts him in front of the
  door facing away, with 1 s of invulnerability.
- Every room has its name in big letters on its far wall, a visible exit door with an "Exit" sign in the wall
  you came in by, its own floor and wall colours, and a name sign over its door outside. Entering says
  "<Room>. The way out is the door behind you."
- **Safe room** (known from the start): the camp (short rest, save, way home: the safe-spot menu) and the party
  board. It becomes the section's safe spot. Before a safe room is built, the section has no save point.
- **Monster pit** (room sketch: crawler nest): ring the bell for a fight on demand. No field enemy is marked
  defeated. A victory returns Humaid into the pit. The chest refills once per in-game day.
- **Shelter** (room sketch: Khalfan's workshop): lost people wait here safely and come home with Humaid the next
  time he goes back to town.
- **Coffee house** (room sketch: the old coffee house): once per day, a cup restores 30% of each party member's
  max Grit.
- **Storeroom** (room sketch: the loft): store all materials / take everything (the stash is saved, v8).
- Rooms other than the safe room do not offer saving.

### R6. Room sketches
- Rule: dungeon "blueprints" are renamed **room sketches**; "blueprints" means only Al-Muhsin's town layout
  (DECISIONS 2026-12-03). Code identifiers keep the old name.
- Each hand-made room holds a visible sketch marker until sketched: a drafting stand with a teal sheet, a soft
  blue glow and a floating, bobbing "Room sketch" label (playtest 4; renamed from "Blueprint", built 2026-12-03). The shelter's stands beside the workshop
  doorway.
- Interacting ("Sketch this room (room sketch: ?????)") learns it, removes the marker and says how to build it:
  "You sketch the room. Room sketch: <name> — build one with [B] → Rooms."
- The prompt hides the room's name until it is sketched (no spoilers, like the "?????" build menu) and uses
  "room sketch" wording — built 2026-12-03.
- Learned room sketches are flags `blueprint_<kind>` (code name unchanged); the safe room (`door`) is always known.
- Hand-made rooms are not removed by sketching; they stay in the level.

### R7. Lost people
- A person is **lost** (where you found them), **sheltered** (waiting in your shelter) or **home** (back in
  Al-Nadra). Stored as flags `person_<id>`. The first M08 build's flag `found_khalfan` counts as home.
- Khalfan the potter talks through three lines. If the area has no shelter, he says "Build somewhere safe for an
  old man to wait, and I'll come up with you." and stays. With a shelter, he moves into it.
- Going back to town (climbing the Well or the safe spot's "Go back to town") brings every sheltered person home,
  with a message.
- Not yet built (M12): people who come home becoming town residents.

### R8. Fall guard
- If Humaid drops below −12 m he is put back, with no damage and the message "You climb back out of the dark."
- Recovery point, in order: the last safe ground he stood on → a safe arrival point → the section's authored
  spawn. A pose is safe only with real ground under it and room for his capsule (review #6).
- The guard is off while anything else owns Humaid (a hand-off, a ladder climb, a room door).

### R9. Climbing out of the Well
- "Climb up the Well (ends the day's trip)" at the entrance rope: a long rest (everything full, short rests reset),
  the trip ends on the evening of the same day, and Humaid goes back to town. The safe spot's "Go back to town"
  does the same.

### R10. Party swap
- In a safe room the party board changes the party: Humaid plus 2 of Mahra / Kayed / George (party size 3; Humaid
  always leads). Field battles use the chosen party. An invalid stored party is rejected (types and roster are
  checked first, review #9).

### R11. Persistence
- `world.built[<section scene path>]` holds the canonical placement ids and the brace id. Saved ids are untrusted:
  each is validated against the layout and what is already placed before any geometry is built (ADR-0005).
- Learned room sketches, people states, the daily room flags and the one-time chests use `flags`. The storeroom uses
  `storage` (v8). The party uses `party`.
- Structures are **permanent**: never removed or moved (Kayed, 2026-12-03; code has no removal). They survive long rests and save/load; beaten field enemies come back after a long rest.

---

## Formulas

| Formula | Expression | Purpose |
|---|---|---|
| Cell of a point | `cell = (floor(x / 2), floor(z / 2))` | Snap a world position to the grid |
| Centre of a cell | `centre = ((cx + 0.5) * 2, h, (cz + 0.5) * 2)` | Place pieces and anchors |
| Neighbour step | passable if both cells are walkable and `abs(edge_h(a) - edge_h(b)) <= 0.3`; a stair's edge height is `hi` on its `dir` side, `lo` on the `−dir` side, otherwise none | Movement and path tests |
| Stair heights | cell i of n along the axis: `lo = lerp(from, to, i/n)`, `hi = lerp(from, to, (i+1)/n)` | Even flights |
| Ladder valid | bottom and top are neighbouring FLOOR cells (not rubble), top not a bridge, `1.5 <= h_top - h_bottom <= 5.0` | Placement validity |
| Bridge valid | ends f, t on one axis; `gap = max(abs(dx), abs(dz)) - 1`, `1 <= gap <= 3`; every gap cell is PIT; both ends FLOOR (not rubble) with `abs(h_f - h_t) <= 0.3`; ends ordered so f comes first; no gap cell already under a bridge | Placement validity |
| Room door valid | cell a is FLOOR (not rubble, not `no_build`); `b = a + side` with side one of the 4 grid steps; b is rock (not a cell, not a bridge); wall face `a>b` free; no room of that kind in the area | Placement validity |
| Spot selection | candidates have an end cell within 1 step (Manhattan) of Humaid's cell; anchor within 3 m (bridge 5 m) horizontally; if the anchor is over 0.3 m away it must be ahead: `dot(dir_to_anchor, facing) >= 0.2`; pick the one with the smallest horizontal distance from the anchor to `aim = pos + facing * 1.5` | The ghost snaps to the spot in front of him |
| Anchors | ladder: midpoint of the two cell centres at the bottom height; bridge: midpoint of the two floor-end centres; door: the cell centre plus `side * 1 m` | Spot selection |
| Affordability | `missing[item] = cost[item] - count(item)` for each item where positive; affordable when empty | Cost check |
| Payment | all or nothing: if anything is missing, nothing is taken | Building |
| Coffee | each party member: `grit += ceil(max_grit * 0.3)` once per in-game day per area | Coffee house |
| Daily use | a room flag `<name>:<section>` stores the day it was used; used again only when `Calendar.day()` differs | Pit chest, coffee |
| Pocket room position | `(400 + 40 * slot, 0, 400)`, slot 0–4 by kind | Rooms out of every enemy's reach |
| Shortcut proof (test) | `path(deep → entrance, with shortcut) < 0.8 * path(long way)` | Shortcuts must shorten the way back |

**Variables.** `x, z`: world metres; `cx, cz`: cell indices; `h`: floor height in metres (Section A uses 0, −3
and +3); `edge_h`: a cell's height at a shared edge; `gap`: pit cells between bridge ends; `facing`: Humaid's
horizontal facing; `max_grit`: a character's maximum Grit.

**Worked examples** (Section A).
- Humaid at (1, 0, 25) stands in cell (0, 12): `floor(1/2) = 0`, `floor(25/2) = 12`.
- `ladder@5,-3>4,-3`: canal cell (5, −3) at −3 m, junction cell (4, −3) at 0 m; difference 3 m, inside 1.5–5. Valid.
- `bridge@0,-7>0,-3`: floor ends (0, −7) on the ledge and (0, −3) in the junction, both at 0 m; gap = 4 − 1 = 3
  pit cells (the chasm, z −12 to −6). Valid. A 4-cell gap would be refused.
- Coffee for a character with max Grit 10: `ceil(10 * 0.3) = 3` Grit.
- Shortcut test: a long way of 54 cells (108 m) needs a shortcut path under 43.2 cells; the bridge gives about
  30 cells (60 m) and the ladder about 40 cells (80 m) (M08 doc figures).

**Costs** (`data/buildables/*.tres`; matching DECISIONS 2026-12-02):

| Structure | Cost |
|---|---|
| Ladder | 2 old timber, 1 rope |
| Rope bridge | 3 old timber, 2 rope |
| Brace (canal rubble) | 2 old timber, 2 iron nails |
| Safe room | 3 coral stone, 2 old timber |
| Monster pit | 3 old timber, 2 iron nails |
| Shelter | 2 old timber, 1 rope, 1 coral stone |
| Coffee house | 2 coral stone, 2 old timber |
| Storeroom | 3 old timber, 1 iron nails |

---

## Edge Cases

**Handled in code**
- Malformed, foreign or conflicting saved placement ids (garbage text, huge numbers, overlapping bridges, two doors
  on one wall, two rooms of one kind, duplicates) are dropped; the section still loads (review #1).
- A one-cell bridge keeps its axis and height because it is stored by its floor ends (review #4). Old saves that
  stored a bridge by its pit cells are converted.
- A ladder built where a rail stood removes the rail; the kit skips opened rails on reload (review #5).
- Esc, [B] or pause closes the build menu and unpauses (review #2). The menu never opens over another modal.
- Confirm after the situation changed (room sketch lost, room already built, Humaid moved, a hand-off started) does
  not charge (review #7). A cancelled placement clears the ghost and the action override.
- A room fade or a ladder climb holds the travel lock: no pause, enemy contacts are released, no fall guard; a
  battle or scene hand-off supersedes it and control is restored only by the current owner (review #3).
- Falling before Humaid ever stood on safe ground, or arriving over the chasm, recovers to a safe arrival point or
  the authored spawn (review #6).
- Khalfan's "Talk" prompt is not blocked by his own body; every prompt in the section and in every built room can
  be focused (playtest 3 regression test).
- Saving inside the safe room, loading and walking out by the door works; the room's return point is set for loads
  and battles.
- A monster-pit victory returns Humaid into the pit.
- Saves from the first M08 build (fixed sites): `l1a_bridge` and `l1a_ladder` become the equivalent placements,
  `l1a_rest` is refunded (2 coral stone, 1 old timber) because its wall cannot be guessed; `l1a_brace` is kept (v9).
- One-time rewards that do not fit in the bag go to the storeroom stash (DECISIONS, M09).

**Observed in code, not decided**
- ~~A ladder cannot stand on a rubble cell even after the rubble is braced.~~ **Built 2026-12-03:** once braced
  (`DungeonLayout.set_braced`, called when the brace is built and on load before saved placements are applied),
  a rubble cell counts as a valid ladder spot; placement ids are unchanged. Unbraced rubble still can't take
  one. Note: in section A no rubble cell borders a floor 1.5–5 m higher, so no rubble ladder spot exists there
  yet; a future rubble site beside a cliff will offer one.
- ~~The world prompt names the room before it is sketched.~~ Kayed decided 2026-12-03 that the prompt hides
  the name — built 2026-12-03.
- The daily room flags are keyed per section scene, so a second section would have its own pit chest and coffee.

**Decided by Kayed 2026-12-03 (were unclear)**
- Building can never be undone or moved: dungeon structures are permanent (code already matches).
- "One of each room" is per section, so each section of a layer can have its own set (code already enforces it per
  section scene).

---

## Dependencies

**Technical (systems this uses)**
- Save & load (`design/gdd/save.md`, ADR-0003): `world.built`, `flags`, `storage`, `party`; migrations v7–v9.
- Materials & inventory (`design/gdd/inventory-salvage.md`): `Inventory` count/remove/give, `Storage`, salvage piles
  that feed the costs.
- Calendar & time (`design/gdd/calendar.md`): `Calendar.day()` for daily rooms; `return_from_dungeon` (same-day
  evening) and `PartyVitals.long_rest` when climbing out.
- Combat, encounters & party (`design/gdd/combat.md`): field enemies, `SceneRouter.start_battle` for the pit's
  bell (encounter `crawlers_two`), `Party`, `PartyVitals` (short rests, Grit).
- Scene flow & hand-offs (ADR-0001) and input & pause ownership (ADR-0002): `SceneRouter`, `PauseLock`,
  `InputMode`, the field's travel owner.
- Interaction: `Interactable` (with `ignore_bodies`), the one action button.

**Dependents (systems that use this)**
- Residents, seal & blueprints (Al-Muhsin's town layout; M12, not yet built): people brought home become residents.
- One full week (M14, not yet built): the dungeon leg of the loop.
- Crafting & gear (M20, not yet built): dungeon structures from recipes.
- Later layers (M28–M33, not yet built) reuse the layout, kit, build mode and rooms.

**Content**
- `data/buildables/*.tres` (8 definitions), `data/encounters/crawlers_two.tres`, `data/characters/*.tres`,
  the town palette `assets/textures/palettes/town.png`.

---

## Tuning Knobs

| Parameter | Current value | Where |
|---|---|---|
| Grid cell size | 2.0 m | `DungeonLayout.CELL` |
| Step tolerance | 0.3 m | `DungeonLayout.STEP_TOLERANCE` |
| Ladder height range | 1.5–5.0 m | `LADDER_MIN`, `LADDER_MAX` |
| Longest bridge | 3 pit cells (6 m) | `MAX_BRIDGE` |
| Spot reach | 3.0 m (bridges 5.0 m) | `REACH`, `BRIDGE_REACH` |
| Spot "ahead" threshold | dot ≥ 0.2; aim point 1.5 m ahead | `DungeonLayout.choose_spot` |
| Room kinds | door (safe room), pit, shelter, maqha, store | `ROOM_KINDS` |
| Structure costs | see Formulas | `data/buildables/*.tres` |
| Fall limit | −12 m | `DungeonField.FALL_LIMIT` |
| Invulnerable after a battle return / leaving a room | 2.0 s / 1.0 s | `RETURN_INVULNERABLE`, `PocketRoom.leave` |
| Ladder climb time | 0.9 s | `LadderClimb.CLIMB_TIME` |
| Room fade | 0.18 s each way | `PocketRoom.FADE` |
| Pocket room size / placement | 14 × 5 × 14 m; base (400, 0, 400), 40 m per slot | `PocketRoom` |
| Coffee Grit share | 0.3 of max Grit, once a day | `MaqhaRoom.GRIT_SHARE` |
| Pit chest (daily) | 2 old timber, 1 iron nails, 1 coral stone | `PitRoom.CHEST` |
| Pit fight | `crawlers_two`, normal opening | `layer1_section_a.gd` |
| One-time chests | nest: 3 timber, 3 nails, 2 coral; loft: 2 rope, 3 timber, 2 coral | `layer1_section_a.gd` `CHESTS` |
| Debug supplies (once) | 8 old timber, 4 rope, 3 iron nails, 3 coral stone | `layer1_section_a.gd` |
| Party | size 3; Humaid leads; roster Humaid, Mahra, Kayed, George | `Party` |
| Kit geometry | floor bottom −14 m; rock top 4.5 m; 4 steps per stair cell; rail 1.1 m | `DungeonKit` |
| Section size (test bound) | 200–500 walkable cells | `test_section_a_has_about_five_minutes_of_walking` |

Notes: the pit encounter, chests and debug supplies are constants in the section script rather than data files.
The render budget with all rooms built is still to be measured on the GTX 980 (review #10).

---

## Acceptance Criteria

Each criterion is covered by an existing test (GUT), run by `bash tools/check.sh`.

| # | Criterion | Test |
|---|---|---|
| AC1 | Heights, flat connections, no cliff steps; stairs connect only along their axis | `test_dungeon_layout.gd`: `test_cells_and_heights`, `test_flat_floor_connects_and_cliffs_do_not`, `test_stairs_connect_along_their_axis_only` |
| AC2 | Pits, bridges, rubble and ladders change paths only when built | `test_pit_bridge_rubble_ladder` |
| AC3 | Section A is explorable without building and you can always walk back; 200–500 walkable cells | `test_section_a_is_explorable_without_building`, `test_section_a_has_about_five_minutes_of_walking` |
| AC4 | Ladder spots only on cliffs; bridge spots span 1–3 pit cells between level floors; door spots face rock and respect `no_build` | `test_ladder_spots_on_cliffs_only`, `test_bridge_spots_span_one_to_three_pit_cells_between_level_floors`, `test_door_spots_face_rock` |
| AC5 | Placement ids round-trip, garbage is ignored, a taken spot is gone; the chosen spot is the one ahead | `test_placements_apply_to_paths_and_roundtrip`, `test_choose_spot_picks_the_one_ahead` |
| AC6 | A free-built bridge and the canal ladder (after the brace) cut the way back by at least 20% | `test_section_a_shortcuts_by_free_building` |
| AC7 | The loft is out of reach until a ladder goes up from the street; the fun rooms are reachable | `test_fun_rooms_are_reachable_and_the_loft_needs_a_ladder` |
| AC8 | Payment is all or nothing; built structures survive save/load and long rests | `test_buildables.gd`: `test_pay_is_all_or_nothing`, `test_built_is_permanent_and_survives_save_load_and_long_rest` |
| AC9 | The menu lists costs; nothing is built without a spot or materials; bridge and ladder work in the scene and persist | `test_layer1_section.gd`: `test_build_menu_lists_three_kinds_with_costs`, `test_nothing_is_built_without_a_spot_or_materials`, `test_free_bridge_over_the_chasm_carries_humaid_and_persists`, `test_free_ladder_up_the_canal_wall_climbs` |
| AC10 | A safe-room door leads to a separate room; the party board changes the party | `test_safe_room_door_on_a_wall_leads_to_a_separate_room`, `test_party_board_in_the_safe_room_changes_the_party` |
| AC11 | Rubble blocks until braced; only the rubble is a fixed site; braced rubble cells are valid ladder spots, unbraced ones are not (built 2026-12-03) | `test_rubble_blocks_until_braced`, `test_only_the_rubble_is_a_fixed_site`, `test_unbraced_rubble_cannot_take_a_ladder`, `test_braced_rubble_is_a_valid_ladder_spot_with_a_stable_id`, `test_bracing_the_rubble_tells_the_layout`, `test_a_saved_brace_is_known_to_the_layout_on_load` |
| AC12 | Falling puts Humaid back (also before he ever landed); climbing out ends the trip and goes to town | `test_falling_into_the_chasm_puts_humaid_back`, `test_falling_before_ever_landing_returns_to_the_arrival_point`, `test_climbing_out_ends_the_trip_and_goes_to_town` |
| AC13 | Rooms need their room sketch; undiscovered ones show "?????" with no name; sketching names them; room sketches are visible markers until sketched. The world prompt also hides the name until sketched, and UI text says "room sketch" (built 2026-12-03) | `test_rooms_need_their_blueprint_from_sketching`, `test_blueprints_are_visible_markers_until_sketched`, `test_sketch_prompt_hides_the_room_name_until_sketched`, `test_room_sketch_wording_replaces_blueprint_in_player_text` |
| AC14 | Each room kind builds once per section on its own wall | `test_each_room_kind_builds_once_on_its_own_wall` |
| AC15 | Pit bell starts a fight and its chest refills daily; coffee restores Grit once a day; storeroom stashes, returns and saves | `test_monster_pit_bell_starts_a_fight_and_chest_refills_daily`, `test_coffee_house_restores_grit_once_a_day`, `test_storeroom_stashes_and_returns_materials_and_saves` |
| AC16 | Khalfan needs a shelter, then comes home with you | `test_potter_needs_a_shelter_then_comes_home_with_you` |
| AC17 | Every prompt in the section and in every built room can be focused | `test_every_prompt_reachable.gd`: `test_every_prompt_can_be_focused` |
| AC18 | The stairs can be walked down and up | `test_dungeon_stairs.gd` (3 tests) |
| AC19 | Review fixes: malformed placements dropped and the section still loads; one-cell bridge keeps axis and height; ladder removes its rail; Esc closes the menu; confirm rechecks; room fade blocks pause and contacts; recovery over the chasm; v8 legacy ids migrate; bad party rejected; real-input ladder climb; save/load inside the safe room; pit victory round trip | `test_m08_review.gd` (13 tests) |
| AC20 | The bag waits for travel and build placement | `test_the_bag_waits_for_travel_and_build_placement` |

**Not yet built**
- Town building on fixed plots, falaj routing and Al-Muhsin's blueprint overlay (M10–M12).
- Lost people as town residents (M12).
- Pulley lifts; dungeon structures from crafting recipes (M20).
- Full Layer 1 and Layers 2–4 (M28–M33); art kits on the same grid (M38).

---

## Open Questions

1. ~~Can built structures ever be removed or moved?~~ **Answered 2026-12-03 (Kayed): no — dungeon structures are permanent.** No code change.
2. ~~With several sections per layer, is "one of each room per area" per section or per layer?~~ **Answered 2026-12-03 (Kayed): per section.** No code change.
3. ~~Should the world sketch prompt hide the room's name until sketched, like the build menu?~~ **Answered 2026-12-03 (Kayed): yes.** Built 2026-12-03.
4. ~~Should ladders be allowed on braced rubble cells?~~ **Answered (Kayed, 2026-12-03): yes** — built 2026-12-03.

## Version History

| Date | Author | Changes |
|---|---|---|
| 2026-12-02 | Claude (reverse-doc) | Written from the M08 code, the four playtest rounds, the M08 review and DECISIONS |
| 2026-12-03 | Claude | Kayed's decisions: blueprints → room sketches, sketch prompt hides the name (code changes pending); one room of each kind per section; dungeon structures permanent |
