# Codex review: M09 · Materials & inventory

Paste into Codex (game1 environment, branch claude/original-3d-action-rpg-v081uu). Send the answer to Claude.

```
You are reviewing milestone M09 of "The Echoes Beneath" (Godot 4.7.2, GDScript): items now have
definitions, the inventory is stack-capped, Layer 1 has salvage piles that refill each in-game week
with "+N" pop-ups, battles take consumables from the bag and put loot into it, and a bag screen opens
with [I]. Read docs/milestones/M09_materials_inventory.md (Design section) and the 2026-12-02 rows of
docs/design/DECISIONS.md.

Review ONLY the M09 changes:
- data & logic: scripts/data/item_def.gd, data/items/*.tres, tools/make_items.gd, scripts/logic/items.gd,
  scripts/logic/inventory.gd, scripts/logic/storage.gd, scripts/logic/world_state.gd (salvage),
  scripts/logic/state_schema.gd + scripts/logic/save_migrations.gd (save v10, starting date cakes)
- field: scripts/dungeon/salvage_node.gd, scripts/components/floating_text.gd,
  scripts/dungeon/layer1_section_a.gd + layer1_section_a_layout.gd (SALVAGE), scripts/dungeon/dungeon_field.gd (bag)
- battle: scripts/battle/battle_controller.gd (bag items in, used items out, loot in)
- UI/input: scripts/ui/inventory_screen.gd, scripts/main/courtyard_test.gd, tools/setup_input.gd
  ("inventory"), scripts/autoload/input_hints.gd, help labels in the dungeon scenes
- tests: tests/logic/test_inventory.gd, tests/dungeon/test_salvage.gd, tests/main/test_inventory_screen.gd,
  the new case in tests/battle/test_battle_controller.gd, and the cases changed for the new defaults

Look for, in priority order:
1. Item bookkeeping: anything that can duplicate or lose items (battle write-back on victory vs
   defeat vs retry, items used then the battle retried, loot when the bag is full, storage ↔ bag,
   salvage taken twice in one frame or across save/load, the debug crate), stack caps everywhere.
2. Weekly respawn: week boundaries, rewinds/loads restoring salvage state, skip_days, pile state
   when the scene is already open across a day change.
3. Saving: v10 migration and validation (unknown items, over-stack counts, salvage table), old saves.
4. UI/input: the bag modal vs other modals, hand-offs, building and battles; focus/gamepad navigation;
   readability.
5. Tests: important untested behaviour.

If Godot is available, run: godot --headless --path . --import && bash tools/check.sh.

Output: numbered findings with file:line, severity (high/medium/low), problem, concrete fix.
Say "no findings" for an empty category. Do not change files or open a pull request.
```
