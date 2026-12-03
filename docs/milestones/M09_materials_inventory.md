# M09 · Materials & inventory

**Phase:** Core loop slice · **Depends on:** M08 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded at the start of M09 (2026-12-02).

## Design (as built)
- **Items:** `ItemDef` (id, name, category, era, stack, placeholder colour, description) in
  `data/items/*.tres` from `tools/make_items.gd`; `Items` registry. Layer 1 materials (old timber,
  rope, iron nails, coral stone; stack 99) and date cakes (consumable, stack 9).
- **Inventory:** only real items; `add` caps at the stack and says how much was taken; `remove`,
  `count`, `has_all`, `entries` (display order). A new game starts with 3 date cakes.
- **Salvage:** 10 piles across Layer 1 section A (3 timber ×3, rope ×2, nails ×2, coral ×2 each).
  Taking one pops "+N item" and empties it until the next in-game week (save v10 `world.salvage`).
  A full bag takes what fits; if nothing fits the pile stays.
- **One bag everywhere:** field battles use the bag's date cakes (what's eaten is gone) and put loot
  (crawlers drop coral stone) into the bag. The boot menu's practice battle keeps its own stock.
- **Bag screen:** [I] / (Back) in the dungeon and town: a placeholder grid (swatch, name, count), the
  focused item's description, the storeroom total. Modal; never opens over another menu.
- The debug supplies crate stays for testing (labelled "debug").

## Goal
Salvage materials in the dungeon, carry them home in an inventory, and see what you have.

## Task checklist
- [x] `ItemDef` (id, name, category, era, stack size, icon placeholder — built as `icon_color`, a palette index)
- [x] Salvage nodes in Layer 1 (coral stone, old timber, rope, iron nails), with respawn rules per in-game week
- [x] `Inventory` logic: `add(id, n)`, `remove(id, n) -> bool`, `count(id)`, `has_all(costs: Dictionary) -> bool`
- [x] Inventory screen (placeholder grid)
- [x] Pickup feedback (floating '+3 old timber')
- [x] Tests: add/remove/stack/insufficient, salvage weekly, full bag, bag screen, battle items/loot
- [x] `tools/check.sh` green; screenshots checked
- [x] Codex review prompt written (`docs/reviews/M09_codex_prompt.md`); review pending
- [x] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest
- [x] Also: battles take consumables from the bag and put loot into it

## Files touched
- `scripts/data/item_def.gd`
- `data/items/*.tres`
- `scripts/logic/inventory.gd`
- `scripts/logic/items.gd`, `tools/make_items.gd`, `scripts/dungeon/salvage_node.gd` (code-built, no .tscn),
  `scripts/components/floating_text.gd`, `scripts/ui/inventory_screen.gd` (code-built)
- `scripts/logic/world_state.gd` (salvage), `state_schema.gd` + `save_migrations.gd` (v10), `storage.gd`
- `scripts/battle/battle_controller.gd` (bag items + loot), `scripts/dungeon/layer1_section_a(_layout).gd`
- `tools/setup_input.gd` ("inventory"), `scripts/autoload/input_hints.gd`, `scripts/dungeon/dungeon_field.gd`,
  `scripts/main/courtyard_test.gd`
- `tests/logic/test_inventory.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Sonnet | implementation |
| Haiku | item .tres entries |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Materials collected, shown and spent correctly
- Salvage nodes respawn weekly, not instantly
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. In the Layer 1 test, walk around and salvage the piles (timber, rope, nails, coral). Watch the
   "+N" pop-ups and the Materials line.
2. Press **I** to open the bag; Esc to close. Build something with **B** and check the counts drop.
3. Win a fight: the crawlers' coral stone goes into the bag; eat a date cake in battle and check
   the bag has one fewer.
4. Climb out, sleep a week in town, come back: the piles are full again.
5. Tell me if the pickups feel rewarding.

## Playtest 1 changes (2026-12-02)
- Kayed: undiscovered blueprints should be a mystery (spoilers). The build menu now shows
  "????? — a blueprint not yet found" for rooms whose blueprint you haven't sketched: no name, no cost.
