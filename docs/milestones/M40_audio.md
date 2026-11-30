# M40 · Audio pass

**Phase:** Art pass · **Depends on:** M39 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Music, SFX, voice barks and an ambient Emirati soundscape.

## Task checklist
- [ ] Music: town (day/evening/winter), majlis, each layer, battle, bosses, endings
- [ ] SFX: UI, footsteps by surface, water, battle, building
- [ ] Voice barks per party member
- [ ] Ambience: falaj water, palms, souq, wind, the Well's breathing
- [ ] Audio buses + volume settings
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M40_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `assets/audio/**`
- `scripts/autoload/audio_service.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | direction + sourcing (licensed/commissioned/generated, decided then) |
| Sonnet | integration |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Every scene has sound; mix balanced; settings work

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Play 30 minutes with headphones.
2. Tell me what's missing or too loud.
