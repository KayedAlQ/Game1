# M36 · Art pass: characters

**Phase:** Art pass · **Depends on:** M35 · **Spec:** `docs/MASTER_PLAN.md`, `docs/design/GDD.md`

> Expanded into detailed, test-first steps (like M01) at the start of this milestone,
> once the previous milestones' real interfaces exist.

## Goal
Real 3D characters replace the capsules: modelled, rigged on one shared rig, animated.

## Approach (Kayed, 2026-12-01; see ART_STYLE "Character technique")
- Toon shader gets a **texture mode** (albedo from a painted texture instead of the palette strip),
  keeping bands, glaze, rim, withered and outline hulls.
- Characters: ~3–5k tris, 128–256 px hand-painted sheets with painted-in shading, split by region.
- **Face texture swaps** for expressions via a small `FaceExpressions` component
  (`set_expression(&"smile")`), driven by dialogue/cutscenes (M23).

## Task checklist
- [ ] Shared humanoid rig + base animation set (idle, walk, run, attack_1, cast, hit, ko, victory, talk)
- [ ] Humaid, Maitha, Mahra, Kayed, George (from Kayed's reference art), Alyazia + Shaheen, Obaid
- [ ] Elders, Barghash (Saif's body), key townsfolk
- [ ] Toon materials + outlines applied on import
- [ ] Perf check: all party on screen
- [ ] `tools/check.sh` green; screenshots checked
- [ ] Codex review prompt written (`docs/reviews/M36_codex_prompt.md`), review run, findings checked
- [ ] `docs/PROGRESS.md` updated; commit + push; STOP for Kayed's playtest

## Files touched
- `tools/blender/characters/*.py`
- `assets/models/characters/*.glb`
- `docs/ART_STYLE.md (update)`

## Model / tool routing
| Who | Does |
|---|---|
| Blender (headless script / MCP on PC) | models/rigs/animations |
| Opus | art direction |
| Sonnet | import + hookup |
| Codex (Kayed's PC) | milestone review |

## Acceptance criteria
- Every story character has a model; animations play; budgets respected
- Kayed approves each main character's look

## How Kayed tests this
0. `git pull`, open the project in Godot 4.7.2, press **F5**.
1. Walk around town and through a battle with the real characters.
2. Approve or send notes per character (screenshots help).
