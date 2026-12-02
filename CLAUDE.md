# Claude Code Game Studios -- Game Studio Agent Architecture

Indie game development managed through 49 coordinated Claude Code subagents.
Each agent owns a specific domain, enforcing separation of concerns and quality.

## Technology Stack

- **Engine**: Godot 4.7.2 (Compatibility renderer, OpenGL 3.3; target GTX 980)
- **Language**: GDScript (typed), tests with GUT 9.7.1
- **Version Control**: Git; all work on branch `claude/original-3d-action-rpg-v081uu`
- **Build System**: Godot headless import + `bash tools/check.sh` (the gate)
- **Asset Pipeline**: code-built grey-box (`scripts/dungeon/dungeon_kit.gd`), headless Blender scripts
  (`tools/blender/`), .glb; see `docs/TOOLING.md`

> **Note**: Engine-specialist agents exist for Godot, Unity, and Unreal with
> dedicated sub-specialists. Use the set matching your engine.

## Project Structure

@.claude/docs/directory-structure.md

## Engine Version Reference

<!-- ENGINE-REFERENCE-IMPORT: the line under this comment is engine-specific,
     and there is none until an engine is set. /setup-engine, the grow's record
     step and /project-settings (engine.name) write
     @docs/engine-reference/<engine>/VERSION.md here for the chosen engine. Skills
     that need the pinned version read that file on demand either way. -->
@docs/engine-reference/godot/VERSION.md


## Technical Preferences

`project.yaml` at the repo root is the primary config store — engine, specialists,
naming, platform, performance, modes. Skills resolve it via `resolve_config`
(see `.claude/docs/config-resolution.md`).

`.claude/docs/technical-preferences.md` is the **legacy fallback**, read on demand
when a key is absent from `project.yaml`. It is not imported here: before
`/setup-engine` runs it is almost entirely `[TO BE CONFIGURED]` placeholders, and
after it runs `project.yaml` holds the real values.

## Coordination Rules

@.claude/docs/coordination-rules.md

## Collaboration Protocol

**User-driven collaboration, not autonomous execution.**
Every task follows: **Question -> Options -> Decision -> Draft -> Approval**

- Agents MUST ask "May I write this to [filepath]?" before using Write/Edit tools
  (exempt: `active.md` appends, agent memory, a subagent's new file at the path
  its orchestrating skill named; see `.claude/rules/agent-memory.md`)
- Agents MUST show drafts or summaries before requesting approval
- Multi-file changes require explicit approval for the full changeset
- No commits without user instruction
- A skipped or dismissed question is not an answer: act on nothing, re-ask in
  plain text and wait
- Started outside this file's folder? Warn first: hooks, deny rules and the
  ask-first mode load only when Claude Code starts here

See `docs/COLLABORATIVE-DESIGN-PRINCIPLE.md` for full protocol and examples.

> **First session?** Say "make me a game" (`/prototype`), or run `/start` to begin
> the guided onboarding flow.

## Coding Standards

@.claude/docs/coding-standards.md

## Context Management

Read `.claude/docs/context-management.md` on demand — it is a reference, not
session context. Two of its conventions are load-bearing and cited by name
elsewhere in the repo, so they are restated here rather than lost:

- **`production/session-state/active.md` is the session checkpoint.** The file is
  the memory, not the conversation. Read it first after any compaction, crash, or
  `/clear`.
- **Helpers in `.claude/scripts/` emit observations, never verdicts.** A script
  that scores or judges will eventually contradict a mode or override it cannot
  see. (Cited by `artifact-check.sh` and `adr-dep-graph.sh`.)


## This project: The Echoes Beneath

Adopted into Claude Code Game Studios on 2026-12-02, mid-production (milestones M01–M09 built).
The studio framework sits ON TOP of this project's existing workflow; where they differ, the
rules below (Kayed's standing instructions) win.

- **Who decides:** Kayed (the user) is the creative director with final say; Claude (the main
  session) is lead developer and directs the agents. `modes.automation: guided` — recommend and
  proceed; ask only for real decisions.
- **Plan & docs:** `docs/MASTER_PLAN.md`, `docs/milestones/MXX_*.md`, `docs/PROGRESS.md`,
  `docs/design/GDD.md` + `docs/design/DECISIONS.md` (Kayed's decisions override older docs),
  `docs/story/`, `docs/art/`, `docs/ART_STYLE.md`, `docs/TOOLING.md`. Migration of these into the
  studio's `design/` and `production/` layout follows the adoption plan (`docs/adoption-plan-*.md`).
- **Milestone loop** (`.claude/skills/milestone`): one milestone at a time; test-first; gate green
  (`bash tools/check.sh`, never piped through grep/tail in the same command that commits); Codex
  review prompt per milestone (`.claude/skills/codex-review`, run by Kayed in Codex); then STOP for
  Kayed's playtest and wait for "next". Playtest feedback via `.claude/skills/playtest-fix`.
- **Git:** commit/push only on `claude/original-3d-action-rpg-v081uu`; never force-push. Commits end
  with the attribution lines from the session; no model ids anywhere else.
- **Saves:** any new `GameState` key ⇒ bump `SaveMigrations.CURRENT`, add a migration + validation + test.
- **Cultural care** (`.claude/skills/cultural-care`): Emirati setting treated with respect; no
  religious places/practices as horror; no Orientalist clichés; Maitha's "vessel" look degrading,
  never sexy. Material from existing games is studied for technique only, never copied.
- **Project skills** (in addition to the studio's): milestone, playtest-fix, codex-review,
  godot-screenshot, cultural-care, blender-mcp, garmentcode, qremeshify, blenderproc, opencv,
  effekseer-vfx, reference-to-game.
