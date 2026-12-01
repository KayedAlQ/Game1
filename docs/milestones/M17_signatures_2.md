# M17 · Signatures II: water magic, Mark, Tells

**Phase:** Systems depth · **Depends on:** M16 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
George's water magic, Alyazia and Shaheen as two actors, and Obaid's Tells from the support slot.

## Task checklist
- [ ] Remaining pair attacks (George/Alyazia pairs); Obaid callouts raise follow-up chance
- [ ] George: full water spell kit with Echo costs; combos with Rope links
- [ ] Alyazia & Shaheen: Shaheen gets its own turn in the queue (mark weak point, scout formation, intercept)
- [ ] Obaid support slot: not targetable; each turn reveals an enemy's next action (Tells) with UI icons
- [ ] Analysis notebook: Obaid records weaknesses per enemy type (persisted)
- [ ] Tests: two-actor turn queue, tells accuracy, marks
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M17_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/logic/battle/signatures/{water,mark,tells}.gd`
- `data/abilities/signatures/*.tres`
- `scenes/battle/support_slot.tscn`
- `tests/logic/battle/test_signatures_2.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | two-actor queue |
| Sonnet | implementation |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Shaheen acts on its own turn without breaking the queue
- Tells are correct and readable
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Battle test with George, Alyazia and Humaid, with Obaid in support. Use the tells to dodge a big attack.
2. Tell me if Obaid feels useful without fighting.
