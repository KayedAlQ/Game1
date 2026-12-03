# Residents, Seal & Town Blueprints — Design Document

---
**Status**: Draft — needs Kayed's approval
**Milestone**: M12 (`docs/milestones/M12_residents_seal.md`)
**Doc type**: New design (the system is not built yet)
**Date**: 2026-12-03
**Author**: Claude (draft) · Kayed decides

**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override everything older)
- `docs/design/GDD.md` v1.3: §2.1 (water + people = the seal), §2.1b (Al-Muhsin's blueprints and the
  ending), §2.2 (placement), §2.3 (withering), §3.1 (mentors from rebuilt workshops), §4 (bonds through
  shared work), §5 (town work = 1 slot), §7 (stipend, goods), §7b, §8 (core loop), §9 (what makes it ours).
- `docs/design/DECISIONS.md` (2026-12-02 rows: built rooms + room blueprints, lost people, no spoilers).
- `docs/MASTER_PLAN.md` §4 (Town row, Endings row), §5.3 (`ResidentDef`, balance in `data/balance/`),
  §8.1 (MVP: one district with residents and the blueprint overlay), §11 (M10–M14, M19, M21, M22, M24,
  M32, M35).
- `docs/milestones/M10_town_greybox.md`, `M11_falaj_routing.md`, `M12_residents_seal.md`,
  `M13_majlis_bonds.md`.
- `docs/story/CHAPTERS.md` (Prologue letter, Ch1 first district by the blueprints, Ch1 surge, Ch3 burn and
  "never punished"), `docs/story/CHARACTERS.md` (Barghash as Al-Muhsin; elders; Bu Majid's family fortune),
  `docs/story/PLOT.md` (endings), `docs/story/WORLD.md` (the town is the seal; the Withering).
- Built docs: `design/gdd/dungeon-building.md` (R6 room blueprints, R7 lost people; `scripts/logic/people.gd`),
  `design/gdd/inventory-salvage.md`, `design/gdd/calendar.md`, `design/gdd/save.md`,
  `design/gdd/systems-index.md` (#12).
- Siblings drafted in parallel: `design/gdd/town-district.md` (M10), `design/gdd/falaj-routing.md` (M11),
  `design/gdd/majlis-bonds.md` (M13).
- Cultural care: `.claude/skills/cultural-care/SKILL.md`.
---

> **How to read this draft.** Plain statements are rules the sources state. Anything marked
> **`[Proposal — Kayed to decide]`** is Claude's suggestion where the sources are silent or ambiguous;
> each one is listed again in **Open Questions**. Nothing marked as a proposal should be built until Kayed
> picks an option.

> **Naming: two kinds of "blueprint".** This document uses two separate terms and never mixes them:
> - **Town blueprints** — Al-Muhsin's original layout of Al-Nadra (GDD §2.1b). A glowing, suggested
>   layout over the town district. **This system (M12).**
> - **Room blueprints** — the plans Humaid sketches from hand-made rooms in the dungeon (M08,
>   `dungeon-building.md` R6; flags `blueprint_<kind>`). **Built; not changed here.**
>
> The two share nothing in code or data. Whether one of them should be renamed in the game is Open
> Question 1.

## Overview

Al-Nadra was built as a seal, and rebuilding it re-forms that seal (WORLD.md; GDD §2.1). This system
turns the district that M10 (plots and buildings) and M11 (falaj water) produce into the two numbers the
rest of the game reads: **seal strength** per district and **town-blueprint alignment**. It adds
**residents**: named people with needs (a home type, a work type, water, likes) whom the player houses
and gives work on the district's fixed plots. Water decides *what* a district can be; people decide *how
strong* it holds (GDD §2.1). People found lost in the dungeon and brought home (M08 R7) become residents.
Al-Muhsin's **town blueprints** appear as a ghost overlay (toggle **B**) that is tempting but optional:
following it earns bonus funding (a stub until M24). In secret, the game tracks how closely the town
follows his design (water sent to the Well, his favoured families housed) as a 0–1 **alignment** score
that is saved and, much later, helps decide the ending (M35). M12 builds this for district 1 only; surges,
the economy, bonds, the Chapter 3 burn and the endings read these numbers in later milestones.

> **Quick reference** — Layer: Feature · Priority: MVP · Key deps: Town district & plots (M10), Falaj
> routing (M11), Dungeon building / lost people (M08), Save & load.

## Player Fantasy

*"I gave them their homes back, and I can feel the town hold."*

- **People, not counters.** Each resident is a named person with a craft, a household and things they
  care about. Putting the potter back beside his kiln, with water at the door, is the reward
  (GDD §2.1 "people first"; §4 "bonds through shared work"). Residents are full people with dignity
  (cultural care), never props to be optimised.
- **The town clock is felt, not shown.** The player senses the seal holding through the town (GDD §2.1b
  proposal: colour, whispers, elders' remarks — later milestones), not through a score bar.
- **Funded by the villain.** The ghost layout glows and pays; it is the easy, strong way (GDD §2.1b,
  §9.2). Following it should feel *fine* early on, and only later wrong. Early blueprint work is never
  punished: it stays useful and can be reworked (CHAPTERS.md Ch3; CHARACTERS.md proposal on Barghash).
- **The redesign is the spine.** Where the water goes and who gets a home quietly shapes which ending
  the player earns (GDD §8, MASTER_PLAN §8.3 "never cut: the redesign→ending link").

Kayed's M12 playtest question is the test of this fantasy: *"Tell me if housing people feels
meaningful."*

## Detailed Rules

### R1. Scope of M12
- One district (district 1 from M10), its residents, its seal strength, its alignment, the town-blueprint
  overlay and a debug district panel (M12 checklist).
- **Out of scope** (pointer → owner): surges and withering using seal strength (M19, GDD §2.3); real
  bonus funding, stipend and goods (M24, GDD §7); bond points from housing someone (M13/M22, GDD §4 and
  `majlis-bonds.md`); mentors returning with rebuilt workshops (M21, GDD §3.1); player-facing seal
  feedback through colour/whispers/remarks (GDD §2.1b proposal; later milestones); the Chapter 3 burn
  removing the overlay (M32); ending gating on alignment (M35); more districts (M27+).

### R2. Residents (`ResidentDef`)
- Each resident is a `ResidentDef` resource in `data/residents/*.tres` with a stable string `id`
  (MASTER_PLAN §5.3: saves store ids, never paths).
- A resident has **needs**: home type, work type, water, likes (M12 checklist).
- District 1 has a **resident roster** (M12 checklist).
- Proposed field shape `[Proposal — Kayed to decide]` (OQ 4):
  `id`, `display_name`, `home_type` (a housing building category from M10's `BuildingDef`),
  `work_type` (a work building category, or none for someone who does not work, e.g. an elder),
  `needs_water: bool`, `likes: Array[StringName]` (tags), `household_id` (optional: people who
  live together), `favoured: bool` (one of Al-Muhsin's chosen families, see R6).
- **Who is on the district 1 roster is not in the sources** beyond Khalfan the potter (the only person in
  `People.NAMES`). The roster's people, names and stories come from Kayed / the narrative team, following
  cultural care (Gulf names, real crafts, full people). `[Proposal — Kayed to decide]` (OQ 5).

### R3. Where residents come from
- A lost person whose state is `home` (`People.state(id) == "home"`, M08 R7) becomes a resident of the
  town ("home … a resident in M12", `scripts/logic/people.gd`). Khalfan is the first.
- Whether other residents are already in town at the start (townsfolk who never left), or all must be
  found below, is not stated. `[Proposal — Kayed to decide]` (OQ 6):
  - **A.** Mixed: a few townsfolk are present from the start (so the district can be housed in
    Chapter 1, when CHAPTERS.md has it rebuilt by the blueprints); lost people add more.
  - **B.** Everyone housed must first be found in the dungeon (ties town and dungeon tightly, but slows
    Chapter 1).
- A resident who has come home but has no assigned home is **unhoused**. What that means is a proposal
  (Edge Cases E1).

### R4. Assignment to homes and workplaces
- The player assigns residents to homes and workplaces (M12 checklist; GDD §2.2: the player chooses
  *what* goes on each plot and *who* lives or works there).
- Capacity comes from M10's `BuildingDef` "housing/work slots" (M10 checklist). A building cannot take
  more residents than its slots.
- A resident has at most one home and at most one workplace. `[Proposal — Kayed to decide]` (OQ 7) —
  sources say "homes and workplaces" but not "one each".
- Whether assigning or moving a resident costs a day slot is not stated (GDD §5: town work = 1 slot;
  M10: building uses 1 slot). `[Proposal — Kayed to decide]` (OQ 8): **A.** assigning is free (only
  building costs a slot); **B.** each assignment session costs 1 town slot.
- Re-assigning is always allowed and refunds nothing (there is nothing to refund) — this supports
  "never punished": a district built by the town blueprints can be re-peopled freely.
  `[Proposal — Kayed to decide]` (part of OQ 8).

### R5. Wellbeing and seal strength
- Each housed resident has a **wellbeing score** (M12 checklist), computed from how well their needs
  are met (home type, work type, water, likes).
- `SealRules.district_strength(district) -> float` = **water coverage gate × wellbeing**, with the
  formula's numbers in `data/balance/seal.tres` (M12 checklist; MASTER_PLAN §5.3 "balance numbers
  live in `data/balance/*.tres`").
- Water decides what a district can be: no water → no homes, gardens or workshops working, and the
  district is vulnerable (GDD §2.1; M11: dry buildings don't work).
- People decide how strong it holds: matching residents to the right homes and workplaces and meeting
  their needs strengthens the seal (GDD §2.1).
- Exact formulas: see **Formulas** (all proposals).
- Seal strength is a pure function of saved state (plots, buildings, water, assignments). It is not
  itself stored. `[Proposal — Kayed to decide]` (OQ 10).

### R6. Town blueprints (Al-Muhsin's layout) and the overlay
- Al-Muhsin's town blueprints arrive in the Prologue with his letter (CHAPTERS.md Prologue 7). The
  overlay is available once the player has them. `[Proposal — Kayed to decide]` whether M12 gates it on
  a story flag or shows it always until M26 adds the letter (OQ 11).
- **Toggle B** shows a **glowing ghost layout** over the district (GDD §2.1b; M12 checklist): which
  building the blueprints put on each plot, the channel route they draw (including to the Well), and
  which household they put in which home.
- Building is **one free system from day one**; the overlay is a suggestion only. Nothing forces the
  player to follow it (GDD §2.1b).
- Following it earns **bonus funding**, so it is tempting (GDD §2.1b). In M12 this is a **stub** until
  M24 (economy): the system computes and exposes how closely the player follows the layout, but pays
  nothing. How "following" is measured for funding is OQ 12.
- The blueprints route water **to the Well** (feeding Barghash) and **favour his chosen families**
  (GDD §2.1). Who those families are is not in the sources, apart from one fact: Bu Majid's family
  fortune came straight from Al-Muhsin (CHARACTERS.md). `[Proposal — Kayed to decide]` (OQ 13).
  Cultural care: "favoured" means *chosen by Al-Muhsin* (patronage), never a real tribe, lineage or
  sect, and never framed as a judgement on those families as people.
- After the Chapter 3 burn the overlay is gone, but the player can still build that way, and it is the
  easiest, strongest seal (GDD §2.1b). M12 does not build the burn; alignment tracking keeps working
  with or without the overlay (R7).

### R7. Blueprint alignment (`BlueprintAlignment`)
- The game tracks **blueprint alignment**: water sent to the Well and his favoured families housed
  (GDD §2.1b) → a **0–1 score, saved** (M12 checklist).
- The channel to the Well counts as "water to the Well" (M11 checklist; `falaj-routing.md`).
- Alignment is tracked whether or not the overlay is shown and whether or not the player has ever
  pressed B.
- Alignment is **hidden from the player** (M12 checklist: "hidden from the player; debug-visible").
- Later use (out of scope): the Cage is always available; the Pact needs a redesigned water network and
  people well housed (GDD §2.1b) — read by M35.
- "The easiest, strongest seal" (GDD §2.1b): following the blueprints should give a strong seal with
  little effort. How the formulas make that true without making the redesign weak is OQ 14.

### R8. District panel (debug)
- Shows water %, residents, seal strength and alignment (M12 checklist).
- The checklist says "(hidden from the player; debug-visible)". Its reading is ambiguous
  `[Proposal — Kayed to decide]` (OQ 15): **A.** only alignment is hidden; water %, residents and seal
  strength are player-facing; **B.** the whole panel is debug-only in M12 (the player-facing town UI
  comes in M25).

### R9. Saving
- Any new `GameState` key ⇒ bump `SaveMigrations.CURRENT`, add a migration, validation and a test
  (CLAUDE.md "Saves"). The `town` key exists since v0 with no rules yet (`save.md` §1).
- Proposed shape under `town` `[Proposal — Kayed to decide]` (OQ 10):
  `town.residents: {resident_id: {home: plot_id | "", work: plot_id | ""}}` and
  `town.alignment: {district_id: float}` (stored, per M12 "saved"). Ids are untrusted on load and
  checked against the roster and the district's plots (as `world.built` is, ADR-0005).
- The schema version is the next one after whatever M10/M11 add (CURRENT is 10 today).

## Formulas

All formulas below are **`[Proposal — Kayed to decide]`** unless marked sourced. The *shape*
"water coverage gate × wellbeing" and "0–1 alignment from water-to-Well + favoured families housed" is
sourced (M12 checklist, GDD §2.1b); the terms, weights and numbers are not. All numbers live in
`data/balance/seal.tres`.

### F1. Water coverage of a district
```
W_d = watered_plots_d / water_needing_plots_d          (0 if water_needing_plots_d = 0 → see E5)
```
| Variable | Meaning | Range |
|---|---|---|
| `watered_plots_d` | plots with a building that needs water and is watered (from `WaterNetwork.solve`, M11) | 0..N |
| `water_needing_plots_d` | plots with a building whose `BuildingDef` needs water | 0..N (6–8 plots in district 1, M10) |
| `W_d` | water coverage | 0.0–1.0 |

### F2. Water coverage gate `G(W_d)` — two options (OQ 9)
- **Option A — hard gate:** `G = 1 if W_d ≥ w_min else 0`. Simple; matches "no water → nothing".
- **Option B — ramp:** `G = clamp((W_d − w_lo) / (w_hi − w_lo), 0, 1)`. Partial water gives partial
  strength; smoother feedback while routing.

| Knob | Proposed default | Safe range |
|---|---|---|
| `w_min` (A) | 0.5 | 0.25–0.9 |
| `w_lo`, `w_hi` (B) | 0.25, 0.9 | 0 ≤ w_lo < w_hi ≤ 1 |

### F3. Wellbeing of one resident
```
wb_r = (a_home·m_home + a_work·m_work + a_water·m_water + a_likes·m_likes) / (a_home + a_work + a_water + a_likes)
```
| Variable | Meaning | Range |
|---|---|---|
| `m_home` | 1 if housed in a home of their `home_type`; 0.5 if housed in another home type; 0 if unhoused | {0, 0.5, 1} |
| `m_work` | 1 if working at a workplace of their `work_type` (or `work_type` is none); 0.5 other work; 0 none | {0, 0.5, 1} |
| `m_water` | 1 if `needs_water` is false or their home is watered; 0 otherwise | {0, 1} |
| `m_likes` | liked tags present at/next to their home ÷ number of likes (1 if no likes) | 0.0–1.0 |
| `a_*` | weights | ≥ 0, sum > 0 |
| `wb_r` | wellbeing | 0.0–1.0 |

Proposed weights: `a_home 0.35, a_work 0.30, a_water 0.20, a_likes 0.15` (homes first, GDD §2.1
"right homes and workplaces"; likes are the light layer, GDD §4). "Next to" = adjacent plots as defined
by M10's `DistrictDef` (dependency on `town-district.md`).

### F4. District wellbeing and seal strength
```
WB_d = (Σ wb_r over residents of d) / max(R_d, 1)     R_d = residents of d (housed + unhoused who belong to d)
S_d  = G(W_d) × WB_d                                   (sourced shape: "water coverage gate × wellbeing")
```
`S_d` range 0.0–1.0. Counting unhoused residents in `R_d` means leaving people without a home weakens
the seal (people first). Whether unhoused residents count is OQ 16.

### F5. Blueprint alignment
```
F_well = flow_to_well_d / max(total_flow_d, ε)          share of the district's water routed to the Well
F_fav  = favoured_housed_d / max(favoured_total_d, 1)   share of favoured households housed in the homes the blueprints give them
A_d    = b_well·F_well + b_fav·F_fav                    with b_well + b_fav = 1
```
| Variable | Meaning | Range |
|---|---|---|
| `flow_to_well_d` | flow units reaching the Well channel (M11 "water to the Well") | ≥ 0 |
| `total_flow_d` | flow units entering the district's network from its source(s) | ≥ 0 |
| `favoured_housed_d` | favoured households housed per the blueprint ghost (or, Option B of OQ 13, housed anywhere) | 0..k |
| `A_d` | alignment | 0.0–1.0 |

Proposed `b_well = 0.5, b_fav = 0.5`. A town-wide score (later, several districts) is the mean of `A_d`
weighted by plots per district (out of scope until more districts exist).

### Worked example (district 1, 8 plots — all numbers are proposals)
- Water: 5 plots need water, 4 are watered → `W = 0.8`. Gate Option B (`w_lo 0.25, w_hi 0.9`):
  `G = (0.8 − 0.25)/0.65 = 0.846`.
- Residents (R = 3):
  - Khalfan: in a house (his type), works at the pottery (his type), home watered, likes "workshop
    nearby" present → `wb = 1.0`.
  - Resident 2: house of the wrong type (0.5), right work (1), watered (1), 1 of 2 likes (0.5) →
    `(0.35·0.5 + 0.30·1 + 0.20·1 + 0.15·0.5) = 0.75`.
  - Resident 3: unhoused, no work, needs water → `0.35·0 + 0.30·0 + 0.20·0 + 0.15·0 = 0.0` (likes need a
    home to count).
  - `WB = (1.0 + 0.75 + 0.0)/3 = 0.583`.
- `S = 0.846 × 0.583 = 0.494`.
- Alignment: 6 of 20 flow units go to the Well (`F_well = 0.3`); 1 of 2 favoured households housed
  where the blueprints put them (`F_fav = 0.5`) → `A = 0.5·0.3 + 0.5·0.5 = 0.40`.
- Housing resident 3 properly (wb 1.0) gives `WB = 0.917`, `S = 0.776` — people move the seal more than
  the last bit of water, as GDD §2.1 intends.

## Edge Cases

- **E1. Resident home, no free home.** `[Proposal]` They are unhoused: listed in the district panel as
  "waiting for a home", count in `R_d` with `m_home = 0` (F4), and are never removed or lost. (OQ 16)
- **E2. A building is replaced or reworked (M10) while residents live or work there.** Its residents
  become unhoused / out of work at once; nobody is deleted; the panel says who was displaced.
  `[Proposal]`
- **E3. A home loses water** (channel rerouted, gate closed). `m_water` becomes 0 for its residents on
  the next solve; strength drops; residents stay. A dry building "doesn't work" (M11), so a dry
  workplace gives `m_work = 0`. `[Proposal]`
- **E4. District has no residents.** `WB_d = 0` (divide by `max(R_d,1)`), so `S_d = 0` even with full
  water: water alone does not hold the seal ("people decide how strong", GDD §2.1). `[Proposal]`
- **E5. District has no building that needs water.** `water_needing_plots_d = 0`: `[Proposal]` `W_d = 0`
  (an empty district has no water to cover; avoids a free gate). (OQ 9)
- **E6. No flow at all.** `total_flow_d = 0` → `F_well = 0` (ε guard). Alignment then comes only from
  `F_fav`.
- **E7. All water goes to the Well.** `F_well = 1`; homes are dry; `S_d` is low under the gate. That
  is consistent: the blueprints' strength comes from their full layout, not from water to the Well
  alone (see OQ 14).
- **E8. A resident's flag is `sheltered` or `lost`.** They are not residents yet and do not count.
- **E9. Save has a resident id not in the roster, or a plot id not in the district.** The entry is
  dropped on load (untrusted ids, as `world.built`), and the resident becomes unhoused.
- **E10. Legacy flag `found_khalfan`.** Counts as `home` (`People.state`), so Khalfan is a resident.
- **E11. Old save (before this schema).** Migration adds empty `town.residents` / `town.alignment`;
  everyone already `home` starts unhoused; alignment recomputes on first town load.
- **E12. Alignment stored vs. recomputed disagree** (e.g. a balance change). `[Proposal]` Recompute on
  every change and store the latest; the stored value is what later systems read. (OQ 10)
- **E13. Overlay toggled where there is no district** (dungeon, battle). B keeps its dungeon meaning
  (build mode, M08 R3); the overlay toggle only exists in the town district. Gamepad binding: OQ 17.
- **E14. Player follows the blueprints exactly, then reworks after Chapter 3.** Rework is always
  possible; nothing is locked; alignment falls as the layout changes ("never punished", CHAPTERS.md).

## Dependencies

**This system uses (upstream)**
- **Town district & plots (M10)** — `design/gdd/town-district.md`: `DistrictDef`, `PlotDef`,
  `BuildingDef` (category, needs water, housing/work slots), plot adjacency for likes, replace/rework
  events (E2). *That doc must list Residents & seal as a dependent.*
- **Falaj routing (M11)** — `design/gdd/falaj-routing.md`: `WaterNetwork.solve` (which plots are
  watered; flow to the Well; total flow). *That doc must list this system as the consumer of "water to
  the Well" and watered plots.*
- **Dungeon building — lost people (M08)** — `design/gdd/dungeon-building.md` R7, `scripts/logic/people.gd`:
  `People.state(id) == "home"`. *Already lists "Residents, seal & blueprints (M12)" as a dependent.*
- **Save & load** — `design/gdd/save.md`: the `town` key, a new schema version, migration, validation.
  *`save.md` needs a row for the new keys when built.*
- **Calendar & time** — `design/gdd/calendar.md`: slot cost if assigning costs a slot (OQ 8).
  *`calendar.md` lists planned town costs (M10); add M12 only if OQ 8 = B.*
- **Input** — ADR-0002: the B toggle in town.

**Systems that use this (downstream)**
- **Majlis & basic bonds (M13)** — `design/gdd/majlis-bonds.md`: who is in town (residents) and, per GDD
  §4, rebuilding someone's home as shared work. *That doc must list this system.*
- **One full week (M14)**: the town leg of the loop.
- **Withering surges (M19)**: reads `S_d` against a surge threshold; withered districts send residents
  to shelter elsewhere (GDD §2.3).
- **Mentors (M21)**: rebuilt workshops bring masters back (GDD §3.1) — Khalfan the potter is a likely
  first case.
- **Economy (M24)**: bonus funding for following the town blueprints; goods from districts.
- **Chapter 3 story (M32)**: the burn removes the overlay; alignment continues.
- **Endings (M35)**: alignment, water network and housing gate the Pact (GDD §2.1b).
- **Inventory & salvage** — `design/gdd/inventory-salvage.md`: no direct link in M12 (materials are spent
  by M10's building, not here).

## Tuning Knobs

All in `data/balance/seal.tres`; all values are proposals (see Formulas).

| Knob | Default | Safe range | Affects |
|---|---|---|---|
| `gate_mode` | ramp (B) | hard / ramp | how sharply water matters (F2) |
| `w_min` | 0.5 | 0.25–0.9 | hard gate threshold |
| `w_lo`, `w_hi` | 0.25, 0.9 | 0 ≤ lo < hi ≤ 1 | ramp start/full |
| `a_home` | 0.35 | 0.1–0.6 | weight of the right home |
| `a_work` | 0.30 | 0.1–0.5 | weight of the right work |
| `a_water` | 0.20 | 0.0–0.4 | weight of a watered home |
| `a_likes` | 0.15 | 0.0–0.3 | weight of likes (light layer) |
| `partial_match` | 0.5 | 0.0–0.75 | credit for the wrong home/work type |
| `b_well` / `b_fav` | 0.5 / 0.5 | each 0.2–0.8, sum 1 | what alignment measures |
| `count_unhoused` | true | bool | whether unhoused residents weaken `S_d` (E1) |

Surge thresholds that compare against `S_d` belong to M19, not here.

## Acceptance Criteria

Logic (GUT, `tests/logic/test_seal_rules.gd`, plus an alignment test):
1. `ResidentDef` loads for every file in `data/residents/`; ids are unique; every `home_type`/`work_type`
   names a building category that exists in M10's data.
2. A person whose `People.state` is `home` is returned as a resident; `lost` and `sheltered` people are
   not; `found_khalfan = true` makes Khalfan a resident.
3. Assigning a resident to a home with no free slot fails and changes nothing; a home with N slots
   accepts exactly N residents.
4. `SealRules.district_strength` returns 0 when the gate is closed (W below threshold / at `w_lo`), and
   for fixed inputs returns the value in the worked example (±0.001) under the defaults Kayed approves.
5. Strength is monotonic: watering one more needed plot never lowers `S_d`; improving one resident's
   match never lowers `S_d`.
6. A district with water but no residents has `S_d = 0` (E4).
7. `BlueprintAlignment` returns 0.0 with no flow to the Well and no favoured households housed, 1.0
   with all flow to the Well and all favoured households housed as the blueprints place them, and the
   worked-example value for the example inputs; always within 0–1.
8. All numbers are read from `data/balance/seal.tres`; changing a knob there changes the result
   (no hard-coded weights).

Save:
9. Assignments and alignment survive save → load unchanged; a save from the previous schema migrates
   (E11), validates, and a test covers it; bad ids are dropped (E9).

Integration / visual (retained screenshots in `production/qa/evidence/`):
10. In the town district, **B** shows and hides the ghost layout; building off-layout is never blocked.
11. The district panel shows water %, residents, seal strength and alignment as OQ 15 decides.
12. Kayed's playtest (M12 "How Kayed tests this"): building the district once by the blueprints and once
    his own way gives different seal strengths and alignments, both visible in the debug panel; he
    reports whether housing people feels meaningful.
13. `bash tools/check.sh` is green.

## Open Questions

1. **Naming clash.** "Blueprints" means Al-Muhsin's *town blueprints* (GDD §2.1b) and the dungeon *room
   blueprints* (M08). Rename one in-game? Options: **A.** keep "blueprints" for Al-Muhsin's (story term)
   and call the dungeon ones "room sketches"/"plans"; **B.** keep both, always qualified ("town
   blueprints" / "room blueprints").
2. Is the GDD §2.1 split (water decides *what*, people decide *how strong*) — marked `[proposal, Kayed
   may correct]` in GDD v1.3 — confirmed as the M12 rule?
3. Should the B key in town clash-proof against dungeon build mode (B/Y)? (Different scenes, so no
   runtime clash; confirm the gamepad button — see 17.)
4. `ResidentDef` fields (R2): confirm `household_id` and `favoured`, and what "likes" are (plot tags,
   neighbours, buildings?).
5. Who is on the district 1 roster (names, crafts, households)? Narrative to supply, under cultural care.
6. Where residents come from (R3): **A.** some present from the start + lost people; **B.** all found
   below.
7. One home and one workplace per resident?
8. Does assigning cost a day slot? **A.** free; **B.** 1 town slot. And is re-assignment always free?
9. Water gate shape: **A.** hard threshold; **B.** ramp. And E5 (no water-needing buildings → W = 0)?
10. Seal strength derived, alignment stored (R5, R9, E12) — or store both / derive both?
11. Overlay availability in M12: gated on a "has the blueprints" flag, or always on until M26 adds the
    letter?
12. What counts as "following" for bonus funding (M24): **A.** share of plots matching the ghost
    layout; **B.** the alignment score itself.
13. Who are Al-Muhsin's favoured families? Is Bu Majid's household one? And does "housed" mean **A.** in
    the home the blueprints give them, or **B.** housed anywhere?
14. How does "the easiest, strongest seal" (GDD §2.1b) show in numbers? **A.** the ghost layout is
    simply a high-wellbeing layout for its favoured households (strong by design, no bonus term);
    **B.** add a small seal bonus proportional to alignment. (B makes redesign mechanically weaker —
    check against the Pact needing a redesigned town.)
15. District panel visibility (R8): **A.** only alignment hidden; **B.** whole panel debug-only in M12.
16. Do unhoused residents lower `S_d` (`count_unhoused`)?
17. Gamepad button for the overlay toggle (B / Y are dungeon build mode).
18. Bidirectional links: `town-district.md`, `falaj-routing.md` and `majlis-bonds.md` (parallel drafts)
    and `save.md`/`systems-index.md` need lines pointing to this doc — to be added by their owners, not
    in this draft.
