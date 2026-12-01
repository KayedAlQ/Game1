# M22 · Bond tiers & gifts

**Phase:** Systems depth · **Depends on:** M21 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Tiered personal stories, battle unlocks from bonds, and gifts with likes and dislikes.

## Task checklist
- [ ] Pair unlocks + strength by bond tier; romance-tier pairs on romance commitment (GDD §1.2c)
- [ ] Tier scenes triggered at thresholds (story-scene stubs)
- [ ] Bond → battle unlocks (signature upgrades, Rope strength, couple moves for Kayed+George)
- [ ] Gifts: give from inventory; likes/dislikes per character; occasions
- [ ] Shared-work bond gains: rebuilding someone's home, taking them down the Well
- [ ] Tests: tier thresholds, gift reactions, unlocks
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M22_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `data/bonds/*.tres`
- `scripts/logic/bond_rules.gd`
- `scenes/ui/gift_menu.tscn`
- `tests/logic/test_bond_tiers.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Sonnet | implementation |
| Opus | tier map |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Bonds rise from shared work, majlis and gifts; tiers unlock battle skills
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Raise Mahra to tier 2 by any means you like.
2. Tell me which way of bonding felt the most natural.
