# M38 · Art pass: dungeon layers

**Phase:** Art pass · **Depends on:** M37 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
The four layers get their art kits: recent ruin, pearling boom, founders, prisoners' city.

## Task checklist
- [ ] Kit per layer from the grey-box grid
- [ ] Lighting and fog per layer (creepier with depth)
- [ ] Enemy models per layer
- [ ] Perf pass per layer
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M38_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `tools/blender/dungeon/*.py`
- `assets/models/dungeon/l1..l4/*.glb`

## Model / tool routing
| Who | Does |
|---|---|
| Blender (headless script / MCP on PC) | kits + enemies |
| Opus | direction |
| Sonnet | swap-in |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Each layer is instantly recognisable and creepier than the last; 60 fps

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Visit each layer.
2. Tell me which layer is the most unsettling and which needs work.
