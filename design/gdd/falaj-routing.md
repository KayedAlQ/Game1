# Falaj Routing — Design Document

## Changes 2026-12-03

Kayed's decisions of 2026-12-03 (`docs/design/DECISIONS.md`, the rows dated 2026-12-03, including the
later rows "Site crates", "Helpers", "Cancelling mid-build", "Humaid on site", "Build times", "Falaj crew"
and "Falaj details") override the earlier draft. What changed in this doc:

- **You plan a channel by dragging a path.** The game picks the straights, corners and splits for you. No piece
  picking or rotating for ordinary channel.
- **Plan first, build later, like town buildings.** Plans are free and you can draw as many as you like. The falaj
  keeper **Hamdan** and helpers dig a planned channel over time. The shared construction rules — site crates,
  work points, helpers, the queue, cancelling, rewind and refunds — live in the approved
  `design/gdd/town-district.md` and are referenced here, not repeated.
- **A site crate at the plan's start cell** (replaces "paid when work starts, bag then storeroom"). Every falaj
  plan gets a small site crate at the cell where its drag started, with the same rules as a building's crate:
  Humaid fills it by hand from the bag or with one "fill from storeroom" button; what is in it is kept for that
  plan only; nothing is ever taken automatically. A plan **starts by itself** once Humaid has given the word, its
  crate is full and Hamdan is free. The word can be given before the crate is full (the plan then waits).
- **Hamdan lives in the Well quarter from day 1.** Only his Chapter 3 story beats wait.
- **Gates and cisterns**: point at a cell and pick from a short list.
- **Water flows only when the whole job is finished.** A half-dug channel carries no water.
- **Dig speed aligned with town-district.md** (Kayed to confirm the numbers in playtest): Hamdan 2 work points per
  shift, a helper 1, summer morning only; straight / corner / split 1 point, gate 2, cistern 4; at most 2 helpers
  on a job of up to 8 points, 4 above.
- **Each falaj head waters at most 6 buildings** (proposal). A channel to the Well uses one of those places, so
  following Al-Muhsin's blueprints costs a home. When a head is full, the buildings furthest along the channel stay
  dry and show "this head is full".
- **One shared work queue** for buildings and falaj; **builders help anywhere** (Hamdan on buildings, Ustad Juma
  on falaj).
- **Cancelling a job mid-dig** is allowed: progress is lost, half the materials go back to the storeroom.
  **Removing** finished channel is **instant**, half to the storeroom.
- **Buildings are simply wet or dry.** A building that needs water is wet if a finished channel reaches it (and its
  head has room), dry if not. All water amounts are gone: no source flow, no channel capacity, no building demand,
  no spill, no halving at splits.
- **The cistern is a hub now** (a 4-way meeting point), and it **also stores water once surges arrive in M19**.
- **Town falaj can be removed or replaced for half the materials back.** (Dungeon structures stay permanent; that
  rule is not this doc's.)
- **"Blueprints" now means only Al-Muhsin's town layout**, and following it gives no hidden bonus. Dungeon
  blueprints are now called **room sketches**; this doc does not use them.
- Formulas, Edge Cases, Tuning Knobs, Acceptance Criteria, the save shape and Open Questions rewritten to match.
  **Approved by Kayed 2026-12-03**; answered questions are marked, the ones still open are listed.

---
**Status**: Approved by Kayed 2026-12-03 (remaining open questions listed)
**Milestone**: M11 (`docs/milestones/M11_falaj_routing.md`)
**Doc type**: New design (the system is not built yet)
**Date**: 2026-12-03
**Author**: Claude (lead developer), for Kayed (creative director)
**Implements Pillar**: Town building — "water + people = the seal" (`docs/MASTER_PLAN.md` §2, pillar 2)

**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override everything older)
- `docs/design/DECISIONS.md`, rows dated **2026-12-03**: "Town building takes people and time", "Replacing a town
  building refunds half", "Falaj", "Naming", "District view", "Daily rhythm", "Combat changes" (a loss rewinds to
  the start of the week), "Town size (M10)", "Site crates", the mason Ustad Juma, "Helpers", "Cancelling
  mid-build", "Humaid on site", "Build times", "Falaj crew", "Falaj details". Older rows: 2026-12-01 "One action button … F removed"; 2026-12-02 Inventory (M09), Full
  bag, Dungeon kit (2 m grid, costs), Calendar (M07).
- `docs/design/GDD.md` v1.3: §2.1 Core (water + people = the seal), §2.1b Blueprints & alignment, §2.2 Placement
  ("free falaj routing on a grid between plots: channels, splits, gates, cisterns"), §2.3 Withering surges,
  §5 Calendar (summer afternoons), §7 Crafting & economy (layer materials; "falaj parts"), §8 Core loop,
  §9 item 1 ("the town is the seal").
- `docs/MASTER_PLAN.md`: §1 Vision, §2 Pillars, §4 Systems table, §5.3 data architecture, §5.4 testing,
  §8.1 MVP, §10 Risks ("Falaj routing feels fiddly"), §11 M10–M14, M19, M37.
- Milestones: `docs/milestones/M11_falaj_routing.md` (this system), `M10_town_greybox.md`, `M12_residents_seal.md`,
  `M14_one_week.md`, `M19_surges.md`, `M31_ch3_layer3.md`, `M35_ch5_endings.md`, `M37_art_town.md`.
- Story & art: `docs/story/WORLD.md`, `docs/story/CHARACTERS.md` (Hamdan, *arif al-falaj*),
  `docs/story/CHAPTERS.md` (Ch1, Ch3), `docs/story/characters/mahra.md`, `docs/ART_STYLE.md`,
  `docs/art/PALETTE_TOWN.md`, `.claude/skills/cultural-care/SKILL.md`.
- Related design docs: **`design/gdd/town-district.md`** (M10, approved 2026-12-03; owns the shared construction
  rules — plans, site crates, work points, builders and helpers, the queue, summer shifts, cancelling, rewind, half
  refund),
  `design/gdd/inventory-salvage.md`, `design/gdd/dungeon-building.md`, `design/gdd/calendar.md`,
  `design/gdd/save.md`, `design/gdd/systems-index.md`.
- Architecture: `docs/architecture/adr-0002-input-and-pause-ownership.md`,
  `adr-0003-save-schema-and-migrations.md`, `adr-0004-calendar-single-time-path.md`,
  `adr-0005-dungeon-layout-grid-and-placement-ids.md`.
---

> **How to read this draft.** Plain statements are rules taken from the sources above, with the source named.
> Anything the sources do not settle is written as **`[Proposal — Kayed to decide]`** with one or two options and a
> recommendation, and is listed again under **Open Questions**. Nothing tagged as a proposal is a decision.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` (systems-index #11) · Key deps: Town district &
> construction (M10), Inventory, Calendar, Save · Key dependents: Residents/seal/blueprints (M12), One week (M14),
> Surges (M19), Endings (M35)

## Overview

The falaj is Al-Nadra's water: open channels that carry water from its source through the town to homes, gardens
and workshops. In The Echoes Beneath **the falaj network is the seal** (GDD §2.1): the player rebuilds the town's
*aflaj* and decides where the water goes. On a grid laid over a district, *between* its fixed building plots
(GDD §2.2), the player **drags a path** to plan a channel; the game shapes it into straights, corners and splits
(DECISIONS 2026-12-03 "Falaj"). Gates and cisterns are added by pointing at a cell and picking from a short list. A plan costs nothing; its
materials go into a **site crate** at its start cell, filled by hand. The falaj keeper **Hamdan**, in town from day
1, and helpers then **dig it over time**, like a town building (DECISIONS 2026-12-03; shared rules in
`design/gdd/town-district.md`). When the whole job is finished, water runs in it. A building that needs water is
**wet** if a finished, open channel reaches it and its falaj head still has room (each head waters at most a few
buildings, the Well counting as one), and **dry** if not; **dry buildings do not work** (M11). There are no water amounts: wet or dry is yes or no. A pure-logic solver,
`WaterNetwork.solve(grid) -> Dictionary` (M11), decides which channel cells are wet, which buildings are wet, and
whether water reaches the Well. Its results feed M12 (water coverage, and "a channel to the Well counts as water to
the Well"). M11 ends on one question for Kayed's playtest: **is routing water fun and relaxing, or fiddly?**
(M11; MASTER_PLAN §10).

## Player Fantasy

*The satisfaction of water flowing back to people who need it* (MASTER_PLAN §1). Humaid is a craftsman, not a
general. The fantasy is the quiet competence of someone restoring a shared, centuries-old system together with the
people who know it: walking the ground with the keeper, tracing where the new line should run, coming back from the
Well's depths to find the channel cut and lined, and watching a dry garden darken and a house's lamps come on.
Al-Nadra's texture includes "the falaj gurgling" (WORLD.md). Routing should feel like tending and planning, not like
solving a pipe puzzle against a timer: calm, readable, forgiving. The tension comes from the calendar (surges, the
moon), from limited hands and materials (what gets dug first), and from the moral weight of *where* the water goes
(Al-Muhsin's blueprints vs your own design, GDD §2.1b).

Plan-then-build adds a second feeling: **the town works with you.** Humaid draws the line and assigns the work; the
keeper and his helpers carry it out while Humaid is away. Humaid can also pick up a tool and help for a slot
(DECISIONS 2026-12-03 "Town building").

Two feelings carry the story. Early on, following Al-Muhsin's layout and sending water to the Well "feels good, and
colour returns to one street" (CHAPTERS.md Ch1). Later, after the burn in Chapter 3, the player sees what that water
was feeding. The tool stays the same and only its meaning changes. So this system makes "water to the Well" a plain,
measurable outcome (M11) and passes no judgement on it. Al-Muhsin's layout is "just a good layout (no hidden bonus)",
so the player's own design can be as strong (DECISIONS 2026-12-03 "Naming").

**Cultural care (rules, from `.claude/skills/cultural-care/SKILL.md` and WORLD.md).**
- The falaj is presented as real, living Emirati heritage (Al Ain-style aflaj, WORLD.md; ART_STYLE.md): a communal
  system that people maintain together, with knowledge passed down by keepers like **Hamdan**, the *arif al-falaj*
  (CHARACTERS.md). Shared digging by keeper and helpers fits that communal tradition. Hamdan is shown as a skilled,
  respected keeper, never as hired muscle or comic relief. The falaj is never exotic decoration and never magic.
  The water is ordinary water.
- **No religious places or practices on the network.** No religious building, washing area or practice is ever a
  plot, a destination, a source, a bonus or a target. Plots come only from `design/gdd/town-district.md`'s
  categories (houses, shops, gardens, elders' homes, GDD §2.2).
- The Well's role (water sent to it feeds Barghash, GDD §2.1) is the **founders' crime**, not a judgement on falaj
  tradition. Hamdan's inherited monthly rite at the Well (CHARACTERS.md, CHAPTERS.md Ch3) is a story beat for
  M31/M32. It is **not** a gameplay object in this system, and his digging work never touches it.
- On-screen terms: English piece names (straight, corner, split, gate, cistern). Transliterated words only where the
  sources already use them (falaj, aflaj, *arif al-falaj*), per GDD §7c. Any further Arabic falaj vocabulary must be
  checked against sources and approved by Kayed before use (Open Questions).
- No copying: the grid, pieces, construction and solver here are designed for this game. They do not adapt any
  existing game's pipe, irrigation or construction system or names (DECISIONS 2026-12-01 rule).

## Detailed Rules

### R1. The falaj grid (sourced: GDD §2.2, M11)
1. Each district has a **routing grid** laid over the ground **between its fixed plots** (GDD §2.2). Channel pieces
   go only on routing cells. They never go on a plot, the Well's cell, a falaj head or a blocked cell.
2. The grid's size, its cells and which cells are plots come from the district's definition (`DistrictDef` /
   `PlotDef`, owned by `design/gdd/town-district.md`, M10). The first district is the Well quarter
   (Fereej al-Bir; DECISIONS 2026-12-03).
3. **`[Proposal — Kayed to decide]` Cell size.** Option A *(recommended)*: 2 m cells, the same grid unit as the
   dungeon kit (DECISIONS 2026-12-02; ADR-0005), so code and placement ids are shared. Option B: 1 m cells.
4. **`[Proposal — Kayed to decide]` Where the source is.** Option A *(recommended)*: each district has one or more
   authored **falaj heads**, fixed cells at the district edge where the channel arrives from the mountain side
   (WORLD.md). The player cannot place or move them. The Well is a **destination only**. Option B: the Well is also
   the source, which makes "water to the Well" circular.
5. **The Well cell** is a fixed, authored cell on the grid edge next to the square. A finished, wet channel that
   reaches it means **water to the Well** (M11, for M12).

### R2. Channel pieces (sourced list: M11 — straight, corner, split, gate, cistern)
Each piece occupies one cell, has a rotation (0–3) and **openings** on some of its four sides. Two neighbouring
cells are **connected** only when both have an opening facing the other. Rotation is set by the game from the
dragged path (R6), not by the player.

| Piece | Openings | Role | Status |
|---|---|---|---|
| Straight | 2 (opposite) | carries water | sourced (M11); chosen by the drag |
| Corner | 2 (adjacent) | turns the channel | sourced (M11); chosen by the drag |
| Split | 3 (T) | branches the channel | sourced (M11; chosen by the drag, DECISIONS 2026-12-03); T-shape `[Proposal]` R2.1 |
| Gate | 2 (opposite) + open/closed | a closed gate stops water past it | sourced (M11; GDD §2.2) |
| Cistern | 4 | a **hub** where up to four channels meet; also stores water from M19 | sourced (DECISIONS 2026-12-03) |
| Falaj head (source) | 1 (authored) | water starts here | `[Proposal]` R1.4 |
| Well | any side (authored) | accepts water; counts as water to the Well | sourced (M11) |

1. **`[Proposal — Kayed to decide]` Split shape.** Option A *(recommended)*: the drag makes only T-splits (where a
   new path leaves the side of a channel); a 4-way meeting point is a cistern. Option B: the drag can also make a
   4-way cross.
2. **Cistern (sourced: DECISIONS 2026-12-03).** In M11 a cistern is a **hub**: a 4-way junction. It holds no water
   in M11 and the solver stays a pure function. **From M19 (surges) it also stores water**; how much and how it is
   used in a surge is M19's design, not this doc's. **`[Proposal — Kayed to decide]`** Does a cistern in M11 also
   water plots within a short reach (2 cells) without a channel to each? Option A *(recommended)*: yes, reach 2, so
   a cistern is worth its higher cost and a cluster of houses can share one (each still uses a place on its head,
   F2b). Option B: no, a cistern is only a junction.
3. **Gates** are open or closed. (A half-open gate means nothing without water amounts; see Open Question 6.)
4. Piece definitions are data: `data/town/channel_pieces/*.tres` (M11 "Files touched"), with id, openings, cost,
   work points (F5) and placeholder look. No gameplay number is hard-coded (coding standards; MASTER_PLAN §5.3).

### R3. Flow (sourced: M11 — flow from the source through connected channels; gates; loops; disconnected pieces; DECISIONS 2026-12-03 — wet or dry, no amounts)
1. Water starts at each falaj head and spreads through **finished** pieces that are connected to each other.
   Planned pieces and pieces of a job still being dug carry no water: water flows only when the whole job is
   finished (Kayed 2026-12-03, "Falaj crew"; R7.10).
2. A **closed gate** passes nothing. Cells beyond it are dry unless another path reaches them.
3. A **split** or **cistern** sends water down every open branch. Water is not divided: every branch is simply wet.
4. **Disconnected pieces** (not reachable from any head) are dry.
5. **Loops** are harmless: a cell is wet or not, and the solver visits each cell once (F1). Nothing is
   double-counted and the solver always finishes (M11 tests).
6. A **dead end** is just the end of a wet channel. Nothing floods and nothing is damaged.
7. **No amounts.** There is no source flow, capacity, demand or spill (DECISIONS 2026-12-03: "Buildings are simply
   watered or dry (yes/no)"). But each head can water only a capped number of buildings (R4.5).

### R4. Watering buildings (sourced: M11; DECISIONS 2026-12-03)
1. Whether a building needs water is a field of its `BuildingDef` (`needs_water`, owned by
   `design/gdd/town-district.md`). Buildings that do not need water ignore this system.
2. A building that needs water is **wet** when a wet channel reaches its plot and its head has a place for it
   (F2, F2b), and **dry** otherwise. **A dry
   building does not work** (M11). What "working" gives (homes, jobs, goods, seal) belongs to M10/M12/M24. This
   system only reports wet or dry.
3. **`[Proposal — Kayed to decide]` What counts as "reaching" a plot.** Option A *(recommended)*: a wet channel cell
   orthogonally next to any of the plot's edge cells, or a wet cistern within its reach (R2.2). Option B: each plot
   has one authored inlet cell and only that cell counts.
4. **Wet/dry must be obvious** (M11 acceptance): a placeholder blue animated strip on wet channel cells, and for dry
   buildings a distinct dry look plus an icon. The dry look follows the withered direction, "darker and
   higher-contrast, not washed out" (ART_STYLE.md), but stays clearly different from M19's full withered state.
   A building refused by a full head shows its own **"this head is full"** icon and line, so the player knows the
   fix is a gate, another head or fewer buildings on that head, not a longer channel.
5. **Head capacity** (Kayed 2026-12-03, "Falaj details"; answers Q27). **Each falaj head waters at most `C`
   buildings** (proposal `C = 6`, data). **A channel to the Well uses one of those places**, so following
   Al-Muhsin's blueprints costs homes. When a head reaches more destinations than it has places, the ones
   **nearest along the channel** are served and the **furthest stay dry** with "this head is full" (F2b; ordering
   rule `[Proposal]`, Open Question 33). A destination two heads reach goes to the nearest head with room. Closing a
   gate takes the destinations past it out of the count, so gates decide who gets the places. The planner shows
   each head's count ("5 of 6").

### R5. Water to the Well (sourced: M11, for M12)
1. `water_to_well` is `true` when a wet cell is connected to the Well cell and its head has a place for it (F4,
   R4.5). With no amounts, it is a yes/no.
2. M11 does not judge it. Blueprint alignment (Al-Muhsin's town layout) and the endings read it later (M12, M35;
   GDD §2.1b). Following the blueprints gives **no hidden bonus** (DECISIONS 2026-12-03 "Naming").

### R6. Planning (sourced: DECISIONS 2026-12-03 "Falaj" — drag a path to plan; "Town building" — plans are free; M11 — undo, quick with mouse and gamepad)
1. **Opening the planner.** M11 said "toggle **F**", but DECISIONS 2026-12-01 **removed F**, and DECISIONS
   2026-12-03 "Daily rhythm" says **the town is the menu: walk to things**. So the planner is opened by walking to
   something in the district and pressing the one action button. **`[Proposal — Kayed to decide]`** what that thing
   is: Option A *(recommended)*: Hamdan, or a planning board at the falaj head beside where he works ("Plan the
   channels"). Option B: any falaj head.
2. While the planner is open it owns input and pause, under ADR-0002 (as the dungeon build menu does). Esc / pause
   closes it.
3. **Drag to plan (sourced).** Hold the action button and drag across cells. The game lays a planned path and picks
   straights and corners from its shape; a drag that starts or ends on the side of an existing or planned channel
   makes a split there (sourced: "the game picks straights/corners/splits"). **Gates and cisterns** are added by
   pointing at a cell and picking from a short list (gate / cistern / plain) (Kayed 2026-12-03, "Falaj details";
   answers Q24). On a planned cell this changes that plan (and its cost; see Edge Cases); on a finished cell, see
   Open Question 36.
4. **Gamepad.** The cursor steps one cell at a time with the stick or d-pad. Hold **A** and move to drag a path.
   Release to finish. Bindings for undo, remove and gate toggle are a `[Proposal]` (Tuning Knobs, Open Questions).
5. **Plans are free** (sourced: "plans are free"). Drawing, changing and deleting a plan costs no materials and no
   time. There is no limit on how many plans exist (sourced: "plan as many buildings as you like", applied to the
   falaj by "like buildings").
6. **Preview.** Planned pieces are drawn as a ghost path. **`[Proposal]`** The planner shows the water *as it would
   be once every plan is finished* (ghost water on planned cells; wet/dry icons on buildings marked "when built"),
   by running the solver on finished + planned pieces, head cap included. The real result uses finished pieces
   only.
7. **Undo** (M11) removes the last planned stroke. Plans are free; if that plan's crate already holds anything, it
   goes back to the storeroom in full (town-district.md R6a).
8. **One drag = one job** *(`[Proposal]`)*. Each confirmed stroke becomes one falaj **job** that is dug as a whole
   (R7) and gets one site crate at its start cell (R7.2). The planner shows each job's materials, what its crate
   still needs, its work points and estimated dig time (F5–F7).
9. Leaving the planner commits the plans to `GameState`. It saves nothing by itself. Saving stays at safe spots and
   in-town save points (DECISIONS 2026-12-01).

### R7. Digging (sourced: DECISIONS 2026-12-03 "Falaj", "Falaj crew", "Falaj details", "Site crates", "Helpers", "Cancelling mid-build", "Humaid on site", "Build times")
The shared construction rules are owned by the approved **`design/gdd/town-district.md`**: site crates (R6a, F5),
workers and helpers (R7), starting work and the queue (R9), work shifts and check points (R10), refunds (R11) and
rewind (R12). This section only states how they apply to the falaj; where the two docs differ, town-district.md
wins and this doc is updated to match.
1. **Keeper.** **Hamdan lives in the Well quarter from day 1** as its falaj keeper (Kayed, "Falaj crew"; answers
   Q23). Only his story beats wait for Chapter 3 (M31/M32). Every falaj job needs Hamdan as its lead worker (worker
   role `falaj_keeper`), as every building needs Ustad Juma (role `builder`). He leads one job at a time.
2. **Site crate at the start cell** (Kayed, "Falaj crew"; supersedes the old "paid when work starts, bag then
   storeroom" and Q32). Every falaj plan (one job, R6.8) has a small **site crate** beside its **start cell**: the
   cell where the drag began, or, for a stroke that begins on an existing channel, the first new cell. The crate
   exists from the moment the plan is committed until work starts or the plan is deleted. It follows
   town-district.md **R6a and F5 unchanged**: "put in" from the bag (only items the plan still needs, up to the
   amount needed), one "fill from storeroom" button, never more than the cost, contents **reserved** for that plan
   (out of the bag and storeroom counts, unusable for anything else), and **nothing is ever taken automatically**.
   The bag screen's "In site crates: …" line (Kayed, "Falaj details") includes falaj crates. The crate is a world
   interactable: walk to it and press the action button (the planner is not needed). It does not block planning on
   its cell.
3. **Giving the word** costs no slot (organising is free: Kayed, "Humaid on site"; answers Q16). It is given at the
   crate or in the planner, and **can be given before the crate is full**; the plan then waits with "Waiting: crate
   needs <X>" (Kayed, "Falaj details").
4. **Start.** At every check point (town-district.md R10) a falaj plan **starts by itself** when the word has been
   given, its crate is full and Hamdan is free (town-district.md R9 order and recheck rule). Then the crate's
   contents are **used up** (the crate disappears and a dig site appears along the job's cells). Otherwise it waits:
   "Waiting: crate needs <X>", "Waiting: Hamdan is digging the <job>", or "Waiting: Hamdan is helping on the
   <building>".
5. **One shared queue** (Kayed, "Falaj crew"; answers Q30). Building plans and falaj jobs sit in **one** work queue
   with the town's rules: first started, first built; a plan whose crate is not full is skipped, never blocking;
   Humaid can move a plan to the front. Each lead takes the first startable job of his own kind (Ustad Juma
   buildings, Hamdan falaj).
6. **Helpers** follow town-district.md R7: any resident can help, their own job pauses while they help, and the
   helper list shows what each person is doing; M10/M11 use the stand-in pool of 4 placeholder neighbours until
   residents arrive in M12. A helper adds 1 work point per shift, Hamdan 2. **Cap: at most 2 helpers on a job of up
   to 8 work points, 4 on a job above 8** (aligned with town-district.md's medium and large; Kayed to confirm the
   numbers in playtest).
7. **Builders help anywhere** (Kayed, "Falaj crew"; answers Q31): Hamdan can help on a building and Ustad Juma on a
   falaj job, each as a helper, while he is not leading a job of his own. While he helps he is busy, so jobs of his
   own kind wait. `[Proposal — Kayed to decide]` he counts as one helper (1 point) there, not as a second lead
   (Open Question 35).
8. **Humaid helps for a slot** (town-district.md R7): `Calendar.spend("town_outdoor")`, worth one helper, never at
   night or on a summer afternoon. `[Proposal — Kayed to decide]` (Open Question 34): only on jobs above 4 work
   points, as with medium and large buildings; whether he counts on top of the helper cap follows town Q40.
9. **Shifts** (town-district.md R10): workers dig in the morning and afternoon shifts; **in summer, the morning shift
   only**; never in the evening or at night. Work goes on while Humaid is away, including during a delve. Digging
   reads the calendar's single time path and never moves time.
10. **Finishing — water flows only when the whole job is finished** (Kayed, "Falaj crew"; answers Q25). At the end
    of the shift in which progress reaches the job's size (F5), all its pieces become finished channel at once, the
    solver re-runs and water runs in them (`water_changed`, R10). Until then no piece of the job carries water.
    Hamdan and helpers are freed; a message names it ("Hamdan finished the channel to the garden.").
11. **Gates** on finished channel are toggled for free and at once, from the planner or at the gate
    *(`[Proposal]`: gates exist to redirect water, so charging for them punishes the core verb; Open Question 14)*.
12. **Cancelling a job mid-dig** is allowed (Kayed, "Cancelling mid-build", same as town-district.md R11; answers
    Q28): progress is lost, the job and all its pieces are gone (nothing of it stays as channel), **half the job's
    cost** (F8 share, rounded down per item) goes **to the storeroom**, and Hamdan and the helpers are freed.

### R8. Removing and replacing (sourced: DECISIONS 2026-12-03 "Replacing a town building refunds half … Town buildings and falaj can be replaced/removed"; "Falaj details")
1. **Finished falaj** can be removed. **Removal is instant** (Kayed, "Falaj details"; answers Q29): no slot, no
   workers. It returns **half** its materials (F8) **to the storeroom** (as town-district.md R11).
2. **Replacing** a stretch of channel is a removal (half refund) followed by a new plan with its own site crate.
3. **A plan not yet started** (word given or not) is deleted for free; everything in its crate goes back **in full
   to the storeroom** (town-district.md R6a).
   **Erasing part of a plan** (Kayed, M11 playtest 2026-12-03): hold erase (right mouse / X / LB) and move, or
   [B] → "Remove this piece". Neighbours lose the opening toward an erased cell; a plan cut in the middle splits
   in two (the part with the crate keeps it, the other starts with an empty crate); a crate keeps only what its
   new cost needs (the rest to the storeroom); an emptied plan is cancelled (crate back in full).
4. **A job in progress** can be cancelled (R7.12): progress lost, half back to the storeroom.
5. Dungeon structures are permanent (sourced). This system has none.

### R9. Persistence (sourced: CLAUDE.md save rule; save.md; ADR-0003; town-district.md R12)
1. The **layout and the work** are saved: finished pieces, rotations, gate states, plans, each plan's **site crate
   contents**, the word (place in the shared queue), and each started job's progress and helpers. **Results** (wet
   cells, wet and served buildings, full heads, `water_to_well`) are **never saved**; `solve` recomputes them after
   load and after every change.
2. **`[Proposal]` shape** under the existing `GameState.data["town"]`:
   `town.falaj = { <district_id>: { "pieces": [<placement id>, …], "gates_closed": [<cell id>, …],
   "jobs": [ { "id": …, "pieces": [<placement id>, …], "start_cell": <cell id>, "crate": {<item_id>: count},
   "started": bool, "progress": int } , …] } }`,
   with placement ids as text in the style of ADR-0005 (for example `split@4,7:r1`). `crate` is the job's site
   crate contents before work starts (emptied when `started` turns true). The word, queue order and helper
   assignments live in town-district.md's shared `queue` / `works` (R12 there), with a falaj job referenced as
   `falaj:<district_id>:<job id>` beside plot ids (one shared queue, R7.5).
3. Per the project rule (CLAUDE.md "Saves"): adding this key **bumps `SaveMigrations.CURRENT`** to the next version
   after M10's (CURRENT is 10 today; M10 may take 11). It also needs a migration that adds `town.falaj: {}` when
   absent, validation in `StateSchema`, and a test.
4. Validation drops malformed, unknown or conflicting entries: unknown piece, out-of-grid cell, a cell on a plot,
   two finished pieces in one cell, bad rotation, a gate id with no gate, a job with negative progress or progress
   above its size (clamped), progress above 0 on a job not started, a **crate item not in the job's cost, a crate
   count below 0 or above the job's cost of that item**, a non-empty crate on a started job, or a queue entry naming
   a falaj job that does not exist. The district still loads.
5. **Week rewind** (sourced: DECISIONS 2026-12-03 "Combat changes", "Cancelling mid-build"). Falaj state is part of
   `GameState`, so the rewind restores plans, jobs, progress and **every crate's contents** exactly as they were at
   the weekly checkpoint, and the bag and storeroom with them (town-district.md R12).

### R10. Events (`[Proposal]`)
After a committed change, a finished job, a gate toggle or a load, if the solve result differs from the previous one,
emit `EventBus.water_changed(district_id)`. When a crate changes, a job starts, waits, finishes or is cancelled,
emit the shared construction events town-district.md defines (`town_changed`, its Q16), so the night summary can
report "Hamdan finished the channel to the garden" (DECISIONS 2026-12-03 "Daily rhythm": night = day summary). M12,
the HUD and building visuals listen instead of reaching into the grid scene (MASTER_PLAN §4).

### Out of scope (later milestones — pointers only)
- **Seal strength, blueprint alignment** (Al-Muhsin's town layout), the blueprint ghost overlay and the district
  view's checklist (residents' wishes, district needs, story and hidden goals): **M12**
  (`docs/milestones/M12_residents_seal.md`; DECISIONS 2026-12-03 "District view"). M11 only supplies wet/dry,
  coverage and `water_to_well`.
- **Withering surges** and the **cistern's water store**: **M19** (GDD §2.3; DECISIONS 2026-12-03).
- **Falaj parts from crafting**: **M20** (GDD §7).
- **Goods** from watered gardens and workshops: **M24**.
- **Hamdan's story** (his water shares, his rite at the Well): **M31/M32** (CHARACTERS.md, CHAPTERS.md Ch3).
  **Old falaj tiles** (Layer 3 material): **M31**.
- **Mahra's bond tier 1**, "Rebuild the falaj channel to her groves" (mahra.md): **M22**.
- **Endings** reading the water network: **M35**.
- **Real falaj art**: **M37**.

## Formulas

> Dig numbers (F5–F6) are **aligned with `design/gdd/town-district.md` F1–F3** (Kayed's town numbers, 2026-12-03:
> builder 2 work points per shift, helper 1, summer morning only, helper caps) — **Kayed to confirm them for the
> falaj in playtest**. The head cap `C` (F2b) is Kayed's proposal value. Piece costs and work points per piece are
> proposals. Values live in data (`data/town/channel_pieces/*.tres` and `data/balance/falaj.tres`, proposed) and are
> tuned in M14 and M41. All water amounts from the earlier draft (source flow, capacity, demand, spill, split
> division) are removed (DECISIONS 2026-12-03).

**Variables**

| Symbol | Meaning | Type / range |
|---|---|---|
| `F` | set of finished pieces in the district (pieces of finished jobs only) | set of cells |
| `wet(x)` | whether cell `x` carries water | bool |
| `d_h(x)` | distance along the channel from head `h` to cell `x`: steps in the walk F1 | int ≥ 0 |
| `C` | most destinations one falaj head can water | int, proposed **6** (Kayed's proposal), safe 4–10 |
| `N`, `W` | water-needing buildings built in the district; of those, wet | ints, `0 ≤ W ≤ N` |
| `u_p` | work points of piece `p` | int, 1–4 |
| `U_j` | work points of job `j` | int ≥ 1 |
| `p_K` | Hamdan's work per shift (town `p_B`) | 2 |
| `p_H` | one helper's (or Humaid's) work per shift | 1 |
| `H` | helpers on the job | int, 0 … `H_max(U_j)` |
| `H_max(U)` | helper cap | 2 if `U ≤ 8`; 4 if `U > 8` |
| `h_t` | 1 if Humaid helps in shift `t`, else 0 | 0–1 |
| `s(day)` | work shifts per day | 2 (morning, afternoon); 1 in summer (morning) |
| `cost_i(p)` | how many of item `i` piece `p` costs | int ≥ 0 |
| `crate_i(j)` | item `i` in job `j`'s site crate | `0 ≤ crate_i ≤ cost_i(j)` |
| `ρ` | refund share (remove, cancel mid-dig) | 0.5 (sourced: "refunds half") |

**F1 — Wet cells (reachability)**
`wet(x) = true` iff `x ∈ F` and there is a chain of connected finished cells from a falaj head to `x` that passes
through no closed gate. Computed by one breadth-first walk per head, visiting each cell once, so loops cost nothing
extra and the walk always ends (O(cells × heads)). The walk also records `d_h(x)`, the fewest steps from head `h`.

**F2 — Reached and wet building**
`reached(b) = needs_water(b) ∧ (∃ wet cell orthogonally next to b's plot ∨ ∃ wet cistern within reach of b's plot)`.
`wet(b) = reached(b) ∧ served(b)` (F2b). A building with `needs_water = false` is neither wet nor dry (not reported).

**F2b — Head capacity (Kayed, "Falaj details": each head waters a capped number of buildings; proposal C = 6)**
A **destination** is a reached water-needing building, or the Well if a wet cell connects to it. For each
destination `D` and each head `h` that reaches it: `d_h(D)` = the smallest `d_h(x)` over the wet cells `x` that
reach `D`.
1. Sort all destinations by `(min_h d_h(D), plot id)` — nearest along the channel first; the Well's id sorts after
   plot ids on a tie `[Proposal]`.
2. Go through them in that order. Give each to the head that reaches it with the smallest `d_h(D)` and still serves
   fewer than `C` destinations (tie: lower head id). `served(D) = true`.
3. If every head that reaches `D` already serves `C`, `served(D) = false`: `D` stays **dry** and is marked
   **"this head is full"**.
Channel cells stay wet either way; only the destination is refused. A closed gate takes the destinations past it
out of the count, so gates choose who gets the places. Deterministic and pure: the same grid always gives the same
result.

**F3 — Water coverage (input to M12)**
`coverage = W / N` for `N > 0`, where `W` counts served (wet) buildings only. Range 0.0–1.0. For `N = 0`:
**`[Proposal]`** returns 0.0 with `has_needs = false`, so M12 decides what an empty district means.

**F4 — Water to the Well**
`water_to_well = ∃ wet cell connected to the Well cell ∧ served(Well)`.

**F5 — Job size**
`U_j = Σ u_p` over the job's pieces. `u`: straight 1, corner 1, split 1, gate 2, cistern 4 (proposal, kept; on the
town's scale, small 4 / medium 8 / large 12).

**F6 — Dig rate and dig time (aligned with town-district.md F2–F3)**
Work in shift `t`: `R_t = p_K + p_H · (H + h_t)`, with `H ≤ H_max(U_j)`.
At the end of each work shift: `progress ← min(U_j, progress + R_t)`; the job is finished in the first shift where
`progress = U_j`. With a constant crew: shifts `n = ceil(U_j / (p_K + p_H · H))`; days ≈ `n / s(day)`, counted shift
by shift (summer takes twice the days). If helpers join or leave mid-job, `R` changes from the next shift.

**F7 — Cost of a job and its site crate** (crate rules: town-district.md F5, unchanged)
`cost_i(j) = Σ cost_i(p)` over the job's pieces. The crate fills only through "put in" (from the bag) and "fill from
storeroom", exactly as town-district.md F5: `needed_i = cost_i(j) − crate_i(j)`.
Work can start iff the word is given ∧ `needed_i = 0` for every `i` ∧ Hamdan is free. At start the crate is used up.
Delete before work: `storeroom_i += crate_i(j)` (in full).

**Proposed piece costs** (Layer 1 materials only: coral stone, old timber, rope, iron nails; GDD §7) — unchanged
from the earlier draft:

| Piece | Cost (proposed) | Work points `u` | Rationale |
|---|---|---|---|
| Straight / corner | 1 coral stone | 1 | a stone-lined channel segment |
| Split | 1 coral stone + 1 old timber | 1 | stone body with a timber divider |
| Gate | 1 old timber + 1 iron nails | 2 | a wooden board set in a cut frame |
| Cistern | 3 coral stone + 1 rope | 4 | a small lined basin; the most digging |

**F8 — Half refund** (sourced share: half; remove or cancel mid-dig)
For one removal over pieces `P`, or a cancelled job `j` (`P` = all its pieces):
`refund_i = floor(ρ · Σ_{p∈P} cost_i(p))`, **to the storeroom**. The sum is taken **before** rounding down, so
removing 4 straights (4 coral) returns 2 coral, not 0. Removing a single straight returns `floor(0.5) = 0` (Edge
Cases).

**Supply check** (inventory-salvage.md R4): Layer 1 section A yields per week **6 coral stone**, 9 old timber,
4 rope and 4 iron nails, plus rot-crawler loot. Coral stone is also spent on the safe room (3) and coffee house (2),
and on town buildings (town-district.md F6: about 15 coral for the quarter). With 1 coral per segment, a 20-segment
network takes about 3–4 weeks of coral. **`[Proposal — Kayed to decide]`**: Option A, keep 1 coral per segment and
raise coral salvage in M14 tuning; Option B, straights and corners cost 1 coral per **2** segments, rounded up per
job.

**Worked example — water** (yes/no)
```
 S ─ ─ ─ ┬ ─ ─ G          S = falaj head. House A beside the first stretch,
   [A]   │                Garden G at the east end, House B on the south branch,
         ├ gate(closed) ─ B ─ Well
```
All pieces finished; `N = 3` (A, G, B need water); `C = 6`.
1. The walk from `S` makes every cell up to the split wet. A is next to a wet cell → **A wet**.
2. The split sends water east and south. East reaches G → **G wet**. South stops at the closed gate.
3. B is beyond the gate → **B dry**. `water_to_well = false`. `coverage = 2/3 ≈ 0.67`. The head serves 2 of 6.
4. **Open the gate** (free): B is **wet**, water reaches the Well, `water_to_well = true`, `coverage = 3/3 = 1.0`.
   The head serves 4 of 6 (A, G, B, the Well). Opening the gate takes nothing away from G: branches are not divided.

**Worked example — head capacity** (`C = 6`)
One head `S`; a main channel runs east with six water-needing buildings beside it, at channel distance H1 1, H2 2,
H3 4, H4 6, garden G 8, H5 10. At distance 3 a gated branch runs 2 cells to the Well (reached at distance 5).
1. **Gate closed:** destinations H1, H2, H3, H4, G, H5 = 6 of 6 → all wet. `coverage = 6/6 = 1.0`,
   `water_to_well = false`.
2. **Gate opened** (following Al-Muhsin's blueprints): sorted by distance H1 1, H2 2, H3 4, **Well 5**, H4 6, G 8,
   H5 10. The first six are served; **H5 (distance 10) stays dry: "this head is full"**. `water_to_well = true`,
   `coverage = 5/6 ≈ 0.83`. The water to the Well cost a home.
3. Closing the gate again gives H5 its place back. A second head in the district that reaches H5 would serve it
   instead (step 2 of F2b).

**Worked example — site crate and digging** (piece costs proposed; rates aligned with town)
The water example as one job: 9 straights/corners, 1 split, 1 gate.
- Size: `U = 9·1 + 1·1 + 1·2 = 12` work points → helper cap `H_max = 4`.
- Cost: 9 + 1 = **10 coral stone**, 1 + 1 = **2 old timber**, **1 iron nails**. The crate sits beside the start cell
  next to `S`.
- Crate: bag {coral 6, timber 2, nails 0}, storeroom {coral 5}. **Put in** 6 coral and 2 timber; **fill from
  storeroom** adds 4 coral (storeroom left with 1). Needed {nails 1} → "Waiting: crate needs 1 iron nails". Humaid
  brings a nail up from the Well and puts it in → crate full; the word was already given and Hamdan is free, so
  work starts at that check point and the crate's 10 coral, 2 timber and 1 nails are used up.
- Hamdan alone: `R = 2`, `n = 6` shifts → **3 days**; in summer (Chapter 1's September, DECISIONS 2026-12-02)
  **6 days**.
- Hamdan + 2 helpers: `R = 4`, `n = 3` → **2 days** (progress 4 → 8 → 12: morning and afternoon of day 1, morning of
  day 2); summer **3 days**.
- Hamdan + 4 helpers: `R = 6`, `n = 2` → **1 day**; summer **2 days**.
- Summer, Hamdan + 2 helpers, Humaid also helps the first morning (`R = 5`): 5 → 9 → 12, done on the 3rd morning;
  his help saves no whole day here, which tells the player when helping is worth a slot.
- **Small job:** a 4-cell straight run, `U = 4`, `H_max = 2`. Hamdan alone: 2 shifts = 1 day (2 in summer); with 2
  helpers `R = 4`: 1 shift.
- For comparison, town buildings take small 4, medium 8, large 12 work points (town-district.md F1), so this
  12-point channel is a large job.

**Worked example — cancel and remove**
- Cancel the 12-point job above after 8 points: progress is lost, the job's pieces are gone, and the storeroom gets
  `floor(0.5·10) = 5` coral, `floor(0.5·2) = 1` old timber, `floor(0.5·1) = 0` iron nails.
- Remove the finished 4-cell south branch (gate + 3 straights: 3 coral, 1 old timber, 1 iron nails), instantly:
  the storeroom gets `floor(1.5) = 1` coral, `floor(0.5) = 0` old timber, `floor(0.5) = 0` iron nails.

## Edge Cases

| Situation | What happens |
|---|---|
| No head in the district, or every head is cut off | All cells dry; every water-needing building dry; `coverage = 0` (if `N > 0`); `water_to_well = false`. |
| Finished piece not connected to any head | Dry; drawn with no blue strip. |
| Two openings that do not face each other | Not connected. The planner shows the gap with a small break mark (`[Proposal]`). |
| Loop of finished channel | Every loop cell is wet if any part is reached; each cell is visited once; solve finishes. Test required (M11). |
| Two heads reach the same cell | Wet once. No amounts, so nothing to add up. |
| **More destinations than a head's places** (`C`, F2b) | The nearest `C` along the channel are served; the rest stay **dry** and show **"this head is full"** (a distinct icon and line, not the plain "no water" look). Ties by plot id. The planner shows each head's count ("5 of 6"). |
| A full head's dry building is also reached by another head with room | That head serves it (F2b step 2); it is wet. |
| Channel to the Well on a full head | The Well takes a place like any destination, in distance order. If it is nearest, the furthest building loses its place; if it is furthest, the Well stays dry with "this head is full" and `water_to_well = false`. |
| Closing a gate on a full head | Destinations past the gate leave the count; the next-nearest refused destinations get their places at once (re-solve). |
| A new job finishes and reaches a building nearer than a served one | The nearer one takes the place; the furthest served one turns dry ("this head is full"). The night summary names it (R10). |
| Gate closed on the only path | Everything past it is dry. Toggling re-solves at once, free (R7.11). |
| Split or cistern whose branches all end at once | Each branch is wet to its end; nothing is lost or flooded. |
| Building reached by two wet cells | Wet once; one place on one head. |
| Building replaced on a plot (town-district.md) | Re-solve: the new building's `needs_water` applies and it takes the old one's place in distance order. Channels are untouched. |
| Building with `needs_water = false` | Ignored; not counted in `N`; uses no place. |
| Drag over a plot, the Well cell, a head or a blocked cell | That part of the path is refused in the preview (red); the rest of the stroke is planned only if it stays one connected path (`[Proposal]`), otherwise the stroke is refused. No crate is made for a refused stroke. |
| Plan crosses or touches another plan | Allowed; the meeting cell becomes a split (or cistern if chosen). Water flows only through finished cells. |
| Plan connects only to other unfinished plans | Allowed; it stays dry until a path of finished cells links it to a head. |
| Word given, crate not full | The plan waits: "Waiting: crate needs <X>". Nothing is ever taken from the bag or storeroom by itself (town-district.md R6a). |
| Crate full, word not given | The plan stays planned: "Waiting for the word". |
| Crate full, word given, Hamdan busy (digging or helping on a building) | The plan waits in the shared queue; it starts at the first check point after Hamdan is free (R7.4). |
| Ustad Juma helping on a falaj job when a building's crate fills | The building waits until he is free (he helps on one job at a time, R7.7). |
| Gate or cistern picked on a **planned** cell | The plan's cost changes. Its crate keeps what the new cost still needs; any excess goes to the storeroom (as town-district.md's change-plan proposal, its Q37). |
| Gate or cistern picked on a **finished** cell | `[Proposal — Kayed to decide]` (Open Question 36): it becomes a one-cell replacement plan with its own crate; the old piece keeps carrying water until that job starts, then it comes down (half refund to the storeroom) and the cell is dry until the job finishes. |
| Summer afternoon | No digging that shift; progress is unchanged (sourced). |
| Evening or night | No digging. |
| Humaid away on a delve | Digging continues in the shifts that pass (sourced: "assigns the work and goes"). |
| Job finishes while Humaid is in the dungeon | Water runs at once; the night summary reports it (R10). |
| Half-dug job | Carries no water until the whole job is finished (Kayed; R7.10). |
| Remove a finished stretch | Instant; half refund to the storeroom per F8 (sum, then round down). Removing one 1-coral straight returns nothing; the planner shows the refund before confirming. |
| Remove a stretch that splits the network | Cells now cut off from every head turn dry; buildings they served turn dry, and places on their head free up for others. Re-solve shows it at once. |
| Delete a plan that has not started | Free; its crate's contents go back to the storeroom in full. |
| Undo the last stroke after its crate got materials | Same as deleting a plan: crate contents back to the storeroom in full. |
| Cancel a job in progress | Allowed: progress lost, the job's pieces are gone, half its cost to the storeroom (R7.12, F8). |
| Field loss in the dungeon | The week rewinds (DECISIONS 2026-12-03): plans, crates, jobs, progress, gates, bag and storeroom return to the weekly checkpoint (R9.5). |
| Planner open when a scene hand-off, battle or pause starts | The planner closes; strokes not yet confirmed are discarded. They had no crate, so nothing moves. |
| Missed-moon latch active | `Calendar.can_do` refuses everything (calendar.md). The planner is view-only; no shift passes. |
| Load a save with malformed falaj data | Bad entries dropped; progress clamped to `0 … U_j`; crate counts clamped to `0 … cost`; the district loads and re-solves (R9.4). |
| Save from before this system | The migration adds `town.falaj: {}`; the district starts with no channels and no jobs. |
| Withering (M19, later) | Out of scope for M11. M19 decides what withering does to channels and how cistern stores help. |
| Water reaches the Well before blueprints exist (M12) | `water_to_well` is still reported and the Well still takes a place on its head. M11 attaches no other meaning to it. |

## Dependencies

**This system depends on**
| System | What it uses | Doc |
|---|---|---|
| Town district, plots & construction (M10) | `DistrictDef` (grid, plot cells, heads, Well cell), `PlotDef`, `BuildingDef.needs_water`; **the shared construction rules** (plans, site crates, the word and work start, the shared queue, builders/keeper and helpers, work shifts, summer mornings only, Humaid helping, cancelling, rewind, half refund, construction events) | `design/gdd/town-district.md` |
| Residents (M10/M12) | Hamdan as a resident (from day 1) whose job is falaj keeper; Ustad Juma (builder) as a possible helper; helpers drawn from residents (stand-in pool of 4 until M12) (residents need a home + one job, DECISIONS 2026-12-03) | `design/gdd/town-district.md`, M12 |
| Materials, inventory & salvage (M09) | `Inventory` and `Storage` (crate "put in" from the bag, "fill from storeroom", reserved counts, the "In site crates: …" line), refunds to the storeroom, `cost_text` | `design/gdd/inventory-salvage.md` |
| Calendar & time (M07) | work slots (Morning/Afternoon), summer rule, slot/day events, missed-moon latch, weekly checkpoint (rewind) | `design/gdd/calendar.md`, ADR-0004 |
| Save & load (M04+) | `GameState.data["town"]`, `StateSchema`, `SaveMigrations` bump + migration + test | `design/gdd/save.md`, ADR-0003 |
| Input & pause ownership | the planner as a modal owner, the one action button | ADR-0002 |
| Dungeon building (M08), reused patterns | grid conventions, placement-id text format, ghost preview | `design/gdd/dungeon-building.md`, ADR-0005 |

**Systems that depend on this**
| System | What it reads | Where |
|---|---|---|
| Residents, seal & blueprints (M12) | `coverage`, `water_to_well` (alignment with Al-Muhsin's town layout), wet/dry per building, `water_changed`; district checklist items such as "homes watered" | `docs/milestones/M12_residents_seal.md` |
| Town district & plots (M10) | wet/dry state, to show whether a building works; falaj jobs in the shared construction queue | `design/gdd/town-district.md` |
| One full week (M14) | falaj jobs in the daily rhythm and the night/week summaries | `docs/milestones/M14_one_week.md` |
| Withering surges (M19) | dry districts are vulnerable; the cistern's water store | `docs/milestones/M19_surges.md` |
| Crafting & gear (M20) | falaj parts as recipe outputs | GDD §7 |
| Bond tiers (M22) | Mahra tier 1 "rebuild the falaj channel to her groves" | `docs/story/characters/mahra.md` |
| Economy (M24) | goods only from working (watered) buildings | `docs/milestones/M24_economy.md` |
| Endings (M35) | the water network as an ending input | `docs/milestones/M35_ch5_endings.md` |
| Town art (M37) | channel, gate, cistern, dig-site and wet/dry art | `docs/milestones/M37_art_town.md` |

**Bidirectional follow-up (not done here: this task edits only this file).** These docs should gain a
back-reference to `design/gdd/falaj-routing.md`: `design/gdd/town-district.md` (falaj jobs share its construction
rules; Hamdan as keeper; `needs_water`; it already points here), `design/gdd/inventory-salvage.md` (falaj plans
use site crates; it now says so),
`design/gdd/calendar.md` (work shifts for digging), `design/gdd/save.md` (new `town.falaj` key once built), and
`design/gdd/systems-index.md` row 11.

## Tuning Knobs

All values are `[Proposal — Kayed to decide]` unless marked sourced or aligned. Planned home:
`data/town/channel_pieces/*.tres` and `data/balance/falaj.tres`; the shared construction values are read from the
same data as town-district.md, not duplicated.

| Knob | Value | Safe range | What it changes |
|---|---|---|---|
| Head capacity `C` | 6 (Kayed's proposal) | 4–10 | How many buildings (and the Well) one falaj head can water. Lower makes the Well's place cost more and forces more heads/gates; higher removes the dilemma. Playtest. |
| Keeper work per shift `p_K` | 2 | aligned with town `p_B`; Kayed to confirm in playtest | Base pace of falaj growth. |
| Helper work per shift `p_H` | 1 | aligned with town; Kayed to confirm in playtest | How much helpers matter. |
| Helper cap `H_max` | 2 up to 8 points, 4 above | aligned with town medium/large; Kayed to confirm in playtest | Ceiling on speed-up. |
| Work shifts per day `s` | 2 (summer 1) | sourced shape (town-district.md R10) | Summer morning only. |
| Work points: straight / corner / split | 1 | 1–2 | Time cost of plain channel. |
| Work points: gate | 2 | 1–3 | Time cost of control pieces. |
| Work points: cistern | 4 | 2–6 | A cistern as a real project. |
| Segment cost (straight/corner) | 1 coral stone | 0.5–2 per segment | Pace of network growth vs weekly salvage (6 coral). |
| Split / gate / cistern costs | see F7 table | ±1 item each | Cost of control pieces. |
| Refund share `ρ` | 0.5 | sourced (half) | Fixed by Kayed; read from data, shared with buildings. |
| Cistern reach | 2 cells (if R2.2 A) | 1–3 | How many plots one cistern serves; higher means fewer channels and less routing. Watered plots still use head places. |
| Cell size | 2 m | 1–2 m | Channel granularity vs input count. |
| Solver budget | < 2 ms per solve on a 24×24 grid, GTX 980-class PC | — | Live preview (finished + planned, with the head cap) stays smooth (MASTER_PLAN §5.1). |

Removed knobs (no amounts any more): source flow, channel capacity, cistern capacity, building demands, split rule.

## Acceptance Criteria

**Solver (logic: automated GUT tests in `tests/logic/test_water_network.gd`, BLOCKING)**
1. A finished straight line from a head to a house's plot marks the house wet; removing one middle piece marks it dry.
2. **Gates**: closing the only gate on a path makes everything past it dry; opening it restores the previous result
   exactly.
3. **Splits and cisterns**: a split with two open branches makes both branches and the buildings on them wet;
   a cistern with three connected channels makes all three wet.
4. **No amounts**: in the water worked example, opening the gate turns B wet and leaves A and G wet
   (`coverage` 2/3 → 1.0).
5. **Loops**: a square loop finishes in one solve, every loop cell is wet, and the result is identical over 100
   repeated solves.
6. **Disconnected pieces**: a channel island with no head is dry, and buildings beside it are dry.
7. **Unfinished pieces carry no water**: a planned piece, or any piece of a job that is not finished (even at
   `U_j − 1` progress), between a head and a house leaves the house dry.
8. **Water to the Well**: a finished, wet channel ending at the Well, on a head with room, gives
   `water_to_well = true`; with no link, `false`.
9. **Coverage**: `N = 0` returns 0.0 with `has_needs = false`; the worked example returns 2/3 then 1.0.
10. **Determinism**: the same grid in a different piece-insertion order gives an identical result dictionary,
    including which destinations are served.
11. `solve` is a pure function: it does not read or write `GameState`, scenes or autoloads.
12. **Head capacity**: the capacity worked example holds with `C = 6` — gate closed: 6 of 6 wet,
    `water_to_well = false`; gate open: the Well and H1–H4 and G served, H5 dry and flagged "head full",
    `coverage = 5/6`; gate closed again: H5 wet. `C` is read from data (a test with `C = 3` and the gate closed
    serves H1, H2, H3 only).
13. **Two heads**: a destination refused by a full head is served by a second head that reaches it and has room.

**Site crates, digging and the queue (logic + integration, BLOCKING)** — the crate tests reuse town-district.md's
crate rules; these cases prove the falaj uses them
14. **Crate**: committing a plan places one crate at its start cell. "Put in" accepts only items in the job's cost,
    up to the amount needed; "fill from storeroom" moves only what is missing and never touches the bag. Crate
    contents leave the bag/storeroom counts and appear in the bag screen's "In site crates: …" line.
15. **Nothing automatic**: with the word given and enough materials in the bag and storeroom but an unfilled crate,
    passing days moves no material and the job never starts.
16. **Start**: word given + crate full + Hamdan free → the job starts at the next check point and the crate is used
    up; word given before the crate is full → "Waiting: crate needs <X>", and it starts at the check point when the
    crate becomes full.
17. **Dig time**: the digging worked example holds — 12 points: Hamdan alone 6 shifts (3 days; 6 in summer); with 2
    helpers 3 shifts (2 days; 3 in summer); with 4 helpers 2 shifts. A 4-point job refuses a 3rd helper; a 12-point
    job refuses a 5th.
18. **Summer**: in a summer day, progress advances in the morning shift and not in the afternoon. No progress in
    the evening or at night.
19. **Shared queue**: with a building plan and a falaj plan both ready, Ustad Juma takes the building and Hamdan the
    falaj job at the same check point; a falaj plan with an unfilled crate is skipped and does not block a later
    one; "move to front" reorders.
20. **Builders help anywhere**: Hamdan, with no falaj job, can be picked as a helper on a building (listed with what
    he is doing); while he helps, a ready falaj job waits with "Hamdan is helping on the <building>".
21. **Plans are free**: drawing, undoing and deleting an unstarted plan with an empty crate changes no inventory
    count and no slot; deleting one with a part-filled crate returns exactly its contents to the storeroom.
22. **Work while away**: a job started before a delve has advanced by the delve's shifts on return.
23. **Cancel mid-dig**: cancelling the 12-point job after 8 points returns exactly 5 coral, 1 old timber, 0 iron
    nails to the storeroom; the job's cells hold no piece afterwards.
24. **Removal**: removing the 4-cell branch is instant (no slot, no shift) and returns exactly 1 coral, 0 old timber,
    0 iron nails to the storeroom.
25. Pieces cannot be planned on plots, the Well cell, heads or blocked cells (each tried in a test).
26. Toggling a gate, filling a crate and giving the word change no calendar slot.

**Persistence (BLOCKING)**
27. Plan three jobs — one finished, one half-dug, one waiting with a part-filled crate — close a gate, save, load:
    finished pieces, plans, crate contents, queue order, progress and gates are identical, and the re-solved result
    (including served/full destinations) equals the pre-save result.
28. A save from the previous schema version loads, gains `town.falaj = {}`, and validates. `SaveMigrations.CURRENT`
    is bumped and a migration test covers the step.
29. A save with injected bad entries (unknown piece, a cell on a plot, a duplicate finished cell, rotation 7,
    progress −1 or above the job size, a crate item not in the cost, a crate count above the cost) loads with those
    entries dropped or clamped and no error.
30. A week rewind restores falaj state, every crate's contents, the bag and the storeroom to the weekly checkpoint.

**UX & visuals (UI / Visual: retained screenshots in `production/qa/evidence/`, BLOCKING)**
31. Planning 8 connected cells, including one corner and one split off an existing channel, takes **one** continuous
    drag with a mouse and one held-button move on a gamepad; no piece is picked or rotated by hand. Adding a gate
    takes one point-and-pick from the short list.
32. A screenshot with the planner open shows: wet finished channel (animated blue strip, frame-captured), dry finished
    channel, a ghost planned path with its site crate, a job in progress with its progress shown, one wet building,
    one dry building and one "head full" building, a head count ("6 of 6"), a closed gate, and a waiting job naming
    what its crate needs. Kayed can tell each apart without a legend, and wet vs dry stays distinguishable in a
    greyscale copy.
33. The planner opens by walking to the agreed spot (R6.1) and pressing the action button. It never opens over
    another modal; pause or Esc closes it. The crate opens by walking to it.
34. Performance: on the district 1 grid, a solve (finished + planned, with the head cap) measured in a headless test
    is under the budget in Tuning Knobs. No frame hitch is visible while dragging (Kayed's PC playtest).
35. `bash tools/check.sh` is green.

**Playtest (M11 "How Kayed tests this")**
36. Kayed plans a channel by dragging, fills its crate, gives the word, picks Hamdan's helpers, goes on a delve or
    passes a day, comes back to water in the finished channel, tries a split and a gate, connects the Well and sees
    which home loses its place, removes a stretch, and leaves one building dry on purpose. He confirms or changes the
    dig numbers (Open Question 26) and the head cap (Open Question 27). He then answers the slice question: **fun
    and relaxing, or fiddly?** The answer goes in `docs/PROGRESS.md`; any "fiddly" feedback goes through
    `.claude/skills/playtest-fix` before M12.

## Open Questions

Every question from the earlier drafts is kept, in its original number, with its answer or status. "Answered
(Kayed 2026-12-03)" means Kayed settled it in the 2026-12-03 walkthrough (`docs/design/DECISIONS.md`). Questions
earlier marked "answered by implication" (6, 7, 8, 15) are **approved** with this doc. New questions start at 33.
A recommended option is marked ★.

**Still open:** 1, 2, 3, 4, 5 (follow-up), 10, 12, 14, 17, 18, 19, 20, 21, 22 (scope note), and the new 33–36.

1. **Planner binding** (R6.1) — **Partly answered** (2026-12-03 "Daily rhythm": the town is the menu, walk to
   things; F was removed 2026-12-01). Still open: *what* you walk to. ★A Hamdan or a planning board at the falaj
   head. B any falaj head.
2. **Cell size** (R1.3) — Open. ★A 2 m (same as the dungeon). B 1 m.
3. **Source location** (R1.4) — Open. ★A authored falaj heads at the district edge, Well as destination only.
   B the Well is also the source.
4. **Split shape** (R2.1) — **Partly answered** (2026-12-03: the game picks splits from the drag). Still open:
   ★A T-splits only, cistern for 4-way. B the drag can also make a 4-way cross.
5. **Cistern behaviour** (R2.2) — **Answered** (2026-12-03): a hub now, and it also stores water once surges arrive
   (M19). Follow-up still open: does an M11 cistern water plots within reach? ★A yes, 2 cells (they still use head
   places, F2b). B no.
6. **Gate states** (R2.3) — **Approved (Kayed 2026-12-03, with this doc)**: with yes/no water a half-open gate
   means nothing, so gates are open/closed only.
7. **Flow direction and loops** (R3) — **Approved (Kayed 2026-12-03, with this doc)**: direction does not matter;
   the solver is a reachability walk and loops are harmless. Gravity with authored heights is dropped.
8. **Dead-end leftovers** (R3) — **Approved (Kayed 2026-12-03, with this doc)**: there are no amounts, so nothing is
   left over or lost.
9. **Building water need** (R4) — **Answered** (2026-12-03): wet or dry, yes/no (old option B). Demands removed.
10. **What "reaches a plot" means** (R4.3) — Open. ★A any wet cell next to the plot edge, or a cistern within reach.
    B one authored inlet per plot.
11. **Drag-laying** (R6.3) — **Answered** (2026-12-03): drag a path; the game picks straights, corners and splits
    (old option A). Gates and cisterns: question 24.
12. **Live preview of plans** (R6.6) — Open: show ghost water on plans as if finished (with the head cap applied)?
    Recommended yes. Confirm.
13. **Refunds** (R8) — **Answered** (2026-12-03): removing or replacing town falaj refunds **half**. Deleting an
    unstarted plan returns its crate in full. Cancelling a job: question 28.
14. **Gate toggle is free** (R7.11) — Open. Recommended yes. Confirm.
15. **Partly affordable drag** — **Approved (Kayed 2026-12-03, with this doc)**: plans are free, so a drag is never
    refused for cost. (The old "paid in full when work starts" half of the answer is superseded by the site crate,
    question 32.)
16. **Slot cost of routing** — **Answered (Kayed 2026-12-03, "Humaid on site")**: organising — planning, filling
    crates, giving the word — costs no slot; Humaid spends a slot only when he helps.
17. **Save shape** (R9.2) — Open: `town.falaj` with pieces, gates and jobs (with crate contents), the word / queue /
    helpers in town-district.md's shared `queue` / `works`. Confirm with town-district.md's Q15.
18. **`water_changed` event** (R10) — Open. Add to `EventBus`. Confirm.
19. **Coverage when `N = 0`** (F3) — Open. Return 0.0 with `has_needs = false`, so M12 decides.
20. **All numbers** — **Partly answered**: source flow, capacities and demands are removed; dig rates and caps are
    aligned with town (question 26); head cap proposed at 6 (question 27). Still open: piece costs and the **coral
    supply** tension (about 10 coral for a small network vs 6 per week): A raise salvage in M14 tuning; B halve
    segment cost.
21. **Falaj vocabulary** — Open. Should any further transliterated falaj terms appear on screen? Recommended: none in
    M11; any term needs a sourced check and Kayed's approval. Hamdan's on-screen title — "falaj keeper",
    *arif al-falaj*, or both — needs a choice. ★ both ("Hamdan, the falaj keeper (*arif al-falaj*)" on first
    meeting, "falaj keeper" after).
22. **Water shares / Hamdan** — **Partly answered**: Hamdan digs from day 1 (question 23). Whether his water shares
    ever become a mechanic stays out of scope (M31/M32), listed so it is decided deliberately.

**Questions raised by the first 2026-12-03 decisions**

23. **Who digs before Hamdan is in town?** — **Answered (Kayed 2026-12-03, "Falaj crew")**: Hamdan lives in the
    Well quarter from day 1; only his Chapter 3 story beats wait (R7.1).
24. **How are gates and cisterns added to a plan?** — **Answered (Kayed 2026-12-03, "Falaj details")**: point at a
    cell and pick from a short list (R6.3). On a finished cell: question 36.
25. **Can water flow through a half-dug channel?** — **Answered (Kayed 2026-12-03, "Falaj crew")**: no; water flows
    only when the whole job is finished (R7.10).
26. **Dig speed** — **Answered (Kayed 2026-12-03): aligned with town-district.md, Kayed to confirm the numbers in
    playtest.** Hamdan 2 work points per shift, a helper 1, summer morning only; straight/corner/split 1 point,
    gate 2, cistern 4; at most 2 helpers on a job of up to 8 points, 4 above (R7.6, F5–F6).
27. **Limit on buildings per falaj head** — **Answered (Kayed 2026-12-03, "Falaj details")**: each head waters at
    most `C` buildings (proposal 6); a channel to the Well uses one place, so following Al-Muhsin's blueprints costs
    homes (R4.5, F2b). Which ones stay dry when a head is full: question 33.
28. **Cancelling a job in progress** — **Answered (Kayed 2026-12-03, "Cancelling mid-build")**: allowed, as for
    buildings; progress is lost, half the materials go back to the storeroom (R7.12).
29. **Is removal instant or a job?** — **Answered (Kayed 2026-12-03, "Falaj details")**: instant, half refund to the
    storeroom (R8.1).
30. **One construction queue for buildings and falaj?** — **Answered (Kayed 2026-12-03, "Falaj crew")**: one shared
    work queue (R7.5).
31. **Can Hamdan help on buildings, or the mason on falaj?** — **Answered (Kayed 2026-12-03, "Falaj crew")**: yes,
    builders help on any job — Hamdan on buildings, Ustad Juma on falaj (R7.7). How much he counts: question 35.
32. **Should a waiting plan start on its own once materials arrive?** — **Superseded (Kayed 2026-12-03, "Falaj
    crew" + "Site crates")**: there is no payment at work start; a falaj plan gets a site crate at its start cell,
    and it starts by itself when the word is given, its crate is full and Hamdan is free (R7.2–R7.4).

**New questions raised by the head cap and the crates** — all **`[Proposal — Kayed to decide]`**

33. **Answered (Kayed, 2026-12-03): water reaches the buildings nearest the source first, so the furthest stay dry (= A); the Well ranks like any destination.** Which buildings stay dry when a head is full? ★A the ones furthest along the channel (ties by plot id), and
    the Well ranks like any destination (F2b). B the ones whose water arrived last ("planned last"; needs a saved
    order stamp per destination). C as A, but the Well is always served first (connecting it always costs a home,
    never leaves the Well dry).
34. **Small falaj jobs and Humaid.** Buildings of 4 points take the builder only, but the aligned helper cap allows 2
    helpers on any falaj job up to 8 points. ★A keep 2 helpers on small falaj jobs (channel work is spread out);
    Humaid helps only on jobs above 4 points, as with medium/large buildings. B small falaj jobs (≤ 4 points) are
    Hamdan only, exactly like small buildings.
35. **A builder helping outside his trade.** ★A Hamdan on a building, or Ustad Juma on a falaj job, counts as one
    helper (1 point) and takes a helper place. B he works at his full 2 points (a second lead).
36. **Answered (Kayed, 2026-12-03): yes, as a small job (= A).** Gate or cistern on a finished cell. ★A it becomes a one-cell replacement plan with its own crate; the old
    piece carries water until that job starts, then comes down (half refund) and the cell is dry until it finishes.
    B only planned cells can take a gate or cistern; to add one to finished channel, remove the stretch and plan it
    again.
