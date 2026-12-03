# One Full Week (Integration) — Design Document

## Changes 2026-12-03

Kayed decided these today (`docs/design/DECISIONS.md`, rows dated 2026-12-03). They override the
first draft.

- **The town is the menu.** There is no menu on waking: Humaid walks to the Well, a building site or
  the majlis, and a small reminder shows what he can do.
- **Delves start in the morning only.** A trip down the Well always takes the morning and afternoon.
  The current code still allows an afternoon start, so this is a required code change.
- **Evening = the majlis or one town task.** **Night = a day summary, then sleep**, with a **week
  summary on day 7**.
- **Building in town now takes days and workers.** Humaid places plans and assigns builders; they work
  over the following days, and in summer (all of week 1) nobody works in the afternoon. The sample
  week is rewritten to show this, including rebuilding the ruined majlis.
- **A lost field battle no longer offers Retry** — it always rewinds to the start of the week. A
  **rout now gives full loot**.
- Chapter 1's moon stays on **day 45** (15 Oct).
- A new list of **required code changes** collects everything the decisions change in built code.

---
**Status**: Draft — needs Kayed's approval (revised 2026-12-03 with Kayed's decisions)
**Milestone**: M14 (`docs/milestones/M14_one_week.md`)
**Author**: Claude (lead developer) for Kayed (creative director)
**Date**: 2026-12-03
**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override everything older):
- `docs/design/GDD.md` §1.1 (Grit between battles → M14/M18), §4 (majlis, study evenings), §5 Calendar & time,
  §7 (salvage, stipend), §7b (calendar density, free days), §8 Core loop, §9
- `docs/design/DECISIONS.md` (2026-12-01 rests, save only at safe spots, Grit carries; 2026-12-02 calendar,
  same-evening return, enemy respawn, lost battles rewind, inventory, salvage refill, full bag, built rooms;
  **2026-12-03 chapter 1 moon day 45, real town scene, town building takes people and time, replacing refunds
  half, falaj, naming, district view, majlis, daily rhythm, combat changes, dungeon**)
- `docs/MASTER_PLAN.md` §3 Core loop, §4 Systems table, §8.1 MVP success test, §11 M10–M14
- `docs/milestones/M14_one_week.md` (goal, checklist, acceptance, how Kayed tests); M10–M13 milestone files
- Built systems: `design/gdd/calendar.md`, `design/gdd/combat.md`, `design/gdd/dungeon-building.md`,
  `design/gdd/inventory-salvage.md`, `design/gdd/save.md`, `design/gdd/systems-index.md` (#14)
- Siblings (referenced, not redefined; town and residents are being revised in parallel):
  `design/gdd/town-district.md` (M10, construction: plans, builders, helpers, build time),
  `design/gdd/falaj-routing.md` (M11), `design/gdd/residents-seal.md` (M12, district view and checklist),
  `design/gdd/majlis-bonds.md` (M13)
---

> **How to read this draft.** Lines without a tag restate a source and cite it. Anything the sources
> do not say is marked **`[Proposal — Kayed to decide]`** with one or two options and is repeated under
> Open Questions. This document owns only the *glue*: the day loop, the screens that frame a day, and
> the week as a playable unit. Every system's own rules stay in its own document.

---

## Summary

One full week joins every core-loop system built in M07–M13 into seven playable in-game days: wake up
in town, walk to the Well or to the building sites, salvage, place building plans and set builders to
work, route water, house residents, spend the evening in the majlis or on one town task, read the day's
summary and sleep, under the moon's countdown (`docs/milestones/M14_one_week.md` Goal; DECISIONS
2026-12-03). It exists to answer Kayed's playtest question: *did you want to keep going, and what felt
like a chore?*

> **Quick reference** — Layer: `Feature (integration)` · Priority: `MVP` · Key deps: Calendar, Combat,
> Dungeon building, Inventory & salvage, Save, Town district & construction, Falaj routing, Residents &
> seal, Majlis & bonds

---

## Overview

The core loop in one line is "each day, choose: go deeper (moon), build (surge), or bond (evening)"
(`docs/MASTER_PLAN.md` §3; GDD §8). Until M14 each leg exists on its own: the calendar clock (M07), the
Well (M06, M08, M09), the town district, its construction, falaj and residents (M10–M12) and the majlis
(M13). M14 builds the **day loop** that strings them together (`scripts/main/day_loop.gd`,
`scenes/main/game_root.tscn`). Kayed's 2026-12-03 daily rhythm sets its shape: **the town is the menu**
(the player walks to things, with a small reminder of the options), **delves start in the morning
only**, the **evening is the majlis or one town task**, and **night is a day summary, then sleep**, with
a **week summary on day 7**. A **haul summary** still greets the party when it climbs out of the Well
(M14 checklist). Because town buildings now take days and workers (DECISIONS 2026-12-03), a week is also
the unit in which plans turn into finished buildings. M14 adds a **headless 7-day autoplay** smoke test
(`tools/autoplay_week.gd`) and a pass that tunes the slice's numbers "so a week feels full". The week is
the unit of play because the calendar's rewind point, the salvage refill and (later) the stipend are all
weekly (`design/gdd/calendar.md` rules 3, 11; `docs/milestones/M24_economy.md`), and every loss rewinds to
its start (DECISIONS 2026-12-03).

---

## Player Fantasy

`[Proposal — Kayed to decide]` (the sources give the feeling of the whole game, not of one week; this
paragraph applies them to a week). A week in Al-Nadra should feel like a small, complete life. Humaid
wakes and steps out into the Well quarter; there is no menu, just the town — the Well at the square,
Ustad Juma, the old mason, waiting at a building site, the broken majlis. A morning deep under the town with the
hammer; coming up at dusk with a full bag and a neighbour found below. A morning placing plans and
watching the mason start on the majlis, then coming back two days later to find the lanterns lit. An
evening over coffee and dates listening to Mahra or Umm Saif. "Warm lantern-lit evenings in the majlis;
a creeping dread at the bottom of the Well; the satisfaction of water flowing back to people who need
it" (`docs/MASTER_PLAN.md` §1). Each night the day adds up before sleep — materials gained, the builders'
progress, the seal a little stronger, the moon a little fuller — and on the seventh night the whole week
does. Slots feel like a budget worth spending well, never a chore list (calendar Player Fantasy; M14
"what felt like a chore?"). The town keeps working while Humaid is below, so leaving it never feels like
standing still.

---

## Detailed Rules

### 1. Rules already set by the sources (restated, not redefined)

| # | Rule | Source |
|---|---|---|
| S1 | A day has Morning, Afternoon, Evening, then Night. | GDD §5; `calendar.md` rule 1 |
| S2 | A dungeon trip = Morning + Afternoon, and **starts in the morning only**. Climbing out (or "Go back to town" at a safe spot) is a long rest and lands on the **evening of the same day**. | GDD §5; DECISIONS 2026-12-02 (Kayed confirmed), **2026-12-03 (morning only)**; `calendar.md` rule 8 |
| S3 | Town work (helping on a building site, crafting, requests) costs 1 slot each. **Plans are free**; each plan gets a **site crate** that Humaid fills by hand from the bag or with one "fill from storeroom" button (crate contents are reserved for that plan; nothing is taken automatically); work starts once the word is given, the crate is full and a builder is free, otherwise the plan waits. Organising (planning, filling crates, giving the word) costs no slot. Small buildings need a builder; big ones a builder plus any helpers, who speed it up. Humaid assigns the work and goes; he can also help for a slot. Build time depends on size (small ~1 day, house ~2, big 3+). | GDD §5; `calendar.md` slot table; DECISIONS 2026-12-03 (town building); rules owned by `town-district.md` |
| S4 | **Evening = the majlis or one town task.** The majlis takes the `social` activity (evening only, 1 slot). The majlis **starts in ruins**; rebuilding it is an early town goal. | GDD §4, §5; DECISIONS 2026-12-03 (daily rhythm, majlis); `calendar.md` slot table; `majlis-bonds.md` |
| S5 | **Night = day summary, then sleep**; sleeping goes to the next morning. On day 7 the night adds a **week summary**. (Echo drain / Obaid recovery at night are M15, not M14.) | GDD §5; DECISIONS 2026-12-03 (daily rhythm); `calendar.md` |
| S6 | Summer (May–Sep): afternoons are too hot for outdoor work — rest or indoor work only; **town workers don't work afternoons, so building is slower**. Week 1 (1–7 Sep) is summer. | GDD §5; DECISIONS 2026-12-02, **2026-12-03 (summer is slower)**; `calendar.md` rule 4 |
| S7 | Long rest: HP and Grit full, short rests reset; beaten field enemies come back. Short rest: 3 per delve at a safe spot, +50% max HP and Grit. HP and Grit carry between fights. | DECISIONS 2026-12-01, 2026-12-02 |
| S8 | Saving only at safe spots (dungeon water jars / safe rooms; in town, Humaid's home). Pause menu cannot save. | DECISIONS 2026-12-01 |
| S9 | Weekly checkpoint (save slot 0) is written when a new day is a week start (days 1, 8, 15 …). | `calendar.md` rule 3, Weekly checkpoint |
| S10 | Missed moon = game over → rewind to the start of the current week. **A lost field battle always rewinds to the start of the week; there is no Retry.** | GDD §5; DECISIONS 2026-12-02, **2026-12-03 (no Retry; rewind stays at the start of the current week)**; `calendar.md` rules 6–7 |
| S11 | Chapter 1's moon is **day 45** (15 Oct) — confirmed 2026-12-03 (the prologue's "moon in 10 days" line is wrong and is fixed in M26). Chapter 1's surge day (23) is data only until M19. | DECISIONS 2026-12-03; `calendar.md` Tuning Knobs |
| S12 | Salvage piles refill when the calendar week number increases; leftovers that do not fit stay behind. One-time rewards overflow to the storeroom. | DECISIONS 2026-12-02; `inventory-salvage.md` R3–R4 |
| S13 | Daily rooms: the pit chest refills and the coffee house restores Grit once per calendar day. | `dungeon-building.md` (daily use) |
| S14 | Lost people in a shelter come home with Humaid when he goes back to town; at home they become residents (M12). Residents need a **home + one job**; unhoused or jobless people weaken the district a little. | `dungeon-building.md` R7; `residents-seal.md`; DECISIONS 2026-12-03 (district view) |
| S15 | Water reaches buildings through the falaj (M11): the player drags a path to plan it and a falaj keeper (Hamdan) and helpers dig it, like buildings; a building is simply watered or dry. The district view shows words + numbers + a checklist (residents' wishes, district needs, story goals, hidden bonus goals) with rewards of seal strength, bond points and new buildings (M12). Evening majlis conversations raise bond points; bonds only go up (M13). Replacing a town building refunds half its materials. Their rules live in the sibling documents. | DECISIONS 2026-12-03; M10–M13; sibling GDDs |
| S16 | A human can play 7 days without debug tools; headless autoplay of 7 days runs clean; `check.sh` green. | M14 Acceptance criteria |
| S17 | Every time change goes through `Calendar._move_to` (single time path). The day loop never sets the day or slot itself. | ADR-0004; `calendar.md` |
| S18 | Systems talk through `GameState` (data) and `EventBus` (signals), never by reaching into each other's nodes. | `docs/MASTER_PLAN.md` §4 |
| S19 | Any new `GameState` key ⇒ bump `SaveMigrations.CURRENT` (now 10), add a migration + validation + test. | CLAUDE.md; `save.md` |
| S20 | A **rout** (party ≥ 5 levels above a fleeing enemy, first strike) now gives **full loot** as well as XP. | DECISIONS 2026-12-01 (rout), **2026-12-03 (full loot)**; `combat.md` (to be updated by its owner) |
| S21 | The town is a real scene (from M10): the Well quarter (Fereej al-Bir), many townsfolk living there from day 1, about 15–20 residents when fully built. One builder, the mason **Ustad Juma**, lives in town from day 1. | DECISIONS 2026-12-03 |

### 2. The day loop (states)

The day loop is a state machine that **follows** the calendar (it listens to `EventBus.slot_changed`,
`day_advanced`, `state_loaded`) and shows the right reminder or screen for the current slot. It never
moves time itself (S17); every choice calls an existing entry point (`Calendar.spend`, `Calendar.sleep`,
the Well's `return_from_dungeon`). **The town is the menu** (DECISIONS 2026-12-03): there is no blocking
menu on waking; the player walks to the Well, a building site, the district board, the majlis or home.

| State | Entered when | What the player can do | Leaves to |
|---|---|---|---|
| **Morning in town** | Morning slot starts in town (after waking) | Walk to: the **Well** (delve), a **building site** (help for a slot), the **district view** (place plans, assign builders, house residents), **home** (rest). A small reminder shows the options (§2a). | In the Well / Town work / Rest |
| **Afternoon in town** | Afternoon slot starts in town (morning was town work or rest) | Town work (summer: outdoor refused, S6), indoor tasks, rest. **The Well is closed** (S2): refused with the delve-morning text (§7, C1). | Town work / Rest |
| **In the Well** | Party goes down the Well (morning only) | Explore, fight, salvage, build, shelter lost people, short rests (built systems) | Haul summary (on climb out / "Go back to town") |
| **Haul summary** | Return from the Well (S2) | Read what the delve brought home; one button to continue | Evening in town |
| **Town work** | A slot-costing town task is done (e.g. helping on a site) | Each finished task spends 1 slot (S3) | Next slot's state |
| **Evening in town** | Evening slot starts | **The majlis** (if rebuilt, `majlis-bonds.md`) **or one town task** (S4); free planning acts still work (§2b) | Night |
| **Night** | Evening slot spent, or the player goes home to sleep | **Day summary**, then sleep; on day 7 the **week summary** follows the day summary (S5) | Next morning (Morning in town) |
| **Game over** | Missed moon or field defeat (S10) — **no Retry** | Existing game-over scene (`calendar.md`): rewind to week start / menu | Rewind to week start / menu |

**2a. The options reminder** `[Proposal — Kayed to decide: exact form]`. On entering Morning, Afternoon
and Evening in town, a small, non-blocking line appears at the top of the screen for a few seconds and
then stays as a faint corner hint, e.g. *"Morning — the Well · building sites · district · home"*;
*"Afternoon (too hot to build) — district · home"*; *"Evening — the majlis · one town task · home"*. Only
options that `Calendar.can_do` currently allows are listed. Places in the world (the Well, active sites,
the majlis door) carry a small marker while usable.

**2b. Which town acts cost a slot** `[Proposal — Kayed to decide]`. Kayed: plans are free; Humaid
"assigns the work and goes"; he "can also help for a slot" (DECISIONS 2026-12-03).
- **Free (0 slots, menu acts in the district view):** placing, moving or cancelling a plan; filling a site
  crate; giving the word / assigning a builder or helpers (organising is free: Kayed 2026-12-03 "Humaid on
  site"); housing a resident and giving them a job; dragging a falaj path plan; replacing a
  building (the refund is town-district's rule). These can be done at any slot when Humaid is in town.
- **1 slot:** Humaid helping on a building or falaj site; crafting (M20); a request/wish errand that the
  checklist marks as taking time (`residents-seal.md`).
- Outdoor 1-slot tasks are refused on summer afternoons (S6); in the evening, one 1-slot task may be
  done instead of the majlis (S4).

**2c. Builders work without Humaid.** Assigned builders and helpers work through the working slots
(morning and afternoon; not summer afternoons, S6) whether Humaid is in town, in the Well or resting
(DECISIONS 2026-12-03: "assigns the work and goes"). Their progress is the construction system's state
(`town-district.md`); the day loop only shows it in the summaries. Whether builders work evenings:
`[Proposal — Kayed to decide]` no (evenings belong to people). When a building finishes, the next
summary says so and, if it happens while Humaid is in town, a short notice shows.

- Down the Well uses the existing courtyard Well interaction and `Calendar.can_do(&"dungeon")`
  (calendar, "The Well in the real game").
- **Day summary contents** (M14 checklist, updated): the day's material gains (F3), construction
  progress and finished buildings (F8), seal strength change (F4, shown as word + number per the
  district view), bond changes (word + number, `majlis-bonds.md`), the moon countdown.
- **Haul summary contents:** `[Proposal — Kayed to decide]` — materials gained (bag + storeroom, F3),
  including **loot from routs** (S20); people brought home (S14); battles won and routs; structures
  built below. The checklist only says "a haul summary".
- **Week summary contents (day 7):** see P7 (decided) and F5.

### 3. Integration proposals (the sources are silent or ambiguous)

**P1. Morning choice: menu or walk.** ~~`[Proposal — Kayed to decide]`~~ **Decided (Kayed, 2026-12-03):
Option B — the town is the menu**, with a small reminder of the options (§2, §2a).
- Option A: a small menu on waking (Well / Town work / Rest) that sends Humaid to the right place; the
  world stays walkable.
- Option B: no blocking menu; a one-line prompt ("Morning. The Well, the district, or rest?") and the player
  walks to the Well, a plot or home. The "menu" is the town itself. **← chosen**

**P2. What "Rest" in the morning/afternoon does.** `[Proposal — Kayed to decide]` Today `Calendar.sleep`
from any slot skips the rest of the day (calendar Open Question). This matters more now: summer
afternoons after a town morning have no delve and no outdoor work (S2, S6).
- Option A: **Rest = pass one slot** at home (no work, no long rest). Sleeping to the next morning only from
  the evening or night (after the day summary, S5).
- Option B: Rest = sleep until tomorrow (current code), with a confirm ("Sleep the day away?").

**P3. Town work in the evening.** ~~`[Proposal — Kayed to decide]`~~ **Decided (Kayed, 2026-12-03):
Option A — the evening offers the majlis or one town task** (current code, no change).
- Option A: the evening offers majlis **or** one town task (current code), so bonding stays a choice with a
  cost. **← chosen**
- Option B: evenings are majlis only (or rest), matching the GDD wording; change `CalendarRules.ALLOWED`.

**P4. Which town tasks are indoor.** Week 1 is summer (S6), so afternoon work must be indoor. `[Proposal —
Kayed to decide]` Now that planning and assigning are free (§2b), this question is only about slot-costing
tasks.
- Option A: helping on a building or falaj site = `town_outdoor`; crafting (M20) and timed wish errands
  that happen inside = `town_indoor`. Summer afternoons then mean: free planning acts, rest, or an indoor
  task.
- Option B: everything in town is outdoor in M14; summer afternoons are for free planning acts or rest
  until crafting (M20) adds real indoor work.

**P5. Afternoon-only delves.** ~~`[Proposal — Kayed to decide]`~~ **Decided (Kayed, 2026-12-03): Option
B — the Well opens only in the morning**, so a trip always costs both slots. **Required code change C1**
(§7): `CalendarRules.ALLOWED[&"dungeon"]` currently allows `[&"morning", &"afternoon"]`.
- Option A: keep afternoon starts (a short delve after a town morning — useful in summer when the afternoon
  is closed for outdoor work).
- Option B: the Well opens only in the morning, so a trip always costs both slots. **← chosen**

**P6. Day summary across save/load.** The day's gains need a snapshot of the morning. Saves happen only at
safe spots (S8), so a load can land mid-day. `[Proposal — Kayed to decide]`
- Option A: store a small `day_start` snapshot in `GameState` (bag + storeroom totals, seal strength, bond
  points, construction progress) taken at each morning — needs a schema bump, a migration, validation and a
  test (S19). The week summary needs the same for the week's start (a `week_start` snapshot taken with the
  weekly checkpoint).
- Option B: keep the snapshot in memory only; after a load the summary shows gains since the load, labelled
  "since you woke" vs "since you loaded".

**P7. Week summary.** ~~`[Proposal — Kayed to decide]`~~ **Decided (Kayed, 2026-12-03): Option A — a week
summary on day 7**, after that night's day summary and before sleep. Proposed contents
`[Proposal — Kayed to decide]`: materials gathered this week, buildings planned / started / finished,
falaj dug, residents housed and given jobs, seal change over the week, bonds that moved (word + number),
checklist items completed, the moon countdown, and "The week's memory is kept" once the checkpoint is
written on day 8 (S9).
- Option A: yes, a week block on the 7th night. **← chosen**
- Option B: no; the night summary is the same every night.

**P8. Which week M14 plays, and how the moon deadline is tested.** Week 1 (days 1–7) has the moon 38–44
days away and no surge (S11), so the deadline is only a countdown in a normal playtest. `[Proposal — Kayed to decide]`
- Option A: the playtest week is week 1 from "New game (debug)"; the moon deadline and rewind through the
  day loop are proven by the autoplay "moon week" script (days 43–46, task undone → game over → rewind to
  day 43, S10) and a debug start option.
- Option B: "New game (debug)" offers a second start at week 7 (day 43) so Kayed can feel the deadline in a
  played week as well.

**P9. Grit/HP between battles.** GDD §1.1 and DECISIONS 2026-12-01 deferred "between-battle recovery" to
M14/M18; the later rests decision (S7) already defines it. `[Proposal — Kayed to decide]`
- Option A: S7 is the M14 answer; no new recovery rule (the coffee house and short rests remain the only
  in-delve recovery).
- Option B: add something in M14 (e.g. the evening majlis restores a share of Grit) — would need a decision.

**P10. Days with no choice left.** If every option is refused (night, missed moon) the loop shows only the
calendar's refusal text and "Sleep". (Restates `Calendar.can_do`; not a new rule.)

**P11. Summer afternoons after a town morning.** *(New, raised by morning-only delves + no summer
afternoon work.)* `[Proposal — Kayed to decide]` In week 1 a town morning is followed by an afternoon with
no delve and no outdoor work. Option A (recommended): the reminder offers the free planning acts, any
indoor task (P4) and "Rest until evening" (passes the slot, P2 A) — the afternoon is short by design.
Option B: on summer afternoons with nothing allowed but rest, the loop offers to skip straight to the
evening.

### 4. Sample week — the playtest script (week 1, 1–7 September, summer)

Party: Humaid + 2 of Mahra / Kayed / George (`dungeon-building.md` R10). Majlis characters: Mahra and Umm
Saif (M13 test conversations). Builder: Ustad Juma, the mason (in town from day 1, S21). Slots marked ☀ are summer
afternoons: no outdoor work, **builders do not work** (S6). Delves start in the morning only (S2). Build times
and costs are **illustrative** — they follow `town-district.md`'s rules. Reading "house ~2 days" as 4 working
slots (F8, N5), a house takes the mason 4 summer mornings alone, or 3 with Humaid helping once. This is a
**script for the autoplay and for a guided playtest**, not a rule; Kayed is free to play the
week his own way (M14 "How Kayed tests this", step 1).

| Day | Morning | Afternoon ☀ | Evening | Night | What it proves |
|---|---|---|---|---|---|
| 1 (1 Sep) | Wake; reminder line. Down the Well: section A, salvage piles, meet Khalfan (no shelter yet) | (in the Well) build a safe-room door + a short rest; climb out | Haul summary → majlis is **in ruins** (refused) → free acts in the district view: **place the plan "Rebuild the majlis"**, fill its site crate (from the bag, then "fill from storeroom"), give Ustad Juma the word → rest | **Day summary** (materials, plan placed, "starts tomorrow") → sleep | town is the menu; morning delve; same-evening return; plans free; ruined majlis |
| 2 | Mason **starts the majlis** (its full site crate is used up); Humaid **helps on the site** (1 slot) | Builders stop (summer). Humaid tries the Well → refused "morning only" (C1); free acts in the district view (reads the checklist), then rest (P2, P11) | Majlis still in ruins; builders have gone home (§2c) → rest | Day summary: "Majlis — 2 of 4 work" → sleep | crate used up at start; helping costs a slot; summer slowdown; no afternoon delve |
| 3 | Down the Well: pit chest + coffee (daily, S13); **rout** a weak enemy (full loot, S20). Mason works the majlis alone | (in the Well) climb out | Haul summary (rout loot listed) → **one town task**: a neighbour's wish errand from the checklist (1 slot) | Day summary: "Majlis — 3 of 4", checklist item done → sleep | builders work while Humaid delves; rout loot; evening = one town task |
| 4 | Down the Well: build a shelter; Khalfan moves in; salvage piles empty (taken this week, S12). Mason **finishes the majlis** | (in the Well) climb out | Haul summary → "finished while you were away: the majlis" → Khalfan comes home (S14) → free acts: house him in a spare home, give him a job; place a plan for a new house → majlis open: first sitting, **Mahra** | Day summary (majlis built, resident housed, seal change, Mahra's word + number) → sleep | lost person → resident; home + job; majlis opens |
| 5 | New house: its site crate is not full → **plan waits**; Humaid removes an unused shed (instant, half to the storeroom), presses "fill from storeroom", the crate is full and the house starts; Humaid helps (1 slot) | Builders stop. Rest / indoor task | Majlis: **Umm Saif** | Day summary: "House — 2 of 4" → sleep | plan waits while its crate isn't full; remove = half refund |
| 6 | Down the Well: fight respawned enemies (S7). Mason works the house alone | (in the Well) climb out | Haul summary → **one town task**: Mahra's wish errand (1 slot) → wish done, Mahra's bond rises; free acts: drag a **falaj path plan**, assign Hamdan | Day summary: house 3 of 4, wish done, falaj planned → sleep | respawn after long rest; wish → bond; falaj planned like a building |
| 7 | Mason **finishes the house**; Hamdan starts digging the falaj and Humaid helps (1 slot) | Builders stop. Rest | Majlis: **Mahra** | **Day summary → week summary** (week's materials, majlis + house built, falaj started, Khalfan housed, seal and bonds over the week, checklist items done) → sleep | week summary on day 7 only |
| 8 (8 Sep) | Wake: weekly checkpoint written (S9); salvage piles back (S12); falaj digging continues | — | — | — | week boundary; end of script |

**Failure branches the script also runs (autoplay only):**
- **Defeat branch:** on day 3 the party loses a field battle → **no Retry** → game over → "Wake at the start
  of the week" → day 1 morning, state as saved on day 1 (S10): the majlis is back in ruins with no plan
  placed, Khalfan not found.
- **Moon branch (P8 Option A):** debug start day 43, moon task undone, sleep to day 46 through the day loop →
  game over (moon text) → rewind to day 43.
- **Afternoon Well branch:** on day 2 afternoon the script tries the Well → refused with the morning-only text,
  nothing spent (C1).

### 5. Pacing targets

- **Sourced:** "Kayed can play from the title screen to the Chapter 1 full moon, about 2–3 hours, and wants to
  keep going" (`docs/MASTER_PLAN.md` §8.1). Each chapter has ≈15–20 free days; quiet stretches are skipped by
  montage (GDD §7b); chapter 1 holds 18 free days (`chapter_1.tres`). Layer 1 section A is sized for about five
  minutes of walking (`dungeon-building.md`, 200–500 walkable cells).
- **Derived targets** `[Proposal — Kayed to decide]` (F6): about **7–10 real minutes per played day** and
  **50–70 real minutes per fully played week**; a delve about 15–25 minutes; a town slot about 3–5 minutes
  (free planning acts take real time but no slots); a majlis evening about 2–4 minutes; each day summary under
  30 seconds to read, the week summary under 60 seconds.
  - Option A: adopt these as M14 tuning targets and time Kayed's playtest against them.
  - Option B: no targets until M41 (balance); M14 only records how long the week took.
- Morning-only delves make delve days long (morning + afternoon below) and town days short in summer (morning
  only). Watch in the playtest whether summer town days feel empty (P11).

### 6. Cultural care

The week shows daily life in Al-Nadra: the majlis over coffee and dates and its rebuilding, Ustad Juma the mason
and the falaj keeper at work, homes for neighbours (`.claude/skills/cultural-care`). Slots are named Morning /
Afternoon / Evening / Night only; no religious practice is a mechanic, a slot, a timer or a reward. Summary,
reminder and notice text uses the Gulf vocabulary the game already uses (majlis, falaj, al-bir, fereej),
transliterated, English only (GDD §7c). Townsfolk and workers are people with dignity, not labour units in the
text ("the mason starts on the majlis", not "worker assigned"). Any flavour line written for the summaries or
the reminder is checked with the cultural-care skill before it ships.

### 7. Required code changes (from the 2026-12-03 decisions)

These change built code; each needs a test first and an update to the owning document. M14 cannot pass its
acceptance criteria without C1–C4.

| # | Change | Where (today) | Owner doc | Test |
|---|---|---|---|---|
| C1 | **Delves start in the morning only.** `CalendarRules.ALLOWED[&"dungeon"]` from `[&"morning", &"afternoon"]` to `[&"morning"]`; afternoon refusal text `[Proposal]` "The Well is entered in the morning." `cost_of(&"dungeon")` keeps ending the trip at evening. | `scripts/logic/calendar_rules.gd` (line 19) and its tests | `design/gdd/calendar.md` (Slots and activities) | `can_do(&"dungeon")` refused in afternoon/evening/night with the new text; allowed in the morning |
| C2 | **No Retry after a field loss.** The defeat screen of a field battle shows no Retry; a loss goes to game over → rewind to the start of the week. `[Proposal — Kayed to decide]` Keep Retry only for dev test battles not launched from the field (`_from_field == false`). | `scripts/battle/battle_controller.gd` (Retry button, `_on_retry`) | `design/gdd/combat.md` | field defeat: no Retry button exists; game over shown; rewind lands on week start |
| C3 | **A rout gives full loot** (same loot table as a won battle) plus XP. | rout handling in combat / field code (`combat.md`: "No loot is given on a rout") | `design/gdd/combat.md` | a rout adds the enemy's loot to the bag (overflow to storeroom per full-bag rule) |
| C4 | **Night = day summary, then sleep; week summary on day 7.** Sleeping from the evening/night first shows the day summary (and on day 7 the week summary), then calls `Calendar.sleep`. | new: `scripts/main/day_loop.gd` | this document | summary shown before the day advances; week summary only when the day is the 7th of its week |
| C5 | **Construction progresses with time.** The construction system advances builders' work on each working slot that passes (not summer afternoons, not evenings), listening to `slot_changed` / `day_advanced`; it never moves time (S17). | town construction system (M10, being redesigned) | `design/gdd/town-district.md` | a house started in a summer morning gains no progress in the afternoon; finishes after the expected working slots |
| C6 | (No change) Evening town tasks stay allowed: `ALLOWED[&"town_outdoor"]` / `[&"town_indoor"]` keep `&"evening"`. | `scripts/logic/calendar_rules.gd` | `design/gdd/calendar.md` | existing test stays green |

---

## Formulas

Variables: `day` ≥ 1 (day 1 = 1 Sep); `W` = week number `week_of(day) = (day − 1) div 7 + 1` (`calendar.md`);
`moon_day` = 45 (chapter 1, confirmed DECISIONS 2026-12-03); slots per day = 4, of which 3 are working slots
(Morning, Afternoon, Evening).

**F1. Weekly slot budget** (sourced rules; the bound is arithmetic):

`2·D + T + M + R = 21`, with `D ≤ 7`, `M + T_eve + R_eve = 7`

- `D` = delves (always started in the morning, cost 2 slots: Morning + Afternoon, S2; DECISIONS 2026-12-03),
  range 0–7
- `T` = slot-costing town tasks (1 slot each, S3), of which `T_eve` in the evening (S4). Free planning acts
  (§2b) do not count.
- `M` = majlis evenings (1 slot, evening only, majlis rebuilt, S4), range 0–7
- `R` = slots rested or left idle, of which `R_eve` in the evening
- Summer constraint (S6): afternoon slots used for outdoor town work = 0, and every non-delve summer afternoon
  is indoor work or `R`.

Worked example (sample week, §4): `D = 4` (days 1, 3, 4, 6) → 8 slots; `T = 5` (helping on days 2, 5, 7
mornings + wish errands on days 3 and 6 evenings, so `T_eve = 2`); `M = 3` (days 4, 5, 7; the majlis is in
ruins on days 1–3); `R = 5` (summer afternoons of days 2, 5, 7 + evenings of days 1 and 2, so `R_eve = 2`).
`8 + 5 + 3 + 5 = 21` ✔, and `M + T_eve + R_eve = 3 + 2 + 2 = 7` ✔.

**F2. Days until the moon at the end of week W** (`calendar.md`): `days_left(W) = moon_day − 7·W`.
Week 1 → 45 − 7 = 38 days; week 6 → 3 days (HUD red ≤ 3); week 7 contains the moon (days 43–49).

**F3. Day's material gain** (day summary / haul summary) `[Proposal — Kayed to decide]`:

`gain[id] = (bag_end[id] + store_end[id]) − (bag_start[id] + store_start[id])`, shown only where `gain[id] ≠ 0`.

- `bag_*`, `store_*` from `Inventory` / `Storage` (`inventory-salvage.md`); counts 0–99 per stack, storeroom uncapped.
- Spent materials show as negative (materials put into site crates leave the bag/storeroom on the day they go in, S3; refunds from replacing show as
  positive), so the line reads as the day's net.
- Rout loot (S20) counts like any loot.
- Worked example (day 1): start 0 timber; salvage +5 timber, build safe-room door −2 → `gain = +3 old timber`.
  (Exact pile and door amounts are in `inventory-salvage.md` / `dungeon-building.md`; these numbers are illustrative.)

**F4. Seal strength change** (day summary): `Δseal = seal_end − seal_start`, where `seal` is the district
strength defined in `design/gdd/residents-seal.md`. The district view now shows words + numbers (DECISIONS
2026-12-03), so the summary shows both: e.g. 0.42 → 0.47 = "Seal: holding (+5%)" `[Proposal — Kayed to decide:
the words, owned by residents-seal.md]`.

**F5. Week totals** (P7, decided) `[Proposal — Kayed to decide: exact lines]`: `week_gain[id] = Σ_{d in week} gain_d[id]`;
`Δseal_week = seal(day 7 night) − seal(day 1 morning)`; `bonds_moved = {c : points_end[c] ≠ points_start[c]}`
(bonds only go up, so every entry is a rise); `built_week` = buildings finished this week;
`checklist_week` = checklist items completed this week.

**F6. Pacing derivation** `[Proposal — Kayed to decide]`:

`minutes_per_played_day = (T_ch1 − T_prologue) / F_ch1`

- `T_ch1` = 120–180 min (title → chapter 1 moon, MASTER_PLAN §8.1)
- `T_prologue` = unknown (M26); assume 0–20 min
- `F_ch1` = 18 free days (`chapter_1.tres`; GDD §7b ≈ 15–20)
- Range: (120 − 20)/18 ≈ 5.6 to 180/18 = 10 min per played day. Proposed target 7–10 min; a week of 7 played
  days ≈ 50–70 min. Note the full M14 week plays 7 days in a row; in the chapter many of the 45 days are
  montage (§7b), so a played week in M14 is denser than a typical chapter week.

**F7. Weekly material supply vs. demand** (tuning target for "a week feels full") `[Proposal — Kayed to decide]`:

`supply_week = salvage_week + n_pit_days · pit_chest + loot_week` ≥ `k · cost_typical_building`

- `salvage_week` = 9 old timber, 4 rope, 4 iron nails, 6 coral stone (`inventory-salvage.md` Balance)
- `pit_chest` = 2 timber, 1 nails, 1 coral per day the pit is visited (`dungeon-building.md`)
- `loot_week` now includes rout loot (S20)
- `cost_typical_building` = from `design/gdd/town-district.md` (M10)
- `k` = buildings a week should afford, proposed 2–3 (range 1–4). With builders now limiting how much gets
  built (F8), `k` above what the builders can finish in a week only stockpiles materials.
- Worked example: 2 pit visits → timber 9 + 4 = 13; if a home costs 4 timber + 2 coral (illustrative only),
  timber allows 3 homes and coral (6 + 2 = 8) allows 4 → `k = 3` ✔.

**F8. Builder capacity per week** (new; rules owned by `town-district.md`, numbers here illustrative)
`[Proposal — Kayed to decide]`:

`work_slots_week = Σ_{day} slots_worked(day)`, with `slots_worked = 2` (morning + afternoon) outside summer
and `1` (morning only) in summer (S6); evenings 0 (§2c).

`built_week ≈ (builders · work_slots_week + humaid_help) / work_needed(building)`

- `work_needed` = size in days × 2 working slots (small ~1 day = 2, house ~2 days = 4, big 3+ days = 6+;
  DECISIONS 2026-12-03 sizes; the "×2 slots per day" reading is a proposal for town-district.md to confirm)
- `humaid_help` = slots Humaid spends helping (each adds 1 work unit `[Proposal]`); helpers speed up only
  big buildings (S3)
- Worked example (week 1, summer, one mason): the mason has 7 summer mornings but nothing planned on day 1
  (the plan is placed that evening), so 6 working slots are used; Humaid helps 3 times (days 2, 5, 7) →
  9 work units = majlis (house-sized, 4: days 2–4) + the new house (4: days 5–7) + the falaj's first unit (day 7,
  with Hamdan). Outside summer the same week gives 12 mason slots + 3 = 15 units — summer roughly halves
  building speed.

---

## Edge Cases

- **Trying the Well in the afternoon, evening or night:** refused with the calendar's text (afternoon: the new
  morning-only text, C1); nothing spent. The reminder never lists the Well outside the morning.
- **Climbing out in the evening or at night:** cannot happen in normal play (the Well opens only in the
  morning and a trip never crosses a night); if it does, `return_from_dungeon` does not move the slot
  (`calendar.md`) and the loop shows the evening/night state it is in. The haul summary still shows.
- **Field defeat mid-week:** **no Retry** (C2) → game over → rewind to the week's checkpoint (S10). The day loop
  resets from `state_loaded`; any in-memory day snapshot is discarded (P6). Construction progress, plans placed,
  residents housed and bonds since the checkpoint are rolled back with the rest of `GameState`. The summaries
  never show the lost days.
- **Rout:** instant win, XP and full loot (S20); counts in the haul summary as a battle won by rout.
- **Missed moon while a summary is open:** the summary is a screen inside the day loop; `SceneRouter.force_to`
  (terminal) replaces it with game over (`calendar.md`). No summary is shown for day 46.
- **Moon task done:** the countdown line reads "The moon's task is done" (calendar HUD text) and the summary
  uses the same text.
- **Loading a safe-spot save mid-day:** the loop enters the state for the loaded slot (e.g. In the Well, or
  Afternoon in town). The day summary follows P6.
- **Loading the weekly checkpoint (day 1/8 morning):** Morning in town, reminder shown.
- **Plan placed but materials short:** the plan waits (S3); the day summary lists it as "waiting for materials:
  N timber". It starts on the next working slot after the materials are there.
- **More plans than builders:** plans wait their turn; order and assignment are town-district.md's rules. The
  summary lists waiting plans.
- **Building finishes while Humaid is in the Well:** no notice below; the haul summary is followed by a short
  "finished while you were away" notice, and the day summary lists it.
- **Majlis finishes during the day:** it is open that evening (`majlis-bonds.md`).
- **Evening with the majlis still in ruins:** the majlis is refused ("still in ruins"); the evening offers one
  town task or rest (S4; `majlis-bonds.md` N1).
- **Evening help on a site:** builders don't work evenings (§2c, proposal); helping alone is refused
  `[Proposal — Kayed to decide]` with "The builders have gone home." — or Humaid may work alone (Open Question N4).
- **Summer afternoon with nothing to do but rest:** see P11.
- **Bag full during a delve:** salvage leftovers stay behind; one-time rewards (including rout loot) go to the
  storeroom (S12). F3 counts bag + storeroom, so stored rewards are still shown as gains.
- **Second delve in the same week:** piles are empty (S12); only daily rooms (S13), chests not yet opened and
  enemy loot give materials. The haul summary may be small; this is intended pressure, not a bug.
- **Week turns while the party is in the Well:** cannot happen — a trip never crosses a night (S2).
- **Week summary when day 7 is not played through the day loop** (e.g. loading a save made on day 7 night):
  the week summary still shows before sleep on any day-7 night; with P6 Option B it shows "since you loaded"
  totals.
- **Sleeping without going home:** sleeping happens at Humaid's home safe spot (calendar "The Well in the real
  game"). `[Proposal — Kayed to decide]` whether the evening ends by walking home or by a "Go home and sleep"
  button. With "the town is the menu" (P1 decided), walking home is the default; a button may remain after the
  majlis.
- **Summer afternoon outdoor task chosen:** refused with "Too hot to work outside on a summer afternoon. Rest, or
  work indoors." (calendar text); no slot spent.
- **Nobody present in the majlis:** M13 lists who is present by rule; if the list is empty the evening offers
  one town task or rest. `[Proposal — Kayed to decide]` (see `design/gdd/majlis-bonds.md` Edge Cases).
- **Surge day inside the played week (e.g. a debug start at day 22):** chapter 1's surge day 23 is data only
  until M19; nothing happens and the summary shows no surge line (S11).
- **Autoplay in headless mode:** no screen waits for input; every summary, reminder and notice must accept a
  scripted "continue" so `tools/autoplay_week.gd` never stalls (M14 checklist). The autoplay walks by calling
  the same entry points the world interactions call.
- **Weekly checkpoint not eligible on day 8** (router mid-transition): `autosave()` returns `ERR_UNAVAILABLE`
  (`calendar.md`); `ensure_rewind_point` writes one on the next field arrival. The week summary must not claim
  the checkpoint was written unless `autosave()` returned OK.

---

## Dependencies

**This system uses (upstream):**

| System | Document | What the week needs from it |
|---|---|---|
| Calendar & time | `design/gdd/calendar.md` | slots, `can_do`/`spend`/`sleep`/`return_from_dungeon`, moon countdown (day 45), weekly checkpoint, rewind; **C1 morning-only Well** |
| Combat, encounters & party | `design/gdd/combat.md` | field battles, defeat → game over (**C2 no Retry**), **C3 rout loot**, `PartyVitals` rests, party of 3 |
| Dungeon exploration & building | `design/gdd/dungeon-building.md` | Well entry/climb out, safe spots, daily rooms, shelter → lost people home |
| Materials, inventory & salvage | `design/gdd/inventory-salvage.md` | bag + storeroom totals for F3, weekly salvage refill |
| Save & load | `design/gdd/save.md` | safe-spot saves, slot 0 checkpoint, schema/migration rule (P6) |
| Town district & construction (M10) | `design/gdd/town-district.md` | plans (free), builders and helpers, materials paid at start, build time by size, summer slowdown, half refund on replace, progress events and state (**C5**), the ruined majlis |
| Falaj routing (M11) | `design/gdd/falaj-routing.md` | drag-to-plan paths dug by Hamdan and helpers; watered yes/no |
| Residents, seal & checklist (M12) | `design/gdd/residents-seal.md` | residents (home + job), seal strength in words + numbers (F4), the district view and checklist |
| Majlis & basic bonds (M13) | `design/gdd/majlis-bonds.md` | evening majlis (once rebuilt), presence list, quiet evenings, bond word + number (F5) |
| Scene flow / input & pause | ADR-0001, ADR-0002, ADR-0004 | screen hand-offs, terminal game over, single time path |

**Systems that will use this (downstream):** Magic & Echo (M15: night drain shown in the day summary),
Party roster & XP (M18: roster choice before the Well, level-ups in the haul summary), Withering surges (M19:
surge lines in the summary; the cistern's water store), Crafting & gear (M20: indoor afternoon work), Economy
(M24: weekly stipend in the week summary), UI pass (M25: summary, reminder and notice layout), chapter content
(M26–M35: the day loop is the frame of every chapter; M26 fixes the prologue's moon line).

**Bidirectional back-references needed** (not edited by this draft; for the owners to add):
- `design/gdd/calendar.md` already lists "day loop and night summary (M14)" under Dependents. ✔ It must also
  record C1 (Well morning only) and the new refusal text.
- `design/gdd/combat.md`: record C2 (no Retry after a field loss) and C3 (rout gives full loot; its Open
  Question "Rout loot" is answered); the open item "Grit/HP between-battle recovery … M14/M18" should point to P9.
- `design/gdd/dungeon-building.md` already lists "One full week (M14)" under Dependents. ✔
- `design/gdd/inventory-salvage.md`, `design/gdd/save.md`: add "One full week (M14)" as a dependent (F3; P6).
- `design/gdd/town-district.md`: list "One full week (M14)" as a dependent for the summaries' construction lines
  and C5; confirm the work-slot reading in F8.
- The other sibling drafts (M11–M13): each should list "One full week (M14)" as a dependent.
- `design/gdd/systems-index.md` row 14: set Design Doc to `design/gdd/one-week.md` once approved.

---

## Tuning Knobs

All values are `[Proposal — Kayed to decide]` unless a source is cited. Proposed home: `data/balance/week.tres`
(new resource; no `GameState` key, so no schema bump).

| Knob | Proposed value | Safe range | Affects | Source / rationale |
|---|---|---|---|---|
| Played days in the M14 slice | 7 | 7 (fixed by M14) | length of the playtest | M14 Goal |
| Real minutes per played day (target) | 7–10 | 5–12 | pacing; whether a week drags | F6, MASTER_PLAN §8.1 |
| Real minutes per week (target) | 50–70 | 35–85 | session length | F6 |
| Buildings a week's materials afford (`k`) | 2–3 | 1–4 | "a week feels full"; building vs. delving balance | F7 |
| Options reminder: shown for | 4 s, then a faint corner hint | 2–8 s; hint on/off | how much the town-as-menu guides vs. clutters | §2a |
| Day summary auto-dismiss | off (button) | off / 3–10 s | friction at night | proposal |
| Day summary lines shown | gains, construction, seal change, bonds moved, moon countdown | − bonds / − construction | information load | M14 checklist; §2 |
| Week summary on the 7th night | **on (decided)** | on (fixed by Kayed 2026-12-03) | sense of a week completed | DECISIONS 2026-12-03 |
| Week summary lines shown | per P7 | fewer / more | information load on day 7 | P7, F5 |
| Debug start days | 1 (and 43 if P8 Option B) | any day ≥ 1 | playtest of the deadline | P8 |
| Debug start: majlis rebuilt | off for the week-1 playtest | on / off | lets later tests skip the rebuild | `majlis-bonds.md` R2.6 |
| Autoplay scripts | normal week, defeat branch, moon branch, afternoon-Well branch | — | smoke coverage | §4 |
| Well opening slots | morning only | **fixed by Kayed 2026-12-03** | delve length; day shape | DECISIONS 2026-12-03 |
| Builder working slots per day | 2 (morning + afternoon); 1 in summer; 0 in the evening | evenings 0–1 | building speed; summer slowdown | F8; DECISIONS 2026-12-03; owned by `town-district.md` |
| Salvage yield per week | 9 timber, 4 rope, 4 nails, 6 coral | — (owned by M09) | supply side of F7 | `inventory-salvage.md` |
| Pit chest per day | 2 timber, 1 nails, 1 coral | — (owned by M08) | supply side of F7 | `dungeon-building.md` |
| Building costs, sizes, build times | owned by M10 | — | demand side of F7; F8 | `town-district.md` |

Knobs owned by other systems are listed for the M14 tuning pass but changed only in their own documents.

---

## Acceptance Criteria

Each is testable by an integration test (GUT, `tests/integration/` or the project's existing test folders), the
headless autoplay, or a scripted playtest step. Criteria that depend on a proposal name it.

**Sourced (M14 milestone):**
- **AC1 — Seven days without debug tools.** From "New game (debug)", a tester plays days 1–7 to the morning of
  day 8 using only in-game actions, walking to things in town (no menu on waking). Pass = day 8 morning reached
  with no console, debug key or test scene used. (Scripted playtest, Kayed.)
- **AC2 — Headless autoplay runs clean.** `tools/autoplay_week.gd` plays the §4 script headless and exits 0 with
  no errors or warnings in the log, ending on day 8 morning, week 2. (Run by `tools/check.sh`.)
- **AC3 — `bash tools/check.sh` green**, with screenshots of the town with the options reminder, the haul summary,
  the ruined and the rebuilt majlis, a day summary and the week summary retained in `production/qa/evidence/`.

**Integration rules (sourced from built systems and the 2026-12-03 decisions):**
- **AC4 — Delves start in the morning only.** Going down in the morning and climbing out lands on the evening of
  the same day; HP/Grit full, short rests reset (S2, S7). Trying the Well in the afternoon is refused with the
  morning-only text and spends nothing (C1). Integration test.
- **AC5 — Town task costs one slot; plans are free.** Placing a plan, filling its site crate and giving the word leave the slot
  unchanged; helping on a site spends exactly 1 slot; a summer-afternoon outdoor task is refused with the
  calendar's text and spends nothing (S3, S6, §2b). Integration test.
- **AC6 — Evening = majlis or one town task.** In the evening, after one town task the majlis is refused for the
  day; after a sitting, a town task is refused (both move evening → night). The majlis is refused while in ruins
  (S4; `majlis-bonds.md`). Integration test.
- **AC7 — Night order.** Choosing to sleep shows the day summary before the day advances; the next morning
  follows; enemies respawn; daily rooms reset (S5, S7, S13, C4). Integration test.
- **AC8 — Week summary only on day 7.** Sleeping on days 1–6 shows only the day summary; on day 7 the week
  summary follows it; on day 8 the slot-0 checkpoint exists and salvage piles are available again (S9, S12, P7).
  Integration test.
- **AC9 — Defeat rewinds the week, no Retry.** A field defeat on day 3 shows no Retry button; game over → rewind →
  day 1 morning with day-1 state (majlis in ruins, no plans) (S10, C2). Autoplay defeat branch.
- **AC10 — Moon deadline through the day loop.** Starting day 43 with the task undone, sleeping to day 46 shows the
  moon game over; rewind returns to day 43 (S10, S11; P8). The moon day in `chapter_1.tres` is 45. Autoplay moon
  branch.
- **AC11 — Lost person comes home.** Sheltering Khalfan and climbing out makes him "home" and available to the
  resident system; housing him and giving him a job is a free act (S14, §2b). Integration test.
- **AC12 — Day summary content.** After a day where the test adds 3 timber, advances a building by one working
  slot and raises seal strength, the summary shows "+3 old timber", the building's progress, a positive seal change
  (word + number) and the correct moon countdown (F2–F4, F8). Integration test.
- **AC13 — Haul summary** appears on every return from the Well and lists the delve's material gain including
  rout loot (F3, S20, C3). Integration test.
- **AC14 — Single time path.** During the autoplay no code outside `Calendar` writes `GameState.data["calendar"]`;
  construction progress only listens to time signals (S17, C5). Spy test.
- **AC15 — Save round trip mid-week.** Saving at Humaid's home on day 4 evening and loading puts the loop in the
  evening state with the same day, slot, bag, plans, construction progress, water, residents and bonds.
  Integration test (P6 decides the summary part).
- **AC16 — Builders work without Humaid, and summer is slower.** With a house plan started on a summer morning and
  Humaid in the Well, the house gains the morning's work and none in the afternoon or evening; the same plan
  outside summer gains morning and afternoon (S6, §2c, F8). Integration test.
- **AC17 — Options reminder.** On entering each town slot the reminder lists exactly the options
  `Calendar.can_do` allows (no Well in the afternoon; no outdoor work on summer afternoons; majlis only when
  rebuilt and in the evening) (§2a). Integration test.

**Playtest questions (M14 "How Kayed tests this", not pass/fail):** did Kayed want to keep going; what felt like a
chore; did the town work as the menu without getting lost; did summer town afternoons feel empty (P11); did
waiting days for buildings feel good or slow; how long the week took in real minutes (compare with F6).

---

## Open Questions

All are `[Proposal — Kayed to decide]` items from the sections above. Answered items keep their original wording,
with the answer added.

1. **P1 Morning choice:** a menu on waking (A) or the town itself as the menu with a prompt (B)?
   **ANSWERED (Kayed, 2026-12-03): B — the town is the menu**, with a small reminder of the options (§2a).
2. **P2 Rest:** pass one slot (A) or sleep the day away with a confirm (B)? *(Still open; more important now,
   see P11.)*
3. **P3 Evening work:** majlis or one town task (A, current code) vs majlis only (B, GDD wording)?
   **ANSWERED (Kayed, 2026-12-03): A — evening = majlis or one town task.**
4. **P4 Indoor vs outdoor:** which town tasks count as indoor for summer afternoons (A: resident assignment indoor;
   B: all outdoor until M20)? *(Still open; reframed now that planning and assigning are free acts, see P4.)*
5. **P5 Afternoon delves:** keep the afternoon start (A) or Well opens only in the morning (B)?
   **ANSWERED (Kayed, 2026-12-03): B — delves start in the morning only.** Required code change C1.
6. **P6 Day snapshot:** persist a `day_start` snapshot (A, schema bump + migration) or keep it in memory (B)?
   *(Still open; the week summary now needs a `week_start` snapshot too.)*
7. **P7 Week summary** on the 7th night: yes (A) or no (B)?
   **ANSWERED (Kayed, 2026-12-03): A — night = day summary, then sleep; a week summary on day 7.** Exact
   contents still a proposal (P7, F5).
8. **P8 Moon in the slice:** prove it by autoplay + debug start (A) or also offer a week-7 start for the playtest (B)?
   *(Still open. The moon stays on day 45, confirmed 2026-12-03.)*
9. **P9 Grit/HP between battles:** the 2026-12-01 rests decision is M14's answer (A), or add a new recovery (B)?
   *(Still open.)*
10. **Haul summary contents:** materials, people home, battles won, structures built — all, or fewer?
    *(Still open; rout loot now included in materials.)*
11. **F4 Seal display:** show the number in the night summary, or only a word, given M12 hides the panel?
    **ANSWERED (Kayed, 2026-12-03, district view decision): words + numbers.** The words themselves belong to
    `residents-seal.md`.
12. **Pacing (F6):** adopt 7–10 min/day, 50–70 min/week as targets (A), or only record times until M41 (B)?
    *(Still open.)*
13. **Supply target (F7):** should one week's materials afford 2–3 buildings? *(Still open; now bounded by
    builder capacity, F8.)*
14. **Empty majlis:** what the evening offers if nobody is present (coordinate with `design/gdd/majlis-bonds.md`).
    **PARTLY ANSWERED (Kayed, 2026-12-03): the evening is the majlis or one town task**, so an empty or ruined
    majlis still leaves one town task (or rest). The empty-list text is `majlis-bonds.md`'s.
15. **Going to sleep:** walk home after the majlis, or a "Go home and sleep" button?
    *(Still open; "the town is the menu" points to walking home, with an optional button.)*

**New questions raised by the 2026-12-03 decisions:**

- **N1. Which town acts cost a slot** (§2b). **Answered for organising (Kayed 2026-12-03 "Humaid on site"):**
  planning, filling crates and giving the word cost no slot; helping costs one. Still `[Proposal]` for the rest. Recommended: plans, assigning
  builders/helpers, housing and jobs, falaj path plans and replacing are free acts; only Humaid helping on a site,
  crafting and timed wish errands cost a slot. Alternative: assigning workers also costs a slot.
- **N2. The options reminder** (§2a). `[Proposal — Kayed to decide]` A one-line reminder for ~4 s that then
  stays as a faint corner hint, plus small markers on usable places — accept, or prefer a hint only on demand
  (a key/button)?
- **N3. Summer afternoons after a town morning** (P11). `[Proposal — Kayed to decide]` A: free acts, indoor
  tasks, "Rest until evening". B: offer to skip to the evening when only rest is possible.
- **N4. Evening help on a building** (§2c, Edge Cases). `[Proposal — Kayed to decide]` A (recommended):
  builders don't work evenings and Humaid can't help alone ("The builders have gone home."); the evening town
  task is a wish errand, crafting or an indoor task. B: Humaid may work alone on a site in the evening for 1 work
  unit.
- **N5. Builder work units** (F8). `[Proposal — Kayed to decide; owned by town-district.md]` Is "house ~2 days"
  counted in working slots (2 per normal day, 1 per summer day — summer halves speed) or in calendar days
  (summer only adds a fixed delay)? The sample week assumes working slots.
- **N6. Retry in dev test battles** (C2). `[Proposal — Kayed to decide]` Remove Retry only after field battles
  (keep it in the dev test-battle scene), or remove it everywhere?
- **N7. Morning-only refusal text** (C1). `[Proposal — Kayed to decide]` "The Well is entered in the morning."
  — accept or reword.
- **N8. "Finished while you were away" notice** (Edge Cases). `[Proposal — Kayed to decide]` Show a short notice
  after the haul summary when buildings finished during a delve, or leave it to the day summary only?

---

## Version History

| Date | Author | Changes |
|------|--------|---------|
| 2026-12-03 | Claude (draft for Kayed) | First draft for M14; awaiting Kayed's decisions on the open questions |
| 2026-12-03 | Claude (draft for Kayed) | Revised with Kayed's 2026-12-03 decisions: town as the menu, morning-only delves, evening = majlis or one town task, day summary then sleep + week summary on day 7, construction over days with workers and summer slowdown, no Retry after a field loss, rout gives full loot, moon day 45 confirmed; required code changes C1–C6; sample week rewritten; new open questions N1–N8 |
