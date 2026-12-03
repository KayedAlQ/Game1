# Town District & Plots — Design Document

---
**Status**: Draft — updated with Kayed's 2026-12-03 decisions; needs Kayed's approval
**Milestone**: M10 · Town grey-box: district & plots (`docs/milestones/M10_town_greybox.md`)
**Doc type**: Forward design (the system is not built yet)
**Date**: 2026-12-03 (first draft and update the same day)
**Implements pillar**: 2 · Town building ("water + people = the seal")

**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override everything older)
- `docs/design/DECISIONS.md` — the **2026-12-03** rows (real town scene and the Well quarter; town
  building takes people and time; half refund on replace; falaj dug like buildings; naming of blueprints vs
  room sketches; district view checklist; majlis in ruins; daily rhythm; rewind at the week's start), and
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

What changed in this draft after Kayed's decisions today, in plain words:

- **Building is no longer instant.** You now *plan* a building on a plot (free, as many plans as you like),
  and the town's own workers build it over several days.
- **Materials are paid when work starts, not when you plan.** They come from your bag first, then the
  storeroom. If you are short, the plan simply waits until you have enough.
- **Workers build, Humaid organises.** Small buildings need one builder. Bigger ones need one builder and
  can take helpers from the townsfolk; more helpers = faster. Humaid gives the word and goes off to do
  other things; he can also roll up his sleeves and help for one time slot.
- **Bigger buildings take longer:** a small one about 1 day, a house about 2 days, a big one 3 days or
  more (exact numbers are proposals in Formulas). **Summer is slower:** workers don't work in the afternoon
  heat.
- **One builder from day 1:** an older mason who lives in the quarter. So, at the start, one building goes
  up at a time.
- **Replacing or removing a town building gives back half its materials.** (Dungeon structures stay
  permanent; that is unchanged.)
- **The town is a real new scene**, not the old test courtyard. The first district is **the Well quarter
  (Fereej al-Bir)**, home to about 15–20 people when fully built. Many townsfolk already live there on day 1,
  so a few plots start with lived-in houses.
- **Who lives where and who works where** is now owned by the residents doc (`residents-seal.md`); this doc
  owns plots, plans and the construction/worker system, which the falaj (Hamdan and helpers) will reuse.
- Old open questions are now marked answered where Kayed decided them, and new questions are added (helper
  speed-up, cancelling mid-build, what a rewind does to a build in progress, and more).

> **How to read this draft.** Plain statements are rules taken from the sources above, with the source
> named. Anything the sources do not settle is marked **[Proposal — Kayed to decide]**, gives one or two
> options, and is listed again under Open Questions (Q-numbers). Nothing marked as a proposal is a rule
> until Kayed approves it.

## Summary

Al-Nadra gets its first real town scene: the square with the Well, and **the Well quarter (Fereej
al-Bir)**, a district of fixed plots where townsfolk already live. At a plot Humaid **plans** what goes
there (free). When he gives the word, the quarter's **builder** (an older mason) and any **helpers** start
work; materials are paid at that moment (bag, then storeroom), and the building rises over one or more days
— slower in summer, when no one works in the afternoon heat. Buildings stay (saved); a building can be
replaced or removed for half its materials back. Water, residents' homes and jobs, the seal and the
blueprint overlay come in M11–M12; this milestone builds the ground they stand on and the people-and-time
construction loop.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: Inventory & salvage, Calendar, Save,
> Residents (M12, for helpers)

## Overview

The town-district system owns **districts, plots, plans, construction work and the buildings on plots**
(MASTER_PLAN §4, Town row). Placement is fixed: each district has hand-placed plots, and the player decides
*what* goes on each plot (GDD §2.2). Building takes **people and time** (DECISIONS 2026-12-03): plans are
free, materials are paid when work starts, a builder (plus helpers for bigger buildings) does the work over
days, and summer afternoons are lost to the heat. M10 delivers the grey-box version: one walkable town scene
(square + Well + the Well quarter), the data definitions (`DistrictDef`, `PlotDef`, `BuildingDef`, plus a
small worker definition), the plan / start-work / help / replace / remove interactions, the construction
progress that ticks with the calendar, half refunds, and persistence. The definitions already carry the
fields later milestones need (`needs_water`, housing/work slots) so M11 (falaj) and M12 (residents, seal,
blueprints) plug in without reshaping the data. The construction rules (pay, progress, finish, refund) live
in node-free classes (`TownRules`, `ConstructionRules`) so they are unit-testable headless (MASTER_PLAN §5.2;
M10 files list `scripts/logic/town_rules.gd`). Residents' homes and jobs are specified in
`design/gdd/residents-seal.md`; this doc only says who can work on a build.

## Player Fantasy

Humaid is a nervous young craftsman standing in a ruined town that people still love — and still live in.
Each plot is a promise: a family's house with a wind tower, a workshop that will bring a master home, a
garden under the palms. The fantasy is **"I chose what this street becomes, and the street built it with
me"**: walk up to an empty lot, chalk out a plan, tell the old mason to start, and come back up from the
Well to find walls rising where there was rubble this morning. Building is something the *town* does, not a
spell Humaid casts: neighbours carry stone, the mason sets the pace, and on a free morning Humaid can pick up
a trowel beside them. Kayed's playtest question for M10 is whether "the town feels like a place even in grey
boxes" (M10 "How Kayed tests this" step 3) — people living on the street from day 1 and work visibly in
progress both serve that. Later milestones add the weight (water decides *what* a district can be, people
decide *how strong* it holds, GDD §2.1).

## Detailed Rules

### R1. Scope of M10 (in) and later milestones (out)

**In scope (M10 task list, as changed by DECISIONS 2026-12-03):** a new town scene with the square, the
Well and the Well quarter, walkable with Humaid; `DistrictDef`, `PlotDef`, `BuildingDef`, `WorkerDef`;
plotting a plan at a plot; starting work (pay materials → construction site appears → progress over
shifts → building finishes, persisted); the builder; helpers (as a stub pool until M12, R7); Humaid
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
  pale chalk outline on the plot; a **site under construction** shows as low walls with a palm-trunk
  scaffold and a stone pile, rising in steps with progress (R8).
- **Cultural care (mandatory):** no religious building, practice or symbol is a plot, a `BuildingDef`, an
  interactable or a prop with gameplay; no Orientalist dressing (`cultural-care` skill, "Never"). The old
  mason and the helpers are full people with dignity — skilled craftsmen and neighbours, never props or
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
  (DECISIONS 2026-12-03). The M10 task list asked for 6–8 plots; the layout below keeps 8 and reaches the
  15–20 resident target through household sizes (R5 housing slots). Homes and jobs themselves are
  `residents-seal.md`'s.
- **Some plots start built:** townsfolk live there from day 1 (DECISIONS 2026-12-03). Those plots have a
  `start_building` and count as ordinary built plots (they can be replaced or removed once nobody lives in
  them, Edge Cases).
- **Every plot must allow at least two buildings** that fit it, so every plot can be replaced (M10
  acceptance "can build and replace on every plot").
- **[Proposal — Kayed to decide] (Q6) Plot layout:** 8 plots, 3 starting with lived-in houses (category
  sets assume Q4 = B and Q5 = B).

| Plot | Size | Allowed categories | Day 1 | Example use when full |
|---|---|---|---|---|
| `fb_plot_1` | small | home, shop | coral-stone house, lived in (3 people) | stays a home |
| `fb_plot_2` | medium | home, elder_home | wind-tower house, lived in (5 people; the mason's family) | stays a home |
| `fb_plot_3` | small | home, garden | empty (cleared rubble) | coral-stone house |
| `fb_plot_4` | medium | home, workshop | empty | wind-tower house |
| `fb_plot_5` | medium | workshop, elder_home | empty | workshop |
| `fb_plot_6` | small | garden, shop | empty | corner shop |
| `fb_plot_7` | large | garden, elder_home | empty | date garden |
| `fb_plot_8` | medium | home, elder_home | elder's house, lived in (2 people) | stays an elder's house |

  Day 1: 3 + 5 + 2 = **10 residents** ("many townsfolk"). Full with the example use: + 3 + 5 = **18
  residents** (inside 15–20). Who exactly lives where is `residents-seal.md` (its OQ 5/6).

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
| planned | "Plan: <building>" | start work · change plan · cancel plan |
| waiting | "Waiting: <building>" | shows what is missing / who is busy · change plan · cancel plan |
| under construction | "Building: <building> (n%)" | help for this slot (R7) · see helpers |
| built | "<building>" | plan a replacement · remove |
| built + replacement planned | "<building> → plan: <new>" | start work · change plan · cancel plan · remove |

- Opening the menu follows the dungeon build menu's modality: only with free control (no other menu,
  travel, hand-off or pause), it pauses the tree and pushes the MENU input mode; the bag cannot open while
  it is open; [B]/Esc/pause closes it (pattern from `dungeon-building.md` R3).
- **Planning is free** (DECISIONS 2026-12-03): no materials, no time slot, any number of plots. One plan per
  plot. Changing or cancelling a plan that has not started is free. The plan list shows only buildings that
  **fit this plot** (R3); each entry reads "Name — cost · size · ~days" so the player sees the price and the
  rough time before committing. A plan never reserves materials.
- **Starting work** ("Humaid assigns the work and goes", DECISIONS 2026-12-03): Humaid chooses the helpers
  (R7) and confirms. This **does not spend a time slot** [reading of "assigns and goes"; Proposal —
  confirm, Q19]. The plan then joins the **builder's queue** (R7). Materials are paid only when the builder
  actually begins it (R9).
- **Replacing:** a built plot can carry a plan for a different fitting building. The old building stands
  and works until the new work actually starts (R9 step 4).
- **Removing:** a built plot can be cleared back to empty (DECISIONS 2026-12-03 "can be replaced/removed";
  answers old Q13 = allowed). Removing refunds half (F4).
- The menu entries, when disabled, read "Name — reason" (pattern from the dungeon menu). Reasons, in order:
  1. lived-in: "Someone lives here." (replace/remove of an occupied home, M12; Edge Cases);
  2. already there: "already built here" (a replacement plan for the building that stands there);
  3. time (help only): the reason from `Calendar.can_do("town_outdoor")`.
  Materials are never a reason to refuse a *plan*; a shortfall only makes a started plan wait.

### R7. Workers: the builder, helpers and Humaid

- **The builder.** Every building needs exactly **one builder** (DECISIONS 2026-12-03). **One builder lives
  in the quarter from day 1: an older mason** (DECISIONS 2026-12-03). A builder works on one building at a
  time, so with one builder **one building goes up at a time**; other started plans wait in his queue.
  - **[Proposal — Kayed to decide] (Q20) The mason's name and look:** a Gulf (Khaleeji) name chosen by Kayed /
    the narrative team; townsfolk may call him *ustad* (the everyday Gulf word for a master builder).
    Grey-box: a resident figure at the site while working, at home otherwise.
  - **[Proposal — Kayed to decide] (Q21) More builders:** how further builders arrive (a rescued lost
    person who was a mason, a checklist reward, a mentor in M21). M10 ships with the one mason; the data
    supports more.
- **Helpers.** **Small buildings take the builder only. Medium and large buildings take 1 builder plus any
  helpers, and helpers speed the work up** (DECISIONS 2026-12-03; "big" read as medium and large — Q22).
  - Helpers are townsfolk. A resident's job is `residents-seal.md`'s; **[Proposal — Kayed to decide] (Q23)**
    a helper is a resident who leaves their own job for the days they help (their job's output pauses from
    M12/M24), and a person helps on one build at a time. Until M12 exists, M10 uses a stub pool of day-1
    townsfolk able to help (proposed: 4).
  - **[Proposal — Kayed to decide] (Q18) Helper cap:** at most **2 helpers on a medium** and **4 on a large**
    building (space on the lot, and to stop "more helpers" becoming one dominant answer). Kayed said "any
    helpers"; if he meant no cap, set the caps to the pool size.
- **Humaid helps for a slot** (DECISIONS 2026-12-03). At a site under construction, "Help for this slot"
  spends one slot through `Calendar.spend("town_outdoor")` and adds one helper's work to that shift (F2).
  It follows the outdoor rule: no help at night or on a summer afternoon ("Too hot to work outside on a
  summer afternoon…", `calendar.md`; old Q14 is answered by Kayed's summer rule for workers and this).
  **[Proposal — Kayed to decide] (Q24)** Humaid can help only where helpers are allowed (medium/large) and
  counts as one extra helper over the cap; alternative: he can also help on small buildings.
- **Workers keep working while Humaid is away** — below in the Well, at the majlis, asleep. Time passing is
  what builds (R10).
- **The falaj reuses this.** "A falaj keeper (Hamdan) and helpers dig it, like buildings" (DECISIONS
  2026-12-03): the same worker, queue, pay-at-start and progress rules apply with role `falaj_keeper`
  instead of `builder`. The falaj specifics live in `falaj-routing.md`.

### R8. Plot states

A plot is always in exactly one state:
1. **empty** — no building, no plan.
2. **planned** — a plan exists (on an empty or built plot), work not started. Free; nothing paid.
3. **waiting** — work was started by Humaid but has not begun: either the builder is busy with another job
   (queued) or the materials are short. Nothing paid yet.
4. **under construction** — the builder has begun: materials are paid, progress counts up (F1–F3).
5. **built** — a building stands (from `start_building`, or a finished construction).

A built plot can also carry a plan (2) or a waiting replacement (3); the old building keeps standing in
those states.

### R9. Starting construction (the builder picks up the next job)

Whenever the builder is free and his queue is not empty, at every **check point** (R10) the system takes the
plans in queue order and, for the first one that can start, runs in order — stopping at the first refusal
**without changing anything** (recheck rule from `dungeon-building.md` R3):
1. The plot still holds this plan, and the building still fits the plot (category + size).
2. The building is not refused for any R6 reason (e.g. a lived-in home is not being replaced).
3. **Pay the whole cost or nothing, bag first, then storeroom** (DECISIONS 2026-12-03; answers old Q9 = B).
   If short, this plan stays **waiting** with "Waiting for <missing materials>" and the next plan in the
   queue is tried.
4. If it is a replacement, the old building comes down now and **half its cost is refunded** (F4) with
   `Inventory.give` (overflow to the storeroom; DECISIONS 2026-12-02 "Full bag"). The refund is given
   *after* the new cost is paid, so it cannot pay for the new building [Proposal — old Q12 = A, still
   Kayed's to confirm].
5. The plot becomes **under construction** with progress 0, the builder and the chosen helpers are marked
   busy on it, and a message names it ("The mason has started the wind-tower house.").

If anything fails after step 3, the paid materials go back through `Inventory.give` and state is unchanged.

**Queue order [Proposal — Kayed to decide] (Q25):** first started, first built; Humaid can move a waiting
plan to the front at the plot menu. A plan short of materials is skipped (not blocking) so the mason never
idles behind it.

### R10. Time: work shifts, summer, check points

- **Work shifts.** Workers work in the **morning and the afternoon**; evenings belong to people (the majlis)
  and night to sleep. **In summer, workers do not work afternoons** (DECISIONS 2026-12-03; summer = May–Sep,
  `calendar.md`). So a non-summer day has 2 shifts, a summer day 1 (F3). [Proposal — Kayed to decide]
  (Q26): option B lets summer work resume in the cool of the evening (2 shifts: morning + evening).
- **A shift counts when time moves past the end of that work slot**, whatever Humaid is doing: a
  morning-to-afternoon move credits the morning shift; a trip down the Well (morning → evening of the same
  day, `calendar.md` rule 8) credits the morning and (if not summer) the afternoon; sleeping from the
  morning to the next morning credits that day's remaining shifts. This reads every move of the calendar's
  single time path (`calendar.md`, "Moving time: the one path"; ADR-0004) and never moves time itself.
- **Finishing:** when progress reaches the building's work points (F1), the plot becomes **built**, the
  builder and helpers are freed, and a message names it ("The wind-tower house is finished."). The grey box
  pops in (short scale-up, like dungeon structures). A building that finishes while Humaid is below is
  reported when he comes back up (the night / day summary is M14's).
- **Check points** (when the builder may pick up the next job, R9): when Humaid starts work on a plan, after
  every calendar move (including the one that finishes a job), and on `EventBus.state_loaded`. Every
  calendar move happens while Humaid is in town (a Well trip is charged on return), so paying from the bag
  at a check point is always paying from a bag that is in town.
- **Planning and starting work cost no slot** (R6). **Helping costs exactly one slot** (R7). Nothing here
  changes the day by itself, so construction can never trigger the moon deadline or the weekly checkpoint.
- **Daily rhythm fit** (DECISIONS 2026-12-03): delves start in the morning only; the evening is the majlis
  *or* one town task. Since planning and starting work are free, the "one town task" in the evening is for
  other town work (M13/M14); helping is never possible in the evening because workers do not work then.

### R11. Replace and remove refunds

- **Replacing or removing a town building refunds half its materials** (DECISIONS 2026-12-03; answers old
  Q10 = 0.5), rounded down per item (F4). Town buildings and falaj can be replaced/removed; **dungeon
  structures are permanent** (same row; `dungeon-building.md`).
- Withering never destroys buildings (GDD §2.3); replacement and removal are player choices, not a loss
  mechanic.
- **[Proposal — Kayed to decide] (Q27) Removal timing:** **A** — removing is instant, free of time and
  workers (the plot is empty at once). **B** — removing is a short builder job (1 shift). Recommend A for M10.

### R12. State and persistence

- The town is saved in `GameState.data["town"]`, today an empty dict with "no rules yet" (`save.md` §1).
  Buildings, plans, queue and construction progress survive save/load (M10 acceptance).
- Project rule (CLAUDE.md): any new `GameState` key ⇒ bump `SaveMigrations.CURRENT`, add a migration,
  validation and a test.
- Saved ids are untrusted: on load each plot id, building id and worker id is checked against the
  definitions and the fit rules before anything is built (same stance as `world.built`, ADR-0005).
- **Rewind.** Everything above lives in `GameState`, so the weekly rewind (start of the current week,
  DECISIONS 2026-12-03 "Rewind stays at the start of the current week") restores the town as it was then:
  builds started since are un-started and their materials are back where they were; progress is back to
  the checkpoint's. [Proposal — Kayed to decide] (Q28) — confirm this is wanted.
- **[Proposal — Kayed to decide] (Q15, reshaped) Shape and version:**
  `town = {plots: {plot id → building id}, plans: {plot id → building id}, queue: [plot id, …],
  works: {plot id → {building: id, progress: int, builder: worker id, helpers: [id, …]}},
  help_slot: {plot id, day, slot} or {}}`. Plots holding their `start_building` are written on the new
  game / migration, so `plots` is the whole truth. Schema: the next version after the current one (v11 if
  M10 lands first); migration adds the empty shape plus the day-1 start buildings and keeps any other
  `town` fields; validation rejects unknown ids, a building that does not fit its plot, a `works` entry
  without a matching queue/plan history, progress < 0 or ≥ the building's work points, a helper count over
  the cap (Q18), or the same worker on two works.
- The scene rebuilds every plot (outline, site stage or grey box) from state on `_ready` and on
  `EventBus.state_loaded`.
- **[Proposal — Kayed to decide] (Q16) Events:** add `EventBus.town_changed(plot_id)` (plan, start, finish,
  replace, remove) so M11/M12/HUD react without reaching into the scene (MASTER_PLAN §4).

## Formulas

All numbers in F1–F3 are **[Proposal — Kayed to decide]** (Q18, Q22, Q26, Q29), chosen to land on Kayed's
"small ~1 day, house ~2, big 3+" for one builder working alone outside summer. Integers are used so the
rules are exact in tests.

Variables:

| Symbol | Meaning | Type / range | Source |
|---|---|---|---|
| `W(b)` | work points building b needs | int; small 4, medium 8, large 12 (proposed) | size → Kayed's days; Q29 |
| `p_B` | builder's work per shift | int, 2 (proposed) | Q29 |
| `p_H` | one helper's (or Humaid's) work per shift | int, 1 (proposed: half a builder) | Q18 |
| `H` | helpers on the build | 0 for small; 0–2 medium; 0–4 large (proposed caps) | Kayed (small = builder only); Q18 cap |
| `h_t` | 1 if Humaid helps during shift t, else 0 | 0–1 | Kayed ("help for a slot") |
| `R_t` | work done in shift t | `p_B + p_H·(H + h_t)` | — |
| `s(day)` | work shifts in a day | 2 non-summer (morning, afternoon); 1 summer (morning) | Kayed (summer: no afternoons); Q26 |
| `cost_i(b)` | count of item i in b's cost | int ≥ 0 (proposed 0–8) | Q7 |
| `held_i` | count of item i in bag + storeroom | bag 0–99; storeroom uncapped | `inventory-salvage.md` |
| `r` | refund share on replace/remove | 0.5 | Kayed 2026-12-03 |

**F1. Work needed (size → work points)** [Proposal]
`W(small) = 4`, `W(medium) = 8`, `W(large) = 12`. With the builder alone (`R = 2` per shift) outside summer
(`s = 2`): small 2 shifts = **1 day**, medium 4 shifts = **2 days**, large 6 shifts = **3 days** — Kayed's
"~1 / ~2 / 3+".

**F2. Progress per shift**
`progress ← progress + R_t` at the end of each work shift t (R10); the building is finished in the first
shift where `progress ≥ W(b)`. Leftover work is not carried to the next job.
With constant crew: shifts needed `n = ceil(W(b) / (p_B + p_H·H))`.
Speed-up from helpers (no Humaid): medium with 2 helpers → `R = 4` → 2 shifts (2× faster); large with 4
helpers → `R = 6` → 2 shifts (3× faster). Each helper is worth half the mason, so helpers help, but the
mason stays the heart of the work.

**F3. Days on the calendar (summer factor)**
Days ≈ `n / s(day)`, counted shift by shift as the calendar moves. Summer has 1 shift a day instead of 2, so
**summer building takes twice as many days** (summer factor ½ of the work per day). Chapter 1's days 1–30
are summer (`calendar.md`: 1–30 Sep), so the early game feels the heat; from day 31 (1 Oct) work speeds up.

**Worked example (all numbers proposals).**
*Wind-tower house (medium, W = 8), started on the morning of day 33 (3 Oct, not summer), mason + 2
helpers, Humaid helps in the morning:*
- shift 1, day 33 morning: `R = 2 + 1·(2 + 1) = 5` → progress 5;
- shift 2, day 33 afternoon (Humaid is off elsewhere in town — workers carry on): `R = 2 + 1·2 = 4` → 9 ≥ 8 →
  **finished by the evening of day 33.** Without helpers it would take 4 shifts = day 34 evening.
*Same house started on day 3 (3 Sep, summer), same crew and help:*
- day 3 morning: 5; (no afternoon shift); day 4 morning: 5 + 4 = 9 → **finished on day 4** — two days.
  The mason alone in summer: 4 shifts = **4 days** (days 3–6).
*Date garden (large, W = 12) in summer, mason alone:* 6 shifts = **6 days**. With 4 helpers: `R = 6` → 2
summer days.

**F4. Refund on replace or remove (sourced share; rounding is a proposal)**
`refund_i = floor(r × cost_i(old))` with `r = 0.5`, given after the new cost is paid (replace) or at once
(remove); overflow to the storeroom. Net change on replace: `Δ_i = refund_i − cost_i(new)`.
Example: replace a wind-tower house (6 coral, 3 timber, 2 rope) with a workshop (3 coral, 4 timber, 3 nails):
pay 3 coral, 4 timber, 3 nails; refund 3 coral, floor(1.5) = 1 old timber, 1 rope; net: coral 0,
timber −3, rope +1, nails −3. Remove the same house: +3 coral, +1 timber, +1 rope.

**F5. Affordability and payment (sourced, `BuildRules.missing / pay`, extended to bag + storeroom)**
`missing_i = max(0, cost_i(b) − held_i)` with `held_i = bag_i + storeroom_i`; the job can start iff every
`missing_i = 0`. Payment takes `min(bag_i, cost_i)` from the bag and the rest from the storeroom, for every
item, or nothing at all.
Example: workshop (3 coral, 4 timber, 3 nails); bag 1 coral, 4 timber, 0 nails; storeroom 5 coral,
0 timber, 2 nails → missing {iron nails: 1} → "Waiting for 1 iron nails". After one more nail reaches the
storeroom: pay 1 coral from the bag + 2 from the storeroom, 4 timber from the bag, 3 nails from the
storeroom.

**F6. Filling the quarter: materials and mason time [Proposal — illustration for tuning]**
Materials for the R4 example (plots 3–7 new: coral house, wind-tower house, workshop, corner shop, date
garden): coral 4+6+3+2+0 = 15; old timber 2+3+4+3+4 = 16; rope 2+1+3 = 6; nails 3+1 = 4. Layer 1 section A's
weekly salvage (`inventory-salvage.md` R4): timber 9, rope 4, nails 4, coral 6 per week → coral ≈ **2.5
weeks**, timber ≈ 1.8, rope 1.5, nails 1 (dungeon structures draw on the same piles).
Mason time: work points 4 + 8 + 8 + 4 + 12 = 36. Alone: 18 shifts = 9 non-summer days or 18 summer days.
With 2 helpers on the mediums and 4 on the large: 2 + 2 + 2 + 2 + 2 = 10 shifts = 5 non-summer / 10 summer
days. Chapter 1 has 44 days to the moon (day 45); with one mason, time — not only coral — now paces the
quarter, and helpers (people) are what speed it up, which matches "water + people = the seal". The majlis
rebuild (Q32) adds to this. Real tuning is M14/M41.

## Edge Cases

- **Plan made with nothing in the bag:** allowed; plans are free. Starting work is also allowed; the plan
  sits **waiting** with "Waiting for …" and starts by itself at the first check point with enough
  materials (R9, R10).
- **Short of materials while another plan can be paid:** the short plan is skipped and the next one starts;
  the short one keeps its place in the queue.
- **Materials arrive while Humaid is below:** nothing happens until he is back up (the next check point is
  the calendar move on return); then the waiting plan starts and is paid from the bag/storeroom.
- **Paid materials were meant for a dungeon structure:** payment only happens for plans Humaid started; the
  start message and the "Waiting for" text name what will be taken. [Proposal — part of Q30: a "hold" toggle
  per plan.]
- **Two waiting plans need the same coral stone:** queue order decides; the first in the queue that can be
  paid in full takes it.
- **Builder busy:** a started plan waits in his queue ("Waiting: the mason is building the <x>").
- **Helper count over the cap / helper already on another build:** that helper cannot be chosen; the menu
  shows why.
- **Small building and helpers:** the helper picker is not shown; Humaid's "help" is not offered (Q24).
- **Humaid tries to help on a summer afternoon, in the evening or at night:** refused with the calendar's
  text (summer afternoon, night) or "The workers have stopped for the day." (evening); no slot spent.
- **Humaid helps in the morning, then goes down the Well:** not possible in one morning — helping spends the
  morning, and delves start in the morning only (DECISIONS 2026-12-03). So a day is either a helping/town day
  or a delve day.
- **Sleep from the morning ("sleep until tomorrow"):** the day's remaining shifts are credited; the work
  goes on while he sleeps.
- **Cancelling a plan before work begins** (planned or waiting): free, nothing to refund. **Cancelling
  mid-build:** [Proposal — Kayed to decide] (Q31): **A** — not allowed; **B** — allowed, refunds half of the
  materials like a removal, progress is lost, and for a replacement the old building is already gone (plot
  ends empty). Recommend B (consistent with the half-refund rule).
- **Changing a plan mid-build:** treated as cancel (Q31) + new plan.
- **Replacing or removing a lived-in home** (day 1 houses; homes with residents from M12): refused —
  "Someone lives here." — until its residents have another home (`residents-seal.md` R4). In M10, before
  residents exist, the day-1 homes are flagged lived-in from data.
- **Replacing with the same building:** refused ("already built here").
- **Refund does not fit the bag:** overflow to the storeroom, message says so (`Inventory.give`, DECISIONS
  "Full bag"). Nothing is ever lost.
- **Payment taken but starting fails** (e.g. a definition went missing): materials go back with
  `Inventory.give`; state unchanged.
- **Rewind to the start of the week** (field loss, DECISIONS 2026-12-03 "no Retry… a loss always rewinds"):
  the whole `town` state rewinds with the checkpoint — finished buildings since then are back to their
  checkpoint state (planned, waiting or under construction), materials paid since are back (Q28).
- **Load while a menu is open / time changes under it:** the menu closes on `EventBus.state_loaded` and on
  any slot change it did not cause; the plot is re-read before confirming.
- **Scene transition in flight** (`SceneRouter.is_transitioning()`): plot prompts and menus refuse.
- **Save with unknown ids, misfit buildings, negative or overfull progress, over-cap helpers, one worker on
  two builds:** validation refuses the save with a readable reason (Q15).
- **Old save loaded:** migration adds the empty town shape and writes the day-1 start buildings; no plans,
  no works.
- **Building that `needs_water` finished with no water:** allowed in M10 (no water yet); from M11 it is
  simply **dry** and does not work (DECISIONS 2026-12-03 "watered or dry (yes/no)").
- **District withered (M19):** not possible in M10. When it is, buildings are never deleted (GDD §2.3).
  [New question folded into Q28's family: do surges pause construction? — left to M19.]
- **Two plots, one building id:** allowed (several coral houses in one street).

## Dependencies

**This system uses — and what each must provide**
| System | Must provide | Status |
|---|---|---|
| Materials, inventory & salvage (`design/gdd/inventory-salvage.md`) | `Inventory.give` (overflow to the storeroom), `Items` ids and names, `Storage`, the four Layer 1 materials, weekly salvage refill (F6); **a combined bag-then-storeroom pay** (F5) | built; the combined pay is new |
| Dungeon building (`design/gdd/dungeon-building.md`) | `BuildRules.missing / cost_text` (extended to bag + storeroom), the menu modality pattern, recheck on confirm, the grey-box pop-in; "dungeon structures are permanent" stays its rule | built |
| Calendar & time (`design/gdd/calendar.md`) | `Calendar.can_do / spend("town_outdoor")` for Humaid's help, refusal texts, summer test, `slot_changed` / `day_advanced` / `state_loaded`; the one time path that construction listens to; delves in the morning only (to update there) | built; its old "town building costs a slot (M10)" note is superseded — only *helping* costs a slot |
| Save & load (`design/gdd/save.md`) | `GameState.data["town"]`, validation for the new shape, the migration step, weekly checkpoint/rewind | built; needs the new step (Q15) |
| Residents, seal & blueprints (`design/gdd/residents-seal.md`, M12) | residents (who can help; the mason and Hamdan as residents with the jobs builder / falaj keeper), **homes and jobs** (lived-in check for replace/remove), the district view checklist that unlocks new buildings | draft; M10 uses stubs until it lands |
| Scene flow & input (ADR-0001, ADR-0002) | `SceneRouter` (to town, `resume_saved`, `is_transitioning`), `InputMode`, `PauseLock` | built |
| Town stand-in (`scripts/main/courtyard_test.gd`) | the Well interactable and time check, home safe spot, HUD, bag, pause menu — carried into the new scene | built (dev scene) |

**Systems that will use this**
- **Falaj routing (M11, `falaj-routing.md`):** plot positions, `needs_water`, watered/dry state; **the
  worker system** (Hamdan as `falaj_keeper`, helpers, pay at start, shifts, half refund on remove).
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
morning only), `inventory-salvage.md` (combined bag+storeroom pay), `dungeon-building.md` (Dependents;
`BuildRules` extension), `save.md` (`town` shape), `residents-seal.md` (helpers, the mason and Hamdan as
residents with jobs, housing numbers in R5), `falaj-routing.md` (shared worker system; its R7 "town work = 1
slot" becomes construction time), `majlis-bonds.md` (majlis rebuild), and point
`design/gdd/systems-index.md` row 10 at this file.

## Tuning Knobs

All values live in data (`data/town/**/*.tres` and a balance resource in `data/balance/`), never in code
(MASTER_PLAN §5.3).

| Knob | Proposed value | Safe range | Affects | Source |
|---|---|---|---|---|
| Plots in the Well quarter | 8 | 6–10 | how full the street feels; total cost and time (F6) | M10 range; Q6 |
| Day-1 built plots | 3 (10 residents) | 2–4 | "many townsfolk from day 1"; how much there is to build | Kayed; Q6 |
| Housing per building (people) | Q7 table (2–5) | 1–6 | reaching 15–20 residents | Kayed's 15–20; Q7 |
| Work slots per building | Q7 table (2–4) | 0–5 | jobs for residents (M12) | Q7; `residents-seal.md` |
| Building costs | Q7 table | 1–10 per item | material pace vs dungeon structures | Q7 |
| Work points by size `W` | 4 / 8 / 12 | small 2–6, medium 6–12, large 10–20 | build time; keep "small ~1, house ~2, big 3+" days | Kayed; F1, Q29 |
| Builder rate `p_B` | 2 | fixed at 2 (tune `W` instead) | baseline speed | F2 |
| Helper rate `p_H` | 1 | 1–2 (≤ `p_B`) | how much helpers matter | Kayed "helpers speed it up"; Q18 |
| Helper cap medium / large | 2 / 4 | 1–3 / 2–6 | max speed-up; dominance of "more people" | Q18 |
| Work shifts per day (non-summer / summer) | 2 / 1 | 2 / 1–2 | summer slowdown | Kayed (no afternoons in summer); Q26 |
| Builders in town at start | 1 | fixed 1 (Kayed) | one build at a time early on | Kayed |
| Refund share `r` | 0.5 | fixed by Kayed (rounding: floor) | freedom to experiment | Kayed 2026-12-03 |
| Slots for plan / start work / help | 0 / 0 / 1 | fixed | town vs dungeon vs majlis pressure | Kayed; Q19 |
| `needs_water` per building | Q7 table | bool | what a dry district can hold (M11) | GDD §2.1 |
| Stub helper pool (until M12) | 4 | 2–6 | M10 testing of helpers | Q23 |

## Acceptance Criteria

**Automated (GUT; `tests/logic/test_town_rules.gd`, `tests/logic/test_construction_rules.gd` and a save
test)**
1. **Fit:** for every plot, a plan is accepted iff the building's category is allowed and its size passes the
   size rule (Q5); a mismatch is refused with a reason.
2. **Every plot is replaceable:** every `PlotDef` in the Well quarter has at least two fitting `BuildingDef`s.
3. **District data:** the Well quarter has the agreed number of plots (Q6), unique plot ids, and its day-1
   start buildings house a total within the agreed day-1 count; a full example layout houses 15–20.
4. **Plans are free:** planning, changing and cancelling a plan (before work) leave bag, storeroom,
   calendar and workers unchanged.
5. **Pay at start, whole or nothing, bag then storeroom:** with one item one short across bag + storeroom,
   starting leaves both unchanged and the plan **waiting**; with exactly enough split across both, the bag
   is emptied of that item first and the storeroom pays the rest (F5 example as a test).
6. **Waiting plan starts later:** a waiting plan starts at the first check point after the missing material
   is added, and is paid then.
7. **One builder, one job:** with two started plans and one builder, only one is under construction; the
   second starts at the check point after the first finishes.
8. **Helpers:** helpers can be added only to medium/large builds, up to the cap (Q18); a small build with
   the builder alone takes exactly `ceil(4/2) = 2` shifts.
9. **Durations (F1–F3):** outside summer with the builder alone, small / medium / large finish after 1 / 2 /
   3 days of shifts; medium + 2 helpers finishes in 2 shifts; the F3 worked examples pass as tests.
10. **Summer:** in summer no afternoon shift is credited; the same build takes twice the days.
11. **Shifts while away:** a Well trip from the morning credits the morning (and non-summer afternoon) shift;
    sleeping from the morning credits that day's remaining shifts; evening → night credits none.
12. **Humaid helps:** helping spends exactly one `town_outdoor` slot and adds `p_H` to that shift; it is
    refused (no slot spent) at night, in the evening and on a summer afternoon.
13. **Replace / remove refund:** replacing X with Y pays Y in full, then refunds `floor(0.5 × cost(X))` per
    item (F4 example as a test); removing refunds the same and empties the plot; overflow goes to the
    storeroom.
14. **Lived-in homes:** replacing or removing a plot flagged lived-in is refused and changes nothing.
15. **No time path bypass:** construction never moves the calendar; only helping spends a slot, and nothing
    emits `day_advanced` except the calendar.
16. **Persistence:** plan 2, start 2 (one finishes, one mid-build), replace 1, save, reset, load → same
    plots, plans, queue, progress and workers.
17. **Rewind:** after the weekly rewind the `town` state equals the checkpoint's (Q28).
18. **Migration & validation:** an older save migrates to the new version with the day-1 start buildings and
    empty plans/works; a save with unknown ids, misfits, bad progress, over-cap helpers or one worker on
    two builds is refused with a readable reason.

**Playtest / evidence (Kayed's M10 steps; screenshots retained in `production/qa/evidence/`)**
19. From **New game (debug)** the game opens in the new town scene (not the courtyard); Humaid can walk the
    square and the whole Well quarter without getting stuck; the Well still works.
20. Day-1 houses stand with townsfolk; the mason is present.
21. Plan 3 buildings, start 2, go down the Well, come back: progress shows; sleep until one finishes; replace
    one, save at home, reload: all results as left.
22. Each plot's prompt is reachable with the one action button; the plan list shows only fitting buildings
    with cost and ~days; the waiting reason is legible.
23. Screenshots: the square; the quarter with lived-in, planned, under-construction and built plots; the
    open plot menu.
24. Kayed's answer to "does the town feel like a place even in grey boxes?" is recorded.
25. `bash tools/check.sh` is green.

## Open Questions

Old questions keep their numbers; answered ones say so and give Kayed's answer (DECISIONS 2026-12-03).
New questions start at Q18 and are all **[Proposal — Kayed to decide]**; recommendations in brackets.

**Earlier questions**
1. **Q1 Town scene** — **Answered (Kayed, 2026-12-03):** a real new town scene replaces the test courtyard
   from M10 (option A).
2. **Q2 Home safe spot:** Umm Saif's house on a fixed lot by the square (A) or a plain marker (B)? [A] —
   still open.
3. **Q3 District name** — **Answered (Kayed, 2026-12-03):** the Well quarter (*Fereej al-Bir*), about 15–20
   residents when full.
4. **Q4 Categories:** home, elder_home, shop, garden (A) or plus a separate workshop (B)? [B] — still open.
5. **Q5 Size rule:** building size ≤ plot size (A) or exact match (B)? [B] — still open.
6. **Q6 Plot layout** — **Reshaped by Kayed's 15–20 residents and "townsfolk live there from day 1":**
   proposed 8 plots, 3 starting with lived-in homes (R4). Still open for approval.
7. **Q7 Building list, costs, names, housing/work slots** — still open; housing raised to household sizes
   (2–5 people) to reach 15–20 (R5).
8. **Q8 Unlocks** — **Partly answered (Kayed, 2026-12-03):** new buildings are rewards on the district view
   checklist (from M12). Still open: are all eight M10 buildings available from day 1? [yes]
9. **Q9 Material source** — **Answered (Kayed, 2026-12-03):** bag first, then storeroom; paid when work
   starts; if short, the plan waits (option B, plus pay-at-start).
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

**New questions raised by the 2026-12-03 decisions** — all **[Proposal — Kayed to decide]**
18. **Q18 Helper speed-up and cap:** each helper adds half a builder's work per shift (`p_H = 1` vs
    `p_B = 2`), at most 2 helpers on a medium and 4 on a large? Or no cap ("any helpers")? [half, with caps]
19. **Q19 Does starting work cost Humaid a slot?** No — he "assigns and goes" (A); or it counts as the
    evening's "one town task" (B)? [A]
20. **Q20 The mason:** his name, look and a line of story (Kayed / narrative team; Gulf name; *ustad* as the
    everyday title)?
21. **Q21 More builders:** how do further builders arrive — a rescued lost person, a checklist reward, a
    mentor (M21)? And does M10 need a `WorkerDef`, or wait for `ResidentDef`? [`WorkerDef` stub in M10]
22. **Q22 What is "big":** helpers on medium *and* large (A), or large only (B)? [A — a house takes helpers]
23. **Q23 Helpers and jobs:** does a helper leave their own job while helping (output paused), and who can
    help before M12 (stub pool of 4)? [yes; stub of 4]
24. **Q24 Humaid's help:** only on medium/large and over the cap (A), or also on small builds (B)? Is his help
    worth a helper (1) or a builder (2)? [A; a helper]
25. **Q25 Queue order:** first started, first built, with "move to front" at the plot; short plans skipped,
    not blocking? [yes]
26. **Q26 Summer shifts:** no afternoon and no evening (1 shift a day, building takes twice as long) (A); or
    work resumes in the cool of the evening (2 shifts, morning + evening) (B)? [A, as Kayed said; B if
    September feels too slow in playtest]
27. **Q27 Removal timing:** instant (A) or a 1-shift builder job (B)? [A]
28. **Q28 Rewind and builds in progress:** the week's rewind restores the town exactly as at the checkpoint
    (builds un-started, progress and materials back) — confirm? Also: do surges (M19) pause construction?
    [yes, full rewind; surges — decide in M19]
29. **Q29 Work points by size:** 4 / 8 / 12 (= 1 / 2 / 3 days alone outside summer)? Should any large
    building (e.g. the date garden) take more than 3 days ("3+")? [4 / 8 / 12; raise per building later]
30. **Q30 Auto-pay from the bag:** when a waiting plan becomes affordable, it pays automatically from bag
    then storeroom (A), or Humaid must confirm again (B), or a per-plan "hold" toggle (C)? [A]
31. **Q31 Cancelling mid-build:** not allowed (A), or allowed with half the materials back and progress lost
    (B)? [B]
32. **Q32 The majlis rebuild:** is rebuilding the ruined majlis a construction job in this system (a large,
    unique building outside the plots, with its own cost and work points), and is it the first town goal of
    Chapter 1? [yes; costs in `majlis-bonds.md`]
33. **Q33 Day-1 houses:** which plots start built and with how many people (proposal: 3 houses, 10
    people), and are some of them damaged and in need of repair (a repair job)? [3 houses, 10 people, no
    repair in M10]
34. **Q34 Plot count:** the M10 file says 6–8 plots; is 8 plots with larger households right for 15–20
    residents, or should the quarter grow to ~10 plots? [8]
