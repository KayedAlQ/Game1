# M20 · Crafting & gear

**Phase:** Systems depth · **Depends on:** M19 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Craft weapons, charms, tools and dungeon structures from recipes.

## Task checklist
- [ ] `RecipeDef`: inputs, output, required craft skill level, workshop
- [ ] Crafting screen at workshops
- [ ] Gear slots per fighter (weapon, charm, tool); stat effects
- [ ] Dungeon buildables now require crafted parts
- [ ] Tests: recipe validation, equip effects
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M20_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/data/recipe_def.gd`
- `data/recipes/*.tres`
- `scripts/logic/crafting.gd`
- `scenes/ui/crafting_screen.tscn`
- `scenes/ui/equipment_screen.tscn`
- `tests/logic/test_crafting.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Sonnet | implementation |
| Haiku | recipe data entry |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Crafted gear changes battle outcomes noticeably but isn't required
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Craft a weapon for Kayed and a charm for George, then fight.
2. Tell me if crafting is satisfying or a chore.
