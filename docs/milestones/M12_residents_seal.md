# M12 · Residents, seal & blueprints

**Phase:** Core loop slice · **Depends on:** M11 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
People move in. Matching them to homes and work plus water gives a seal strength. Al-Muhsin's blueprints show as a tempting overlay, and the game tracks how closely you follow them.

## Task checklist
- [ ] `ResidentDef` (needs: home type, work type, water, likes), resident roster for district 1
- [ ] Assign residents to homes/workplaces; wellbeing score per resident
- [ ] `SealRules.district_strength(district) -> float` = water coverage gate × wellbeing (formula in `data/balance/seal.tres`)
- [ ] Blueprint overlay (toggle **B**): ghost layout; following it earns bonus funding (stub until M24)
- [ ] `BlueprintAlignment`: water to Well + favoured families housed → 0–1 score, saved
- [ ] District panel UI: water %, residents, seal strength, alignment (hidden from the player; debug-visible)
- [ ] Tests: strength and alignment calculations
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M12_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/data/resident_def.gd`
- `data/residents/*.tres`
- `scripts/logic/seal_rules.gd`
- `scripts/logic/blueprint_alignment.gd`
- `data/balance/seal.tres`
- `scenes/town/blueprint_overlay.tscn`
- `scenes/ui/district_panel.tscn`
- `tests/logic/test_seal_rules.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | seal & alignment formulas |
| Sonnet | UI + assignment |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Seal strength responds sensibly to water and residents
- Blueprint overlay is tempting but optional
- Alignment is tracked and saved
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Build the district two ways: once following the blueprints (**B**), once your own way. Compare the seal strength.
2. Tell me if housing people feels meaningful.
