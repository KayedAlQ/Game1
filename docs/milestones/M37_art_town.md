# M37 · Art pass: town environment

**Phase:** Art pass · **Depends on:** M36 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Al-Nadra gets its real look: coral-stone and mud-brick, wind towers, palms, falaj, fort, souq, in restored and withered states.

## Task checklist
- [ ] Town modular kit (walls, roofs, barjeel, doors, arches)
- [ ] Palms, gardens, falaj channel art, cisterns
- [ ] Fort, souq, majlis, workshops, elders' homes
- [ ] Restored/withered material variants via the shader parameter
- [ ] Sky and lighting per time of day and season
- [ ] Perf pass for the town
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M37_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `tools/blender/town/*.py`
- `assets/models/town/*.glb`
- `assets/textures/palettes/*.png`

## Model / tool routing
| Who | Does |
|---|---|
| Blender (headless script / MCP on PC) | kit |
| Opus | direction |
| Sonnet | set dressing |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- The town reads as Emirati-coded and cosy; 60 fps on the GTX 980

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Walk the town at morning, evening and night, in summer and winter.
2. Tell me if it feels like *our* oasis.
