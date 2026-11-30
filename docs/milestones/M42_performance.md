# M42 · Performance pass

**Phase:** Polish · **Depends on:** M41 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
60 fps on the GTX 980 everywhere, with no hitches.

## Task checklist
- [ ] Profile every scene on Kayed's PC (Godot profiler + overlay)
- [ ] LODs, occlusion, mesh merging, shader simplification where needed
- [ ] Load-time and memory check
- [ ] Graphics settings (outline toggle, shadow quality, resolution scale)
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M42_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `(varies)`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | profiling + fixes |
| Sonnet | LOD/mesh work |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- 60 fps at 1080p in all scenes on the GTX 980; no hitch over 50 ms

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Run the perf route (debug menu → Perf tour) and send me the results file.
