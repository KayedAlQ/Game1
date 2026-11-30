# M21 · Mentors & Humaid's skills

**Phase:** Systems depth · **Depends on:** M20 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Rebuilt workshops bring mentors back; Humaid's crafts level up by use; he learns friends' battle skills and George's magic.

## Task checklist
- [ ] `MentorDef`, craft skill trees (carpentry, smithing, weaving for the slice)
- [ ] Skill XP by use; tier unlocks gated by mentor trust
- [ ] Learned battle skills: watered-down versions unlocked by bond tiers; George teaches spells
- [ ] Skills screen for Humaid
- [ ] Tests: by-use XP, tier gates, learned-skill unlocks
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M21_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/data/mentor_def.gd`
- `data/mentors/*.tres`
- `scripts/logic/craft_skills.gd`
- `scenes/ui/skills_screen.tscn`
- `tests/logic/test_craft_skills.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | skill tree design |
| Sonnet | implementation |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Using a craft levels it; mentors gate tiers; learned skills appear in battle
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Rebuild the carpenter's workshop, craft until a level-up, check Humaid's skills.
2. Tell me if Humaid feels like he's growing.
