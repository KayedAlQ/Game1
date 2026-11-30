# M13 · Majlis & basic bonds

**Phase:** Core loop slice · **Depends on:** M12 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Evenings in the majlis: choose who to sit with, have a short conversation with choices, and build bond points.

## Task checklist
- [ ] Majlis scene (grey-box room, cushions, coffee placeholder)
- [ ] Evening slot → majlis: list of present characters (rule-based: who's in town)
- [ ] Conversation v0 (temporary simple format; replaced by Dialogue Manager in M23): 2–3 choices, bond effects
- [ ] `BondService`: `add(char_id, points)`, `tier(char_id) -> int`, thresholds in `data/balance/bonds.tres`
- [ ] 3 test conversations each for Mahra and Umm Saif
- [ ] Tests: bond points/tiers
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M13_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `scenes/town/majlis.tscn`
- `scripts/autoload/bond_service.gd`
- `scripts/logic/bond_rules.gd`
- `data/balance/bonds.tres`
- `data/conversations_v0/*.json`
- `tests/logic/test_bond_rules.gd`

## Model / tool routing
| Who | Does |
|---|---|
| Sonnet | implementation |
| Opus | conversation writing (draft) |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Evening leads to the majlis; picking someone plays a conversation; bonds change
- `check.sh` green

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Play until evening, go to the majlis, sit with Mahra, then another night with Umm Saif.
2. Tell me if the majlis feels cosy and if the choices feel like *Humaid*.
