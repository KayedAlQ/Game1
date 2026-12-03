# Falaj Routing — Design Document

## Changes 2026-12-03

Kayed's decisions of 2026-12-03 (`docs/design/DECISIONS.md`, the rows dated 2026-12-03) override the earlier draft.
What changed in this doc:

- **You plan a channel by dragging a path.** The game picks the straights, corners and splits for you. No piece
  picking or rotating for ordinary channel.
- **Plan first, build later, like town buildings.** Plans are free and you can draw as many as you like. The falaj
  keeper **Hamdan** and helpers dig a planned channel over time. Materials are paid when the work starts (bag first,
  then storeroom); if they are short, the plan waits. The shared construction rules live in
  `design/gdd/town-district.md` and are referenced here, not repeated.
- **Buildings are simply wet or dry.** A building that needs water is wet if a finished channel reaches it, dry if
  not. All water amounts are gone: no source flow, no channel capacity, no building demand, no spill, no halving at
  splits.
- **The cistern is a hub now** (a 4-way meeting point), and it **also stores water once surges arrive in M19**.
- **Town falaj can be removed or replaced for half the materials back.** (Dungeon structures stay permanent; that
  rule is not this doc's.)
- **"Blueprints" now means only Al-Muhsin's town layout**, and following it gives no hidden bonus. Dungeon
  blueprints are now called **room sketches**; this doc does not use them.
- Formulas rewritten: wet/dry reachability, job size, **dig time per segment (a proposal, with a worked example)**,
  costs and the half refund. Edge Cases, Tuning Knobs, Acceptance Criteria and Open Questions rewritten to match;
  every earlier open question is kept with its answer or status, and new questions are added at the end.

---
**Status**: Draft (revised 2026-12-03) — needs Kayed's approval
**Milestone**: M11 (`docs/milestones/M11_falaj_routing.md`)
**Doc type**: New design (the system is not built yet)
**Date**: 2026-12-03
**Author**: Claude (lead developer), for Kayed (creative director)
**Implements Pillar**: Town building — "water + people = the seal" (`docs/MASTER_PLAN.md` §2, pillar 2)

**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override everything older)
- `docs/design/DECISIONS.md`, rows dated **2026-12-03**: "Town building takes people and time", "Replacing a town
  building refunds half", "Falaj", "Naming", "District view", "Daily rhythm", "Combat changes" (a loss rewinds to
  the start of the week). Older rows: 2026-12-01 "One action button … F removed"; 2026-12-02 Inventory (M09), Full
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
- Related design docs: **`design/gdd/town-district.md`** (M10; owns the shared construction rules — plans, work
  start, payment, builders and helpers, build time, summer slowdown, half refund; being revised in parallel),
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
(DECISIONS 2026-12-03 "Falaj"). Gates and cisterns are added to a plan where wanted. A plan costs nothing. The falaj
keeper **Hamdan** and helpers then **dig it over time**, like a town building, and its materials are paid when the
work starts (DECISIONS 2026-12-03; shared rules in `design/gdd/town-district.md`). When a channel is finished, water
runs in it. A building that needs water is **wet** if a finished, open channel reaches it and **dry** if not, and
**dry buildings do not work** (M11). There are no water amounts: wet or dry is yes or no. A pure-logic solver,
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
   a cistern is worth its higher cost and a cluster of houses can share one. Option B: no, a cistern is only a
   junction.
3. **Gates** are open or closed. (A half-open gate means nothing without water amounts; see Open Question 6.)
4. Piece definitions are data: `data/town/channel_pieces/*.tres` (M11 "Files touched"), with id, openings, cost,
   dig size (F5) and placeholder look. No gameplay number is hard-coded (coding standards; MASTER_PLAN §5.3).

### R3. Flow (sourced: M11 — flow from the source through connected channels; gates; loops; disconnected pieces; DECISIONS 2026-12-03 — wet or dry, no amounts)
1. Water starts at each falaj head and spreads through **finished** pieces that are connected to each other.
   Planned pieces and pieces still being dug carry no water (but see Open Question 25).
2. A **closed gate** passes nothing. Cells beyond it are dry unless another path reaches them.
3. A **split** or **cistern** sends water down every open branch. Water is not divided: every branch is simply wet.
4. **Disconnected pieces** (not reachable from any head) are dry.
5. **Loops** are harmless: a cell is wet or not, and the solver visits each cell once (F1). Nothing is
   double-counted and the solver always finishes (M11 tests).
6. A **dead end** is just the end of a wet channel. Nothing floods and nothing is damaged.
7. **No amounts.** There is no source flow, capacity, demand or spill (DECISIONS 2026-12-03: "Buildings are simply
   watered or dry (yes/no)"). One head can water every building its channels reach (see Open Question 27).

### R4. Watering buildings (sourced: M11; DECISIONS 2026-12-03)
1. Whether a building needs water is a field of its `BuildingDef` (`needs_water`, owned by
   `design/gdd/town-district.md`). Buildings that do not need water ignore this system.
2. A building that needs water is **wet** when a wet channel reaches its plot (F2) and **dry** otherwise. **A dry
   building does not work** (M11). What "working" gives (homes, jobs, goods, seal) belongs to M10/M12/M24. This
   system only reports wet or dry.
3. **`[Proposal — Kayed to decide]` What counts as "reaching" a plot.** Option A *(recommended)*: a wet channel cell
   orthogonally next to any of the plot's edge cells, or a wet cistern within its reach (R2.2). Option B: each plot
   has one authored inlet cell and only that cell counts.
4. **Wet/dry must be obvious** (M11 acceptance): a placeholder blue animated strip on wet channel cells, and for dry
   buildings a distinct dry look plus an icon. The dry look follows the withered direction, "darker and
   higher-contrast, not washed out" (ART_STYLE.md), but stays clearly different from M19's full withered state.

### R5. Water to the Well (sourced: M11, for M12)
1. `water_to_well` is `true` when a wet cell is connected to the Well cell. With no amounts, it is a yes/no.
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
   pointing at a planned or finished cell and picking from a short list (gate / cistern / plain).
   *(`[Proposal]` — the sources do not say how gates and cisterns are added.)*
4. **Gamepad.** The cursor steps one cell at a time with the stick or d-pad. Hold **A** and move to drag a path.
   Release to finish. Bindings for undo, remove and gate toggle are a `[Proposal]` (Tuning Knobs, Open Questions).
5. **Plans are free** (sourced: "plans are free"). Drawing, changing and deleting a plan costs no materials and no
   time. There is no limit on how many plans exist (sourced: "plan as many buildings as you like", applied to the
   falaj by "like buildings").
6. **Preview.** Planned pieces are drawn as a ghost path. **`[Proposal]`** The planner shows the water *as it would
   be once every plan is finished* (ghost water on planned cells; wet/dry icons on buildings marked "when built"),
   by running the solver on finished + planned pieces. The real result uses finished pieces only.
7. **Undo** (M11) removes the last planned stroke. Because plans are free, undo never touches the bag.
8. **One drag = one job** *(`[Proposal]`)*. Each confirmed stroke becomes one falaj **job** that is dug as a whole
   (R7). The planner shows each job's materials and estimated dig time (F5–F7).
9. Leaving the planner commits the plans to `GameState`. It saves nothing by itself. Saving stays at safe spots and
   in-town save points (DECISIONS 2026-12-01).

### R7. Digging (sourced: DECISIONS 2026-12-03 "Falaj" — Hamdan and helpers dig it, like buildings; "Town building")
The shared construction rules — who works, how helpers are assigned, when materials are paid, summer slowdown,
Humaid helping for a slot — are owned by **`design/gdd/town-district.md`** (being revised in parallel). This
section only states how they apply to the falaj; where the two docs differ, town-district.md wins and this doc is
updated to match.
1. **Worker.** A falaj job needs the **falaj keeper, Hamdan**, as its lead worker, in the role a builder plays for
   a building (sourced). **Helpers** may join and speed the work up (sourced, "like buildings"). Who can be a helper,
   and how many, follow town-district.md. Who digs before Hamdan is in town is open (Open Question 23).
2. **Assigning.** Humaid assigns the job and goes; he can also help for a slot (sourced, "Town building"). Whether
   assigning costs Humaid a slot follows town-district.md (the evening "one town task", DECISIONS 2026-12-03
   "Daily rhythm", is the likely home).
3. **Payment when work starts** (sourced). The job's whole cost (F7) is taken when the work starts: from the bag
   first, then the storeroom. If the bag and storeroom together cannot pay the whole cost, nothing is taken and the
   plan **waits**, saying what is missing (the `BuildRules.missing` pattern). It starts on its own later, once the
   materials are there and a keeper is free *(auto-start is `[Proposal]`, matching town-district.md)*.
4. **One job at a time per keeper** *(`[Proposal]`)*. Hamdan digs jobs in queue order. The player can reorder the
   queue in the planner.
5. **Dig time.** A job advances during **work slots** only (F6). Work goes on while Humaid is away, including during
   a delve (sourced: "assigns the work and goes"). **Summer is slower: workers don't work afternoons** (sourced).
   No digging in the evening or at night.
6. **Finishing.** When a job's progress reaches its size (F5), its pieces become finished channel and water runs in
   them at once (solver re-run; `water_changed`, R10). Mid-job behaviour is open (Open Question 25).
7. **Gates** on finished channel are toggled for free and at once, from the planner or at the gate
   *(`[Proposal]`: gates exist to redirect water, so charging for them punishes the core verb)*.

### R8. Removing and replacing (sourced: DECISIONS 2026-12-03 "Replacing a town building refunds half … Town buildings and falaj can be replaced/removed")
1. **Finished falaj** can be removed. Removing returns **half** its materials (F8), with the overflow to the
   storeroom (DECISIONS 2026-12-02 "Full bag": rewards never vanish).
2. **Replacing** a stretch of channel is a removal (half refund) followed by a new plan (full cost when its work
   starts).
3. **A plan not yet started** is deleted for free: nothing was paid.
4. **A job in progress** — what cancelling it returns is open (Open Question 28).
5. **`[Proposal — Kayed to decide]`** Is removal instant, or a small job for Hamdan? Option A *(recommended)*:
   instant, costs no slot, so rerouting stays light. Option B: removal is a job measured in work slots.
6. Dungeon structures are permanent (sourced). This system has none.

### R9. Persistence (sourced: CLAUDE.md save rule; save.md; ADR-0003)
1. The **layout and the work** are saved: finished pieces, rotations, gate states, plans, and the job queue with
   each job's progress and whether it is paid. **Results** (wet cells, wet buildings, `water_to_well`) are **never
   saved**; `solve` recomputes them after load and after every change.
2. **`[Proposal]` shape** under the existing `GameState.data["town"]`:
   `town.falaj = { <district_id>: { "pieces": [<placement id>, …], "gates_closed": [<cell id>, …],
   "jobs": [ { "id": …, "pieces": [<placement id>, …], "paid": bool, "progress": int } , …] } }`,
   with placement ids as text in the style of ADR-0005 (for example `split@4,7:r1`). Helper assignments live wherever
   town-district.md keeps them for buildings (one shared construction model is proposed; Open Question 30).
3. Per the project rule (CLAUDE.md "Saves"): adding this key **bumps `SaveMigrations.CURRENT`** to the next version
   after M10's (CURRENT is 10 today; M10 may take 11). It also needs a migration that adds `town.falaj: {}` when
   absent, validation in `StateSchema`, and a test.
4. Validation drops malformed, unknown or conflicting entries: unknown piece, out-of-grid cell, a cell on a plot,
   two finished pieces in one cell, bad rotation, a gate id with no gate, a job with negative progress or progress
   above its size (clamped). The district still loads.
5. **Week rewind** (sourced: DECISIONS 2026-12-03 "Combat changes" — a field loss rewinds to the start of the week).
   Falaj state is part of `GameState`, so the rewind restores the plans, jobs, progress and paid materials as they
   were at the weekly checkpoint.

### R10. Events (`[Proposal]`)
After a committed change, a finished job, a gate toggle or a load, if the solve result differs from the previous one,
emit `EventBus.water_changed(district_id)`. When a job starts, waits for materials, or finishes, emit the shared
construction events town-district.md defines (so the night summary can report "Hamdan finished the channel to the
garden"; DECISIONS 2026-12-03 "Daily rhythm": night = day summary). M12, the HUD and building visuals listen instead
of reaching into the grid scene (MASTER_PLAN §4).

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

> Every number below is a **`[Proposal — Kayed to decide]`** starting value; the sources fix none of them.
> Values live in data (`data/town/channel_pieces/*.tres` and `data/balance/falaj.tres`, proposed) and are tuned in
> M14 and M41. All water amounts from the earlier draft (source flow, capacity, demand, spill, split division) are
> removed (DECISIONS 2026-12-03).

**Variables**

| Symbol | Meaning | Type / range (proposed) |
|---|---|---|
| `F` | set of finished pieces in the district | set of cells |
| `wet(x)` | whether cell `x` carries water | bool |
| `N`, `W` | water-needing buildings built in the district; of those, wet | ints, `0 ≤ W ≤ N` |
| `u_p` | dig size of piece `p`, in work units | int, 1–4 |
| `U_j` | size of job `j` | int ≥ 1 |
| `r_k` | keeper's dig rate | work units per work slot, 1–4 (proposed 2) |
| `r_h` | one helper's dig rate | work units per work slot, 0–2 (proposed 1) |
| `h` | helpers on the job (Humaid counts as one in a slot he helps) | int, 0 … `h_max` (proposed 3) |
| `s_d` | work slots per day | 2 (Morning, Afternoon); 1 in summer (Morning only) |
| `cost_i(p)` | how many of item `i` piece `p` costs | int ≥ 0 |
| `ρ` | removal refund share | 0.5 (sourced: "refunds half") |

**F1 — Wet cells (reachability)**
`wet(x) = true` iff `x ∈ F` and there is a chain of connected finished cells from a falaj head to `x` that passes
through no closed gate. Computed by one breadth-first walk from the heads, visiting each cell once, so loops cost
nothing extra and the walk always ends (O(cells)).

**F2 — Wet building**
`wet(b) = needs_water(b) ∧ (∃ wet cell orthogonally next to b's plot ∨ ∃ wet cistern within reach of b's plot)`.
A building with `needs_water = false` is neither wet nor dry (not reported).

**F3 — Water coverage (input to M12)**
`coverage = W / N` for `N > 0`. Range 0.0–1.0. For `N = 0`: **`[Proposal]`** returns 0.0 with `has_needs = false`,
so M12 decides what an empty district means.

**F4 — Water to the Well**
`water_to_well = ∃ wet cell connected to the Well cell`.

**F5 — Job size**
`U_j = Σ u_p` over the job's pieces. Proposed `u`: straight 1, corner 1, split 1, gate 2, cistern 4.

**F6 — Dig rate and dig time (proposal)**
Work per work slot: `R = r_k + r_h · h`.
Work slots to finish: `S = ceil(U_j / R)`. Days (from a morning start): `days = ceil(S / s_d)`.
Progress is kept in whole work units: after each work slot, `progress = min(U_j, progress + R)`.
If helpers join or leave mid-job, `R` changes from the next work slot.

**F7 — Cost of a job** (paid in full when the work starts, bag then storeroom; otherwise the plan waits)
`cost_i(j) = Σ cost_i(p)` over the job's pieces. Payable iff for every item `i`, `bag_i + storeroom_i ≥ cost_i(j)`.
`missing_i = cost_i(j) − (bag_i + storeroom_i)` where positive. Taken from the bag first, then the storeroom.

**Proposed piece costs** (Layer 1 materials only: coral stone, old timber, rope, iron nails; GDD §7) — unchanged
from the earlier draft:

| Piece | Cost (proposed) | Dig size `u` | Rationale |
|---|---|---|---|
| Straight / corner | 1 coral stone | 1 | a stone-lined channel segment |
| Split | 1 coral stone + 1 old timber | 1 | stone body with a timber divider |
| Gate | 1 old timber + 1 iron nails | 2 | a wooden board set in a cut frame |
| Cistern | 3 coral stone + 1 rope | 4 | a small lined basin; the most digging |

**F8 — Removal refund** (sourced share: half)
For one removal action over pieces `P`: `refund_i = floor(ρ · Σ_{p∈P} cost_i(p))`. The sum is taken **before**
rounding down, so removing 4 straights (4 coral) returns 2 coral, not 0. Removing a single straight returns
`floor(0.5) = 0` (Edge Cases). Overflow goes to the storeroom.

**Supply check** (inventory-salvage.md R4): Layer 1 section A yields per week **6 coral stone**, 9 old timber,
4 rope and 4 iron nails, plus rot-crawler loot. Coral stone is also spent on the safe room (3) and coffee house (2),
and now on town buildings. With 1 coral per segment, a 20-segment network takes about 3–4 weeks of coral.
**`[Proposal — Kayed to decide]`**: Option A, keep 1 coral per segment and raise coral salvage in M14 tuning;
Option B, straights and corners cost 1 coral per **2** segments, rounded up per job.

**Worked example — water** (yes/no)
```
 S ─ ─ ─ ┬ ─ ─ G          S = falaj head. House A beside the first stretch,
   [A]   │                Garden G at the east end, House B on the south branch,
         ├ gate(closed) ─ B ─ Well
```
All pieces finished; `N = 3` (A, G, B need water).
1. The walk from `S` makes every cell up to the split wet. A is next to a wet cell → **A wet**.
2. The split sends water east and south. East reaches G → **G wet**. South stops at the closed gate.
3. B is beyond the gate → **B dry**. `water_to_well = false`. `coverage = 2/3 ≈ 0.67`.
4. **Open the gate** (free): B is **wet**, water reaches the Well, `water_to_well = true`, `coverage = 3/3 = 1.0`.
   Unlike the earlier draft, opening the gate takes nothing away from G: branches are not divided.

**Worked example — digging** (all proposed values)
The layout above as one job: 9 straights/corners, 1 split, 1 gate.
- Size: `U = 9·1 + 1·1 + 1·2 = 12` work units.
- Cost: 9 + 1 = **10 coral stone**, 1 + 1 = **2 old timber**, **1 iron nails**. Humaid holds 6 coral in the bag and
  5 in the storeroom: the bag's 6 are taken, then 4 from the storeroom. (With only 9 coral in all, nothing is taken
  and the plan waits: "Needs 1 more coral stone".)
- Hamdan alone: `R = 2`. `S = ceil(12/2) = 6` work slots. Outside summer `s_d = 2` → **3 days**. In summer
  (Chapter 1's September counts as summer, DECISIONS 2026-12-02) `s_d = 1` → **6 days**.
- Hamdan + 2 helpers: `R = 2 + 2·1 = 4`. `S = 3`. Outside summer → **2 days** (morning and afternoon of day 1, then
  morning of day 2: progress 4 → 8 → 12). In summer → **3 days**.
- If Humaid also helps one morning (`h = 3` for that slot, `R = 5`) in summer: progress 5 → 9 → 12 → done on the
  3rd morning; his help saves no whole day here, which tells the player when helping is worth a slot.
- For comparison, town buildings take "small ~1 day, house ~2, big 3+" (DECISIONS 2026-12-03), so a typical channel
  job sits in the same range as a house.

**Worked example — removal**: removing the 4-cell south branch (gate + 3 straights: 3 coral, 1 old timber,
1 iron nails) returns `floor(1.5) = 1` coral, `floor(0.5) = 0` old timber, `floor(0.5) = 0` iron nails.

## Edge Cases

| Situation | What happens |
|---|---|
| No head in the district, or every head is cut off | All cells dry; every water-needing building dry; `coverage = 0` (if `N > 0`); `water_to_well = false`. |
| Finished piece not connected to any head | Dry; drawn with no blue strip. |
| Two openings that do not face each other | Not connected. The planner shows the gap with a small break mark (`[Proposal]`). |
| Loop of finished channel | Every loop cell is wet if any part is reached; each cell is visited once; solve finishes. Test required (M11). |
| Two heads reach the same cell | Wet once. No amounts, so nothing to add up. |
| Gate closed on the only path | Everything past it is dry. Toggling re-solves at once, free (R7.7). |
| Split or cistern whose branches all end at once | Each branch is wet to its end; nothing is lost or flooded. |
| Building reached by two wet cells | Wet once. |
| Building replaced on a plot (town-district.md) | Re-solve: the new building's `needs_water` applies. Channels are untouched. |
| Building with `needs_water = false` | Ignored; not counted in `N`. |
| Drag over a plot, the Well cell, a head or a blocked cell | That part of the path is refused in the preview (red); the rest of the stroke is planned only if it stays one connected path (`[Proposal]`), otherwise the stroke is refused. Nothing is paid either way. |
| Plan crosses or touches another plan | Allowed; the meeting cell becomes a split (or cistern if chosen). Water flows only through finished cells. |
| Plan connects only to other unfinished plans | Allowed; it stays dry until a path of finished cells links it to a head. |
| Materials short when a job's work should start | Nothing is taken; the job waits and names what is missing; it starts on its own once payable and Hamdan is free (R7.3). |
| Materials arrive while Hamdan is busy on another job | The waiting job stays queued; it is paid only when its own work starts. |
| Hamdan not in town / keeper unavailable | Plans can be drawn; no falaj job starts (see Open Question 23 for who digs instead). |
| Summer afternoon | No digging that slot; progress is unchanged (sourced). |
| Evening or night | No digging. |
| Humaid away on a delve | Digging continues in the work slots that pass (sourced: "assigns the work and goes"). |
| Job finishes while Humaid is in the dungeon | Water runs at once; the night summary reports it (R10). |
| Half-dug job | Carries no water until finished (current rule; Open Question 25). |
| Remove a finished stretch | Half refund per F8 (sum, then round down). Removing one 1-coral straight returns nothing; the planner shows the refund before confirming. |
| Remove a stretch that splits the network | Cells now cut off from every head turn dry; buildings they served turn dry. Re-solve shows it at once. |
| Delete a plan that has not started | Free; nothing was paid. |
| Cancel a job in progress | Open Question 28. Until decided: not allowed in M11 (the job must finish, then it can be removed). |
| Refund does not fit the bag | Overflow goes to the storeroom and the message says so (DECISIONS 2026-12-02 "Full bag"). |
| Field loss in the dungeon | The week rewinds (DECISIONS 2026-12-03): plans, jobs, progress, gates and paid materials return to the weekly checkpoint (R9.5). |
| Planner open when a scene hand-off, battle or pause starts | The planner closes; strokes not yet confirmed are discarded. Nothing was paid, so nothing is refunded. |
| Missed-moon latch active | `Calendar.can_do` refuses everything (calendar.md). The planner is view-only; no work slot passes. |
| Load a save with malformed falaj data | Bad entries dropped; progress clamped to `0 … U_j`; the district loads and re-solves (R9.4). |
| Save from before this system | The migration adds `town.falaj: {}`; the district starts with no channels and no jobs. |
| Withering (M19, later) | Out of scope for M11. M19 decides what withering does to channels and how cistern stores help. |
| Water reaches the Well before blueprints exist (M12) | `water_to_well` is still reported. M11 attaches no meaning to it. |

## Dependencies

**This system depends on**
| System | What it uses | Doc |
|---|---|---|
| Town district, plots & construction (M10) | `DistrictDef` (grid, plot cells, heads, Well cell), `PlotDef`, `BuildingDef.needs_water`; **the shared construction rules** (plans, work start and payment, builders/keeper and helpers, work slots, summer slowdown, Humaid helping, half refund, construction events) | `design/gdd/town-district.md` |
| Residents (M10/M12) | Hamdan as a resident whose job is falaj keeper; helpers drawn from residents (residents need a home + one job, DECISIONS 2026-12-03) | `design/gdd/town-district.md`, M12 |
| Materials, inventory & salvage (M09) | `Inventory` and `Storage` (bag then storeroom), `give` (refunds, overflow to storeroom), `BuildRules.missing` / `cost_text` | `design/gdd/inventory-salvage.md` |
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
rules; Hamdan as keeper; `needs_water`), `design/gdd/inventory-salvage.md` (falaj costs, bag-then-storeroom pay),
`design/gdd/calendar.md` (work slots for digging), `design/gdd/save.md` (new `town.falaj` key once built), and
`design/gdd/systems-index.md` row 11.

## Tuning Knobs

All values are `[Proposal — Kayed to decide]` unless marked sourced. Planned home: `data/town/channel_pieces/*.tres`
and `data/balance/falaj.tres`.

| Knob | Proposed | Safe range | What it changes |
|---|---|---|---|
| Keeper dig rate `r_k` | 2 units / work slot | 1–4 | Base pace of falaj growth; a typical 10–12-unit job should land near a house's ~2 days. |
| Helper dig rate `r_h` | 1 unit / work slot | 0–2 | How much assigning helpers matters vs other jobs for them. |
| Max helpers `h_max` | 3 | 0–4 | Ceiling on speed-up; follows town-district.md if it sets one for big buildings. |
| Work slots per day `s_d` | 2 (summer 1) | sourced shape | Summer afternoons off is sourced; the per-slot rate is the tunable part. |
| Dig size: straight / corner / split | 1 | 1–2 | Cost in time of plain channel. |
| Dig size: gate | 2 | 1–3 | Time cost of control pieces. |
| Dig size: cistern | 4 | 2–6 | A cistern as a real project. |
| Segment cost (straight/corner) | 1 coral stone | 0.5–2 per segment | Pace of network growth vs weekly salvage (6 coral). |
| Split / gate / cistern costs | see F7 table | ±1 item each | Cost of control pieces. |
| Removal refund `ρ` | 0.5 | sourced (half) | Fixed by Kayed; listed so code reads it from data, shared with buildings. |
| Cistern reach | 2 cells (if R2.2 A) | 1–3 | How many plots one cistern serves; higher means fewer channels and less routing. |
| Cell size | 2 m | 1–2 m | Channel granularity vs input count. |
| Solver budget | < 2 ms per solve on a 24×24 grid, GTX 980-class PC | — | Live preview (finished + planned) stays smooth (MASTER_PLAN §5.1). |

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
7. **Unfinished pieces carry no water**: a planned or half-dug piece between a head and a house leaves the house dry.
8. **Water to the Well**: a finished, wet channel ending at the Well gives `water_to_well = true`; with no link,
   `false`.
9. **Coverage**: `N = 0` returns 0.0 with `has_needs = false`; the worked example returns 2/3 then 1.0.
10. **Determinism**: the same grid in a different piece-insertion order gives an identical result dictionary.
11. `solve` is a pure function: it does not read or write `GameState`, scenes or autoloads.

**Digging and payment (logic + integration, BLOCKING)**
12. **Dig time**: the digging worked example holds in tests — Hamdan alone, 12 units: 6 work slots (3 days; 6 in
    summer); with 2 helpers: 3 work slots (2 days; 3 in summer).
13. **Summer afternoons**: in a summer day, progress advances in the Morning slot and not in the Afternoon slot.
    No progress in Evening or Night.
14. **Pay at start**: when work starts, exactly the F7 cost leaves the bag, then the storeroom for the rest; a plan
    the bag and storeroom cannot cover takes nothing, stays waiting, and names the missing items.
15. **Plans are free**: drawing, undoing and deleting an unstarted plan changes no inventory count and no slot.
16. **Work while away**: a job assigned before a delve has advanced by the delve's work slots on return.
17. **Removal**: removing the 4-cell branch in the removal worked example returns exactly 1 coral, 0 old timber,
    0 iron nails; refund overflow lands in the storeroom.
18. Pieces cannot be planned on plots, the Well cell, heads or blocked cells (each tried in a test).
19. Toggling a gate changes no inventory count and no calendar slot.

**Persistence (BLOCKING)**
20. Plan two jobs, let one finish and one be half-dug, close a gate, save, load: finished pieces, plans, job
    progress, paid flags and gates are identical, and the re-solved result equals the pre-save result.
21. A save from the previous schema version loads, gains `town.falaj = {}`, and validates. `SaveMigrations.CURRENT`
    is bumped and a migration test covers the step.
22. A save with injected bad entries (unknown piece, a cell on a plot, a duplicate finished cell, rotation 7,
    progress −1 or above the job size) loads with those entries dropped or clamped and no error.
23. A week rewind restores falaj state and paid materials to the weekly checkpoint.

**UX & visuals (UI / Visual: retained screenshots in `production/qa/evidence/`, BLOCKING)**
24. Planning 8 connected cells, including one corner and one split off an existing channel, takes **one** continuous
    drag with a mouse and one held-button move on a gamepad; no piece is picked or rotated by hand.
25. A screenshot with the planner open shows: wet finished channel (animated blue strip, frame-captured), dry finished
    channel, a ghost planned path, a job in progress with its progress shown, one wet and one dry building, a closed
    gate, and a waiting job naming its missing material. Kayed can tell each apart without a legend, and wet vs dry
    stays distinguishable in a greyscale copy.
26. The planner opens by walking to the agreed spot (R6.1) and pressing the action button. It never opens over
    another modal; pause or Esc closes it.
27. Performance: on the district 1 grid, a solve (finished + planned) measured in a headless test is under the budget
    in Tuning Knobs. No frame hitch is visible while dragging (Kayed's PC playtest).
28. `bash tools/check.sh` is green.

**Playtest (M11 "How Kayed tests this")**
29. Kayed plans a channel by dragging, assigns Hamdan and a helper, goes on a delve or passes a day, comes back to
    water in the finished channel, tries a split and a gate, removes a stretch, and leaves one building dry on
    purpose. He then answers the slice question: **fun and relaxing, or fiddly?** The answer goes in
    `docs/PROGRESS.md`; any "fiddly" feedback goes through `.claude/skills/playtest-fix` before M12.

## Open Questions

Every question from the earlier draft is kept, in its original number, with its answer or status. "Answered" means
a 2026-12-03 decision settles it directly. "Answered by implication" is Claude's reading of those decisions and
needs Kayed's confirmation. New questions start at 23. A recommended option is marked ★.

1. **Planner binding** (R6.1) — **Partly answered** (2026-12-03 "Daily rhythm": the town is the menu, walk to
   things; F was removed 2026-12-01). Still open: *what* you walk to. ★A Hamdan or a planning board at the falaj
   head. B any falaj head.
2. **Cell size** (R1.3) — Open. ★A 2 m (same as the dungeon). B 1 m.
3. **Source location** (R1.4) — Open. ★A authored falaj heads at the district edge, Well as destination only.
   B the Well is also the source.
4. **Split shape** (R2.1) — **Partly answered** (2026-12-03: the game picks splits from the drag). Still open:
   ★A T-splits only, cistern for 4-way. B the drag can also make a 4-way cross.
5. **Cistern behaviour** (R2.2) — **Answered** (2026-12-03): a hub now, and it also stores water once surges arrive
   (M19). Follow-up still open: does an M11 cistern water plots within reach? ★A yes, 2 cells. B no.
6. **Gate states** (R2.3) — **Answered by implication**: with yes/no water a half-open gate means nothing, so gates
   are open/closed only.
7. **Flow direction and loops** (R3) — **Answered by implication**: with yes/no water, direction does not matter;
   the solver is a reachability walk and loops are harmless. Gravity with authored heights (old option B) is
   dropped unless Kayed wants slopes for look or feel.
8. **Dead-end leftovers** (R3) — **Answered by implication**: there are no amounts, so nothing is left over or lost.
9. **Building water need** (R4) — **Answered** (2026-12-03): wet or dry, yes/no (old option B). Demands removed.
10. **What "reaches a plot" means** (R4.3) — Open. ★A any wet cell next to the plot edge, or a cistern within reach.
    B one authored inlet per plot.
11. **Drag-laying** (R6.3) — **Answered** (2026-12-03): drag a path; the game picks straights, corners and splits
    (old option A). Follow-up in question 24 (how gates and cisterns are added).
12. **Live preview before paying** (R6.6) — **Changed by the decisions**: payment now happens at work start, so the
    question becomes "show ghost water on plans as if finished?" Recommended yes. Confirm.
13. **Refunds** (R8) — **Answered** (2026-12-03): removing or replacing town falaj refunds **half**. Undo of a plan is
    free because plans cost nothing. Follow-up in question 28 (cancelling a job in progress).
14. **Gate toggle is free** (R7.7) — Open. Recommended yes. Confirm.
15. **Partly affordable drag** — **Answered by implication**: plans are free, so a drag is never refused for cost;
    when the work starts the whole job is paid or the plan waits (2026-12-03 "Town building").
16. **Slot cost of routing** — **Answered** (2026-12-03): the digging is done by Hamdan and helpers over time;
    Humaid spends a slot only if he helps. Whether *assigning* costs a slot follows town-district.md.
17. **Save shape** (R9.2) — Open, and now larger: `town.falaj` holds finished pieces, gates, plans and jobs.
    Confirm, and coordinate the schema version with M10 (and question 30).
18. **`water_changed` event** (R10) — Open. Add to `EventBus`. Confirm.
19. **Coverage when `N = 0`** (F3) — Open. Return 0.0 with `has_needs = false`, so M12 decides.
20. **All numbers** — **Partly answered**: source flow, capacities and demands are removed (2026-12-03). Still open:
    piece costs, dig sizes and rates (question 26), and the **coral supply** tension (about 10 coral for a small
    network vs 6 per week): A raise salvage in M14 tuning; B halve segment cost.
21. **Falaj vocabulary** — Open. Should any further transliterated falaj terms appear on screen? Recommended: none in
    M11; any term needs a sourced check and Kayed's approval. Note: Hamdan's on-screen title — "falaj keeper",
    *arif al-falaj*, or both — is now visible in M11 and needs a choice. ★ both ("Hamdan, the falaj keeper (*arif
    al-falaj*)" on first meeting, "falaj keeper" after).
22. **Water shares / Hamdan** — **Partly answered**: Hamdan now has a gameplay role in M11 (he digs). Whether his
    water shares ever become a mechanic stays out of scope (M31/M32), listed so it is decided deliberately.

**New questions raised by the 2026-12-03 decisions**

23. **Who digs before Hamdan is in town?** `[Proposal — Kayed to decide]` Hamdan is a Chapter 3 elder in the story
    (CHARACTERS.md), but the falaj starts in M11 / Chapter 1. ★A Hamdan lives in the Well quarter from day 1 as the
    town's keeper (his family "always has" managed the water); only his story beats wait for Chapter 3. B The older
    mason (the town's day-1 builder) can dig falaj at half speed until Hamdan arrives. C No falaj jobs until Hamdan
    is in town (plans only).
24. **How are gates and cisterns added to a plan?** `[Proposal — Kayed to decide]` ★A point at a planned or finished
    cell and pick gate / cistern / plain from a short list. B hold a second button while dragging to drop one.
25. **Can water flow through a half-dug channel?** `[Proposal — Kayed to decide]` ★A no: the job's pieces carry
    water only when the whole job is finished (one clear "water arrives" moment; simpler tests). B yes: the dug
    stretch from the head end carries water as digging advances (water creeps along behind the diggers).
26. **Dig speed.** `[Proposal — Kayed to decide]` Keeper 2 units per work slot, each helper +1, up to 3 helpers;
    straight/corner/split 1 unit, gate 2, cistern 4 (F5–F6). A 12-unit channel takes Hamdan alone 3 days (6 in
    summer). Too slow, too fast, or about right next to "house ~2 days"?
27. **Is there any limit on how many buildings one falaj head can water?** `[Proposal — Kayed to decide]` With no
    amounts, one head can water everything it reaches. ★A no limit in M11; the challenge is geometry, materials,
    workers and time. B each head waters at most N buildings (a light limit without real amounts). Related, for
    M12: sending water to the Well no longer takes water from homes, so the blueprint dilemma must come from
    elsewhere (for example which plots get channels first, or what Al-Muhsin's layout asks you to build).
28. **Cancelling a job in progress.** `[Proposal — Kayed to decide]` ★A not allowed: finish it, then remove it
    (half refund). B allowed: dug pieces stay as finished channel, and the materials of undug pieces come back in
    full. C allowed with a half refund of the whole job.
29. **Is removal instant or a job?** (R8.5) `[Proposal — Kayed to decide]` ★A instant, no slot. B a small job for
    Hamdan, measured in work slots.
30. **One construction queue for buildings and falaj?** `[Proposal — Kayed to decide]` ★A falaj jobs and building
    jobs share one construction model and save shape (owned by town-district.md); Hamdan works falaj jobs, the
    mason works building jobs, and helpers can be assigned to either. B separate queues.
31. **Can Hamdan help on buildings, or the mason on falaj?** `[Proposal — Kayed to decide]` ★A Hamdan can be a
    helper on a building when no falaj job is queued; the mason can help on falaj. B each sticks to his own work.
32. **Should a waiting plan start on its own once materials arrive?** (R7.3) `[Proposal — Kayed to decide]` ★A yes,
    the next work slot after it becomes payable and a keeper is free. B no, Humaid must re-assign it.
