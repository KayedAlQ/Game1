# Adoption Plan — Claude Code Game Studios

> **Generated**: 2026-12-02 (`/adopt full`)
> **Project phase**: Production (inferred; 82 `.gd` files under `scripts/`, M01–M09 built). `project.stage` is **not set**.
> **Engine**: Godot 4.7.2 (Compatibility renderer), configured in `project.yaml`
> **Template version**: CCGS 1.3.0 (installed in commit ffc280f)
> **Modes**: rigor `standard` → review_mode `lean`, workflow `standard`; automation `guided`

Work through these steps in order and tick each one off when it's done.
Re-run `/adopt` at any time to see which gaps remain.

**How this fits our existing loop.** The milestone loop is still the plan of record:
`docs/MASTER_PLAN.md` + `docs/milestones/MXX_*.md` → test-first build → `bash tools/check.sh` →
Codex review → Kayed's playtest. CCGS's sprint and story pipeline (`/create-epics`, `/create-stories`,
`/sprint-plan`) would duplicate it, so the steps that only feed that pipeline are marked **optional**
below. The studio's agents and review skills (`/code-review`, `/design-review`, `/balance-check`,
`/perf-profile`, the `team-*` skills) work today without any migration.

## Audit summary

| What | Found | Status |
|---|---|---|
| Engine config | `project.yaml` engine block; `docs/engine-reference/godot/VERSION.md` | OK |
| Per-system GDDs (`design/gdd/*.md`) | none; the design lives in one file, `docs/design/GDD.md` (12 sections: Combat, Town building, Progression, Relationships, Calendar, Dungeon, Crafting, …) | gap |
| GDD section format | `gdd-structure-check.sh docs/design/GDD.md` → none of the 8 standard headings are present (Overview, Player Fantasy, Detailed Rules, Formulas, Edge Cases, Dependencies, Tuning Knobs, Acceptance Criteria) | gap |
| Systems index (`design/gdd/systems-index.md`) | missing | gap |
| ADRs (`docs/architecture/adr-*.md`) | none; decisions are in `docs/design/DECISIONS.md` and the milestone docs | gap (only *critical* ADRs are expected at `standard`) |
| TR registry | `docs/architecture/tr-registry.yaml` exists as an empty template | gap |
| Control manifest | missing | gap |
| Stories / epics / sprint-status | none; milestones play that role | not used (see above) |
| `project.stage` | not set | gap |
| Naming conventions / performance budgets in `project.yaml` | not set (budgets are in `docs/ART_STYLE.md` and the milestone docs: GTX 980, 1080p) | gap |

**Gap counts:** BLOCKING 0 · HIGH 2 · MEDIUM 3 · LOW 2.
**Estimated remediation:** about 2–3 sessions, mostly the GDD split (Step 2a). Nothing blocks normal milestone work.

---

## Step 1: Fix Blocking Gaps

None. No systems index with bad status values, no malformed ADRs, and no v1.0 config to convert.

---

## Step 2: Fix High-Priority Gaps

### 2a. Split the GDD into per-system documents
**Problem:** the design-side skills (`/design-review`, `/consistency-check`, `/review-all-gdds`,
`/balance-check`) look for one document per system in `design/gdd/`, each with the standard sections.
Our single `docs/design/GDD.md` isn't found by them.
**Fix:**
1. `/map-systems` — writes `design/gdd/systems-index.md` from the existing GDD and the built code (combat,
   calendar, dungeon/building, inventory/materials, save, party, town, relationships, crafting, magic).
2. For each built system, use `/reverse-document design scripts/<system>`, with `docs/design/GDD.md` +
   `DECISIONS.md` + the milestone docs as its sources. Do the built ones first: combat (M05–M06),
   calendar (M07), dungeon & building (M08), inventory & salvage (M09), save (M04).
3. Systems that aren't built yet get their GDD from `/design-system` when their milestone starts. M10
   (town) is the first.
4. Keep `docs/design/GDD.md` as the one-page overview: pillars, core loop, and "what makes this game ours".
   **Kayed's decisions in `DECISIONS.md` still win** over anything a generated GDD says.

At `standard`, each GDD needs: Overview, Player Fantasy, Detailed Rules, Edge Cases, Acceptance Criteria,
plus Formulas wherever there are numbers.
**Time:** about 1 session per 2–3 systems.
- [x] `design/gdd/systems-index.md`
- [x] combat · [x] calendar · [x] dungeon-building · [x] inventory-salvage · [x] save

### 2b. Record the project stage
**Problem:** `/gate-check`, `/next-step` and the status line can't read the stage, so they infer it each time.
**Fix:** `/gate-check production`. It writes `project.stage: production` into `project.yaml` (it may report CONCERNS until 2a is done; that's expected).
**Time:** 5 min
- [ ] `project.stage` set — `/gate-check production` on 2026-12-02: **FAIL** (no `architecture.md`; MVP GDDs for M10–M14 not written; epics/sprints replaced by milestones). Not written; waits on Kayed's call.

---

## Step 3: Bootstrap Infrastructure

### 3a. Register existing requirements (creates tr-registry entries)
Run `/architecture-review` after Step 2a and 4a. It fills `tr-registry.yaml` from the GDDs and ADRs.
**Time:** 1 session
- [x] tr-registry.yaml populated (59 TR-IDs; review verdict CONCERNS, `docs/architecture/architecture-review-2026-12-02.md`)

### 3b. Create control manifest
Run `/create-control-manifest`. It writes a short list of must-do and never-do coding rules taken from the ADRs.
**Time:** 30 min
- [x] docs/architecture/control-manifest.md created

### 3c. Sprint tracking — **optional, not planned**
`/sprint-plan update` would create `production/sprint-status.yaml`. The milestone docs and `docs/PROGRESS.md`
already track the work, so skip this unless Kayed wants sprints.
- [ ] (skipped by default)

### 3d. Set authoritative project stage
Covered by 2b.

---

## Step 4: Medium-Priority Gaps

### 4a. Write the critical ADRs
At `standard`, only *critical* decisions need an ADR. Candidates, all already decided and built:
SceneRouter single-transition and battle tokens (M06), the save schema and migrations policy (M04/M09),
the Calendar single time path (M07), the DungeonLayout grid and placement ids (M08), and PauseLock.
Use `/architecture-decision` once per candidate, with the code and the review docs as sources.
**Time:** about 20 min each
- [x] router (0001) · [x] input & pause (0002) · [x] save-migrations (0003) · [x] calendar (0004) · [x] dungeon-layout (0005)

### 4b. Naming and performance budgets into `project.yaml`
Use `/project-settings` to record the naming conventions (snake_case files, PascalCase classes, as in the code) and the
GTX 980 / 1080p / 60 fps budgets, so `/perf-profile` and `/asset-audit` can check against them.
**Time:** 15 min
- [x] naming · [x] performance

### 4c. Move per-milestone docs into `production/` — **optional; needs Kayed's OK**
Moving `docs/milestones/`, `docs/PROGRESS.md` and the review docs would change paths the project skills
(milestone, codex-review, playtest-fix) rely on. Recommendation: **leave them where they are**. Moving or deleting files is
always-ask.
- [x] decision recorded: leave them where they are

---

## Step 5: Optional Improvements

- **5a.** `/test-evidence-review` on M07–M09 to grade the GUT tests (the gate already runs them all).
- **5b.** Keep the screenshots that `tools/check.sh` produces in `production/qa/evidence/` per milestone (the studio's
  visual-evidence rule); right now they're regenerated on every run.

---

## What to Expect from Existing Work

The milestone loop, `tools/check.sh`, and the project skills keep working unchanged. The studio's hooks
fail open. The update check is off (`updates.check: false`). There are no existing stories, so no story migration is needed.

## Re-run

Run `/adopt` again after Step 2 to confirm the high-priority gaps are closed.
Review mode resolves to `lean` from `modes.rigor: standard`. Change `modes.rigor` if you want deeper director reviews.

## Progress (2026-12-02)

Steps 2a, 3a, 3b, 4a, 4b, 4c are done. Still open: 2b (stage; gate FAIL, see above), 5a, 5b. Mismatches the agents found are listed in `docs/design/doc-code-mismatches-2026-12-02.md`.
