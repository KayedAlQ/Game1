# M19 · Withering surges

**Phase:** Systems depth · **Depends on:** M18 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Surges hit on their dates: weak districts wither (colour drains, buildings stop, residents shelter) and can be restored.

## Task checklist
- [ ] Surge event on `ChapterDef` dates: check each district's seal strength vs the surge power
- [ ] Withered state: shader `withered` parameter tweened, buildings disabled, residents moved to shelter
- [ ] Restore: water + materials → district recovers; residents return 'shaken' (small bond dip, new request)
- [ ] Surge cutscene placeholder (fog rolling in)
- [ ] Tests: surge resolution, restore flow
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M19_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/logic/surge_rules.gd`
- `scripts/town/district_view.gd`
- `scenes/town/surge_event.tscn`
- `tests/logic/test_surge_rules.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | rules |
| Sonnet | visuals + flow |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Weak districts wither and nothing is deleted; restore works
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Let a surge hit a weak district on purpose, then restore it.
2. Tell me if the withering *looks* right and feels fair.
