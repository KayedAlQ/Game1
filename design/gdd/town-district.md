# Town District & Plots — Design Document

---
**Status**: Approved by Kayed 2026-12-03 (remaining open questions listed)
**Milestone**: M10 · Town grey-box: district & plots (`docs/milestones/M10_town_greybox.md`)
**Doc type**: Forward design (the system is not built yet)
**Date**: 2026-12-03 (first draft and update the same day)
**Implements pillar**: 2 · Town building ("water + people = the seal")

**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override everything older)
- `docs/design/DECISIONS.md` — the **2026-12-03** rows (real town scene and the Well quarter; town
  building takes people and time; half refund on replace; falaj dug like buildings; naming of blueprints vs
  room sketches; district view checklist; majlis in ruins; daily rhythm; rewind at the week's start; town
  size (M10); site crates; the mason Ustad Juma; helpers; cancelling mid-build and rewind; Humaid on site;
  build times and queue — the last row also approves this GDD), and
  the older rows 2026-12-01 "Saving ONLY at safe spots", "Rests, D&D style"; 2026-12-02 "Calendar (M07)",
  "Built rooms + blueprints (M08 playtest 2)", "Inventory (M09)", "Full bag (M09 review)".
- `docs/design/GDD.md` v1.3: §2.1 Core, §2.1b Blueprints & endings, §2.2 Placement, §2.3 Withering surges,
  §3.1 mentors, §5 Calendar & time, §7 Crafting & economy, §7b, §8 Core loop, §9.
- `docs/MASTER_PLAN.md`: §2 Pillars, §4 Systems table (Town row), §5.2 Code structure, §5.3 Data
  architecture, §8.1 MVP, §10 Risks, §11 milestones M10–M14, M19, M24, M37.
- `docs/milestones/M10_town_greybox.md` (and M11–M14 for scope boundaries).
- `docs/story/WORLD.md` (The setting, The Withering), `docs/story/CHAPTERS.md` (Prologue, Chapter 1),
  `docs/story/CHARACTERS.md` (Hamdan), `docs/ART_STYLE.md` (town palette, cultural line),
  `.claude/skills/cultural-care/SKILL.md`.
- Built systems: `design/gdd/inventory-salvage.md`, `design/gdd/calendar.md`, `design/gdd/save.md`,
  `design/gdd/dungeon-building.md`; current town stand-in `scripts/main/courtyard_test.gd`.
- Sibling drafts: `design/gdd/residents-seal.md` (M12 — residents, their **homes and jobs**),
  `design/gdd/falaj-routing.md` (M11), `design/gdd/majlis-bonds.md` (M13), `design/gdd/one-week.md` (M14).
---

## Changes 2026-12-03

What changed after Kayed's decisions today, in plain words:

- **Building is no longer instant.** You now *plan* a building on a plot (free, as many plans as you like),
  and the town's own workers build it over several days.
- **Site crates (replaces "paid when work starts, bag then storeroom").** Each plan gets a small materials
  crate beside its plot. Humaid fills it by hand from the bag, or with one "fill from storeroom" button.
  What is in a crate is kept for that building only. Nothing is ever taken from the bag or storeroom
  automatically. Work starts by itself once Humaid has given the word, the crate is full and a builder is
  free. Cancelling a plan before work starts sends everything in its crate back to the storeroom in full.
- **Workers build, Humaid organises.** Small buildings need one builder. Medium and large ones take one
  builder plus helpers: each helper is worth half a builder, at most 2 on a medium and 4 on a large. Any
  resident can help; their own job pauses, and the helper list shows what each person is doing. M10 uses
  4 placeholder neighbours until M12. Organising (plan, fill crates, give the word) costs no slot; Humaid
  can help on medium/large builds for one slot, worth one helper.
- **Queue:** first started, first built; a plan whose crate isn't full is skipped; Humaid can move a plan
  to the front.
- **Bigger buildings take longer:** small 4, medium 8, large 12 work points — with Ustad Juma alone about
  1 / 2 / 3 days. **Summer is slower:** builders work the morning only, so it takes twice the days.
- **One builder from day 1: Ustad Juma, the quarter's mason** — a quiet widower who kept repairing his
  neighbours' homes after the Withering for nothing; proud of his trade, shy about praise. So, at the
  start, one building goes up at a time.
- **Town size confirmed:** the Well quarter has **8 plots**; 3 start as lived-in houses with **10 people on
  day 1**, about **18 when full** (old Q6, Q33, Q34 answered).
- **Replacing or removing a town building gives back half its materials.** Removing is instant (half to
  the storeroom). **Cancelling mid-build** is allowed: progress lost, half the materials back. The
  **weekly rewind** puts construction back to the week's checkpoint (progress, crates, materials).
  (Dungeon structures stay permanent; that is unchanged.)
- **The town is a real new scene**, not the old test courtyard. The first district is **the Well quarter
  (Fereej al-Bir)**, home to about 15–20 people when fully built. Many townsfolk already live there on day 1,
  so a few plots start with lived-in houses.
- **Who lives where and who works where** is now owned by the residents doc (`residents-seal.md`); this doc
  owns plots, plans and the construction/worker system, which the falaj (Hamdan and helpers) will reuse.
- **Approved by Kayed (2026-12-03)** with these changes. Answered questions are marked; the ones still open
  (Q2, Q4, Q5, Q7, Q8, Q12, Q15–Q17, Q21, Q37, Q39, Q40, and surges in Q28; Q35, Q36 and Q38 were
  answered yes later on 2026-12-03 — "Falaj crew" and "Falaj details") are listed under Open Questions.

> **How to read this draft.** Plain statements are rules taken from the sources above, with the source
> named. Anything the sources do not settle is marked **[Proposal — Kayed to decide]**, gives one or two
> options, and is listed again under Open Questions (Q-numbers). Nothing marked as a proposal is a rule
> until Kayed approves it.

## Summary

Al-Nadra gets its first real town scene: the square with the Well, and **the Well quarter (Fereej
al-Bir)**, a district of fixed plots where townsfolk already live. At a plot Humaid **plans** what goes
there (free), and a small **site crate** appears beside the plot. Humaid fills the crate with the plan's
materials — by hand from his bag, or with one "fill from storeroom" button; what is in a crate is kept for
that building only. Once he has given the word, the crate is full and the quarter's **builder** (Ustad
Juma, the mason) is free, work starts by itself with any **helpers**, the crate is used up, and the
building rises over one or more days — slower in summer, when no one works in the afternoon heat. Buildings stay (saved); a building can be
replaced or removed for half its materials back. Water, residents' homes and jobs, the seal and the
blueprint overlay come in M11–M12; this milestone builds the ground they stand on and the people-and-time
construction loop.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: Inventory & salvage, Calendar, Save,
> Residents (M12, for helpers)

## Overview

The town-district system owns **districts, plots, plans, construction work and the buildings on plots**
(MASTER_PLAN §4, Town row). Placement is fixed: each district has hand-placed plots, and the player decides
*what* goes on each plot (GDD §2.2). Building takes **people and time** (DECISIONS 2026-12-03): plans are
free, materials go into a **site crate** beside the plot (filled by hand, kept for that building), work
starts once the crate is full, a builder (plus helpers for bigger buildings) does the work over days, and
summer afternoons are lost to the heat. M10 delivers the grey-box version: one walkable town scene
(square + Well + the Well quarter), the data definitions (`DistrictDef`, `PlotDef`, `BuildingDef`, plus a
small worker definition), the plan / site crate / start-work / help / replace / remove interactions, the construction
progress that ticks with the calendar, half refunds, and persistence. The definitions already carry the
fields later milestones need (`needs_water`, housing/work slots) so M11 (falaj) and M12 (residents, seal,
blueprints) plug in without reshaping the data. The construction rules (crate fill, progress, finish, refund) live
in node-free classes (`TownRules`, `ConstructionRules`) so they are unit-testable headless (MASTER_PLAN §5.2;
M10 files list `scripts/logic/town_rules.gd`). Residents' homes and jobs are specified in
`design/gdd/residents-seal.md`; this doc only says who can work on a build.

## Player Fantasy

Humaid is a nervous young craftsman standing in a ruined town that people still love — and still live in.
Each plot is a promise: a family's house with a wind tower, a workshop that will bring a master home, a
garden under the palms. The fantasy is **"I chose what this street becomes, and the street built it with
me"**: walk up to an empty lot, chalk out a plan, stack the stone he hauled up from the Well into the crate
beside it, tell Ustad Juma to start, and come back up from the Well to find walls rising where there was
rubble this morning. Building is something the *town* does, not a spell Humaid casts: neighbours carry
stone, Ustad Juma sets the pace, and on a free morning Humaid can pick up
a trowel beside them. Kayed's playtest question for M10 is whether "the town feels like a place even in grey
boxes" (M10 "How Kayed tests this" step 3) — people living on the street from day 1 and work visibly in
progress both serve that. Later milestones add the weight (water decides *what* a district can be, people
decide *how strong* it holds, GDD §2.1).

## Detailed Rules

### R1. Scope of M10 (in) and later milestones (out)

**In scope (M10 task list, as changed by DECISIONS 2026-12-03):** a new town scene with the square, the
Well and the Well quarter, walkable with Humaid; `DistrictDef`, `PlotDef`, `BuildingDef`, `WorkerDef`;
plotting a plan at a plot; its site crate (put in from the bag, fill from the storeroom, reserved
contents); starting work (word given + crate full + builder free → crate used up → construction site
appears → progress over shifts → building finishes, persisted); the builder, Ustad Juma; helpers (a stand-in pool of 4 placeholder neighbours until M12, R7); Humaid
helping for a slot; replacing and removing a building with a half refund; tests for placement rules, costs,
durations and persistence.

**Out of scope, with pointers:**
| Not in M10 | Where |
|---|---|
| Falaj grid, water flow, wet/dry buildings, "water to the Well"; the falaj keeper (Hamdan) and helpers digging (reuses this doc's worker system) | M11 Falaj routing (`design/gdd/falaj-routing.md`) |
| Residents, **homes and jobs** (each resident needs a home + one job), wellbeing, seal strength, Al-Muhsin's blueprint overlay and alignment, the district view checklist, people brought home from the dungeon becoming residents | M12 Residents, seal & blueprints (`design/gdd/residents-seal.md`) |
| Majlis scene and evenings; rebuilding the majlis from ruins as an early town goal | M13 Majlis & basic bonds (`design/gdd/majlis-bonds.md`); the rebuild itself uses this doc's construction system (Q32) |
| Town-as-menu reminder, night summary, week summary, day loop wiring | M14 One full week (`design/gdd/one-week.md`) |
| Withering surges, withered/restored districts | M19 Withering surges (GDD §2.3) |
| Mentors returning with workshops | M21 Mentors & Humaid's skills (GDD §3.1) |
| Stipend, money costs, goods, souq | M24 Economy (GDD §7) |
| Final town art (buildings, falaj, palms, fort, souq) | M37 Town environment |
| More districts | later chapters (CHAPTERS.md Ch2 "a second district") |

### R2. The town scene

- **A real town scene replaces the test courtyard from M10** (DECISIONS 2026-12-03; answers old Q1 = A).
  The new scene (`scenes/town/al_nadra.tscn`, MASTER_PLAN §6) is *the* town everywhere: boot "New game",
  `SceneRouter` "to town", climbing out of the Well. The courtyard test scene may remain only as a dev
  sandbox.
- It holds the **square with the Well** and **the first district, the Well quarter (Fereej al-Bir)**
  (DECISIONS 2026-12-03; answers old Q3). The Well stays in the square, at the town's heart (WORLD.md, The
  setting).
- **It is a lived-in town.** Many townsfolk live in the quarter from day 1, and more come home as rescued
  lost people (DECISIONS 2026-12-03). Some plots therefore start with standing, lived-in houses (R4).
- **The town is the menu** (DECISIONS 2026-12-03, Daily rhythm): Humaid walks to things — plots, the
  builder, the Well, home — rather than choosing from a list. A small reminder of options is M14's
  (`one-week.md`).
- **Delves start in the morning only** (DECISIONS 2026-12-03). "Go down the Well" is refused at any other
  slot; the calendar's `dungeon` activity rule (`calendar.md`) is tightened accordingly by M14 / the
  calendar doc, not here.
- Humaid walks it with the existing controller; the hammer does not swing in town
  (`courtyard_test.gd`: `strike_enabled = false`). The bag ([I]/Back), calendar HUD and pause menu are
  present as in the courtyard.
- Town saving happens only at the town's fixed safe spot (Humaid's home) (DECISIONS 2026-12-01, "Saving
  ONLY at safe spots"; `save.md` §6). "Sleep until tomorrow" at the home spot is a long rest + next morning
  (`calendar.md`).
- Grey-box look: buildings and plots are code-built boxes in the town palette (warm sand, terracotta,
  palm green, teal tile, indigo, brass; `ART_STYLE.md`), coral-stone and mud-brick massing, shaded
  courtyards, wind towers (*barjeel*) where a building has one (WORLD.md, The setting). A **plan** shows as a
  pale chalk outline on the plot with its **site crate** (a small grey-box crate at the plot's edge, R6a);
  a **site under construction** shows as low walls with a palm-trunk scaffold and a stone pile, rising in
  steps with progress (R8).
- **Cultural care (mandatory):** no religious building, practice or symbol is a plot, a `BuildingDef`, an
  interactable or a prop with gameplay; no Orientalist dressing (`cultural-care` skill, "Never"). Ustad
  Juma and the helpers are full people with dignity — skilled craftsmen and neighbours, never props or
  comic labour.
- **[Proposal — Kayed to decide] (Q2) Home safe spot:** **A** — Umm Saif's house on a fixed, non-buildable
  lot at the edge of the square (Humaid wakes in her house in the prologue, CHAPTERS.md Prologue step 6).
  **B** — a plain "Home" marker in the square like today's stand-in. Recommend A.

### R3. Data definitions (custom Resources with stable string ids; MASTER_PLAN §5.3)

Every definition has a stable `id`; saves store ids, never resource paths (MASTER_PLAN §5.3).

**`DistrictDef`** — `id` (`fereej_al_bir`), `display_name` ("the Well quarter"; Arabic name *Fereej
al-Bir*), `plots: Array[PlotDef]` (or plot ids).

**`PlotDef`** — `id` (unique in the game), `district_id`, `size`, `allowed_categories:
Array[StringName]`, `start_building` (building id standing on day 1, or empty), a placement transform in
the town scene (position + facing of the lot).

**`BuildingDef`** — `id`, `display_name`, `category`, `size`, `cost: {item id → count}`, `needs_water:
bool`, `housing_slots: int`, `work_slots: int` (M10 checklist), and `work_points: int` (how much work it
takes, F1; derived from size by default).

**`WorkerDef`** [Proposal — part of Q21] — `id`, `display_name`, `role` (`builder` | `falaj_keeper`),
`present_from_day: int`. In M12 each worker is also a `ResidentDef` (their **job** is builder / falaj
keeper; `residents-seal.md` R2/R4); M10 needs only the role.

- `needs_water`, `housing_slots` and `work_slots` are **stored and shown in M10 but have no effect** until
  M11 (watered or dry — a simple yes/no, DECISIONS 2026-12-03 "Falaj") and M12 (homes and jobs).
- Per GDD §2.1 (marked proposal inside the approved GDD v1.3): "No water → no homes, gardens or
  workshops." So homes, elders' homes, gardens and workshops carry `needs_water = true`.

**Categories.** GDD §2.2 names the plot uses "houses, shops, gardens, elders' homes"; §2.1 also names
workshops.
- **[Proposal — Kayed to decide] (Q4) Category set:** **A** — four categories `home`, `elder_home`,
  `shop`, `garden`, with workshops inside `shop`. **B** — five, with `workshop` separate (it later brings
  a mentor home, GDD §3.1, so M21 may want to tell it apart). Recommend B.

**Size.** Sizes are `small`, `medium`, `large` (ordered 1, 2, 3). Size now also sets **who can work** on a
building and **how long it takes** (R7, F1): Kayed's "small" = `small`; "house ~2 days" = `medium`; "big
3+" = `large`.
- **[Proposal — Kayed to decide] (Q5) Size rule:** **A** — a building fits if its size is **≤** the plot's
  size. **B** — sizes must match exactly. Recommend B for M10 (the hand-crafted street keeps its
  proportions; GDD §2.2 "keeps the town hand-crafted and cohesive").

### R4. The Well quarter's plots

- The district is **the Well quarter (Fereej al-Bir)**, about **15–20 residents when fully built**
  (DECISIONS 2026-12-03). **Town size (Kayed, 2026-12-03, "Town size (M10)"): 8 plots; 3 start as lived-in
  houses with 10 people on day 1; about 18 people when full.** The 15–20 target is reached through
  household sizes (R5 housing slots). Homes and jobs themselves are `residents-seal.md`'s.
- **Some plots start built:** townsfolk live there from day 1 (DECISIONS 2026-12-03). Those plots have a
  `start_building` and count as ordinary built plots (they can be replaced or removed once nobody lives in
  them, Edge Cases).
- **Every plot must allow at least two buildings** that fit it, so every plot can be replaced (M10
  acceptance "can build and replace on every plot").
- **Plot layout:** 8 plots, 3 starting with lived-in houses — the counts are Kayed's (2026-12-03; Q6, Q33,
  Q34 answered). Which plot is which size and the category sets per plot are still **[Proposal — Kayed to
  decide]** (they assume Q4 = B and Q5 = B).

| Plot | Size | Allowed categories | Day 1 | Example use when full |
|---|---|---|---|---|
| `fb_plot_1` | small | home, shop | coral-stone house, lived in (3 people) | stays a home |
| `fb_plot_2` | medium | home, elder_home | wind-tower house, lived in (5 people; Ustad Juma's family) | stays a home |
| `fb_plot_3` | small | home, garden | empty (cleared rubble) | coral-stone house |
| `fb_plot_4` | medium | home, workshop | empty | wind-tower house |
| `fb_plot_5` | medium | workshop, elder_home | empty | workshop |
| `fb_plot_6` | small | garden, shop | empty | corner shop |
| `fb_plot_7` | large | garden, elder_home | empty | date garden |
| `fb_plot_8` | medium | home, elder_home | elder's house, lived in (2 people) | stays an elder's house |

  Day 1: 3 + 5 + 2 = **10 residents** (Kayed's day-1 count). Full with the example use: + 3 + 5 = **18
  residents** (Kayed's "about 18"; inside 15–20). Who exactly lives where is `residents-seal.md` (its OQ 5/6).

### R5. Buildings available in M10

- **[Proposal — Kayed to decide] (Q7) Building list, costs, housing/work slots** (Layer 1 materials only,
  money is M24; values are first guesses for M14/M41 tuning). Housing slots are **people**, raised from the
  first draft so the quarter can hold 15–20. Work slots are jobs offered (residents need one job each,
  `residents-seal.md`). Names are Gulf (Khaleeji) everyday words, no clichés.

| Building id | Name | Category | Size | Cost | needs_water | housing | work |
|---|---|---|---|---|---|---|---|
| `house_coral` | Coral-stone house | home | small | 4 coral stone, 2 old timber | yes | 3 | 0 |
| `house_barjeel` | Wind-tower house | home | medium | 6 coral stone, 3 old timber, 2 rope | yes | 5 | 0 |
| `elder_house` | Elder's house with a courtyard | elder_home | medium | 6 coral stone, 4 old timber, 2 iron nails | yes | 2 | 0 |
| `elder_house_large` | Elder's house with a majlis room | elder_home | large | 8 coral stone, 5 old timber, 2 iron nails | yes | 3 | 0 |
| `dukkan` | Corner shop (*dukkan*) | shop | small | 2 coral stone, 3 old timber, 1 rope | no | 0 | 2 |
| `workshop` | Workshop | workshop | medium | 3 coral stone, 4 old timber, 3 iron nails | yes | 0 | 3 |
| `garden_small` | Kitchen garden | garden | small | 2 old timber, 2 rope | yes | 0 | 2 |
| `garden_dates` | Date garden with an *arish* shade | garden | large | 4 old timber, 3 rope, 1 iron nails | yes | 0 | 4 |

  (The "majlis room" of a private house is a home's sitting room, not the town majlis of M13.)
- **Unlocks (old Q8, partly answered):** the district view checklist rewards include **new buildings**
  (DECISIONS 2026-12-03, District view; `residents-seal.md`). So from M12 some buildings unlock as checklist
  rewards. **[Proposal — Kayed to decide]** the eight above are all available from day 1 in M10; checklist
  unlocks add further buildings later.

### R6. Plot interaction: plan, start, help, replace, remove

Each plot has an interactable on the one action button (DECISIONS 2026-12-01 "One action button"). The
prompt depends on the plot's state (R8):

| Plot state | Prompt | Actions in the plot menu |
|---|---|---|
| empty | "Plan a building" | plan (pick a fitting building) |
| planned | "Plan: <building> (crate n/m)" | start work · change plan · cancel plan; shows the crate's contents vs the cost |
| waiting | "Waiting: <building>" | shows why: "crate needs <X>" or "Ustad Juma is building the <X>" · change plan · cancel plan |
| under construction | "Building: <building> (n%)" | help for this slot (R7) · see helpers |
| built | "<building>" | plan a replacement · remove |
| built + replacement planned or waiting | "<building> → plan: <new> (crate n/m)" | start work (if not given yet) · change plan · cancel plan · remove |

The **site crate** beside a planned plot is its own interactable (R6a):

| Crate state | Prompt | Actions in the crate menu |
|---|---|---|
| not full | "Site crate: <building> (n/m)" | put in (from the bag) · fill from storeroom · shows what is still needed |
| full | "Site crate: <building> — full" | none (shows contents; "Waiting for the word" if Humaid has not given it) |

- Opening the menu follows the dungeon build menu's modality: only with free control (no other menu,
  travel, hand-off or pause), it pauses the tree and pushes the MENU input mode; the bag cannot open while
  it is open; [B]/Esc/pause closes it (pattern from `dungeon-building.md` R3).
- **Planning is free** (DECISIONS 2026-12-03): no materials, no time slot, any number of plots. One plan per
  plot. Making a plan places its empty **site crate** beside the plot (R6a). Changing or cancelling a plan
  that has not started costs nothing; its crate's contents go back as R6a says. The plan list shows only
  buildings that **fit this plot** (R3); each entry reads "Name — cost · size · ~days" so the player sees
  the price and the rough time before committing. Making a plan reserves nothing by itself; only what
  Humaid puts in the crate is reserved.
- **Starting work** = **giving the word** ("Humaid assigns the work and goes", DECISIONS 2026-12-03): Humaid
  chooses the helpers (R7) and confirms. This **does not spend a time slot** (Kayed, 2026-12-03: "organising
  is free" — planning, filling crates and giving the word cost no slot; answers Q19). The plan then joins the **builder's queue** (R7). Work actually begins
  by itself when the crate is full and the builder is free (R9); the crate's contents are used up then.
  The word **can be given before the crate is full** (the plan then waits with "crate needs <X>") (Kayed,
  2026-12-03 "Falaj details"; answers Q36).
- **Replacing:** a built plot can carry a plan for a different fitting building. The old building stands
  and works until the new work actually starts (R9 step 4).
- **Removing:** a built plot can be cleared back to empty (DECISIONS 2026-12-03 "can be replaced/removed";
  answers old Q13 = allowed). Removing refunds half (F4).
- The menu entries, when disabled, read "Name — reason" (pattern from the dungeon menu). Reasons, in order:
  1. lived-in: "Someone lives here." (replace/remove of an occupied home, M12; Edge Cases);
  2. already there: "already built here" (a replacement plan for the building that stands there);
  3. time (help only): the reason from `Calendar.can_do("town_outdoor")`.
  Materials are never a reason to refuse a *plan* or the word to start; a crate that is not full only makes
  a started plan wait.

### R6a. Site crates (DECISIONS 2026-12-03, "Site crates")

Kayed's decision replaces the earlier "paid when work starts, bag first then storeroom" rule (old R9 step 3,
old F5, Q9, Q30).

- **One crate per plan.** Every plan — on an empty plot, or a replacement plan on a built plot — has a
  small **site crate** beside its plot (grey box at the plot's edge). The crate exists from the moment the
  plan is made until work starts or the plan is cancelled.
- **Put in (from the bag).** At the crate, Humaid chooses materials from his bag. Only items **the plan
  still needs** are offered, and only **up to the amount still needed** (F5). Nothing else can go in.
- **Fill from storeroom.** One button moves **whatever is still missing** from the storeroom into the
  crate — as much as the storeroom has of each item (F5). It never takes from the bag.
- **Never more than the cost.** A crate never holds more of an item than the plan's cost of that item, and
  never an item that is not in the cost.
- **Reserved.** What is in a crate is **kept for that building only**: it is no longer in the bag or the
  storeroom, and it cannot be used for dungeon structures, crafting or anything else. Bag and storeroom
  counts everywhere (dungeon build menu, crafting, `BuildRules.missing`) do not include crate contents.
  The bag (inventory) screen shows one plain line **"In site crates: …"** (totals per item) so the player
  can see where materials went (Kayed, 2026-12-03 "Falaj details"; answers Q35).
- **Nothing is ever taken automatically.** No rule in this system takes materials from the bag or the
  storeroom on its own; materials move only when Humaid uses "put in" or "fill from storeroom".
- **Work starts** by itself at a check point (R10) when all three hold: Humaid has given the word (R6), the
  crate is **full** (holds the whole cost), and a builder is **free** (R9). At that moment the crate's
  contents are **used up** (the crate is emptied and disappears; the site appears).
  - Crate not full: the plan is **waiting** — "Waiting: crate needs <X>" (X = what is still needed, F5).
  - Builder busy: the plan is **waiting** — "Waiting: Ustad Juma is building the <X>".
- **Cancel a plan before work starts:** everything in its crate goes back **in full to the storeroom**
  (Kayed: "gives everything in its crate back in full"). The storeroom has no cap, so it always fits.
- **Change plan before work starts:** **[Proposal — Kayed to decide] (Q37)** items the new building also
  needs **stay in the crate**, up to the new building's cost; everything else goes back to the storeroom.
  Alternative: the whole crate goes back to the storeroom and the new plan starts empty. Recommend the
  first (less busywork).
- **Half refund** still applies only to removing or replacing a **standing** building (R11, F4). Cancelling
  **mid-build** is allowed and gives half the materials back (R11; Kayed, answers Q31); by then the crate
  has already been used up.
- **Weekly rewind:** crate contents are part of `town` state and are restored with everything else — each
  crate is back to exactly its checkpoint contents, and bag and storeroom are back to theirs (R12).
- **Falaj jobs:** a falaj (channel) plan also gets **a site crate at its start**, with the same rules (Kayed,
  2026-12-03 "Falaj crew"; answers Q38). The falaj specifics live in `falaj-routing.md`.

### R7. Workers: the builder, helpers and Humaid

- **The builder.** Every building needs exactly **one builder** (DECISIONS 2026-12-03). **One builder lives
  in the quarter from day 1: Ustad Juma, the mason** (DECISIONS 2026-12-03). A builder works on one
  building at a time, so with one builder **one building goes up at a time**; other started plans wait in
  his queue.
  - **Ustad Juma** (Kayed, 2026-12-03; answers Q20): a quiet widower who kept repairing his neighbours'
    homes after the Withering for nothing; proud of his trade, shy about praise. *Ustad* is the everyday
    Gulf title for a master craftsman; "mason" stays his trade (worker role `builder`). He is a full person
    with dignity (cultural care): his lines are brief and warm, he deflects thanks back to the work or the
    neighbours. Grey-box: a resident figure at the site while working, at home otherwise.
  - **[Proposal — Kayed to decide] (Q21) More builders:** how further builders arrive (a rescued lost
    person who was a mason, a checklist reward, a mentor in M21). M10 ships with Ustad Juma alone; the data
    supports more.
- **Helpers.** **Small buildings take the builder only. Medium and large buildings take 1 builder plus any
  helpers, and helpers speed the work up** (DECISIONS 2026-12-03; "big" = **medium and large**, Kayed,
  answers Q22).
  - **Any resident can help; their own job pauses while they help** (Kayed, 2026-12-03; answers Q23). A
    person helps on one build at a time. A resident's job is `residents-seal.md`'s; the paused output
    matters from M12/M24.
  - **The helper list shows what each person is currently doing** — their job, or "helping on the <X>"
    elsewhere (then not choosable) — so the player knows what they are pausing (Kayed, 2026-12-03).
  - **M10 stand-in pool:** until residents arrive in M12, M10 uses **4 placeholder neighbours** as the
    helper pool (Kayed, 2026-12-03); each shows a placeholder job line so the list rule above is already
    exercised.
  - **Helper worth and cap** (Kayed, 2026-12-03; answers Q18): a helper is worth **half a builder**
    (builder 2 work points per shift, helper 1), at most **2 helpers on a medium** and **4 on a large**
    building.
- **Humaid helps for a slot** (DECISIONS 2026-12-03). At a site under construction, "Help for this slot"
  spends one slot through `Calendar.spend("town_outdoor")` and adds one helper's work **at once** (the
  slot's own shift was already credited as it began; M10 playtest).
  It follows the outdoor rule: no help at night or on a summer afternoon ("Too hot to work outside on a
  summer afternoon…", `calendar.md`; old Q14 is answered by Kayed's summer rule for workers and this).
  **Humaid helps only on medium and large buildings, is worth one helper, and it costs him that slot**
  (Kayed, 2026-12-03; answers Q24). [Proposal — Kayed to decide] (Q40) he counts **on top of** the helper
  cap (so a full crew can still take him); alternative: he takes one of the capped places. Recommend on top.
- **Workers keep working while Humaid is away** — below in the Well, at the majlis, asleep. Time passing is
  what builds (R10).
- **The falaj reuses this.** "A falaj keeper (Hamdan) and helpers dig it, like buildings" (DECISIONS
  2026-12-03): the same worker, queue and progress rules apply with role `falaj_keeper` instead of
  `builder`; channel plans also use site crates, at their start (answers Q38). The falaj specifics live in
  `falaj-routing.md`.

### R8. Plot states

A plot is always in exactly one state:
1. **empty** — no building, no plan.
2. **planned** — a plan exists (on an empty or built plot) with its site crate; the word has not been
   given. The crate may already hold reserved materials (R6a).
3. **waiting** — Humaid has given the word but work has not begun: either the crate is not full ("crate
   needs <X>") or the builder is busy with another job (queued). The crate keeps its contents.
4. **under construction** — the builder has begun: the crate's contents were used up, progress counts up
   (F1–F3).
5. **built** — a building stands (from `start_building`, or a finished construction).

A built plot can also carry a plan (2) or a waiting replacement (3); the old building keeps standing in
those states.

### R9. Starting construction (the builder picks up the next job)

Whenever the builder is free and his queue is not empty, at every **check point** (R10) the system takes the
plans in queue order and, for the first one that can start, runs in order — stopping at the first refusal
**without changing anything** (recheck rule from `dungeon-building.md` R3):
1. The plot still holds this plan, and the building still fits the plot (category + size).
2. The building is not refused for any R6 reason (e.g. a lived-in home is not being replaced).
3. **The site crate is full** (DECISIONS 2026-12-03, "Site crates"; replaces the old "pay bag first, then
   storeroom" rule, old Q9/Q30). If not, this plan stays **waiting** with "Waiting: crate needs <X>" and the
   next plan in the queue is tried. Nothing is taken from the bag or the storeroom here, ever.
   If full, the crate's contents are **used up** (the crate is emptied and removed).
4. If it is a replacement, the old building comes down now and **half its cost is refunded** (F4) with
   `Inventory.give` (overflow to the storeroom; DECISIONS 2026-12-02 "Full bag"). The refund is given
   *after* the crate is used up, so it cannot pay for the new building [Proposal — old Q12 = A, still
   Kayed's to confirm].
5. The plot becomes **under construction** with progress 0, the builder and the chosen helpers are marked
   busy on it, and a message names it ("Ustad Juma has started the wind-tower house.").

If anything fails after step 3, the crate gets its contents back exactly and state is unchanged.

**Queue order** (Kayed, 2026-12-03; answers Q25): first started, first built; Humaid can move a waiting
plan to the front at the plot menu. A plan whose crate is not full is skipped (not blocking) so Ustad Juma
never idles behind it.

### R10. Time: work shifts, summer, check points

- **Work shifts.** Workers work in the **morning and the afternoon**; evenings belong to people (the majlis)
  and night to sleep. **In summer, workers do not work afternoons** (DECISIONS 2026-12-03; summer = May–Sep,
  `calendar.md`). **Summer = the morning shift only** (Kayed, 2026-12-03; answers Q26). So a non-summer
  day has 2 shifts, a summer day 1 (F3).
- **A shift's work shows as the shift begins** (Kayed, M10 playtest 2026-12-03: "the building should
  grow at the start of the day"): when time reaches a morning (or a non-summer afternoon), that shift is
  credited, whatever Humaid is doing — he wakes up and the walls are higher. A job that starts during a
  slot gets its first work at the next shift. A trip down the Well (morning → evening) credits the
  afternoon (if not summer); sleeping to the next morning credits that morning. This reads every move of the calendar's
  single time path (`calendar.md`, "Moving time: the one path"; ADR-0004) and never moves time itself.
- **Finishing:** when progress reaches the building's work points (F1), the plot becomes **built**, the
  builder and helpers are freed, and a message names it ("The wind-tower house is finished."). The grey box
  pops in (short scale-up, like dungeon structures). A building that finishes while Humaid is below is
  reported when he comes back up (the night / day summary is M14's).
- **Check points** (when the builder may pick up the next job, R9): when Humaid gives the word on a plan,
  when a crate becomes full (put in or fill from storeroom), after every calendar move (including the one
  that finishes a job), and on `EventBus.state_loaded`. A check point only reads crates; it never moves
  materials from the bag or storeroom (R6a).
- **Planning, filling a crate and starting work cost no slot** (R6, R6a). **Helping costs exactly one slot**
  (R7). Nothing here
  changes the day by itself, so construction can never trigger the moon deadline or the weekly checkpoint.
- **Daily rhythm fit** (DECISIONS 2026-12-03): delves start in the morning only; the evening is the majlis
  *or* one town task. Since planning and starting work are free, the "one town task" in the evening is for
  other town work (M13/M14); helping is never possible in the evening because workers do not work then.

### R11. Replace and remove refunds

- **Replacing or removing a town building refunds half its materials** (DECISIONS 2026-12-03; answers old
  Q10 = 0.5), rounded down per item (F4). Town buildings and falaj can be replaced/removed; **dungeon
  structures are permanent** (same row; `dungeon-building.md`).
- **Cancelling a plan before work starts is not a refund case:** its crate goes back **in full** to the
  storeroom (DECISIONS 2026-12-03, "Site crates"; R6a). The half refund applies only to a standing
  building or a build in progress.
- **Cancelling mid-build is allowed** (Kayed, 2026-12-03; answers Q31): progress is lost and **half the
  building's materials** come back (F4 share, rounded down per item) **to the storeroom**. For a
  replacement the old building is already gone, so the plot ends empty.
- Withering never destroys buildings (GDD §2.3); replacement and removal are player choices, not a loss
  mechanic.
- **Removal is instant** (Kayed, 2026-12-03; answers Q27): no slot, no workers; the plot is empty at once
  and the half refund goes **to the storeroom**.

### R12. State and persistence

- The town is saved in `GameState.data["town"]`, today an empty dict with "no rules yet" (`save.md` §1).
  Buildings, plans, **site crate contents**, queue and construction progress survive save/load (M10
  acceptance).
- Project rule (CLAUDE.md): any new `GameState` key ⇒ bump `SaveMigrations.CURRENT`, add a migration,
  validation and a test.
- Saved ids are untrusted: on load each plot id, building id and worker id is checked against the
  definitions and the fit rules before anything is built (same stance as `world.built`, ADR-0005).
- **Rewind.** Everything above lives in `GameState`, so the weekly rewind (start of the current week,
  DECISIONS 2026-12-03 "Rewind stays at the start of the current week") restores the town as it was then:
  builds started since are un-started, every site crate holds exactly its checkpoint contents (materials
  put in since are back in the bag or storeroom, crates used up since are full again), and progress is back
  to the checkpoint's (Kayed, 2026-12-03: "weekly rewind puts construction back to the week's checkpoint
  (progress, crates, materials)"; answers Q28).
- **[Proposal — Kayed to decide] (Q15, reshaped) Shape and version:**
  `town = {plots: {plot id → building id}, plans: {plot id → {building: id, crate: {item_id: count}}},
  queue: [plot id, …], works: {plot id → {building: id, progress: int, builder: worker id, helpers:
  [id, …]}}, help_slot: {plot id, day, slot} or {}}`. Each plan stores its **site crate contents**
  `{item_id: count}` (DECISIONS 2026-12-03, "Site crates"; part of the new `town` data, so no separate
  migration step beyond M10's own). A plot id in `queue` means the word has been given. Plots holding their
  `start_building` are written on the new game / migration, so `plots` is the whole truth. Schema: the next
  version after the current one (v11 if M10 lands first); migration adds the empty shape plus the day-1
  start buildings and keeps any other `town` fields; validation rejects unknown ids (plots, buildings,
  workers, **crate items**), a building that does not fit its plot, a **crate item not in the plan's cost,
  a crate count < 0 or above the plan's cost of that item**, a `works` entry without a matching queue/plan
  history, progress < 0 or ≥ the building's work points, a helper count over the cap (Q18), or the same
  worker on two works.
- The scene rebuilds every plot (outline, site stage or grey box) from state on `_ready` and on
  `EventBus.state_loaded`.
- **[Proposal — Kayed to decide] (Q16) Events:** add `EventBus.town_changed(plot_id)` (plan, crate change,
  start, finish, replace, remove) so M11/M12/HUD react without reaching into the scene (MASTER_PLAN §4).

## Formulas

The numbers in F1–F3 are **Kayed's (2026-12-03, "Helpers", "Humaid on site", "Build times")**; they land
on his "small ~1 day, house ~2, big 3+" for one builder working alone outside summer. Integers are used so the
rules are exact in tests.

Variables:

| Symbol | Meaning | Type / range | Source |
|---|---|---|---|
| `W(b)` | work points building b needs | int; small 4, medium 8, large 12 | Kayed "Build times" |
| `p_B` | builder's work per shift | int, 2 | Kayed "Helpers" |
| `p_H` | one helper's (or Humaid's) work per shift | int, 1 (half a builder) | Kayed "Helpers", "Humaid on site" |
| `H` | helpers on the build | 0 for small; 0–2 medium; 0–4 large | Kayed (small = builder only; caps "Helpers") |
| `h_t` | 1 if Humaid helps during shift t, else 0 | 0–1 | Kayed ("help for a slot") |
| `R_t` | work done in shift t | `p_B + p_H·(H + h_t)` | — |
| `s(day)` | work shifts in a day | 2 non-summer (morning, afternoon); 1 summer (morning) | Kayed (summer: morning only) |
| `cost_i(b)` | count of item i in b's cost | int ≥ 0 (proposed 0–8) | Q7 |
| `bag_i`, `storeroom_i` | count of item i in the bag / storeroom (crate contents not included) | bag 0–99; storeroom uncapped | `inventory-salvage.md` |
| `crate_i` | count of item i in this plan's site crate | int, 0 ≤ `crate_i` ≤ `cost_i(b)` | Kayed 2026-12-03 "Site crates" |
| `needed_i` | what the crate still needs of item i | `cost_i(b) − crate_i`, 0–`cost_i(b)` | F5 |
| `chosen_i` | how many of item i Humaid picks to put in from the bag | int ≥ 0 | player input |
| `r` | refund share on replace/remove | 0.5 | Kayed 2026-12-03 |

**F1. Work needed (size → work points)** (Kayed, "Build times")
`W(small) = 4`, `W(medium) = 8`, `W(large) = 12`. With the builder alone (`R = 2` per shift) outside summer
(`s = 2`): small 2 shifts = **1 day**, medium 4 shifts = **2 days**, large 6 shifts = **3 days** — Kayed's
"~1 / ~2 / 3+".

**F2. Progress per shift**
`progress ← progress + R_t` at the end of each work shift t (R10); the building is finished in the first
shift where `progress ≥ W(b)`. Leftover work is not carried to the next job.
With constant crew: shifts needed `n = ceil(W(b) / (p_B + p_H·H))`.
Speed-up from helpers (no Humaid): medium with 2 helpers → `R = 4` → 2 shifts (2× faster); large with 4
helpers → `R = 6` → 2 shifts (3× faster). Each helper is worth half a builder, so helpers help, but Ustad
Juma stays the heart of the work.

**F3. Days on the calendar (summer factor)**
Days ≈ `n / s(day)`, counted shift by shift as the calendar moves. Summer has 1 shift a day instead of 2, so
**summer building takes twice as many days** (summer factor ½ of the work per day). Chapter 1's days 1–30
are summer (`calendar.md`: 1–30 Sep), so the early game feels the heat; from day 31 (1 Oct) work speeds up.

**Worked example.**
*Wind-tower house (medium, W = 8), started on the morning of day 33 (3 Oct, not summer), Ustad Juma + 2
helpers, Humaid helps in the morning:*
(updated for the M10 playtest: a shift shows as it begins; a job started this morning works from the next shift)
- day 33 morning: work starts; Humaid helps → +1 at once → progress 1;
- day 33 afternoon begins: `R = 2 + 1·2 = 4` → 5;
- day 34 morning begins: + 4 → 9 ≥ 8 → **finished when Humaid wakes on day 34.** Without helpers or
  Humaid: 4 shifts (day 33 afternoon … day 35 morning) → done on waking on day 35.
*Same house started on day 3 (3 Sep, summer), same crew and help:* 1, then day 4 morning +4 = 5, day 5
  morning +4 = 9 → **finished on waking on day 5**. Ustad Juma alone in summer: 4 mornings (days 4–7).
*Date garden (large, W = 12) in summer, Ustad Juma alone:* 6 shifts = **6 days**. With 4 helpers: `R = 6` → 2
summer days.

**F4. Refund on replace or remove (sourced share; rounding is a proposal)**
`refund_i = floor(r × cost_i(old))` with `r = 0.5`, given after the new building's crate is used up
(replace; through `Inventory.give`, overflow to the storeroom) or at once **to the storeroom** (remove;
cancel mid-build, which refunds `floor(r × cost_i(b))` of the building under construction). Net change on replace: `Δ_i = refund_i −
cost_i(new)` (the new cost having gone through the crate).
Example: replace a wind-tower house (6 coral, 3 timber, 2 rope) with a workshop (3 coral, 4 timber, 3 nails):
the full crate uses 3 coral, 4 timber, 3 nails; refund 3 coral, floor(1.5) = 1 old timber, 1 rope; net:
coral 0, timber −3, rope +1, nails −3. Remove the same house: +3 coral, +1 timber, +1 rope.
A plan **cancelled before work starts** is not F4: its crate returns `crate_i` of every item to the
storeroom in full (R6a).

**F5. Site crate fill (DECISIONS 2026-12-03, "Site crates"; replaces the old bag-then-storeroom payment)**
For each item i in the plan's cost:
- `needed_i = cost_i(b) − crate_i` (never below 0; items not in the cost are never offered).
- **Put in** from the bag: `put_i = min(chosen_i, needed_i, bag_i)`; then `bag_i −= put_i`,
  `crate_i += put_i`.
- **Fill from storeroom** (one button, every item at once): `fill_i = min(needed_i, storeroom_i)`; then
  `storeroom_i −= fill_i`, `crate_i += fill_i`.
- The crate is **full** iff `needed_i = 0` for every item; work can start only then (R9). The waiting text
  lists every item with `needed_i > 0` ("crate needs 1 iron nails").
- **Cancel before work:** `storeroom_i += crate_i`, crate removed. **Change plan before work** [Proposal,
  Q37]: new crate `crate'_i = min(crate_i, cost_i(new))`; `storeroom_i += crate_i − crate'_i`.
Invariant: `0 ≤ crate_i ≤ cost_i(b)` at all times, and `bag_i + storeroom_i + Σ crates_i` changes only
through salvage, other spending, refunds and a crate being used up — never through filling or cancelling.

Example (same numbers as before): workshop (3 coral, 4 timber, 3 nails); bag 1 coral, 4 timber, 0 nails;
storeroom 5 coral, 0 timber, 2 nails; crate empty, so needed = {coral 3, timber 4, nails 3}.
1. **Put in** — Humaid picks 1 coral and 6 timber: coral `min(1, 3, 1) = 1`; timber `min(6, 4, 4) = 4`
   (capped at what is needed). Crate {coral 1, timber 4}; bag {coral 0, timber 0}. Needed now {coral 2,
   nails 3}.
2. **Fill from storeroom:** coral `min(2, 5) = 2`; nails `min(3, 2) = 2`. Crate {coral 3, timber 4,
   nails 2}; storeroom {coral 3, nails 0}. Needed {nails 1} → "Waiting: crate needs 1 iron nails".
3. One more nail reaches the storeroom (weekly salvage). Nothing moves by itself. Humaid presses **fill
   from storeroom** again: nails `min(1, 1) = 1` → crate full. If the word is given and Ustad Juma is free,
   work starts at that check point and the crate's 3 coral, 4 timber, 3 nails are used up.
If Humaid instead cancels after step 2: storeroom gets 3 coral, 4 timber, 2 nails back → storeroom {coral 6,
timber 4, nails 2} (the bag's coral and timber land in the storeroom, not the bag).

**F6. Filling the quarter: materials and builder time [Proposal — illustration for tuning]**
Materials for the R4 example (plots 3–7 new: coral house, wind-tower house, workshop, corner shop, date
garden): coral 4+6+3+2+0 = 15; old timber 2+3+4+3+4 = 16; rope 2+1+3 = 6; nails 3+1 = 4. Layer 1 section A's
weekly salvage (`inventory-salvage.md` R4): timber 9, rope 4, nails 4, coral 6 per week → coral ≈ **2.5
weeks**, timber ≈ 1.8, rope 1.5, nails 1 (dungeon structures draw on the same piles; materials sitting in
crates are out of reach for them).
Ustad Juma's time: work points 4 + 8 + 8 + 4 + 12 = 36. Alone: 18 shifts = 9 non-summer days or 18 summer days.
With 2 helpers on the mediums and 4 on the large: 2 + 2 + 2 + 2 + 2 = 10 shifts = 5 non-summer / 10 summer
days. Chapter 1 has 44 days to the moon (day 45); with one builder, time — not only coral — now paces the
quarter, and helpers (people) are what speed it up, which matches "water + people = the seal". The majlis
rebuild (Q32) adds to this. Real tuning is M14/M41.

## Edge Cases

- **Plan made with nothing in the bag:** allowed; plans are free and the crate starts empty. Giving the word
  is also allowed (Q36); the plan sits **waiting** with "Waiting: crate needs <X>" until Humaid fills the
  crate, then starts by itself at that check point if Ustad Juma is free (R9, R10).
- **One crate not full while another plan's crate is full:** the not-full plan is skipped and the next one
  starts; the skipped one keeps its place in the queue.
- **Materials arrive in the storeroom (or bag) while a crate is short:** nothing moves by itself. The plan
  keeps waiting until Humaid uses "put in" or "fill from storeroom" at the crate.
- **Humaid wants materials for a dungeon structure:** only what he put in crates is out of reach; everything
  else stays in the bag/storeroom and is never taken automatically (this is what the crate fixes).
- **Two plans need the same coral stone:** whichever crate Humaid fills first gets it; "fill from storeroom"
  on one crate takes as much as that crate needs, leaving the rest for the next.
- **Put in more than needed / an item the plan does not use:** the amount is capped at `needed_i` and at
  what the bag holds (F5); items not in the cost are not offered. A full crate offers no "put in".
- **Fill from storeroom with nothing useful in the storeroom:** nothing moves; the menu says "The storeroom
  has none of what this crate needs." No slot or time is spent.
- **Crate full but the word not given:** the plan stays **planned** ("crate full — waiting for the word");
  materials stay reserved; nothing starts.
- **Builder busy:** a started plan waits in his queue ("Waiting: Ustad Juma is building the <x>"); its crate
  keeps its contents.
- **Cancel a plan whose crate holds materials** (planned or waiting): everything in the crate goes to the
  **storeroom**, in full, even items that came from the bag (Kayed: "to the storeroom"). The storeroom is
  uncapped, so nothing is lost.
- **Change plan with a part-filled crate** (before work): [Proposal, Q37] overlapping items stay up to the
  new cost, the rest go to the storeroom (F5).
- **Remove the standing building while a replacement plan and its crate wait on the plot:** [Proposal —
  Kayed to decide] (Q39) the plan and its crate stay (the plot is empty with a plan); alternative: removing
  also cancels the plan (crate to storeroom). Recommend: they stay.
- **Crafting or dungeon menus asked about materials in crates:** they see bag/storeroom only; crate
  contents never count as "held" (R6a).
- **Helper count over the cap / helper already on another build:** that helper cannot be chosen; the list
  shows why ("helping on the <X>"). A helper with a job can be chosen; the list shows the job that will
  pause.
- **Small building and helpers:** the helper picker is not shown; Humaid's "help" is not offered (Q24).
- **Humaid tries to help on a summer afternoon, in the evening or at night:** refused with the calendar's
  text (summer afternoon, night) or "The workers have stopped for the day." (evening); no slot spent.
- **Humaid helps in the morning, then goes down the Well:** not possible in one morning — helping spends the
  morning, and delves start in the morning only (DECISIONS 2026-12-03). So a day is either a helping/town day
  or a delve day.
- **Sleep from the morning ("sleep until tomorrow"):** the day's remaining shifts are credited; the work
  goes on while he sleeps.
- **Cancelling a plan before work begins** (planned or waiting): costs nothing; the crate's contents go
  back in full to the storeroom (above). **Cancelling mid-build** (Kayed; Q31 answered): allowed;
  progress is lost, half the materials go to the storeroom (rounded down per item), helpers and the builder
  are freed, and for a replacement the old building is already gone (plot ends empty). The crate was used
  up when work began, so there is no crate to return.
- **Changing a plan mid-build:** treated as cancel (half back) + new plan with a new, empty crate.
- **Replacing or removing a lived-in home** (day 1 houses; homes with residents from M12): refused —
  "Someone lives here." — until its residents have another home (`residents-seal.md` R4). In M10, before
  residents exist, the day-1 homes are flagged lived-in from data.
- **Replacing with the same building:** refused ("already built here").
- **Refund does not fit the bag:** overflow to the storeroom, message says so (`Inventory.give`, DECISIONS
  "Full bag"). Nothing is ever lost.
- **Crate used up but starting fails** (e.g. a definition went missing): the crate gets its exact contents
  back; state unchanged.
- **Rewind to the start of the week** (field loss, DECISIONS 2026-12-03 "no Retry… a loss always rewinds"):
  the whole `town` state rewinds with the checkpoint — finished buildings since then are back to their
  checkpoint state (planned, waiting or under construction), and every crate, the bag and the storeroom
  hold exactly their checkpoint contents (Q28).
- **Load while a menu is open / time changes under it:** the menu closes on `EventBus.state_loaded` and on
  any slot change it did not cause; the plot is re-read before confirming.
- **Scene transition in flight** (`SceneRouter.is_transitioning()`): plot prompts and menus refuse.
- **Save with unknown ids, misfit buildings, negative or overfull progress, over-cap helpers, one worker on
  two builds, or a crate holding an item not in its plan's cost or more than the cost:** validation
  refuses the save with a readable reason (Q15).
- **Old save loaded:** migration adds the empty town shape and writes the day-1 start buildings; no plans,
  no crates, no works.
- **Building that `needs_water` finished with no water:** allowed in M10 (no water yet); from M11 it is
  simply **dry** and does not work (DECISIONS 2026-12-03 "watered or dry (yes/no)").
- **District withered (M19):** not possible in M10. When it is, buildings are never deleted (GDD §2.3).
  [New question folded into Q28's family: do surges pause construction? — left to M19.]
- **Two plots, one building id:** allowed (several coral houses in one street).

## Dependencies

**This system uses — and what each must provide**
| System | Must provide | Status |
|---|---|---|
| Materials, inventory & salvage (`design/gdd/inventory-salvage.md`) | `Inventory.give` (overflow to the storeroom), `Items` ids and names, `Storage`, the four Layer 1 materials, weekly salvage refill (F6); **site crate moves** (F5): take chosen counts out of the bag, take counts out of the storeroom, return crate contents to the storeroom; crate contents excluded from every "held" count; an "In site crates: …" line on the bag screen (answers Q35) | built; the crate moves and the reserved line are new |
| Dungeon building (`design/gdd/dungeon-building.md`) | `BuildRules.missing / cost_text` (reused for "crate needs <X>"), the menu modality pattern, recheck on confirm, the grey-box pop-in; "dungeon structures are permanent" stays its rule | built |
| Calendar & time (`design/gdd/calendar.md`) | `Calendar.can_do / spend("town_outdoor")` for Humaid's help, refusal texts, summer test, `slot_changed` / `day_advanced` / `state_loaded`; the one time path that construction listens to; delves in the morning only (to update there) | built; its old "town building costs a slot (M10)" note is superseded — only *helping* costs a slot |
| Save & load (`design/gdd/save.md`) | `GameState.data["town"]`, validation for the new shape, the migration step, weekly checkpoint/rewind | built; needs the new step (Q15) |
| Residents, seal & blueprints (`design/gdd/residents-seal.md`, M12) | residents (who can help; Ustad Juma and Hamdan as residents with the jobs builder / falaj keeper), **homes and jobs** (lived-in check for replace/remove), the district view checklist that unlocks new buildings | draft; M10 uses 4 placeholder neighbours until it lands |
| Scene flow & input (ADR-0001, ADR-0002) | `SceneRouter` (to town, `resume_saved`, `is_transitioning`), `InputMode`, `PauseLock` | built |
| Town stand-in (`scripts/main/courtyard_test.gd`) | the Well interactable and time check, home safe spot, HUD, bag, pause menu — carried into the new scene | built (dev scene) |

**Systems that will use this**
- **Falaj routing (M11, `falaj-routing.md`):** plot positions, `needs_water`, watered/dry state; **the
  worker system** (Hamdan as `falaj_keeper`, helpers, site crates at a channel's start (Q38 answered yes), shifts, half refund on
  remove).
- **Residents, seal & blueprints (M12, `residents-seal.md`):** `housing_slots` / `work_slots`, plots and
  buildings for homes and jobs, the blueprint overlay ghosting buildings onto plots (Al-Muhsin's layout is
  just a good layout, no hidden bonus — DECISIONS 2026-12-03), helpers drawn from residents.
- **Majlis (M13, `majlis-bonds.md`):** the majlis starts in ruins; rebuilding it is an early town goal
  (DECISIONS 2026-12-03) — a construction job in this system (Q32).
- **One full week (M14, `one-week.md`):** finished-building lines in the night / week summaries; the town as
  the menu.
- **Withering surges (M19):** per-district withered state on top of the buildings.
- **Mentors (M21):** rebuilt workshops bring masters back (GDD §3.1); possibly new builders (Q21).
- **Economy (M24):** money costs, helpers' lost job output (Q23).
- **Town art (M37):** replaces grey boxes and site stages per `BuildingDef`.

**Bidirectional follow-up (not done here; this task edits no other file):** when approved, update
`docs/milestones/M10_town_greybox.md` ("building uses 1 slot" → construction over shifts; "6–8 plots" note;
the new scene), `calendar.md` (Dependents: construction shifts; helping = `town_outdoor`; delves in the
morning only), `inventory-salvage.md` (site crate moves; crate contents reserved and excluded from held
counts; the "In site crates" line, answers Q35), `dungeon-building.md` (Dependents; crate contents never count for
dungeon builds), `save.md` (`town` shape with crate contents), `residents-seal.md` (helpers, Ustad Juma and
Hamdan as residents with jobs, housing numbers in R5), `falaj-routing.md` (shared worker system; site crate
at a channel's start, answers Q38; its R7 "town work = 1 slot" becomes construction time), `majlis-bonds.md` (majlis rebuild), and point
`design/gdd/systems-index.md` row 10 at this file.

## Tuning Knobs

All values live in data (`data/town/**/*.tres` and a balance resource in `data/balance/`), never in code
(MASTER_PLAN §5.3).

| Knob | Proposed value | Safe range | Affects | Source |
|---|---|---|---|---|
| Plots in the Well quarter | 8 | fixed by Kayed (2026-12-03) | how full the street feels; total cost and time (F6) | Kayed "Town size (M10)" |
| Day-1 built plots | 3 (10 residents; ~18 when full) | fixed by Kayed (2026-12-03) | "many townsfolk from day 1"; how much there is to build | Kayed "Town size (M10)" |
| Housing per building (people) | Q7 table (2–5) | 1–6 | reaching 15–20 residents | Kayed's 15–20; Q7 |
| Work slots per building | Q7 table (2–4) | 0–5 | jobs for residents (M12) | Q7; `residents-seal.md` |
| Building costs | Q7 table | 1–10 per item | material pace vs dungeon structures | Q7 |
| Work points by size `W` | 4 / 8 / 12 (Kayed) | small 2–6, medium 6–12, large 10–20 (for later tuning) | build time; keep "small ~1, house ~2, big 3+" days | Kayed "Build times"; F1 |
| Builder rate `p_B` | 2 | fixed at 2 (tune `W` instead) | baseline speed | F2 |
| Helper rate `p_H` | 1 | 1–2 (≤ `p_B`) | how much helpers matter | Kayed "Helpers" (half a builder) |
| Helper cap medium / large | 2 / 4 (Kayed) | 1–3 / 2–6 (for later tuning) | max speed-up; dominance of "more people" | Kayed "Helpers" |
| Work shifts per day (non-summer / summer) | 2 / 1 | fixed by Kayed | summer slowdown | Kayed (summer: morning only) |
| Builders in town at start | 1 | fixed 1 (Kayed) | one build at a time early on | Kayed |
| Refund share `r` | 0.5 | fixed by Kayed (rounding: floor) | freedom to experiment | Kayed 2026-12-03 |
| Slots for plan / fill crate / start work / help | 0 / 0 / 0 / 1 | fixed by Kayed | town vs dungeon vs majlis pressure | Kayed "Humaid on site" |
| Site crate capacity | = the plan's cost, per item | fixed by Kayed | nothing over-reserved | Kayed "Site crates"; F5 |
| Return when cancelling before work | 100% of crate, to the storeroom | fixed by Kayed | freedom to plan and change your mind | Kayed "Site crates" |
| Crate kept on change plan | overlap up to new cost (Q37) | overlap / nothing | busywork when changing plans | Q37 |
| Word allowed before crate is full | yes | fixed by Kayed | whether the queue can be set up early | Kayed "Falaj details" (answers Q36) |
| `needs_water` per building | Q7 table | bool | what a dry district can hold (M11) | GDD §2.1 |
| Stand-in helper pool (until M12) | 4 placeholder neighbours | fixed by Kayed for M10 | M10 testing of helpers | Kayed "Build times" row |

## Acceptance Criteria

**Automated (GUT; `tests/logic/test_town_rules.gd`, `tests/logic/test_construction_rules.gd` and a save
test)**
1. **Fit:** for every plot, a plan is accepted iff the building's category is allowed and its size passes the
   size rule (Q5); a mismatch is refused with a reason.
2. **Every plot is replaceable:** every `PlotDef` in the Well quarter has at least two fitting `BuildingDef`s.
3. **District data:** the Well quarter has exactly **8 plots** (Kayed), unique plot ids, exactly **3** day-1
   start buildings housing **10** people, and the full example layout houses **18** (within 15–20).
4. **Plans are free:** making a plan creates an empty crate and leaves bag, storeroom, calendar and workers
   unchanged; changing or cancelling a plan with an empty crate changes nothing else.
5. **Put in (F5):** putting in `chosen_i` moves exactly `min(chosen_i, needed_i, bag_i)` from the bag to the
   crate; an item not in the cost cannot be put in; the crate never exceeds the cost (F5 step 1 as a test).
6. **Fill from storeroom (F5):** moves exactly `min(needed_i, storeroom_i)` per item from the storeroom,
   never touches the bag, and leaves the plan waiting with "crate needs 1 iron nails" in the F5 example
   (steps 2–3 as a test).
6a. **Reserved:** crate contents are not counted by the bag, storeroom, `BuildRules.missing` for dungeon
   structures, or crafting; a dungeon build that would need them is refused as short.
6b. **Nothing automatic:** with a waiting plan short of an item, adding that item to the bag or storeroom
   and passing every kind of check point moves nothing and starts nothing.
6c. **Start conditions:** work starts at a check point iff the word is given, the crate is full and the
   builder is free; the crate is then empty and bag/storeroom are unchanged by the start.
6d. **Cancel before work:** every crate item goes to the storeroom in full (F5 cancel example as a test);
   the bag is unchanged.
6e. **Change plan before work (Q37):** overlapping items stay up to the new cost; the rest go to the
   storeroom; totals across bag + storeroom + crates are unchanged.
7. **One builder, one job:** with two started plans and one builder, only one is under construction; the
   second starts at the check point after the first finishes.
8. **Helpers:** helpers can be added only to medium/large builds, up to 2 / 4; a small build with the
   builder alone takes exactly `ceil(4/2) = 2` shifts; a person already helping elsewhere cannot be chosen;
   the helper list returns, for every candidate, what they are currently doing (job or "helping on the
   <X>"); M10's pool is exactly 4 placeholder neighbours.
9. **Durations (F1–F3):** outside summer with the builder alone, small / medium / large finish after 1 / 2 /
   3 days of shifts; medium + 2 helpers finishes in 2 shifts; the F3 worked examples pass as tests.
10. **Summer:** in summer no afternoon shift is credited; the same build takes twice the days.
11. **Shifts while away:** a Well trip from the morning credits the morning (and non-summer afternoon) shift;
    sleeping from the morning credits that day's remaining shifts; evening → night credits none.
12. **Humaid helps:** helping spends exactly one `town_outdoor` slot and adds `p_H` to that shift; it is
    refused (no slot spent) on small builds, at night, in the evening and on a summer afternoon.
13. **Replace / remove refund:** replacing X with Y uses Y's full crate, then refunds `floor(0.5 × cost(X))` per
    item (F4 example as a test); removing is instant (no slot, no workers), refunds the same **to the
    storeroom** and empties the plot.
13a. **Cancel mid-build:** progress is discarded, builder and helpers are freed, `floor(0.5 × cost)` per
    item goes to the storeroom, the bag is unchanged; for a replacement the plot ends empty.
14. **Lived-in homes:** replacing or removing a plot flagged lived-in is refused and changes nothing.
15. **No time path bypass:** construction never moves the calendar; only helping spends a slot, and nothing
    emits `day_advanced` except the calendar.
16. **Persistence:** plan 3 (one crate part-filled), start 2 (one finishes, one mid-build), replace 1, save,
    reset, load → same plots, plans, crate contents, queue, progress and workers.
17. **Rewind:** after the weekly rewind the `town` state (crate contents included), bag and storeroom
    equal the checkpoint's (Q28).
18. **Migration & validation:** an older save migrates to the new version with the day-1 start buildings and
    empty plans/crates/works; a save with unknown ids, misfits, bad progress, over-cap helpers, one worker
    on two builds, or a crate item outside the cost / over the cost / negative is refused with a readable
    reason.

**Playtest / evidence (Kayed's M10 steps; screenshots retained in `production/qa/evidence/`)**
19. From **New game (debug)** the game opens in the new town scene (not the courtyard); Humaid can walk the
    square and the whole Well quarter without getting stuck; the Well still works.
20. Day-1 houses stand with townsfolk; Ustad Juma is present.
21. Plan 3 buildings; fill one crate from the bag and one with "fill from storeroom"; give the word on 2; go
    down the Well, come back: progress shows; sleep until one finishes; replace one, save at home, reload:
    all results as left. Cancel the part-filled plan: its materials are in the storeroom.
22. Each plot's and crate's prompt is reachable with the one action button; the plan list shows only
    fitting buildings with cost and ~days; the crate shows what it still needs; the waiting reason
    ("crate needs …" / "Ustad Juma is building …") is legible.
23. Screenshots: the square; the quarter with lived-in, planned (with crate), under-construction and built
    plots; the open plot menu; the open crate menu.
24. Kayed's answer to "does the town feel like a place even in grey boxes?" is recorded.
25. `bash tools/check.sh` is green.

## Open Questions

Old questions keep their numbers; answered ones say so and give Kayed's answer (DECISIONS 2026-12-03).
New questions start at Q18; unanswered ones are **[Proposal — Kayed to decide]**, recommendations in brackets.

**Earlier questions**
1. **Q1 Town scene** — **Answered (Kayed, 2026-12-03):** a real new town scene replaces the test courtyard
   from M10 (option A).
2. **Q2 Home safe spot:** Umm Saif's house on a fixed lot by the square (A) or a plain marker (B)? [A] —
   still open.
3. **Q3 District name** — **Answered (Kayed, 2026-12-03):** the Well quarter (*Fereej al-Bir*), about 15–20
   residents when full.
4. **Q4 Categories:** home, elder_home, shop, garden (A) or plus a separate workshop (B)? [B] — still open.
5. **Q5 Size rule:** building size ≤ plot size (A) or exact match (B)? [B] — still open.
6. **Q6 Plot layout** — **Answered (Kayed, 2026-12-03, "Town size (M10)"):** 8 plots, 3 starting as
   lived-in houses, 10 people on day 1, about 18 when full (R4). Plot sizes and category sets per plot stay
   proposals (they follow Q4/Q5).
7. **Q7 Building list, costs, names, housing/work slots** — still open; housing raised to household sizes
   (2–5 people) to reach 15–20 (R5).
8. **Q8 Unlocks** — **Partly answered (Kayed, 2026-12-03):** new buildings are rewards on the district view
   checklist (from M12). Still open: are all eight M10 buildings available from day 1? [yes]
9. **Q9 Material source** — ~~**Answered (Kayed, 2026-12-03):** bag first, then storeroom; paid when work
   starts; if short, the plan waits (option B, plus pay-at-start).~~ **Superseded (Kayed, 2026-12-03, "Site
   crates"):** materials go into a site crate per plan, by hand from the bag or with "fill from
   storeroom"; nothing is taken automatically (R6a, F5).
10. **Q10 Refund share** — **Answered (Kayed, 2026-12-03):** half (r = 0.5). Rounding down per item is a
    proposal.
11. **Q11 Replace costs a slot** — **Answered by the new model (Kayed, 2026-12-03):** no instant builds;
    Humaid assigns the work and goes, the work takes the builder's time. Starting a replacement costs Humaid
    no slot (see Q19).
12. **Q12 Refund counts toward the new building:** no (A) or yes (B)? [A] — still open.
13. **Q13 Clearing a plot** — **Answered (Kayed, 2026-12-03):** town buildings can be removed, with half
    refund. (Instant or a job: Q27.)
14. **Q14 Build activity** — **Answered (Kayed, 2026-12-03):** summer is slower because workers don't work
    afternoons; Humaid's help follows `town_outdoor` (no summer afternoons).
15. **Q15 Save shape** — **Reshaped:** plots + plans + queue + works + help slot (R12). Still open for
    approval.
16. **Q16 Event:** add `EventBus.town_changed(plot_id)`? [yes] — still open.
17. **Q17 Water hint before M11:** show "needs water" as a plain fact in M10? [yes] — still open; Kayed's
    "watered or dry (yes/no)" fits a plain fact.

**New questions raised by the 2026-12-03 decisions** — answered ones say so; the rest are **[Proposal —
Kayed to decide]**
18. **Q18 Helper speed-up and cap** — **Answered (Kayed, 2026-12-03):** a helper is worth half a builder (`p_H = 1`,
    `p_B = 2`), at most 2 helpers on a medium and 4 on a large (R7).
19. **Q19 Does organising cost a slot?** — **Answered (Kayed, 2026-12-03):** no; planning, filling crates and giving the
    word are free (R6, R10).
20. **Q20 The mason** — **Answered (Kayed, 2026-12-03):** **Ustad Juma**, a quiet widower who kept
    repairing his neighbours' homes after the Withering for nothing; proud of his trade, shy about praise
    (R7). His grey-box look follows the residents' figures; final look is M37 / the art team.
21. **Q21 More builders:** how do further builders arrive — a rescued lost person, a checklist reward, a
    mentor (M21)? And does M10 need a `WorkerDef`, or wait for `ResidentDef`? [`WorkerDef` stub in M10]
22. **Q22 What is "big"** — **Answered (Kayed, 2026-12-03):** medium and large (R7).
23. **Q23 Helpers and jobs** — **Answered (Kayed, 2026-12-03):** any resident can help and their own job pauses while
    they help; the helper list shows what each person is doing (job, or helping elsewhere); M10 uses a
    stand-in pool of 4 placeholder neighbours until M12 (R7).
24. **Q24 Humaid's help** — **Answered (Kayed, 2026-12-03):** only on medium/large, worth one helper, costs his slot
    (R7). Whether he counts on top of the cap is Q40.
25. **Q25 Queue order** — **Answered (Kayed, 2026-12-03):** first started, first built; a plan whose crate is not full is
    skipped; Humaid can move a plan to the front (R9).
26. **Q26 Summer shifts** — **Answered (Kayed, 2026-12-03):** morning only (1 shift a day; building takes twice the
    days) (R10, F3).
27. **Q27 Removal timing** — **Answered (Kayed, 2026-12-03):** instant, half refund to the storeroom (R11).
28. **Q28 Rewind and builds in progress** — **Answered (Kayed, 2026-12-03):** the weekly rewind puts construction back to
    the week's checkpoint (progress, crates, materials) (R12). Still open, for M19: do surges pause
    construction? [decide in M19]
29. **Q29 Work points by size** — **Answered (Kayed, 2026-12-03):** small 4, medium 8, large 12 (Juma alone ~1 / 2 / 3
    days; double in summer) (F1). Per-building overrides above 12 remain a later tuning option.
30. **Q30 Auto-pay from the bag** — ~~when a waiting plan becomes affordable, it pays automatically from bag
    then storeroom (A), or Humaid must confirm again (B), or a per-plan "hold" toggle (C)? [A]~~
    **Superseded (Kayed, 2026-12-03, "Site crates"):** there is no auto-pay; only what Humaid puts in a
    crate is used, and work starts when the crate is full (R6a).
31. **Q31 Cancelling mid-build** — **Answered (Kayed, 2026-12-03):** allowed; progress lost, half the materials back to
    the storeroom (R11).
32. **Q32 The majlis rebuild** — **Answered (Kayed, 2026-12-03, "Majlis" row):** yes, a construction job in
    this system: **house-sized (medium, 8 work points)** on its own **fixed plot**, repairable but never
    replaceable; "Rebuild the majlis" is a story goal on the district checklist. Cost in `majlis-bonds.md`.
33. **Q33 Day-1 houses** — **Answered (Kayed, 2026-12-03, "Town size (M10)"):** 3 houses, 10 people on
    day 1. (Repair jobs on damaged houses were not part of the decision; M10 has none.)
34. **Q34 Plot count** — **Answered (Kayed, 2026-12-03, "Town size (M10)"):** 8 plots, about 18 people
    when full.

**New questions raised by the site crates (2026-12-03)** — Q37, Q39 and Q40 are still **[Proposal — Kayed
to decide]**
35. **Q35 Showing reserved materials** — **Answered (Kayed, 2026-12-03, "Falaj details"):** yes — the bag
    screen shows one line "In site crates: …" (totals per item) (R6a).
36. **Q36 Word before the crate is full** — **Answered (Kayed, 2026-12-03, "Falaj details"):** yes — "start
    work" can be given before the crate is full; the plan then waits with "crate needs <X>" (R6).
37. **Q37 Changing a plan with a part-filled crate:** items the new building also needs stay in the crate
    (up to its cost) and the rest go to the storeroom (A), or the whole crate goes to the storeroom (B)? [A]
38. **Q38 Falaj jobs** — **Answered (Kayed, 2026-12-03, "Falaj crew"):** yes — a falaj plan gets a site
    crate at its start, same rules as buildings (R6a); `falaj-routing.md` carries the falaj specifics.
39. **Q39 Removing a building while a replacement plan's crate waits on the plot:** the plan and crate stay
    on the now-empty plot (A), or removing also cancels the plan, crate to the storeroom (B)? [A]
40. **Q40 Humaid and the helper cap:** does Humaid's help count on top of the cap (a full crew can still
    take him) (A), or take one of the capped places (B)? [A]
