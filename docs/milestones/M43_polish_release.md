# M43 · Polish & release build

**Phase:** Polish · **Depends on:** M42 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Bug bash, final polish and a Windows release build.

## Task checklist
- [ ] Bug bash with a checklist per chapter
- [ ] Credits, title polish, settings defaults
- [ ] Windows export preset + icon
- [ ] Final full playthrough by Kayed
- [ ] Release notes
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M43_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `export_presets.cfg`
- `docs/RELEASE_NOTES.md`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | triage |
| Sonnet | fixes |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- A Windows build installs and runs from New Game to an ending without blocking bugs

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Install the release build and play it like a player would.
2. Tell me if it's ready.
