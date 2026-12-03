# Town District & Plots — Design Document

---
**Status**: Draft — needs Kayed's approval
**Milestone**: M10 · Town grey-box: district & plots (`docs/milestones/M10_town_greybox.md`)
**Doc type**: Forward design (the system is not built yet)
**Date**: 2026-12-03
**Implements pillar**: 2 · Town building ("water + people = the seal")

**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override everything older)
- `docs/design/DECISIONS.md` (rows 2026-12-01 "Saving ONLY at safe spots", "Rests, D&D style"; 2026-12-02
  "Calendar (M07)", "Built rooms + blueprints (M08 playtest 2)", "Inventory (M09)", "Full bag (M09 review)").
- `docs/design/GDD.md` v1.3: §2.1 Core, §2.1b Blueprints & endings, §2.2 Placement, §2.3 Withering surges,
  §3.1 mentors, §5 Calendar & time, §7 Crafting & economy, §7b, §8 Core loop, §9.
- `docs/MASTER_PLAN.md`: §2 Pillars, §4 Systems table (Town row), §5.2 Code structure, §5.3 Data
  architecture, §8.1 MVP, §10 Risks, §11 milestones M10–M14, M19, M24, M37.
- `docs/milestones/M10_town_greybox.md` (and M11–M14 for scope boundaries).
- `docs/story/WORLD.md` (The setting, The Withering), `docs/story/CHAPTERS.md` (Prologue, Chapter 1),
  `docs/ART_STYLE.md` (town palette, cultural line), `.claude/skills/cultural-care/SKILL.md`.
- Built systems: `design/gdd/inventory-salvage.md`, `design/gdd/calendar.md`, `design/gdd/save.md`,
  `design/gdd/dungeon-building.md`; current town stand-in `scripts/main/courtyard_test.gd`.
---

> **How to read this draft.** Plain statements are rules taken from the sources above, with the source
> named. Anything the sources do not settle is marked **[Proposal — Kayed to decide]**, gives one or two
> options, and is listed again under Open Questions (Q-numbers). Nothing marked as a proposal is a rule
> until Kayed approves it.

## Summary

Al-Nadra gets its first real town scene: the square with the Well, and one district of 6–8 fixed plots.
At a plot Humaid opens a build menu, chooses what goes there, pays materials from Layer 1 salvage, and a
grey-box building appears and stays (saved). A building can be replaced later for a partial refund.
Building costs one day slot. Water, residents, the seal and the blueprint overlay come in M11–M12; this
milestone builds the ground they stand on.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: Inventory & salvage, Calendar, Save

## Overview

The town-district system owns **districts, plots and the buildings on them** (MASTER_PLAN §4, Town row).
Placement is fixed: each district has hand-placed plots, and the player decides *what* goes on each plot
(GDD §2.2). M10 delivers the grey-box version: one walkable town scene (square + Well + the first
district with 6–8 plots), three data definitions (`DistrictDef`, `PlotDef`, `BuildingDef`), a build menu
at each plot, paying materials, replacing a building for part of its cost back, the one-slot time cost,
and persistence (M10 task list). The definitions already carry the fields later milestones need
(`needs_water`, housing/work slots) so M11 (falaj) and M12 (residents, seal, blueprints) plug in without
reshaping the data. The rules live in a node-free `TownRules` class so they are unit-testable headless
(MASTER_PLAN §5.2; M10 files list `scripts/logic/town_rules.gd`).

## Player Fantasy

Humaid is a nervous young craftsman standing in a ruined town that people still love. Each plot is a
promise: a family's house with a wind tower, a workshop that will bring a master home, a garden under the
palms. The fantasy is **"I chose what this street becomes, and I can see it"**: walk up to an empty lot,
pick a building, pay with timber and coral stone hauled up from the dark, and something stands there that
wasn't there this morning. Kayed's own playtest question for M10 is whether "the town feels like a place
even in grey boxes" (M10 "How Kayed tests this" step 3). Later milestones add the weight (water decides
*what* a district can be, people decide *how strong* it holds, GDD §2.1); M10 must already make placing a
building feel deliberate and permanent, not like dropping a prop.

## Detailed Rules

### R1. Scope of M10 (in) and later milestones (out)

**In scope (M10 task list):** town scene with the square, the Well and the first district (6–8 plots),
walkable with Humaid; `DistrictDef`, `PlotDef`, `BuildingDef`; build menu at a plot (pick → pay materials
→ placeholder building appears, persisted); replace/rework a building with a partial refund; building uses
1 day slot; tests for placement rules, costs and persistence.

**Out of scope, with pointers:**
| Not in M10 | Where |
|---|---|
| Falaj grid, water flow, wet/dry buildings, "water to the Well" | M11 Falaj routing (`docs/milestones/M11_falaj_routing.md`) |
| Residents, assigning homes/work, wellbeing, seal strength, blueprint overlay (B) and alignment, people brought home from the dungeon becoming residents | M12 Residents, seal & blueprints (`M12_residents_seal.md`; `dungeon-building.md` R7) |
| Majlis scene and evenings | M13 Majlis & basic bonds |
| Morning choice menu, night summary, day loop wiring | M14 One full week |
| Withering surges, withered/restored districts | M19 Withering surges (GDD §2.3) |
| Mentors returning with workshops | M21 Mentors & Humaid's skills (GDD §3.1) |
| Stipend, blueprint bonus funding, goods, souq, money costs | M24 Economy (GDD §7) |
| Final town art (buildings, falaj, palms, fort, souq) | M37 Town environment |
| More districts | later chapters (CHAPTERS.md Ch2 "a second district") |

### R2. The town scene

- One town scene holds the **square with the Well** and **the first district** (M10 goal; MASTER_PLAN
  §6 `scenes/town/al_nadra.tscn`). The Well stays in the square, at the town's heart (WORLD.md, The
  setting), and keeps today's behaviour: "Go down the Well" is refused in the evening and at night
  (`calendar.md`, The Well in the real game).
- Humaid walks it with the existing controller; the hammer does not swing in town
  (`courtyard_test.gd`: `strike_enabled = false`). The bag ([I]/Back), calendar HUD and pause menu are
  present as in the courtyard.
- Town saving happens only at the town's fixed safe spot (Humaid's home) (DECISIONS 2026-12-01, "Saving
  ONLY at safe spots"; `save.md` §6). "Sleep until tomorrow" at the home spot is a long rest + next morning
  (`calendar.md`).
- Grey-box look: buildings and plots are code-built boxes in the town palette (warm sand, terracotta,
  palm green, teal tile, indigo, brass; `ART_STYLE.md`), coral-stone and mud-brick massing, shaded
  courtyards, wind towers (*barjeel*) where a building has one (WORLD.md, The setting).
- **Cultural care (mandatory):** no religious building, practice or symbol is a plot, a `BuildingDef`, an
  interactable or a prop with gameplay; no Orientalist dressing (`cultural-care` skill, "Never").
- **[Proposal — Kayed to decide] (Q1) Scene:** **A** — `al_nadra.tscn` replaces the courtyard as *the*
  town everywhere (boot "New game", `SceneRouter` "to town", climbing out of the Well); the courtyard
  test scene stays as a dev-only sandbox. **B** — keep the courtyard as town until M14 and reach the
  district through it. Recommend A.
- **[Proposal — Kayed to decide] (Q2) Home safe spot:** **A** — Umm Saif's house on a fixed, non-buildable
  lot at the edge of the square (Humaid wakes in her house in the prologue, CHAPTERS.md Prologue step 6).
  **B** — a plain "Home" marker in the square like today's stand-in.
- **[Proposal — Kayed to decide] (Q3) District name:** working id `district_1`. Display name options:
  **A** "the Well quarter" (*fereej al-bir*, using the Emirati word for a neighbourhood); **B** "the old
  fereej". Avoid any name borrowed from a real place.

### R3. Data definitions (custom Resources with stable string ids; MASTER_PLAN §5.3)

Every definition has a stable `id`; saves store ids, never resource paths (MASTER_PLAN §5.3).

**`DistrictDef`** — `id`, `display_name`, `plots: Array[PlotDef]` (or plot ids).

**`PlotDef`** — `id` (unique in the game), `district_id`, `size`, `allowed_categories:
Array[StringName]`, a placement transform in the town scene (position + facing of the lot).

**`BuildingDef`** — `id`, `display_name`, `category`, `size`, `cost: {item id → count}`, `needs_water:
bool`, `housing_slots: int`, `work_slots: int` (M10 task list; fields named in the M10 checklist).

- `needs_water`, `housing_slots` and `work_slots` are **stored and shown in M10 but have no effect** until
  M11 (wet/dry) and M12 (residents).
- Per GDD §2.1 (marked proposal inside the approved GDD v1.3): "No water → no homes, gardens or
  workshops." So homes, elders' homes, gardens and workshops carry `needs_water = true`.

**Categories.** GDD §2.2 names the plot uses "houses, shops, gardens, elders' homes"; §2.1 also names
workshops.
- **[Proposal — Kayed to decide] (Q4) Category set:** **A** — four categories `home`, `elder_home`,
  `shop`, `garden`, with workshops inside `shop`. **B** — five, with `workshop` separate (it later brings
  a mentor home, GDD §3.1, so M21 may want to tell it apart). Recommend B.

**Plot size.** The M10 checklist gives plots a size but no rule.
- **[Proposal — Kayed to decide] (Q5) Size rule:** sizes `small`, `medium`, `large` (ordered 1, 2, 3).
  **A** — a building fits if its size is **≤** the plot's size. **B** — sizes must match exactly. Recommend
  B for M10 (the hand-crafted street keeps its proportions; GDD §2.2 "keeps the town hand-crafted and
  cohesive").

### R4. The first district's plots

- The district has **6–8 plots** (M10 task list).
- **Every plot must allow at least two buildings** that fit it, because M10's acceptance criterion is "can
  build and replace on every plot" (a plot with one possible building can never be replaced).
- **[Proposal — Kayed to decide] (Q6) Plot layout:** 7 plots, as below (category sets assume Q4 = B and
  Q5 = B).

| Plot | Size | Allowed categories | Example use |
|---|---|---|---|
| `d1_plot_1` | small | home, shop | family house or corner shop on the square side |
| `d1_plot_2` | small | home, garden | house or a small garden |
| `d1_plot_3` | medium | home, elder_home | a larger family house or an elder's house |
| `d1_plot_4` | medium | home, workshop | house or workshop |
| `d1_plot_5` | medium | workshop, elder_home | workshop or an elder's house |
| `d1_plot_6` | small | garden, shop | garden by the falaj line, or a shop |
| `d1_plot_7` | large | garden, elder_home | a date garden or a large elder's house |

### R5. Buildings available in M10

- **[Proposal — Kayed to decide] (Q7) Building list and costs** (Layer 1 materials only, since M10 pays
  materials and money is M24; values are first guesses for M14/M41 tuning). Names are Gulf (Khaleeji)
  everyday words, no clichés.

| Building id | Name | Category | Size | Cost | needs_water | housing | work |
|---|---|---|---|---|---|---|---|
| `house_coral` | Coral-stone house | home | small | 4 coral stone, 2 old timber | yes | 1 | 0 |
| `house_barjeel` | Wind-tower house | home | medium | 6 coral stone, 3 old timber, 2 rope | yes | 2 | 0 |
| `elder_house` | Elder's house with a courtyard | elder_home | medium | 6 coral stone, 4 old timber, 2 iron nails | yes | 1 | 0 |
| `elder_house_large` | Elder's house with a majlis room | elder_home | large | 8 coral stone, 5 old timber, 2 iron nails | yes | 1 | 0 |
| `dukkan` | Corner shop (*dukkan*) | shop | small | 2 coral stone, 3 old timber, 1 rope | no | 0 | 1 |
| `workshop` | Workshop | workshop | medium | 3 coral stone, 4 old timber, 3 iron nails | yes | 0 | 2 |
| `garden_small` | Kitchen garden | garden | small | 2 old timber, 2 rope | yes | 0 | 1 |
| `garden_dates` | Date garden with an *arish* shade | garden | large | 4 old timber, 3 rope, 1 iron nails | yes | 0 | 2 |

  (The "majlis room" of a private house is a home's sitting room, not the town majlis of M13.)
- **[Proposal — Kayed to decide] (Q8) Unlocks:** **A** — every building above is available from the
  first day of M10. **B** — some are gated by story flags (e.g. the workshop after Khalfan comes home,
  `dungeon-building.md` R7). Recommend A for M10; gating is chapter content (M27).

### R6. Plot interaction and the build menu

- Each plot has an interactable on the one action button (DECISIONS 2026-12-01 "One action button").
  Prompt: empty plot → "Build here"; built plot → "Rework the <building>" [prompt wording: proposal, part
  of Q7].
- Opening the menu follows the dungeon build menu's modality: only with free control (no other menu,
  travel, hand-off or pause), it pauses the tree and pushes the MENU input mode; the bag cannot open while
  it is open; [B]/Esc/pause closes it (pattern from `dungeon-building.md` R3).
- The menu lists the buildings that **fit this plot** (allowed category and size, R3). Each entry reads
  "Name — cost" or, when disabled, "Name — reason" (same pattern as the dungeon menu). Reasons, checked in
  this order:
  1. time: the reason from `Calendar.can_do(<build activity>)` (e.g. "It's night. Time to rest.");
  2. already there: "already built here" (only on a built plot, for the building that stands there);
  3. materials: "needs " + `BuildRules.cost_text(missing)`.
- Entries also show size and category; `needs_water` and slot counts are shown as plain facts
  ("needs water", "homes 2") without effect in M10.

### R7. Building on an empty plot

Confirming an entry runs, in order, and stops at the first refusal **without changing anything**
(pattern of `dungeon-building.md` R3, "Confirm rechecks everything at the moment of building"):
1. The plot is empty and the building fits it (category + size).
2. `Calendar.can_do(<build activity>)` is "" (R9).
3. `BuildRules.pay(cost)` takes the **whole cost or nothing** (`dungeon-building.md` R3; `BuildRules`).
4. The building id is written to the plot in state (R10).
5. `Calendar.spend(<build activity>)` advances exactly one slot (M10 "building uses 1 slot"; GDD §5 "Town
   work (building, crafting, requests) = 1 slot each").
6. The grey-box building pops in (short scale-up, like dungeon structures) and a message names it.

If anything fails after step 3, the materials go back through `Inventory.give` (what doesn't fit goes to
the storeroom; DECISIONS 2026-12-02 "Full bag"), and state is unchanged.

- **[Proposal — Kayed to decide] (Q9) Material source:** **A** — the bag only, like dungeon building
  (`BuildRules.pay` spends the bag). **B** — the bag first, then the storeroom (`storage`), since the
  storeroom is "shared with town later" (`inventory-salvage.md` R3). Recommend B: hauling everything up in
  the bag to build in town is busywork, and the stash is already one global key.

### R8. Replacing (reworking) a building

- A built plot can be replaced with a different building that fits; this **refunds part of the old
  building's cost** (M10 task list).
- Same order as R7, with: (1) the new building differs from the one standing there; (3) the new cost is
  paid in full; then the refund of the old building is given with `Inventory.give` (never lost: overflow
  to the storeroom); (4) the plot's id is replaced.
- Withering never destroys buildings (GDD §2.3); replacement is a player choice, not a loss mechanic.
- **[Proposal — Kayed to decide] (Q10) Refund share:** **A** — r = 0.5, rounded down per item. **B** —
  r = 0.25. Recommend A.
- **[Proposal — Kayed to decide] (Q11) Does replacing cost a slot?** **A** — yes, 1 slot (it is town
  work, GDD §5). **B** — no. Recommend A.
- **[Proposal — Kayed to decide] (Q12) Can the refund pay for the new building?** **A** — no: the new
  cost must be affordable before the refund lands (simple, matches "pay whole or nothing"). **B** — yes:
  affordability uses held + refund. Recommend A.
- **[Proposal — Kayed to decide] (Q13) Clearing a plot back to empty:** **A** — not in M10 (only
  replace). **B** — allowed, refunds r of the cost, costs a slot.

### R9. Time cost

- Building and replacing use **one slot** (M10; GDD §5) through the calendar's single time path
  (`calendar.md`, "Moving time: the one path"; ADR-0004). Night allows nothing but sleep; a latched missed
  moon refuses everything ("The moon has passed.").
- A build never changes the day (morning → afternoon, afternoon → evening, evening → night), so it can
  never trigger the moon deadline or the weekly checkpoint mid-build.
- **[Proposal — Kayed to decide] (Q14) Which activity:** **A** — `town_outdoor` (construction is outdoor
  work, so the summer-afternoon rule applies: "Too hot to work outside on a summer afternoon."; GDD §5,
  `calendar.md`). **B** — `town_indoor`. Recommend A. Note: days 1–30 are summer (`calendar.md`), so in
  September building is possible only in the morning and evening.

### R10. State and persistence

- The plots' buildings are saved in `GameState.data["town"]`, today an empty dict with "no rules yet"
  (`save.md` §1). Buildings survive save/load (M10 acceptance).
- Project rule (CLAUDE.md): any new `GameState` key ⇒ bump `SaveMigrations.CURRENT`, add a migration,
  validation and a test.
- Saved ids are untrusted: on load each plot id and building id is checked against the definitions and
  the fit rules before anything is built (same stance as `world.built`, ADR-0005).
- **[Proposal — Kayed to decide] (Q15) Shape and version:** `town = {plots: {plot id → building id}}`
  (empty plots absent); schema **v11**; migration v10→v11 adds `town.plots = {}` and keeps any other
  `town` fields; validation rejects a plot id not in any `DistrictDef`, a building id not in the
  definitions, or a building that does not fit its plot.
- The scene rebuilds every plot's grey box from state on `_ready` and on `EventBus.state_loaded`.
- **[Proposal — Kayed to decide] (Q16) Event:** add `EventBus.town_changed(plot_id)` so M11/M12/HUD can
  react without reaching into the scene (MASTER_PLAN §4 "systems talk through GameState and EventBus").

## Formulas

Variables used below:

| Symbol | Meaning | Type / range | Source |
|---|---|---|---|
| `cost_i(b)` | count of item i in building b's cost | int ≥ 0 (proposed values 0–8) | Q7 proposal |
| `held_i` | count of item i available to pay (bag, or bag + storeroom if Q9 = B) | int 0–99 in bag; storeroom uncapped | `inventory-salvage.md` |
| `r` | refund share on replace | 0 ≤ r < 1 ("part of the cost"); proposed 0.5 | M10; Q10 proposal |
| `S` | slots a build or replace uses | 1 | M10, GDD §5 |
| `N_plots` | plots in district 1 | 6–8; proposed 7 | M10; Q6 proposal |
| `slots_open(day, path)` | slots in which the build activity may start that day | 0–3 | `calendar.md` |

**F1. Affordability (sourced, `BuildRules.missing`)**
`missing_i = max(0, cost_i(b) − held_i)`; the building is affordable iff every `missing_i = 0`.
Example: workshop (3 coral, 4 timber, 3 nails) with 5 coral, 2 timber, 3 nails held → missing {old timber: 2}
→ entry reads "Workshop — needs 2 old timber".

**F2. Payment (sourced, `BuildRules.pay`)**: if affordable, `held_i −= cost_i(b)` for every i, else nothing
changes.

**F3. Replace refund [Proposal — Q10, Q12]**
`refund_i = floor(r × cost_i(old))`, given **after** the new cost is paid; overflow to the storeroom.
Net change per item: `Δ_i = refund_i − cost_i(new)`.
Example (r = 0.5): replace a wind-tower house (6 coral, 3 timber, 2 rope) with a workshop (3 coral,
4 timber, 3 nails):
- pay 3 coral, 4 timber, 3 nails;
- refund floor(3) = 3 coral, floor(1.5) = 1 old timber, floor(1) = 1 rope;
- net: coral 0, timber −3, rope +1, nails −3.

**F4. Time use (sourced rules; activity choice is Q14)**
Every build or replace advances exactly `S = 1` slot. Builds possible in one day:
`builds_max(day) = slots_open(day)`, with, for `town_outdoor`:
- non-summer town day: 3 (morning, afternoon, evening);
- summer town day (days 1–30 in chapter 1): 2 (morning, evening);
- dungeon day: 1 (the evening after coming back up, `calendar.md` rule 8) — which M13 will also want for
  the majlis.
Example: day 12 (12 Sep, summer): build in the morning → afternoon; a second build is refused ("Too hot…");
build in the evening → night. Two buildings that day.

**F5. Cost to fill the district vs salvage income [Proposal — illustration for tuning]**
`fill_i = Σ over plots cost_i(chosen building)`; `weeks_i = fill_i / salvage_week_i`.
Layer 1 section A's weekly salvage (sourced, `inventory-salvage.md` R4): old timber 3×3 = 9, rope 2×2 = 4,
iron nails 2×2 = 4, coral stone 3×2 = 6 per week.
Example fill with the Q7 costs, one legal layout for the R4 plots: coral houses on plots 1 and 2, a
wind-tower house on 3, a workshop on 4, an elder's house on 5, a corner shop on 6, a date garden on 7:
- coral 4+4+6+3+6+2+0 = 25 → 25 / 6 ≈ **4.2 weeks**;
- old timber 2+2+3+4+4+3+4 = 22 → 22 / 9 ≈ 2.4 weeks;
- rope 2+1+3 = 6 → 1.5 weeks; iron nails 3+2+1 = 6 → 1.5 weeks.
Chapter 1 has 44 days (≈ 6.3 weeks) to its moon on day 45 (`calendar.md`), and dungeon structures
(ladder, bridge, brace, rest spot) draw on the same piles. Coral stone is the bottleneck; with these
numbers a careful player fills the district in about 4–5 weeks. Battle loot (rot crawler: 1 coral stone)
adds a little. Real tuning is M14/M41.

## Edge Cases

- **Not enough materials:** the entry is disabled with "needs …" (F1); confirming is impossible; nothing
  is paid.
- **Time refused (night, summer afternoon under Q14 = A, missed moon latched):** the entry is disabled with
  the calendar's reason; nothing is paid, no slot moves.
- **Evening build:** allowed; time goes to night. The player can then only sleep (and cannot go down the
  Well, which is refused in the evening anyway).
- **Replacing with the same building:** refused ("already built here"); no cost, no slot.
- **Refund does not fit the bag:** the overflow goes to the storeroom and the message says so
  (`Inventory.give`, DECISIONS "Full bag"). Nothing is ever lost.
- **Payment taken but placing fails** (e.g. a definition went missing): materials are given back with
  `Inventory.give`; no slot is spent; state unchanged.
- **Menu open while time changes or a load happens:** the menu closes on `EventBus.state_loaded` and on
  any slot change it did not cause, and the plot is re-read from state before confirming (recheck rule, R7).
- **Scene transition in flight** (`SceneRouter.is_transitioning()`): the plot prompt and the menu refuse,
  like the dungeon build menu.
- **Save with an unknown plot or building id** (hand-edited or from a removed definition): validation
  refuses the save with a readable reason (Q15); removing content later needs its own migration. 
- **Old save (v10) loaded:** migration adds an empty `town.plots`; every plot is empty.
- **Building that `needs_water` on a plot with no water:** allowed in M10 (no water system yet). From M11
  it shows as dry and does not work (M11 task list). [Proposal — part of Q17: should M10 already warn
  "will need water"?]
- **District withered (M19):** not possible in M10. When it is, buildings are never deleted (GDD §2.3).
- **Two plots, one building id:** allowed (several coral houses in one street).

## Dependencies

**This system uses (built GDDs) — and what each must provide**
| System | Must provide | Status |
|---|---|---|
| Materials, inventory & salvage (`design/gdd/inventory-salvage.md`) | `Inventory.give` (overflow to the storeroom), `Items` ids and display names, `Storage` (if Q9 = B: a combined spend from bag then storeroom), the four Layer 1 materials, weekly salvage refill (F5) | built; a combined bag+storeroom pay would be new (Q9) |
| Dungeon building (`design/gdd/dungeon-building.md`) | `BuildRules.missing / pay / cost_text` (whole cost or nothing), the build-menu modality pattern (pause, MENU input mode, recheck on confirm, refund on failure), the grey-box pop-in | built; `BuildRules` is reused as is |
| Calendar & time (`design/gdd/calendar.md`) | `Calendar.can_do` / `spend` for `town_outdoor` (or `town_indoor`), refusal texts, summer rule, `slot_changed` / `state_loaded` events, the Well's time check | built; its Dependents list already names "town building slot cost (M10)" |
| Save & load (`design/gdd/save.md`) | `GameState.data["town"]`, `StateSchema` validation for the new shape, a v10→v11 migration step, `before_save` / `state_loaded`, saving only at the town home safe spot | built; needs the v11 step and validation (Q15) |
| Scene flow & input (ADR-0001, ADR-0002) | `SceneRouter` (to town, `resume_saved`, `is_transitioning`), `InputMode`, `PauseLock` | built |
| Town stand-in (`scripts/main/courtyard_test.gd`) | the Well interactable and time check, home safe spot, HUD, bag, pause menu — carried over into the new town scene | built (dev scene) |

**Systems that will use this (not built yet)**
- **Falaj routing (M11):** plot positions for the grid, `needs_water`, a building's wet/dry state; the
  Well as a destination for "water to the Well".
- **Residents, seal & blueprints (M12):** `housing_slots` / `work_slots`, per-district building list,
  the blueprint overlay ghosting buildings onto plots, alignment ("favoured families housed"); people
  brought home from the dungeon (`dungeon-building.md` R7) becoming residents.
- **Majlis (M13)** and **one full week (M14):** town slots compete with evenings and the day loop.
- **Withering surges (M19):** per-district withered state on top of the buildings.
- **Mentors (M21):** rebuilt workshops bring masters back (GDD §3.1).
- **Economy (M24):** stipend and blueprint bonus funding, goods from districts, money costs.
- **Town art (M37):** replaces grey boxes per `BuildingDef`.

**Bidirectional follow-up (not done here; this task edits no other file):** when this draft is approved,
add Town district & plots to the Dependents lists in `inventory-salvage.md`, `dungeon-building.md` and
`save.md` (`town` key), and point `design/gdd/systems-index.md` row 10 at this file.

## Tuning Knobs

All proposed values live in data (`data/town/**/*.tres` and, for shares, a balance resource), never in
code (MASTER_PLAN §5.3).

| Knob | Proposed value | Safe range | Affects | Source |
|---|---|---|---|---|
| Plots in district 1 | 7 | 6–8 | how full a street feels; total cost (F5) | M10 range; value Q6 |
| Building costs | Q7 table | 1–10 per item for Layer 1 buildings | pace of rebuilding vs dungeon structures | Q7 |
| Refund share `r` | 0.5 | 0.25–0.75 (must stay < 1: "part of the cost") | how freely players experiment with layouts | Q10 |
| Slots per build / replace | 1 | fixed at 1 | town vs dungeon vs majlis pressure | M10, GDD §5 (not a knob in practice) |
| Build activity | `town_outdoor` | `town_outdoor` / `town_indoor` | whether summer afternoons allow building | Q14 |
| Housing / work slots per building | Q7 table | 0–3 | resident capacity (M12) | Q7 (no effect in M10) |
| `needs_water` per building | Q7 table | bool | what a dry district can hold (M11) | GDD §2.1 |
| Plot sizes / allowed categories | Q6 table | each plot ≥ 2 fitting buildings | variety and the "replace on every plot" rule | R4 |

## Acceptance Criteria

**Automated (GUT; `tests/logic/test_town_rules.gd` and a save test)**
1. **Fit:** for every plot, a building is accepted iff its category is in the plot's allowed categories and
   its size passes the size rule (Q5); a mismatch is refused with a reason.
2. **Every plot is replaceable:** for every `PlotDef` in district 1, at least two `BuildingDef`s fit it
   (data test over all `.tres`).
3. **District size:** district 1 has between 6 and 8 plots and every plot id is unique.
4. **Whole cost or nothing:** with one material one short, a build leaves the bag (and storeroom)
   unchanged and the plot empty; with exactly enough, the bag drops by exactly the cost.
5. **Refund:** replacing building X with Y pays Y's full cost and gives back `floor(r × cost(X))` per
   item (F3 worked example as a test); refund overflow lands in the storeroom.
6. **Same building refused:** replacing with the building already there changes nothing (no cost, no
   slot).
7. **One slot:** a successful build or replace advances the calendar by exactly one slot; a refused one
   (no materials, wrong fit) advances none.
8. **Time refusals:** at night, and (if Q14 = A) on a summer afternoon, a build is refused with the
   calendar's text and nothing is paid.
9. **Persistence:** build 3, replace 1, save, reset state, load → the same plot → building map.
10. **Migration:** a v10 save migrates to v11 with `town.plots = {}` and keeps other `town` fields;
    `SaveMigrations.CURRENT` is 11.
11. **Validation:** a save naming an unknown plot, an unknown building, or a building that does not fit
    its plot is refused with a readable reason.
12. **No time path bypass:** building never changes the day (no `day_advanced` emitted by a build).

**Playtest / evidence (Kayed's M10 steps; screenshots retained in `production/qa/evidence/`)**
13. From **New game (debug)** Humaid can walk the square and the whole district without getting stuck;
    the Well still works (and is refused in the evening).
14. Build 3 buildings, replace 1, save at home, reload: all four results are as left.
15. Each plot's prompt is reachable with the one action button; the menu opens, lists only fitting
    buildings, and shows costs/reasons legibly.
16. Screenshot of the square, the district with mixed built/empty plots, and the open build menu.
17. Kayed's answer to "does the town feel like a place even in grey boxes?" is recorded.
18. `bash tools/check.sh` is green.

## Open Questions

All are **[Proposal — Kayed to decide]**; recommendations in brackets.

1. **Q1 Town scene:** new `al_nadra.tscn` replaces the courtyard as the town (A), or keep the courtyard
   until M14 (B)? [A]
2. **Q2 Home safe spot:** Umm Saif's house on a fixed lot by the square (A) or a plain marker (B)? [A]
3. **Q3 District name:** "the Well quarter" / *fereej al-bir* (A) or "the old fereej" (B), or Kayed's own?
4. **Q4 Categories:** home, elder_home, shop, garden (A) or plus a separate workshop (B)? [B]
5. **Q5 Size rule:** building size ≤ plot size (A) or exact match (B)? [B]
6. **Q6 Plot layout:** 7 plots as in R4 — or 6 / 8, other mixes?
7. **Q7 Building list, costs, names, housing/work slots and prompt wording** (R5 table) — approve or adjust.
8. **Q8 Unlocks:** all buildings available in M10 (A) or some story-gated (B)? [A]
9. **Q9 Material source:** bag only (A) or bag then storeroom (B)? [B]
10. **Q10 Refund share:** r = 0.5 (A) or 0.25 (B)? [A]
11. **Q11 Replace costs a slot:** yes (A) or no (B)? [A]
12. **Q12 Refund counts toward affording the new building:** no (A) or yes (B)? [A]
13. **Q13 Clearing a plot to empty:** not in M10 (A) or allowed with refund and a slot (B)? [A]
14. **Q14 Build activity:** `town_outdoor` with the summer-afternoon ban (A) or `town_indoor` (B)? [A]
15. **Q15 Save shape:** `town.plots = {plot id → building id}`, schema v11, strict validation? [yes]
16. **Q16 Event:** add `EventBus.town_changed(plot_id)`? [yes]
17. **Q17 Water hint before M11:** should the M10 menu already say "needs water" on such buildings, or stay
    silent until water exists? [show it as a plain fact]
