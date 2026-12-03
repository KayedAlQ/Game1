# Systems Index: The Echoes Beneath

> **Status**: Draft
> **Created**: 2026-12-02
> **Last Updated**: 2026-12-03 (M10–M14 drafts revised with Kayed's answers)
> **Source Concept**: `docs/design/GDD.md` (pillars, core loop) and `docs/MASTER_PLAN.md` (milestones M01–M43)

Kayed's decisions in `docs/design/DECISIONS.md` override any document here.

---

## Overview

The Echoes Beneath is a cel-shaded 3D RPG set in an Emirati coastal town. Each in-game week, Humaid goes
down the Well into the dungeon layers beneath the town. There he fights in turn-based battles, salvages
materials, finds lost people and builds shortcuts and rooms. Back in town he rebuilds districts, routes the
falaj, and deepens bonds in the majlis, all before each chapter's moon deadline. The systems below are
listed in build order. They are built one milestone at a time, and each new system gets its design document
(this folder) when its milestone starts. Systems already built have documents written from the code.

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | Cel-shaded rendering | Core | MVP | Implemented | — | — |
| 2 | Player controller & camera | Core | MVP | Implemented | — | Input |
| 3 | Scene flow & hand-offs | Core | MVP | Implemented | `docs/architecture/adr-0001-scene-router-battle-handoff.md` | — |
| 4 | Input & pause ownership | Core | MVP | Implemented | `docs/architecture/adr-0002-input-and-pause-ownership.md` | Scene flow |
| 5 | Save & load | Persistence | MVP | Implemented | `design/gdd/save.md` | — |
| 6 | Combat, encounters & party | Gameplay | MVP | Implemented | `design/gdd/combat.md` | Scene flow, Save, Input |
| 7 | Calendar & time | Gameplay | MVP | Implemented | `design/gdd/calendar.md` | Save, Scene flow |
| 8 | Dungeon exploration & building | Gameplay | MVP | Implemented | `design/gdd/dungeon-building.md` | Save, Inventory, Calendar, Combat |
| 9 | Materials, inventory & salvage | Economy | MVP | Implemented | `design/gdd/inventory-salvage.md` | Save, Calendar |
| 10 | Town district & plots | Gameplay | MVP | Implemented (M10, awaiting playtest) | `design/gdd/town-district.md` | Inventory, Calendar, Save |
| 11 | Falaj routing | Gameplay | MVP | Implemented (M11, awaiting playtest) | `design/gdd/falaj-routing.md` | Town district |
| 12 | Residents, seal & blueprints | Gameplay | MVP | Implemented (M12, awaiting playtest) | `design/gdd/residents-seal.md` | Town district, Dungeon building |
| 13 | Majlis & basic bonds | Narrative | MVP | Implemented (M13, awaiting playtest) | `design/gdd/majlis-bonds.md` | Residents, Calendar |
| 14 | One full week | Meta | MVP | In Design | `design/gdd/one-week.md` | Systems 5–13 |
| 15 | Magic & Echo | Gameplay | Vertical Slice | Not Started | — | Combat |
| 16 | Signature skills | Gameplay | Vertical Slice | Not Started | — | Magic & Echo, Combat |
| 17 | Party roster & XP | Progression | Vertical Slice | Not Started | — | Combat |
| 18 | Withering surges | Gameplay | Vertical Slice | Not Started | — | Calendar, Town district |
| 19 | Crafting & gear | Economy | Vertical Slice | Not Started | — | Inventory |
| 20 | Mentors & Humaid's skills | Progression | Vertical Slice | Not Started | — | Bonds, Combat |
| 21 | Bond tiers & gifts | Narrative | Vertical Slice | Not Started | — | Majlis & bonds, Inventory |
| 22 | Dialogue & cutscenes | Narrative | Vertical Slice | Not Started | — | Bonds |
| 23 | Economy: stipend, goods & souq | Economy | Vertical Slice | Not Started | — | Inventory, Calendar |
| 24 | UI pass | UI | Alpha | Not Started | — | All gameplay systems |
| 25 | Audio | Audio | Alpha | Not Started | — | — |

The chapter content milestones (M26–M35), art (M36–M39), balance (M41), performance (M42) and release (M43)
use these systems rather than adding new ones.

---

## Dependency Map

### Foundation Layer (no dependencies)

1. Cel-shaded rendering: the look everything else is drawn in.
2. Scene flow & hand-offs: every scene change and battle goes through it.
3. Save & load: every system's state lives in `GameState.data`.

### Core Layer (depends on foundation)

1. Input & pause ownership: depends on Scene flow.
2. Player controller & camera: depends on Input.
3. Calendar & time: depends on Save and Scene flow.

### Feature Layer (depends on core)

1. Combat, encounters & party: depends on Scene flow, Save, Input.
2. Materials, inventory & salvage: depends on Save, Calendar.
3. Dungeon exploration & building: depends on Save, Inventory, Calendar, Combat.
4. Town, falaj, residents, bonds and the later systems, in milestone order (table above).

### Presentation Layer (depends on features)

1. UI pass, Audio, Dialogue & cutscenes.

---

## Next system to design

**Town district & plots (M10).** Drafts for M10–M14 are written (status "In Design"); each needs Kayed's approval of its open questions before its milestone is built.
