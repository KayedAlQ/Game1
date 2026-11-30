# M23 · Dialogue & cutscenes

**Phase:** Systems depth · **Depends on:** M22 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Proper dialogue with portraits, conditions and choices, plus simple camera cutscenes.

## Task checklist
- [ ] Install **Dialogue Manager v4.2.0** (verify Godot 4.7 support; fallback = JSON format, with a changelog entry)
- [ ] Dialogue balloon UI with portrait slot, name plate, choices
- [ ] Conditions/mutations read and write `GameState` flags and bonds
- [ ] Migrate M13 conversations
- [ ] Cutscene player: camera shots, character moves, waits, fades (`CutsceneDef` timeline)
- [ ] Tests: flag conditions, mutations
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M23_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `addons/dialogue_manager/`
- `data/dialogue/*.dialogue`
- `scenes/ui/dialogue_balloon.tscn`
- `scripts/logic/cutscene_player.gd`
- `tests/logic/test_dialogue_conditions.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | integration |
| Sonnet | balloon UI + cutscene player |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Dialogue with choices and flags works; cutscenes play and can be skipped
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Talk to Mahra and Umm Saif again; watch the test cutscene.
2. Tell me if dialogue reads comfortably.
