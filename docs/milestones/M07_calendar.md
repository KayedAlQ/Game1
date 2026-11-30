# M07 · Calendar & day slots

**Phase:** Core loop slice · **Depends on:** M06 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Time exists: days with Morning, Afternoon, Evening and Night slots, chapter dates with a moon deadline that triggers game over and a rewind, a weekly autosave, and the summer-afternoon rule.

## Task checklist
- [ ] `ChapterDef`: start date, moon deadline date, surge date(s), free-day count
- [ ] `Calendar` service: `advance_slot()`, `advance_day()`, `current() -> Dictionary`, `is_summer() -> bool`, `days_until_moon() -> int`; emits `slot_changed`/`day_advanced`
- [ ] Rules: dungeon trip = Morning+Afternoon; town action = 1 slot; summer afternoons block outdoor work
- [ ] Moon deadline missed → game-over scene ('the Well takes what it holds') → rewind to the last weekly autosave
- [ ] Weekly autosave on day 1 of each in-game week (`SaveService` slot `autosave`)
- [ ] Calendar HUD: date, slot, moon phase icon, days to full moon
- [ ] Montage skip stub: `Calendar.skip_days(n, reason)`
- [ ] Tests: slot/day rollover, summer rule, deadline detection, autosave trigger
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M07_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/data/chapter_def.gd`
- `data/chapters/prologue.tres`
- `scripts/autoload/calendar.gd`
- `scripts/logic/calendar_rules.gd`
- `scenes/ui/calendar_hud.tscn`
- `scenes/main/game_over.tscn`
- `tests/logic/test_calendar_rules.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | rules + deadline/rewind design |
| Sonnet | HUD + wiring |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Slots and days advance correctly; HUD always right
- Missing the moon → game over → rewind to the week's start with the state restored
- Summer afternoons block outdoor actions with a clear message
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Boot → **Calendar test**. Use the debug buttons to spend slots and days.
2. Watch the moon icon fill. Let the deadline pass on purpose: you should see the game-over scene and wake up at the week's start.
3. Tell me if the HUD is readable at a glance.
