# M16 · Signatures I: Tinker, Bulwark, Rope

**Phase:** Systems depth · **Depends on:** M15 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Humaid builds things mid-battle, Kayed protects and counters, Mahra ropes allies together into linked pairs.

## Task checklist
- [ ] Pair gauge + follow-ups (GDD §1.2c) for the pairs available with M16 signatures
- [ ] Non-magic resource ('Grit' working name) per character; regen per turn
- [ ] Tinker: battlefield devices (barricade, trap, lantern, lever) with durations and effects
- [ ] Bulwark: guard an ally, take hits, counter
- [ ] Rope: link two allies (protect, swap, joint attack); link strength from bond tier
- [ ] Battle UI for devices and links
- [ ] Tests for each signature's rules
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M16_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scripts/logic/battle/signatures/{tinker,bulwark,rope}.gd`
- `data/abilities/signatures/*.tres`
- `scenes/battle/devices/*.tscn`
- `tests/logic/battle/test_signatures_1.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Opus | signature rules |
| Sonnet | implementation + UI |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Each signature is distinct and useful in at least one fight
- Rope strength reads bond tiers
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Battle test with Humaid, Kayed and Mahra. Try building, guarding and linking.
2. Tell me which feels best and which feels pointless.
