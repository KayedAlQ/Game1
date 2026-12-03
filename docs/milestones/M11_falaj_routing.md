# M11 · Falaj routing

**Phase:** Core loop slice · **Depends on:** M10 · **Spec:** `design/gdd/falaj-routing.md` (approved by Kayed
2026-12-03), shared construction rules in `design/gdd/town-district.md` · Decisions: DECISIONS rows dated
2026-12-03 ("Falaj", "Falaj crew", "Falaj details", "M11 falaj details", "Site crates", "Helpers").

## Goal
The core twist: plan falaj channels on a grid by **dragging a path**, have **Hamdan** and helpers dig them
over work shifts (site crate at the start, like buildings), and watch water reach — or fail to reach —
buildings. Buildings are simply **wet or dry**; each falaj head waters at most **6** destinations (the
nearest along the channel; a channel to the Well takes a place). **Playtest checkpoint: is routing fun?**

## What changed from the stub
"Toggle F" → walk to **Hamdan's planning board**; piece picking → **drag a path** (the game picks
straights/corners/splits; gates and cisterns from a short list); "cost per segment" → a **site crate** per
dragged job, dug over shifts; flow capacity → **wet/dry + head cap**.

## Steps (test-first)

### Step 1 — Grid, pieces, solver (pure)
- [x] `DistrictDef` gains its routing grid: origin, size (2 m cells), falaj head cell(s), the Well cell,
  head capacity, the planning board spot. `FalajGrid` (pure): cell ids "i,j", plot cells from plot
  footprints, routing cells, neighbours, openings masks (N1 E2 S4 W8).
- [x] `WaterNetwork.solve()`: BFS from heads through finished, connected pieces; closed gates stop water;
  loops/dead ends/disconnected pieces; buildings reached by an adjacent wet cell or a wet cistern within 2;
  head cap with nearest-first serving and "head is full"; `water_to_well`; coverage. Never mutates input.

### Step 2 — Jobs in the shared construction system + save
- [x] A dragged stroke → one falaj job (plan) keyed `falaj:<district>:<n>` in the shared plans / queue /
  works; site crate at its start cell; costs (straights/corners 1 coral per 2 cells, split 1 coral +
  1 timber, gate 1 timber + 1 nails, cistern 3 coral + 1 rope) and work points (1/1/2/4).
- [x] A stroke may join an existing finished channel at its ends (that cell becomes a split); refuses
  plots, the Well/head interior, other jobs' cells, crossing channel, 4-way from a drag.
- [x] Hamdan (role `falaj_keeper`) leads falaj jobs, Ustad Juma buildings; each lead takes the first
  startable job of his kind; a lead not leading can help the other (counts as one helper).
- [x] Finishing writes the pieces; remove a stretch (instant, half back), toggle gates (free), gate/cistern
  on a finished cell = a small job; cancel = crate back in full; stop mid-dig = half back.
- [x] Save v12: `town.falaj`; migration, validation, tests.

### Step 3 — Planner and visuals
- [x] Hamdan and his planning board by the falaj head; the overhead planner: cell cursor (mouse or
  stick/d-pad), hold the action button to drag, **[B]/(Y)** piece list at the cursor, **[Z]/(X)** undo,
  Esc closes; head counts "5 of 6"; job info (cost, crate, points, ~days).
- [x] Channels drawn on the ground: finished (stone), wet (animated blue strip), planned (chalk ghost), dig
  sites; dry buildings darker with a "dry" marker, "head is full" marker; the Well glints when watered.
- [x] Crates at each job's start cell (same crate menu as buildings).

### Step 4 — Finish
- [x] Gate green; screenshots; Codex prompt; docs; commit; STOP for Kayed's playtest.

## Claude's defaults (Kayed may overrule after playtest)
2 m cells; one authored falaj head at the north end of the quarter, the Well a destination only; T-splits from
the drag, 4-way only as a cistern; one stroke = one job; Humaid helps only on jobs over 4 work points; a
lead helping outside his trade counts as one helper; gates toggle free; the planner previews planned paths as
chalk (no "ghost water" yet); removing finished channel works per stretch (between junctions).

## Acceptance criteria
- Solver tests: splits, gates, loops, disconnected pieces, dead ends, head cap, cistern reach, Well.
- Laying channels is quick with mouse and with gamepad.
- Wet/dry is obvious at a glance.
- Falaj state survives save/load and rewinds with the week; `check.sh` green.

## How Kayed tests this
0. `cd $HOME\Documents\Game1`, `git pull`, open the project in Godot 4.7.2, press **F5**.
1. **New game — Al-Nadra**. Get materials (morning → down the Well → **Home** fills the bag → come back up).
2. Walk up the Well quarter's street to its north end: Hamdan and his **planning board**. Press the action button.
3. Drag a channel from the falaj head down the street past the houses (hold the action button and move).
   Make a branch to a garden; put a gate on it ([B]/(Y)). Close the planner, fill the crate at the start of
   each channel, give Hamdan the word.
4. Sleep / delve and come back: when a job finishes, water runs and the houses beside it turn **wet**.
5. Leave one building dry on purpose; close a gate and see what dries up.
6. **Most important:** is routing water fun and relaxing, or fiddly? Be brutal — we change it now if needed.

## Self-playtest (Claude, 2026-12-03, real input events under Xvfb)
Walked to Hamdan's board, opened the planner with the action button, dragged a channel with the mouse,
branched with Space + D, put a gate on with B, filled crates, gave the word, slept 7 nights: Hamdan dug
both jobs one after the other (slow in September: morning shifts only), water ran, the elder's house
turned "Watered", the head showed "1 of 6", closing the gate worked. Fixed what it found:
- Mouse aiming drifted: the planner camera chased the cursor, so the ground slid under a still pointer.
  Now the mouse aims with the camera held still and pans at the screen edges; keys/stick still follow.
- Humaid's "[Space] Hamdan's planning board" prompt stayed over the planner → Humaid is frozen and his
  prompts hidden while planning.
- The planner info box sat under the F3 debug readout → moved down.
- The dragged path was cream on the cream street → bright brass.
- "Sluice gate" was offered on cells where it can't go → greyed out with "only on a straight run".
Tests: `test_with_the_mouse_the_ground_never_slides_under_a_still_pointer`, `test_humaid_stands_still…`,
`test_the_gate_choice_is_greyed_out…`. 482 tests.

## Playtest 1 changes (Kayed, 2026-12-03)
- "It works fine but I can't remove a planned piece if I change my mind." Cause: only whole-channel delete
  ([B]) and undo-last-stroke ([Z]) existed. Added `FalajRules.erase_planned` (trims ends, splits a cut plan,
  unjoins branches, trims crates, cancels empty plans), an erase drag (right mouse / X / LB, new input
  action `erase`) and [B] → "Remove this piece". Tests in test_falaj_rules / test_falaj_planner. 491 tests.
