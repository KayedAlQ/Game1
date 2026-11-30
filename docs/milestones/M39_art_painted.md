# M39 · Art pass: painted art

**Phase:** Art pass · **Depends on:** M38 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Portraits, UI frames and icons, skies, title and key art, generated with the ART_STYLE prompt block.

## Task checklist
- [ ] Set up the image route (TOOLING §3) or keep using Codex on the PC
- [ ] Portraits with expressions for the main cast
- [ ] UI frames, icons (items, abilities)
- [ ] Skies/backdrops
- [ ] Title screen + key art (the poster)
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M39_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `assets/textures/portraits/*.png`
- `assets/textures/ui/*.png`
- `assets/textures/skies/*.png`
- `docs/art/prompts/*.md`

## Model / tool routing
| Who | Does |
|---|---|
| Image model (via Codex on PC until set up) | generation |
| Opus | prompts + selection |
| Sonnet | integration |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Consistent style across all painted art; Kayed approves the portraits

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Look through the portrait gallery (debug menu) and the title screen.
2. Approve or send notes.
