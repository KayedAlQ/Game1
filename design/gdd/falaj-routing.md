# Falaj Routing — Design Document

---
**Status**: Draft — needs Kayed's approval
**Milestone**: M11 (`docs/milestones/M11_falaj_routing.md`)
**Doc type**: New design (the system is not built yet)
**Date**: 2026-12-03
**Author**: Claude (lead developer), for Kayed (creative director)
**Implements Pillar**: Town building — "water + people = the seal" (`docs/MASTER_PLAN.md` §2, pillar 2)

**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override everything older)
- `docs/design/GDD.md` v1.3: §2.1 Core (water + people = the seal; the split "water decides *what* a district
  can be" is itself a GDD **[proposal]**), §2.1b Blueprints & alignment, §2.2 Placement ("free falaj routing on a
  grid between plots: channels, splits, gates, cisterns"), §2.3 Withering surges, §5 Calendar (town work = 1 slot;
  summer afternoons), §7 Crafting & economy (layer materials; "falaj parts" as a crafting use), §7b, §8 Core loop,
  §9 item 1 ("the town is the seal").
- `docs/design/DECISIONS.md`: 2026-12-01 "One action button … F removed"; 2026-12-02 Inventory (M09), Full bag,
  Dungeon kit (2 m grid, costs), Calendar (M07).
- `docs/MASTER_PLAN.md`: §1 Vision, §2 Pillars, §4 Systems table (Town row, Endings row), §5.3 data architecture,
  §5.4 testing, §8.1 MVP, §10 Risks ("Falaj routing feels fiddly"), §11 M10–M14, M19, M37.
- Milestones: `docs/milestones/M11_falaj_routing.md` (this system), `M10_town_greybox.md`, `M12_residents_seal.md`,
  `M14_one_week.md`, `M19_surges.md`, `M31_ch3_layer3.md`, `M35_ch5_endings.md`, `M37_art_town.md`.
- Story & art: `docs/story/WORLD.md` (setting, the Withering, cultural care), `docs/story/CHARACTERS.md` (Hamdan,
  *arif al-falaj*), `docs/story/CHAPTERS.md` (Ch1, Ch3), `docs/story/characters/mahra.md` (bond tier 1),
  `docs/ART_STYLE.md`, `docs/art/PALETTE_TOWN.md`, `.claude/skills/cultural-care/SKILL.md`.
- Related design docs: `design/gdd/town-district.md` (M10, written in parallel), `design/gdd/inventory-salvage.md`,
  `design/gdd/dungeon-building.md`, `design/gdd/calendar.md`, `design/gdd/save.md`, `design/gdd/systems-index.md`.
- Architecture: `docs/architecture/adr-0002-input-and-pause-ownership.md`,
  `adr-0003-save-schema-and-migrations.md`, `adr-0004-calendar-single-time-path.md`,
  `adr-0005-dungeon-layout-grid-and-placement-ids.md`.
---

> **How to read this draft.** Plain statements are rules taken from the sources above, with the source named.
> Anything the sources do not settle is written as **`[Proposal — Kayed to decide]`** with one or two options and a
> recommendation, and is listed again under **Open Questions**. Nothing tagged as a proposal is a decision.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` (systems-index #11) · Key deps: Town district (M10),
> Inventory, Calendar, Save · Key dependents: Residents/seal/blueprints (M12), One week (M14), Surges (M19), Endings (M35)

## Overview

The falaj is Al-Nadra's water: open channels that carry water from its source through the town to homes, gardens
and workshops. In The Echoes Beneath **the falaj network is the seal** (GDD §2.1): the player rebuilds the
town's *aflaj* and decides where the water flows. Falaj routing is the town half of the core loop's "rebuild
Al-Nadra" (GDD §8). On a grid laid over a district, *between* its fixed building plots (GDD §2.2), the player lays
channel pieces (**straight, corner, split, gate, cistern**, M11), splits and gates the flow, and watches water reach
or fail to reach the buildings. Buildings that need water show a wet or dry state, and **dry buildings do not work**
(M11). A pure-logic solver, `WaterNetwork.solve(grid) -> Dictionary` (M11), decides which channels carry water and
which plots are watered. Its results feed the seal and blueprint alignment in M12 (water coverage, and "a channel to
the Well counts as water to the Well"). M11 is the core loop slice's main risk check. The milestone ends on one
question for Kayed's playtest: **is routing water fun and relaxing, or fiddly?** (M11; MASTER_PLAN §10).

## Player Fantasy

*The satisfaction of water flowing back to people who need it* (MASTER_PLAN §1). Humaid is a craftsman, not a
general. The fantasy is the quiet competence of someone restoring a shared, centuries-old system by hand: cutting
the line, setting a board in a channel to send the water down a different lane, and watching a dry garden darken
and a house's lamps come on. Al-Nadra's texture includes "the falaj gurgling" (WORLD.md). Routing should feel like
tending, not like solving a pipe puzzle against a timer: calm, readable, forgiving, with the tension supplied by the
calendar (surges) and by the moral weight of *where* the water goes (blueprints vs the redesign, GDD §2.1b).

Two feelings carry the story. Early on, following Al-Muhsin's glowing layout and sending water to the Well "feels
good, and colour returns to one street" (CHAPTERS.md Ch1). Later, after the burn in Chapter 3, the player sees what
that water was feeding. The routing tool stays the same and only its meaning changes. That is why this system has to
make "water to the Well" a plain, measurable outcome (M11) and pass no judgement on it in M11 itself.

**Cultural care (rules, from `.claude/skills/cultural-care/SKILL.md` and WORLD.md).**
- The falaj is presented as real, living Emirati heritage (Al Ain-style aflaj, WORLD.md; ART_STYLE.md): a communal
  system that people maintain together, with knowledge passed down by keepers like **Hamdan**, the *arif al-falaj*
  (CHARACTERS.md). It is never exotic decoration and never magic. The water is ordinary water.
- **No religious places or practices on the network.** Historically, aflaj served domestic, washing and farming
  points. No religious building, washing area or practice is ever a plot, a sink, a source, a bonus or a target.
  Plots come only from `design/gdd/town-district.md`'s categories (houses, shops, gardens, elders' homes, GDD §2.2).
- The Well's role (water sent to it feeds Barghash, GDD §2.1) is the **founders' crime**, not a judgement on
  falaj tradition. Hamdan's inherited monthly rite at the Well (CHARACTERS.md, CHAPTERS.md Ch3) is a story beat for
  M31/M32. It is **not** a gameplay object in this system.
- On-screen terms: English piece names (straight, corner, split, gate, cistern). Transliterated words only where the
  sources already use them (falaj, aflaj, *arif al-falaj*), per GDD §7c. Any further Arabic falaj vocabulary must be
  checked against sources and approved by Kayed before use (see Open Questions).
- No copying: the grid, pieces and solver here are designed for this game. They do not adapt any existing game's
  pipe or irrigation system or names (DECISIONS 2026-12-01 rule).

## Detailed Rules

### R1. The falaj grid (sourced: GDD §2.2, M11)
1. Each district has a **routing grid** laid over the ground **between its fixed plots** (GDD §2.2). Channel pieces
   go only on routing cells. They never go on a plot, the Well's cell or a blocked cell.
2. The grid's size, its cells and which cells are plots come from the district's definition (`DistrictDef` /
   `PlotDef`, owned by `design/gdd/town-district.md`, M10).
3. **`[Proposal — Kayed to decide]` Cell size.** Option A *(recommended)*: 2 m cells, the same grid unit as the
   dungeon kit (DECISIONS 2026-12-02; ADR-0005), so code and placement ids are shared. Option B: 1 m cells for finer
   channels, which means a bigger grid and more inputs per channel.
4. **Sources.** M11 says flow comes "from the source(s)". **`[Proposal — Kayed to decide]` Where the source is.**
   Option A *(recommended)*: each district has one or more authored **falaj heads**. These are fixed cells at the
   district edge where the channel arrives from the mountain side (Al Ain-style aflaj carry water from the
   mountains, WORLD.md). The player cannot place or move them, and the Well is a **destination only**. Option B: the
   Well (WORLD.md: "the ancient source the oasis grew around") is also the source, which makes "water to the Well"
   circular and hard to read.
5. **The Well cell** is a fixed, authored cell on the grid edge next to the square (M10 puts the Well in the
   square). Any water arriving there counts as **water to the Well** (M11, for M12's alignment).

### R2. Channel pieces (sourced list: M11 — straight, corner, split, gate, cistern)
Each piece occupies one cell, has a rotation (0–3, quarter turns) and **openings** on some of its four sides.
Two neighbouring cells are **connected** only when both have an opening facing the other.

| Piece | Openings | Role | Status |
|---|---|---|---|
| Straight | 2 (opposite) | carries water | sourced (M11) |
| Corner | 2 (adjacent) | turns the channel | sourced (M11) |
| Split | 3 (T) | divides the flow into branches | sourced (M11); T-shape is `[Proposal]`, see 1 below |
| Gate | 2 (opposite) + open/closed state | a closed gate blocks flow past it | sourced (M11; GDD §2.2) |
| Cistern | 4 | see 2 below | name sourced (M11); behaviour `[Proposal]` |
| Falaj head (source) | 1 (authored) | emits the source flow | `[Proposal]` R1.4 |
| Well | any side (authored) | accepts flow; counts as water to the Well | sourced (M11) |

1. **`[Proposal — Kayed to decide]` Split shape.** Option A *(recommended)*: a T-piece only (one in, two out, or any
   3 sides), plus the cistern for 4-way junctions. Option B: also a 4-way cross split.
2. **`[Proposal — Kayed to decide]` What a cistern does.** The sources name it but give it no behaviour.
   Option A *(recommended for M11)*: a **4-way junction with double capacity** that also waters plots within a short
   reach (2 cells), so one cistern can serve a cluster of buildings without a channel to each. It is stateless, so
   the solver stays a pure function. Option B: a **store** that collects leftover flow during the day and releases
   it later, for example to help a district through a surge. This adds time to the solver and connects to M19
   surges. It could be added in M19 on top of Option A.
3. **Gates** have two states, open and closed. **`[Proposal — Kayed to decide]`** Option A *(recommended)*: binary
   only. Option B: a three-step gate (closed / half / open) that passes 0 %, 50 % or 100 %.
4. Piece definitions are data: `data/town/channel_pieces/*.tres` (M11 "Files touched"), with id, openings, capacity,
   cost and placeholder look. No gameplay number is hard-coded (coding standards; MASTER_PLAN §5.3).

### R3. Flow (sourced: M11 — flow from source(s) through connected channels; gates; flow capacity; loops; disconnected pieces)
1. Water starts at each source with its **source flow** and travels only through connected pieces.
2. A **closed gate** passes nothing. Cells beyond it are dry unless another path reaches them.
3. Each piece has a **capacity**. Flow through a piece never exceeds it, and any excess is lost (spilled).
4. A **split** divides the flow it receives among its open outgoing branches (formula F3).
5. **Disconnected pieces** (not reachable from any source) carry no water.
6. **Loops** must neither double-count water nor stop the solver from finishing (M11 tests). **`[Proposal — Kayed to
   decide]` How direction is decided.**
   - Option A *(recommended)*: **first-arrival tree.** Water reaches cells in breadth-first order from the sources.
     Each cell takes water only from the neighbour that reached it first (ties broken in the fixed order N, E, S, W,
     then source order), so a loop's closing link carries nothing. The result is deterministic, flat and easy to
     test.
   - Option B: **gravity.** Each routing cell has an authored height, and water only moves level or downhill. This is
     closer to how a real falaj works (gravity-fed), but it needs height data in M10's district, and players have
     to read slopes.
7. Water that reaches a **dead end** with flow left over is lost. Nothing floods and nothing is damaged.
   *(`[Proposal]` — the sources are silent; recommended for a calm feel.)*

### R4. Watering buildings (sourced: M11 — "buildings that need water show wet/dry state; dry ones don't work")
1. Whether a building needs water is a field of its `BuildingDef` ("needs water", M10; owned by
   `design/gdd/town-district.md`). Buildings that do not need water ignore this system.
2. A building that needs water is **wet** when it gets its water (F4) and **dry** otherwise. **A dry building does
   not work** (M11). What "working" gives (housing, jobs, goods, seal) belongs to M10/M12/M24. This system only
   reports wet or dry.
3. **`[Proposal — Kayed to decide]` How much water a building needs.**
   - Option A *(recommended)*: each building has a **demand** in flow units (table in Tuning Knobs). A building is
     wet only when it can take its whole demand, which is then removed from the flow that continues downstream.
     This makes capacity and splits matter.
   - Option B: needs are true/false. Any flow above 0 next to the plot waters it, and capacity only limits how far
     a split carries. This is simpler, but capacity means little.
4. **`[Proposal — Kayed to decide]` What counts as "reaching" a plot.** Option A *(recommended)*: a wet channel cell
   orthogonally next to any of the plot's edge cells, or a cistern within its reach (R2.2). Option B: each plot has
   one authored inlet cell and only that cell counts. That is more readable but more rigid.
5. **Wet/dry must be obvious** (M11 acceptance): a placeholder blue animated strip on wet channel cells (M11
   "Water VFX placeholder"), and for dry buildings a distinct dry look plus an icon. The dry look follows the
   withered direction, "darker and higher-contrast, not washed out" (ART_STYLE.md), but it must be clearly different
   from M19's full withered state, which is not part of this system.

### R5. Water to the Well (sourced: M11, for M12)
1. The flow arriving at the Well cell is **water to the Well** (`well_flow`, F6). `solve` reports both the amount
   and whether any arrived (`well_flow > 0`).
2. M11 does not judge it. Blueprint alignment, Al-Muhsin's bonus funding and the endings read it later (M12, M24,
   M35; GDD §2.1b).

### R6. Placement UX (sourced: M11 — grid overlay toggle; drag to lay, undo, cost per segment; quick with mouse and gamepad)
1. **Opening the overlay.** M11 says "toggle **F**", but Kayed's later decision (DECISIONS 2026-12-01) **removed F**
   in favour of one action button. DECISIONS overrides the milestone file, so **F is not used**.
   **`[Proposal — Kayed to decide]`** Option A *(recommended)*: open the overlay **diegetically**. The action button
   at the district's falaj head, or a planning board next to it, offers "Plan the channels". Option B: reuse the
   dungeon build-mode binding (**B / Y**, dungeon-building.md R3) as "falaj overlay" while in town. Note that M12
   plans **B** for the blueprint overlay, so Option B would clash.
2. While the overlay is open it owns input and pause, under ADR-0002 (as the dungeon build menu does). Esc / pause
   closes it.
3. **Laying.** Hold the action button and drag across cells to lay a channel along the path (M11 "drag to lay").
   **`[Proposal — Kayed to decide]`** Option A *(recommended, against fiddliness)*: **auto-shaping.** The drag path
   picks straights and corners on its own, and a drag that starts from the side of an existing channel turns that
   cell into a split. Gates and cisterns are picked from a short piece wheel. Option B: the player picks each piece
   explicitly and rotates it.
4. **Gamepad.** The cursor steps one cell at a time with the stick or d-pad. Hold **A** and move to lay. Release to
   finish (M11: "quick with mouse and gamepad"). Bindings for undo, remove and gate toggle are a `[Proposal]`
   (Tuning Knobs, Open Questions).
5. **Live preview.** The solver re-runs on every change, so the player sees water move as they lay, before paying.
   *(`[Proposal]`, recommended. It makes the tool feel like tending rather than trial and error.)*
6. **Undo** (M11). The overlay keeps an undo stack for the current session. Each undo removes the last stroke and
   refunds its cost in full. *(Full refund is `[Proposal]`.)*
7. **Removing pieces laid in earlier sessions.** **`[Proposal — Kayed to decide]`** Option A *(recommended)*: full
   refund, so experimenting is free and the playtest question of fun vs fiddly is not muddied by cost. Option B: a
   partial refund, matching M10's "replace/rework a building (refund part of the cost)".
8. **Toggling a gate** is free and costs no time. *(`[Proposal]`. Gates exist to redistribute water, so charging for
   them punishes the core verb.)*
9. **Cost per segment** (M11): laying a piece takes its materials from the bag. Payment is **all or nothing**, the
   same rule as dungeon building (dungeon-building.md Formulas, "Payment"). A stroke that cannot be paid in full is
   shown red in the preview, cannot be confirmed, and says what is missing (the `BuildRules.missing` pattern).
10. **Confirm and leave.** Leaving the overlay commits the session's changes to `GameState` and saves nothing by
   itself. Saving stays at safe spots and in-town save points (DECISIONS 2026-12-01).

### R7. Time cost (sourced: GDD §5 — town work = 1 slot each; summer afternoons outdoor-only refused)
1. **`[Proposal — Kayed to decide]` Does routing cost a day slot?** Option A *(recommended)*: a routing session that
   **confirms at least one change** costs **1 `town_outdoor` slot** (`CalendarRules`, calendar.md). Opening, looking,
   undoing everything or only toggling gates costs nothing. Option B: routing is free, and only buildings (M10)
   cost slots.
2. If Option A: falaj work is outdoor work, so the calendar refuses it on summer afternoons ("Too hot to work outside
   on a summer afternoon…", calendar.md) and at night. Chapter 1 runs in September, which counts as summer
   (DECISIONS 2026-12-02), so this rule bites from the first week.

### R8. Persistence (sourced: CLAUDE.md save rule; save.md; ADR-0003)
1. The **layout** is saved: pieces, rotations and gate states. **Results** (wet cells, flows, watered plots, well
   flow) are **never saved**. They are recomputed by `solve` after load and after every change, so saved results
   can never drift from the layout.
2. `GameState.data["town"]` exists (`{}`, "no rules yet", save.md). The falaj state is a new key under it.
   **`[Proposal]` shape:** `town.falaj = { <district_id>: { "pieces": [<placement id>, …], "gates_closed":
   [<cell id>, …] } }`, with placement ids as text in the style of ADR-0005 (for example
   `split@4,7:r1`, `gate@6,7:r0`).
3. Per the project rule (CLAUDE.md "Saves"): adding this key **bumps `SaveMigrations.CURRENT`** to the next version
   after M10's (CURRENT is 10 today, and M10 may take 11). It also needs a migration that adds `town.falaj: {}`
   when it is absent, validation in `StateSchema`, and a test.
4. Validation drops malformed, unknown or conflicting entries: unknown piece, out-of-grid cell, cell on a plot, two
   pieces in one cell, bad rotation, or a gate id with no gate. The district still loads. This is the same policy
   as dungeon placements (dungeon-building.md Edge Cases).

### R9. Events (`[Proposal]`)
After a committed change, or after load, if the solve result differs from the previous one, emit
`EventBus.water_changed(district_id)`. M12 (seal, alignment), the HUD and building visuals listen for it instead of
reaching into the grid scene (MASTER_PLAN §4 rule: systems talk through `GameState` and `EventBus`).

### Out of scope (later milestones — pointers only)
- **Seal strength and blueprint alignment** formulas, the blueprint ghost overlay (which may include suggested
  channels), and the district panel: **M12** (`docs/milestones/M12_residents_seal.md`). M11 only supplies coverage
  and well flow.
- **Withering surges**: dry districts are vulnerable, the falaj runs dry when withered, and restoring a district
  with water and materials: **M19** (GDD §2.3, WORLD.md). A cistern-as-store (R2.2 Option B) would land here.
- **Falaj parts from crafting recipes**: **M20** (GDD §7 "crafting uses: … falaj parts").
- **Goods** from watered gardens and workshops, and the stipend or blueprint bonus: **M24**.
- **Hamdan and the water shares**: his role as *arif al-falaj*, his rite at the Well, and any water-share mechanic:
  **M31/M32** story (CHARACTERS.md, CHAPTERS.md Ch3). **Old falaj tiles** (Layer 3 material): **M31**.
- **Mahra's bond tier 1**, "Rebuild the falaj channel to her groves" (mahra.md): **M22**. It will need the groves to
  be reachable by a channel.
- **Endings** reading the water network: **M35** (`EndingRules.available()`).
- **Real falaj art** (channels, cisterns, restored and withered states): **M37**.

## Formulas

> Every number below is a **`[Proposal — Kayed to decide]`** starting value. The sources fix none of them.
> The values live in data (`data/town/channel_pieces/*.tres`, and `data/balance/falaj.tres` (proposed)) and get
> tuned in M14 and M41. Option A choices from Detailed Rules are assumed (first-arrival tree, demand-based watering,
> stateless cistern).

**Variables**

| Symbol | Meaning | Type / range (proposed) |
|---|---|---|
| `Q_s` | source flow of falaj head `s` | int, 4–24 (district 1: 12) |
| `c_p` | capacity of piece `p` | int, 4–24 (channel 8; cistern 16) |
| `f_in(x)` | flow arriving at cell `x` from its parent | int ≥ 0 |
| `a(x)` | usable flow at `x` | int, 0 … `c_p` |
| `d_b` | water demand of building `b` | int, 1–6 |
| `D(x)` | total demand drawn at `x` | int ≥ 0 |
| `r(x)` | flow left after draws | int ≥ 0 |
| `k(x)` | number of open child branches of `x` in the flow tree | int, 0–3 |
| `N`, `W` | water-needing buildings built in the district; of those, wet | ints, `0 ≤ W ≤ N` |

Flows are **integers**, so the UI can show "6 water" and tests compare exactly.

**F1 — Usable flow at a cell**
`a(x) = min(f_in(x), c_p(x))`; at a source cell, `f_in = Q_s`. Spill at `x` = `f_in(x) − a(x)`.

**F2 — Draws (upstream first)**
Cells are processed in tree order (breadth-first from the sources). At cell `x`, each not-yet-served
water-needing building `b` that `x` reaches (R4.4) is taken in a fixed order (plot id order), and is
**wet iff its demand fits**: if `d_b ≤ a(x) − D_so_far(x)`, then `D(x) += d_b` and `b` is wet; otherwise `b` stays
unserved and a cell further downstream may still serve it. Then `r(x) = a(x) − D(x)`.

**F3 — Split**
For `k(x) > 0` children: `f_child = floor(r(x) / k)`; the remainder `r(x) − k·floor(r(x)/k)` goes **one unit at a
time** to children in the fixed order N, E, S, W. For `k = 0` (dead end), `r(x)` is lost. A closed gate has
`k = 0` downstream and passes nothing.

**F4 — Wet building**
`wet(b) = served(b)` from F2. A building with `needs_water = false` is neither wet nor dry (not reported).

**F5 — Water coverage (input to M12)**
`coverage = W / N` for `N > 0`. Range 0.0–1.0. For `N = 0`: **`[Proposal]`** returns 0.0, with a flag
`has_needs = false` so that M12 decides what an empty district means.

**F6 — Water to the Well**
`well_flow = f_in(Well)`, which is not capped (the Well has no capacity). `water_to_well = well_flow > 0`.

**F7 — Cost of a stroke** (all or nothing; R6.9)
`cost(stroke) = Σ cost(piece_i)` over the pieces that are new or changed, per item.
`missing[item] = cost[item] − count(item)` where positive, so the stroke is affordable when nothing is missing
(same rule as dungeon-building.md Formulas, "Affordability").

**Proposed piece costs** (Layer 1 materials only: coral stone, old timber, rope, iron nails; GDD §7):

| Piece | Cost (proposed) | Rationale |
|---|---|---|
| Straight / corner | 1 coral stone | a stone-lined channel segment |
| Split | 1 coral stone + 1 old timber | stone body with a timber divider |
| Gate | 1 old timber + 1 iron nails | a wooden board in a frame |
| Cistern | 3 coral stone + 1 rope | a small lined basin, with a rope for its bucket |

**Supply check** (inventory-salvage.md R4): Layer 1 section A yields per week **6 coral stone**, 9 old timber,
4 rope and 4 iron nails, plus rot-crawler loot (1 coral stone each). Coral stone is also spent on the safe room (3)
and the coffee house (2). With 1 coral stone per segment, a 20-segment district network takes about 3–4 weeks of
coral. That may be too slow for Chapter 1's mid-chapter surge. **`[Proposal — Kayed to decide]`**: Option A, keep 1
coral per segment and add coral to salvage in M14 tuning; Option B, straights and corners cost 1 coral stone per
**2** segments, rounded up per stroke.

**Worked example** (all proposed values; first-arrival tree, demand-based watering)
District 1 head `S` with `Q_s = 12`. Channel capacity `c = 8`. House A (`d = 2`), Garden G (`d = 4`), House B
(`d = 2`); all three need water, so `N = 3`.

```
 S ─ ─ ─ ┬ ─ ─ G          S: source 12 → first straight: a = min(12, 8) = 8, spill 4
   [A]   │                cell next to A: draws 2 → r = 6 → reaches the split
         ├ gate(closed) ─ B ─ Well
```
1. Head: `f_in = 12`, `a = min(12, 8) = 8`, so 4 spills. *(Lesson: one channel cannot carry the whole head. A second
   channel from the head, or a cistern (`c = 16`), carries the rest.)*
2. The cell beside House A: `a = 8`, `d_A = 2 ≤ 8`, so A is **wet** and `r = 6`.
3. The split has two branches. The east branch leads to G and the south branch to the gate, which is **closed**, so
   `k = 1` and all `6` go east.
4. The cell beside Garden G: `a = 6`, `d_G = 4 ≤ 6`, so G is **wet** and `r = 2`. Dead end: 2 are lost.
5. House B is dry and `well_flow = 0`. Coverage `= W/N = 2/3 ≈ 0.67`.

**Opening the gate**: now `k = 2` at the split, `r = 6`, so east gets `floor(6/2) = 3` and south gets 3.
- East: `a = 3`, but `d_G = 4 > 3`, so G turns **dry**. Lesson: a split halves the water.
- South: B takes 2 (wet), and 1 reaches the Well, so `well_flow = 1`. Coverage `= 2/3`. *(A and B are wet, G is dry.)*
**Fix the player might find**: move the split upstream of House A, or add a second channel from the head (which
recovers the 4 spilled units). With the gate closed again and a second head channel carrying the 4 spilled units
→ B (2) → Well (2), coverage is `3/3 = 1.0` and `well_flow = 2`.

**Cost of the first layout above**: about 9 straights/corners + 1 split + 1 gate = 9 + 1 coral stone, 1 + 1 old
timber, 1 iron nails = **10 coral stone, 2 old timber, 1 iron nails**. That is more than one week's coral (6), which
is why the supply question above matters.

## Edge Cases

| Situation | What happens |
|---|---|
| No source in the district, or every head is cut off | All cells are dry. Every water-needing building is dry. `coverage = 0` (if `N > 0`), and `well_flow = 0`. |
| Piece not connected to any source | It carries 0 and is drawn as a dry channel (no blue strip). |
| Two openings facing a piece that has no opening on that side | Not connected. The UI shows the gap with a small break mark (`[Proposal]`). |
| Loop (A → B → C → A) | First-arrival tree: the closing link carries 0, so nothing is double-counted and the solver finishes in one pass over the cells (O(cells)). Test required (M11). |
| Two heads reaching the same cell at the same step | The fixed tie order (source order, then N, E, S, W) picks one parent, and the other path's link carries 0 for that cell. The result is deterministic. |
| Gate closed on the only path | Everything past it is dry. Toggling it re-solves immediately (free, R6.8). |
| Split with all children closed or dead | `k = 0`. Its remainder is lost. |
| Flow above a piece's capacity | Capped at `c_p`, and the excess is lost at that cell (F1). Debug view shows spill. |
| Building demand larger than any channel's capacity | That building can only be wet from a cistern (if Option A) or a dedicated channel. The build menu (M10) should warn. `[Proposal]`: keep every `d_b ≤ c_channel` in data so this never happens. |
| A building reached by two wet cells | Served once, by the first cell in tree order (F2). It never draws twice. |
| Building replaced on a plot (M10 rework) | Re-solve: the new building's demand applies. Channels are untouched. |
| Building on a plot with `needs_water = false` | Ignored by this system and not counted in `N`. |
| Player tries to lay a piece on a plot, the Well cell, a head or a blocked cell | Refused in preview (red), with no cost and nothing placed. |
| Stroke not affordable | Whole stroke refused (all or nothing). The preview names what is missing. Nothing is taken. |
| Bag runs short partway through a long drag | The preview turns red from the first piece that cannot be paid. Releasing confirms only the affordable prefix (`[Proposal]`), or nothing (Option B). See Open Questions. |
| Undo after leaving and re-entering the overlay | The undo stack is per session and empty on re-entry. Removing earlier pieces uses the R6.7 refund. |
| Overlay open when a scene hand-off, battle or pause starts | The overlay closes and uncommitted strokes are rolled back and refunded (the same policy as the dungeon build menu, dungeon-building.md Edge Cases). |
| Routing on a summer afternoon or at night (if R7 Option A) | Viewing is allowed. Confirming changes is refused with the calendar's reason text, and the session's strokes are rolled back and refunded. |
| Missed-moon latch active | `Calendar.can_do` refuses everything (calendar.md). The overlay is view-only. |
| Load a save with malformed falaj data | Bad entries are dropped. The district loads and re-solves (R8.4). |
| Save from before this system (older schema) | The migration adds `town.falaj: {}` and the district starts with no channels. |
| District withered (M19, later) | Out of scope for M11. M19 decides whether withering empties channels or only stops buildings working. |
| Water reaches the Well before the blueprints exist (M12) | `well_flow` is still reported. M11 attaches no meaning to it. |

## Dependencies

**This system depends on**
| System | What it uses | Doc |
|---|---|---|
| Town district & plots (M10) | `DistrictDef` (grid size, plot cells, heads, Well cell), `PlotDef`, `BuildingDef.needs_water` (+ demand, if R4.3 Option A), build/replace events | `design/gdd/town-district.md` |
| Materials, inventory & salvage (M09) | `Inventory.has_all`, `remove`, `give` (refunds), and the `BuildRules.missing` / `cost_text` pattern | `design/gdd/inventory-salvage.md` |
| Calendar & time (M07) | `Calendar.can_do(&"town_outdoor")` / `spend` (if R7 Option A), summer-afternoon rule, missed-moon latch | `design/gdd/calendar.md`, ADR-0004 |
| Save & load (M04+) | `GameState.data["town"]`, `StateSchema` validation, `SaveMigrations` bump + migration + test | `design/gdd/save.md`, ADR-0003 |
| Input & pause ownership | the overlay as a modal owner, the one action button | ADR-0002 |
| Dungeon building (M08), reused patterns | grid conventions, placement-id text format, all-or-nothing payment, ghost/preview, rollback on hand-off | `design/gdd/dungeon-building.md`, ADR-0005 |

**Systems that depend on this**
| System | What it reads | Where |
|---|---|---|
| Residents, seal & blueprints (M12) | `coverage` (the "water coverage gate"), `water_to_well` / `well_flow` (alignment), wet/dry per building, `water_changed` | `docs/milestones/M12_residents_seal.md` |
| Town district & plots (M10) | wet/dry state, to show whether a building works | `design/gdd/town-district.md` |
| One full week (M14) | routing as a town activity; night-summary changes | `docs/milestones/M14_one_week.md` |
| Withering surges (M19) | dry districts are vulnerable; restoring needs water | `docs/milestones/M19_surges.md` |
| Crafting & gear (M20) | falaj parts as recipe outputs | GDD §7 |
| Bond tiers (M22) | Mahra tier 1 "rebuild the falaj channel to her groves" | `docs/story/characters/mahra.md` |
| Economy (M24) | goods only from working (watered) buildings | `docs/milestones/M24_economy.md` |
| Endings (M35) | the water network as an ending input | `docs/milestones/M35_ch5_endings.md` |
| Town art (M37) | channel and cistern art, wet/dry looks | `docs/milestones/M37_art_town.md` |

**Bidirectional follow-up (not done here: this task edits only this file).** These docs should gain a
back-reference to `design/gdd/falaj-routing.md`: `design/gdd/town-district.md` (dependents: falaj; `needs_water`
and demand), `design/gdd/inventory-salvage.md` (dependents: falaj segment costs), `design/gdd/calendar.md`
(planned dependents: falaj routing slot), `design/gdd/save.md` (new `town.falaj` key once built), and
`design/gdd/systems-index.md` row 11 (Design Doc column).

## Tuning Knobs

All values are `[Proposal — Kayed to decide]`. Planned home: `data/town/channel_pieces/*.tres` and
`data/balance/falaj.tres`.

| Knob | Proposed | Safe range | What it changes |
|---|---|---|---|
| District 1 source flow `Q_s` | 12 | 8–24 | How many buildings one head can water. Too high and routing stops mattering; too low and it feels stingy. |
| Channel capacity (straight, corner, split, gate) | 8 | 4–16 | Whether one channel can carry a whole head. Lower values push for more lines (more puzzle). |
| Cistern capacity | 16 | 8–24 | The cistern's value as a hub. |
| Cistern reach | 2 cells | 1–3 | How many plots one cistern serves. Higher values mean fewer channels and less routing. |
| Demand: house / elder's home | 2 | 1–4 | Water per home. |
| Demand: garden | 4 | 2–6 | Gardens as the thirsty plot type. Keep ≤ channel capacity. |
| Demand: shop / workshop | 1 (if it needs water) | 0–3 | Final list per `BuildingDef` (M10). |
| Split rule | even, remainder N→E→S→W | — | Fixed for determinism. Changing it changes every test. |
| Segment cost (straight/corner) | 1 coral stone | 0.5–2 per segment | Pace of network growth vs the weekly salvage (6 coral). |
| Split / gate / cistern costs | see F7 table | ±1 item each | Cost of control pieces. |
| Refund on removal | 100 % | 50–100 % | Freedom to experiment (playtest-critical). |
| Slot cost per routing session | 1 `town_outdoor` (only if changes are confirmed) | 0–1 | Time pressure of routing vs building. |
| Cell size | 2 m | 1–2 m | Channel granularity vs input count. |
| Solver budget (target) | < 2 ms per solve on a 24×24 grid on GTX 980-class PC | — | Live preview stays smooth (MASTER_PLAN §5.1 perf). |

## Acceptance Criteria

**Solver (logic: automated GUT tests in `tests/logic/test_water_network.gd`, BLOCKING)**
1. A straight line from a head to a house with `Q ≥ d` marks the house wet; removing one middle piece marks it dry.
2. **Gates**: closing the only gate on a path makes everything past it dry; opening it restores the previous result
   exactly.
3. **Splits**: with `r = 7` and 2 open children, the children receive 4 and 3 (remainder to the first in N, E, S, W
   order); with 3 children, `r = 7` gives 3, 2, 2.
4. **Capacity**: a head of 12 into a channel of capacity 8 delivers 8 downstream and reports 4 spilled.
5. **Loops**: a square loop of channels finishes in one solve, every loop cell is wet, total delivered flow is
   ≤ `Q_s`, and the result is the same on 100 repeated solves.
6. **Disconnected pieces**: a channel island with no head carries 0, and buildings beside it are dry.
7. **Upstream first**: two houses on one line with `a = 3` and `d = 2` each: the upstream house is wet and the
   downstream one is dry.
8. **Water to the Well**: a channel ending at the Well cell gives `well_flow` equal to the arriving flow and
   `water_to_well = true`; with no link, `0` and `false`.
9. **Coverage**: the worked example gives `2/3` with the gate closed, `2/3` with it open, and `1.0` with a second
   head channel (numbers as in Formulas).
10. **Determinism**: the same grid in a different piece-insertion order gives an identical result dictionary.
11. `solve` is a pure function: it does not read or write `GameState`, scenes or autoloads.

**Persistence (BLOCKING)**
12. Lay pieces, close a gate, save at a town save point, load: the layout and gate states are identical, and the
    re-solved result equals the pre-save result.
13. A save from the previous schema version loads, gains `town.falaj = {}`, and validates. `SaveMigrations.CURRENT`
    is bumped and a migration test covers the step.
14. A save with injected bad entries (unknown piece, a cell on a plot, a duplicate cell, rotation 7) loads with those
    entries dropped and no error.

**Placement & costs (integration, BLOCKING)**
15. A stroke the bag can pay for removes exactly the F7 cost. A stroke it cannot pay for removes nothing and names
    the missing items.
16. Undo of the last stroke restores the bag to its pre-stroke counts.
17. Pieces cannot be placed on plots, the Well cell, heads or blocked cells (each tried in a test).
18. Toggling a gate changes no inventory count and no calendar slot.
19. If R7 Option A is chosen: confirming a change costs exactly one slot. Viewing only, or undoing everything,
    costs none. Confirming on a summer afternoon is refused with the calendar's text.

**UX & visuals (UI / Visual: retained screenshots in `production/qa/evidence/`, BLOCKING)**
20. Laying 8 connected segments, including one corner, takes **one** continuous drag with a mouse and one
    held-button move on a gamepad (no menu opens mid-stroke).
21. A screenshot with the overlay open shows wet channels (animated blue strip, frame-captured), dry channels,
    one wet and one dry building, a closed gate and a red unaffordable preview. Each is identifiable by Kayed
    without a legend, and wet vs dry stays distinguishable in a greyscale copy of the screenshot.
22. The overlay opens and closes with the agreed binding (R6.1). It never opens over another modal, and pause or
    Esc closes it.
23. Performance: on the district 1 grid, a solve measured in a headless test is under the budget in Tuning Knobs.
    No frame hitch is visible while dragging (Kayed's PC playtest).
24. `bash tools/check.sh` is green.

**Playtest (M11 "How Kayed tests this")**
25. Kayed routes water from the source to buildings, tries a split and a gate, and leaves one building dry on
    purpose. He then answers the slice question: **fun and relaxing, or fiddly?** The answer is recorded in
    `docs/PROGRESS.md`, and any "fiddly" feedback goes through `.claude/skills/playtest-fix` before M12.

## Open Questions

Every `[Proposal — Kayed to decide]` above, in order. A recommended option is marked ★.

1. **Overlay binding** (R6.1): M11 says **F**, but DECISIONS 2026-12-01 removed F. ★A: open diegetically at the
   falaj head or a planning board with the one action button. B: reuse B/Y from dungeon build mode (clashes with
   M12's **B** for the blueprint overlay).
2. **Cell size** (R1.3): ★A 2 m (same as the dungeon). B 1 m.
3. **Source location** (R1.4): ★A authored falaj heads at the district edge, with the Well as destination only.
   B: the Well is also the source.
4. **Split shape** (R2.1): ★A T-piece only. B: also a 4-way cross.
5. **Cistern behaviour** (R2.2): ★A stateless 4-way hub with double capacity that waters plots within 2 cells.
   B: stores water over time (fits better with M19 surges).
6. **Gate states** (R2.3): ★A open/closed. B: closed/half/open.
7. **Flow direction and loops** (R3.6): ★A first-arrival tree (flat, deterministic). B: gravity with authored
   heights (closer to a real falaj, but needs height data from M10).
8. **Dead-end leftovers** (R3.7): lost with no penalty (recommended). Confirm.
9. **Building water need** (R4.3): ★A demand in flow units, drawn upstream-first. B: true/false.
10. **What "reaches a plot" means** (R4.4): ★A any wet cell orthogonally next to the plot edge (or within a
    cistern's reach). B: one authored inlet per plot.
11. **Drag-laying** (R6.3): ★A auto-shaping (straights, corners and splits chosen by the drag). B: pick and rotate
    each piece.
12. **Live preview before paying** (R6.5): recommended yes. Confirm.
13. **Refunds** (R6.6–7): undo gives a full refund (recommended). Removing earlier pieces: ★A full refund,
    B partial (like M10).
14. **Gate toggle is free** (R6.8): recommended yes. Confirm.
15. **Partly affordable drag** (Edge Cases): confirm only the affordable prefix (recommended), or nothing.
16. **Slot cost** (R7): ★A 1 `town_outdoor` slot per session with confirmed changes. B: free.
17. **Save shape** (R8.2): `town.falaj` with ADR-0005-style placement ids. Confirm, and coordinate the schema version
    number with M10.
18. **`water_changed` event** (R9): add to `EventBus`. Confirm.
19. **Coverage when `N = 0`** (F5): return 0.0 with `has_needs = false`, so M12 decides.
20. **All numbers** (Formulas, Tuning Knobs): source flow 12, capacity 8/16, demands 2/4/1, and piece costs.
    In particular the **coral stone supply** tension (about 10 coral for a small network vs 6 per week from salvage):
    A, keep the cost and raise salvage in M14 tuning; B, halve segment cost (1 coral per 2 segments).
21. **Falaj vocabulary**: should any further transliterated falaj terms (beyond falaj, aflaj and *arif al-falaj*)
    appear on screen, for example a term for the source or for water shares? Recommended: none in M11. Any term
    needs a sourced check and Kayed's approval (cultural care; GDD §7c).
22. **Water shares / Hamdan**: does Hamdan's role as keeper of the water shares ever become a mechanic (for example
    time-based shares)? This is out of scope for M11 and is a pointer for M31/M32. It is listed so it is decided
    deliberately, not by accident.
