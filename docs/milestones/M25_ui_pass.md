# M25 · UI/UX pass

**Phase:** Systems depth · **Depends on:** M24 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Every screen readable and consistent at 1080p with keyboard/mouse and gamepad.

## Task checklist
- [ ] UI theme (fonts, colours from ART_STYLE, panels)
- [ ] HUD layout: calendar, Echo, party HP, interact prompts
- [ ] Menus: title, pause, save/load, settings (volume, resolution, fullscreen, camera sensitivity)
- [ ] Gamepad navigation in every screen
- [ ] Accessibility basics: text size option, no colour-only information
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M25_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `assets/ui/theme.tres`
- `scenes/ui/*.tscn`
- `scripts/ui/*.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Sonnet | implementation |
| Opus | layout review |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- All screens navigable with gamepad; settings persist
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Play 30 minutes using only a gamepad, then only mouse/keyboard.
2. Tell me every moment you were confused or annoyed.
