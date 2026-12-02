# M08 · Dungeon kit & building shortcuts

**Phase:** Core loop slice · **Depends on:** M07 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded at the start of M08 (2026-12-02) against the real M06/M07 interfaces.

## Design (as built)
- **Layout as data, kit as code.** A section is a `DungeonLayout` on a 2 m grid (floors with
  heights, pits, stairs, bridge/rubble/ladder sites, rails). `DungeonKit` builds merged floor slabs,
  rock, stairs (visual steps over a smooth ramp collider) and rails from it. The same data is walked
  by tests (`path_length`) to prove there are no soft-locks and that shortcuts really shorten the way
  back. (Deviation from "kit pieces as .tscn files": generated pieces keep the grid, materials and
  merging in one place; the art kits of M38 replace the boxes on the same grid.)
- **Layer 1, section A "the old market street":** entrance plaza with the rope up the Well → street
  → junction → (first time) the long way round through the west alley and down to the sunken lower
  street (−3 m) → back by building: the **rope bridge** over the junction's chasm (way back 108 m →
  60 m) or **brace** the canal rubble + **ladder** from the canal into the junction (108 m → 80 m).
  A **rest spot** can be set up in the junction (it then works as the safe spot: rest / save / home).
- **Buildable:** ghost of the structure + prompt with the cost; building takes the whole cost or
  nothing; built = permanent (save v7 `world.built`), survives long rests (enemies respawn, structures
  don't). Ladders are climbed with Space ("Climb up" / "Climb down").
- **Materials** live in `GameState.inventory` (Inventory helper). Until salvage arrives (M09) a
  one-time **debug supplies** crate at the entrance gives enough for all four builds.
- **Fall guard:** falling into the chasm puts Humaid back on the last ground he stood on.
- **Way out:** "Climb up the Well" = long rest, evening, back to town (same as the safe spot's
  "Go back to town"). The courtyard's Well now leads here; the M06 test room stays on the boot menu.

## Goal
A grey-box section of Layer 1 built from a modular kit, where Humaid can build a ladder or bridge that stays built forever, plus a rest spot.

## Task checklist
- [x] Modular kit v0 (grey-box) on a 2 m grid: floor slabs, rock/walls, stairs, pits (gaps), rails, rubble, ladder, bridge pieces
- [x] `Buildable` component: ghost at the site, required materials, build → permanent; persisted in `GameState.world.built` (save v7)
- [x] Ladder, rope bridge and brace (clears rubble) buildables (`data/buildables/*.tres`, `tools/make_buildables.gd`)
- [x] Rest spot: build + interact → the safe-spot menu (short rest / save / home); one per section
- [x] Layer 1 grey-box section: two shortcuts that loop back to the entrance (proved by path tests)
- [x] Exit back up the Well (to the courtyard town stub)
- [x] `tools/check.sh` green; screenshots checked (unbuilt / built / canal / stairs)
- [x] Codex review prompt written (`docs/reviews/M08_codex_prompt.md`); review pending
- [x] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/logic/dungeon_layout.gd`, `scripts/dungeon/dungeon_kit.gd` (kit v0, replaces per-piece .tscn)
- `scripts/dungeon/dungeon_field.gd` (shared base, from the M06 test room), `scripts/dungeon/test_room.gd`
- `scripts/components/buildable.gd`, `scripts/dungeon/ladder_climb.gd`, `scripts/data/buildable_def.gd`,
  `data/buildables/*.tres`, `tools/make_buildables.gd`
- `scripts/logic/inventory.gd`, `scripts/logic/build_rules.gd`, `scripts/logic/world_state.gd`,
  `scripts/logic/state_schema.gd`, `scripts/logic/save_migrations.gd` (v7)
- `scripts/dungeon/layer1_section_a_layout.gd`, `scripts/dungeon/layer1_section_a.gd`,
  `scenes/dungeon/layer_1/section_a.tscn`
- tests: `tests/logic/test_dungeon_layout.gd`, `tests/logic/test_buildables.gd`, `tests/dungeon/test_layer1_section.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Sonnet | kit + buildables |
| Opus | level layout review |
| Blender (headless script / MCP on PC) | optional grey-box kit meshes |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Built shortcuts persist across save/load and visits
- Shortcuts genuinely shorten the route back
- Rest spot works
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Boot → **Layer 1 test** (or Courtyard → Go down the Well). Take the debug supplies by the entrance.
2. Explore the long way round to the lower street; brace the rubble, build the ladder and climb it;
   build the bridge over the chasm; set up the rest spot in the junction.
3. Climb up the Well, come down again: are your structures still there? Do the shortcuts feel shorter?
4. Tell me whether building in the dungeon feels satisfying, and whether the section is fun to walk.

## Playtest 1 changes (2026-12-02)
Kayed: "building should be more free; safe zones are their own room; build anywhere valid, like
ladders on any wall; can't go down the stairs; fun rooms (monster room, designs, a party room where
you swap members; rooms for people)". Answers: build mode that snaps; a safe room is built at a wall
and is a whole separate room; party swap in every safe room; all four fun-room kinds.
- **Stairs fixed:** the ramp collider stood 12 cm proud at the top edge — walking down hit it like a
  wall (walking up stepped onto it). Its surface now passes exactly through both stair edges.
- **Free building ([B] / (Y)):** menu → ladder / rope bridge / safe room with costs; a ghost snaps to
  the valid spot ahead (ladders: any cliff 1.5–5 m; bridges: any straight gap of 1–3 cells between level
  ground; safe-room door: any rock wall, one per area, never inside the nest). Space builds, B/Esc cancels.
  Placements are saved as ids in `world.built` and rebuilt on load. The fixed bridge/ladder/rest sites
  are gone; the canal rubble stays a brace site.
- **Safe room:** the door opens into a separate room (out of every enemy's reach): camp (short rest,
  save, way home), party board, exit. Party = Humaid + 2 of Mahra / Kayed / George (George is a
  placeholder water mage until M17); field battles use it.
- **Fun rooms:** the old coffee house (dallah still warm, a back door full of sand, an abandoned game
  of dominoes), Khalfan the lost potter (talk him home: flag `found_khalfan`, a resident in M12), a
  crawler nest (3 crawlers + chest), a storeroom loft 3 m up that only a built ladder reaches (chest).
- Shortcut proof unchanged in spirit: free-built bridge 108 m → 60 m, canal ladder (after the brace)
  108 m → 80 m.

## Playtest 2 changes (2026-12-02)
Kayed: "those extra rooms should also be able to be built as well"; keep the hand-made rooms and
let them teach you blueprints so you can build something like them; one of each kind per area.
- **Room blueprints:** "Sketch this room" in the coffee house (→ coffee house), Khalfan's room
  (→ shelter), the crawler nest (→ monster pit) and the loft (→ storeroom). The safe room is known.
- **Build mode → Rooms:** each room is built as a door in any rock wall (one door per wall face, one
  room of each kind per area) and leads to its own separate room (`PocketRoom` subclasses):
  - **Monster pit:** ring the bell → a fight on demand (no enemy gets marked defeated); chest refills daily.
  - **Shelter:** lost people wait safely; they come home with you next time you go back to town.
    Khalfan now needs a shelter: without one he waits where you found him.
  - **Coffee house:** once a day a cup restores 30% of everyone's Grit.
  - **Storeroom:** store all / take everything (save v8 `storage`).
- Room costs: pit 3 timber + 2 nails; shelter 2 timber + 1 rope + 1 coral; coffee house 2 coral +
  2 timber; storeroom 3 timber + 1 nails; safe room 3 coral + 2 timber.

## Playtest 3 changes (2026-12-02)
Kayed: "can't talk to Khalfan; there's no exit door in the rooms; you should be able to tell which
room is what (placeholders are fine)".
- **Khalfan:** his "Talk" point sat inside his own body, so Humaid's line-of-sight ray always hit him
  (the M07 Well bug again). Interactables can now name bodies that never block their own prompt
  (`ignore_bodies`); chests use it too. The room's sketch prompt moved to a corner so it can't steal
  focus. New regression test sweeps EVERY prompt in Layer 1 and in every built room and checks each
  can be focused (it fails on exactly "Talk to Khalfan" without the fix).
- **Exit doors:** every built room has a visible door frame with an "Exit" sign in the wall you came
  in by; entering says "<Room>. The way out is the door behind you."
- **Which room is what (placeholder signage):** the room's name in big letters on its far wall, a name
  sign over each built door outside, its own floor/wall colours per kind, and signs over the hand-made
  rooms' doorways (Old coffee house, Old workshop, Crawler nest, Storeroom loft).

## Playtest 4 changes (2026-12-02)
- "Can't find the shelter blueprint" / "it shouldn't be invisible": blueprints are now visible objects
  (a drafting stand with a teal sheet, a soft blue glow and a floating "Blueprint" label) until
  sketched; the shelter's moved from a far corner to beside the workshop doorway. Test.
