# M09 · Materials & inventory

**Phase:** Core loop slice · **Depends on:** M08 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Salvage materials in the dungeon, carry them home in an inventory, and see what you have.

## Task checklist
- [ ] `ItemDef` (id, name, category, era, stack size, icon placeholder)
- [ ] Salvage nodes in Layer 1 (coral stone, old timber, rope, iron nails), with respawn rules per in-game week
- [ ] `Inventory` logic: `add(id, n)`, `remove(id, n) -> bool`, `count(id)`, `has_all(costs: Dictionary) -> bool`
- [ ] Inventory screen (placeholder grid)
- [ ] Pickup feedback (floating '+2 timber')
- [ ] Tests: add/remove/stack/insufficient
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M09_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/data/item_def.gd`
- `data/items/*.tres`
- `scripts/logic/inventory.gd`
- `scenes/dungeon/salvage_node.tscn`
- `scenes/ui/inventory_screen.tscn`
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
1. In the Layer 1 test, gather materials, open the inventory (**I**), then build a shortcut and watch the materials go down.
2. Tell me if the pickups feel rewarding.
