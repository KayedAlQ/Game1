# M07 · Calendar & day slots

**Phase:** Core loop slice · **Depends on:** M06 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded at the start of M07 (2026-12-02) against the real M06 interfaces.

## Design (as built)
- **Dates:** day 1 = 1 September (the morning after the prologue). Weeks = 7-day blocks from day 1
  (week starts 1, 8, 15…). Summer = May–September.
- **Chapter 1 "The Ruin":** full moon on day 45 (15 Oct), surge on day 23, 18 free days
  (`data/chapters/chapter_1.tres`). The deadline is the END of the moon night: waking on day 46
  without the task done = game over.
- **Slots:** morning → afternoon → evening → night → next morning. Town work and the majlis cost
  1 slot (`Calendar.spend`); the majlis is evening only; nothing but sleep at night.
- **The Well (reconciles GDD "trip = Morning + Afternoon" with Kayed's M06 long-rest rule):** you can
  go down in the morning or afternoon; coming back up ("Go back to town") is a long rest (all
  healed, short rests reset, enemies back) and puts you in town in the **evening** of the same day
  — the day's work slots are spent, the evening majlis is still yours. Sleeping moves to the next
  morning.
- **Weekly autosave** (slot 0) whenever a new week begins (sleep or montage skip), plus one when a
  new game first reaches the town/dungeon. It is the rewind point.
- **Game over** (missed moon or a lost battle) → "Wake at the start of the week" = load the weekly
  autosave and go where it was made.
- Save schema v6: `calendar.chapter`.

## Goal
Time exists: days with Morning, Afternoon, Evening and Night slots, chapter dates with a moon deadline that triggers game over and a rewind, a weekly autosave, and the summer-afternoon rule.

## Task checklist
- [x] `ChapterDef`: start date, moon deadline date, surge date(s), free-day count
- [x] `Calendar` service: `advance_slot()`, `advance_day()`, `current() -> Dictionary`, `is_summer() -> bool`, `days_until_moon() -> int`; emits `slot_changed`/`day_advanced`
- [x] Rules: dungeon trip = Morning+Afternoon; town action = 1 slot; summer afternoons block outdoor work
- [x] Moon deadline missed → game-over scene ('the Well takes what it holds') → rewind to the last weekly autosave
- [x] Weekly autosave on day 1 of each in-game week (`SaveService` slot 0)
- [x] Calendar HUD: date, slot, moon phase icon, days to full moon (town, dungeon, calendar test)
- [x] Montage skip stub: `Calendar.skip_days(n, reason)`
- [x] Tests: slot/day rollover, summer rule, deadline detection, autosave trigger, rewind, HUD, scenes
- [x] `tools/check.sh` green; screenshots checked (HUD, moon phases)
- [x] Codex review prompt written (`docs/reviews/M07_codex_prompt.md`); review pending
- [x] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest
- [x] Also: "Go down the Well" in the courtyard (calendar-checked); town now restores Humaid's
  position after a load made in another scene (bug found while wiring M07)

## Files touched
- `scripts/data/chapter_def.gd`
- `data/chapters/chapter_1.tres` (the prologue has no deadline of its own; ch1 is the first moon)
- `scripts/autoload/calendar.gd`
- `scripts/logic/calendar_rules.gd`
- ~~`scenes/ui/calendar_hud.tscn`~~ (the HUD is built in code, no scene file)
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
1. Boot → **Calendar test**. Use the buttons to spend slots and days; try "Work outdoors" on a
   summer afternoon (refused) and the majlis outside the evening (refused).
2. "Jump to 2 days before the moon", then sleep past it: the moon fills, the countdown turns red,
   then game over → **Wake at the start of the week**.
3. In town (Courtyard): "Go down the Well" works in the morning/afternoon only; come back up from
   the jar and it's evening; sleep at home → next morning.
4. Tell me if the HUD is readable at a glance.

## Playtest 1 changes (2026-12-02)
- "Can't go down the Well": the Well's focus point sat exactly on the rim, so Humaid's line-of-sight
  ray always hit the well's own collider and it never came into focus (this also hid the old
  M03 "Look down the Well"). Point raised above the rim; regression test walks up and goes down.
