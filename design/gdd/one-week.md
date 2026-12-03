# One Full Week (Integration) — Design Document

---
**Status**: Draft — needs Kayed's approval
**Milestone**: M14 (`docs/milestones/M14_one_week.md`)
**Author**: Claude (lead developer) for Kayed (creative director)
**Date**: 2026-12-03
**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override everything older):
- `docs/design/GDD.md` §1.1 (Grit between battles → M14/M18), §4 (majlis, study evenings), §5 Calendar & time,
  §7 (salvage, stipend), §7b (calendar density, free days), §8 Core loop, §9
- `docs/design/DECISIONS.md` (2026-12-01 rests, save only at safe spots, Grit carries; 2026-12-02 calendar,
  same-evening return, enemy respawn, lost battles rewind, inventory, salvage refill, full bag, built rooms)
- `docs/MASTER_PLAN.md` §3 Core loop, §4 Systems table, §8.1 MVP success test, §11 M10–M14
- `docs/milestones/M14_one_week.md` (goal, checklist, acceptance, how Kayed tests); M10–M13 milestone files
- Built systems: `design/gdd/calendar.md`, `design/gdd/combat.md`, `design/gdd/dungeon-building.md`,
  `design/gdd/inventory-salvage.md`, `design/gdd/save.md`, `design/gdd/systems-index.md` (#14)
- Siblings drafted in parallel (referenced, not redefined): `design/gdd/town-district.md` (M10),
  `design/gdd/falaj-routing.md` (M11), `design/gdd/residents-seal.md` (M12), `design/gdd/majlis-bonds.md` (M13)
---

> **How to read this draft.** Lines without a tag restate a source and cite it. Anything the sources
> do not say is marked **`[Proposal — Kayed to decide]`** with one or two options and is repeated under
> Open Questions. This document owns only the *glue*: the day loop, the screens that frame a day, and
> the week as a playable unit. Every system's own rules stay in its own document.

---

## Summary

One full week joins every core-loop system built in M07–M13 into seven playable in-game days: wake up,
choose the Well or town work, salvage, build, route water, house residents, sit in the majlis, sleep, and
see what the day changed, under the moon's countdown (`docs/milestones/M14_one_week.md` Goal). It exists to
answer Kayed's playtest question: *did you want to keep going, and what felt like a chore?*

> **Quick reference** — Layer: `Feature (integration)` · Priority: `MVP` · Key deps: Calendar, Combat,
> Dungeon building, Inventory & salvage, Save, Town district, Falaj routing, Residents & seal, Majlis & bonds

---

## Overview

The core loop in one line is "each day, choose: go deeper (moon), build (surge), or bond (evening)"
(`docs/MASTER_PLAN.md` §3; GDD §8). Until M14 each leg exists on its own: the calendar clock (M07), the
Well (M06, M08, M09), the town district, falaj and residents (M10–M12) and the majlis (M13). M14 builds the
**day loop** that strings them together (`scripts/main/day_loop.gd`, `scenes/main/game_root.tscn`):
a **morning choice** (Well / town work / rest), a **haul summary** when the party climbs out of the Well, the
**evening majlis**, and a **night summary** (day's gains, seal strength change, moon countdown)
(M14 checklist). It also adds a **headless 7-day autoplay** smoke test (`tools/autoplay_week.gd`) and a pass
that tunes the slice's numbers "so a week feels full". The week is the unit of play because the calendar's
rewind point, the salvage refill and (later) the stipend are all weekly (`design/gdd/calendar.md` rules 3, 11;
`docs/milestones/M24_economy.md`).

---

## Player Fantasy

`[Proposal — Kayed to decide]` (the sources give the feeling of the whole game, not of one week; this
paragraph applies them to a week). A week in Al-Nadra should feel like a small, complete life: a morning
deep under the town with the hammer, coming up at dusk with a full bag and a neighbour you found below;
a morning of laying falaj channels and watching water reach a house that was dry; an evening over coffee
and dates in the majlis listening to Mahra or Umm Saif. "Warm lantern-lit evenings in the majlis; a
creeping dread at the bottom of the Well; the satisfaction of water flowing back to people who need it"
(`docs/MASTER_PLAN.md` §1). Each night the player sees the day add up — materials gained, the seal a
little stronger, the moon a little fuller — and the slots feel like a budget worth spending well, never a
chore list (calendar Player Fantasy; M14 "what felt like a chore?").

---

## Detailed Rules

### 1. Rules already set by the sources (restated, not redefined)

| # | Rule | Source |
|---|---|---|
| S1 | A day has Morning, Afternoon, Evening, then Night. | GDD §5; `calendar.md` rule 1 |
| S2 | A dungeon trip = Morning + Afternoon. Climbing out (or "Go back to town" at a safe spot) is a long rest and lands on the **evening of the same day**. | GDD §5; DECISIONS 2026-12-02 (Kayed confirmed); `calendar.md` rule 8 |
| S3 | Town work (building, crafting, requests) costs 1 slot each. | GDD §5; `calendar.md` slot table; M10 "building uses 1 slot" |
| S4 | Evening = majlis and relationships; the majlis takes the `social` activity (evening only, 1 slot). | GDD §4, §5; `calendar.md` slot table; M13 |
| S5 | Night = rest. Sleeping goes to the next morning. (Echo drain / Obaid recovery at night are M15, not M14.) | GDD §5; `calendar.md` |
| S6 | Summer (May–Sep): afternoons are too hot for outdoor work — rest or indoor work only. Week 1 (1–7 Sep) is summer. | GDD §5; DECISIONS 2026-12-02; `calendar.md` rule 4 |
| S7 | Long rest: HP and Grit full, short rests reset; beaten field enemies come back. Short rest: 3 per delve at a safe spot, +50% max HP and Grit. HP and Grit carry between fights. | DECISIONS 2026-12-01, 2026-12-02 |
| S8 | Saving only at safe spots (dungeon water jars / safe rooms; in town, Humaid's home). Pause menu cannot save. | DECISIONS 2026-12-01 |
| S9 | Weekly checkpoint (save slot 0) is written when a new day is a week start (days 1, 8, 15 …). | `calendar.md` rule 3, Weekly checkpoint |
| S10 | Missed moon = game over → rewind to the start of the current week. Lost battles also rewind to the week's start. | GDD §5; DECISIONS 2026-12-02; `calendar.md` rules 6–7 |
| S11 | Chapter 1's moon is day 45 (15 Oct). Chapter 1's surge day (23) is data only until M19. | `calendar.md` Tuning Knobs |
| S12 | Salvage piles refill when the calendar week number increases; leftovers that do not fit stay behind. One-time rewards overflow to the storeroom. | DECISIONS 2026-12-02; `inventory-salvage.md` R3–R4 |
| S13 | Daily rooms: the pit chest refills and the coffee house restores Grit once per calendar day. | `dungeon-building.md` (daily use) |
| S14 | Lost people in a shelter come home with Humaid when he goes back to town; at home they become residents (M12). | `dungeon-building.md` R7; `residents-seal.md` |
| S15 | Building a plot pays materials and uses 1 slot (M10); water reaches plots through the falaj (M11); residents + water give seal strength and blueprint alignment (M12); evening majlis conversations change bond points (M13). Their rules live in the sibling documents. | M10–M13; sibling GDDs |
| S16 | A human can play 7 days without debug tools; headless autoplay of 7 days runs clean; `check.sh` green. | M14 Acceptance criteria |
| S17 | Every time change goes through `Calendar._move_to` (single time path). The day loop never sets the day or slot itself. | ADR-0004; `calendar.md` |
| S18 | Systems talk through `GameState` (data) and `EventBus` (signals), never by reaching into each other's nodes. | `docs/MASTER_PLAN.md` §4 |
| S19 | Any new `GameState` key ⇒ bump `SaveMigrations.CURRENT` (now 10), add a migration + validation + test. | CLAUDE.md; `save.md` |

### 2. The day loop (states)

The day loop is a state machine that **follows** the calendar (it listens to `EventBus.slot_changed`,
`day_advanced`, `state_loaded`) and offers the right screen for the current slot. It never moves time itself
(S17); every choice calls an existing entry point (`Calendar.spend`, `Calendar.sleep`, the Well's
`return_from_dungeon`).

| State | Entered when | What the player can do | Leaves to |
|---|---|---|---|
| **Morning choice** | Morning slot starts in town (after waking) | Choose **Down the Well**, **Town work**, or **Rest** (M14 checklist) | Well / Town work / Rest |
| **Afternoon choice** | Afternoon slot starts in town (not in the Well) | Same options; in summer, outdoor town work is refused with the calendar's text (S6) | Well / Town work / Rest |
| **In the Well** | Party goes down the Well (morning or afternoon) | Explore, fight, salvage, build, shelter lost people, short rests (built systems) | Haul summary (on climb out / "Go back to town") |
| **Haul summary** | Return from the Well (S2) | Read what the delve brought home; one button to continue | Evening |
| **Town work** | A town task is chosen | Build on a plot, lay falaj, assign residents (sibling systems); each finished task spends 1 slot (S3) | Next slot's choice |
| **Evening** | Evening slot starts | **Majlis** (M13), or other evening options (see P3) | Night |
| **Night summary** | Player sleeps (at home) | Read the day's results; continue | Next morning (Morning choice) |
| **Game over** | Missed moon or field defeat (S10) | Existing game-over scene (`calendar.md`) | Rewind to week start / menu |

- Down the Well uses the existing courtyard Well interaction and `Calendar.can_do(&"dungeon")` (calendar,
  "The Well in the real game"). The morning choice's "Down the Well" walks Humaid to it or starts the same
  action `[Proposal — Kayed to decide]` (see P1).
- **Night summary contents (M14 checklist):** the day's gains, the seal strength change, the moon
  countdown. Formulas in §Formulas F3–F5.
- **Haul summary contents:** `[Proposal — Kayed to decide]` — materials gained (bag + storeroom, F3),
  people brought home (S14), battles won, structures built below. The checklist only says "a haul summary".

### 3. Integration proposals (the sources are silent or ambiguous)

**P1. Morning choice: menu or walk.** `[Proposal — Kayed to decide]`
- Option A: a small menu on waking (Well / Town work / Rest) that sends Humaid to the right place; the
  world stays walkable.
- Option B: no blocking menu; a one-line prompt ("Morning. The Well, the district, or rest?") and the player
  walks to the Well, a plot or home. The "menu" is the town itself.

**P2. What "Rest" in the morning/afternoon choice does.** `[Proposal — Kayed to decide]` Today `Calendar.sleep`
from any slot skips the rest of the day (calendar Open Question).
- Option A: **Rest = pass one slot** at home (no work, no long rest). Sleeping to the next morning only from
  the evening or night.
- Option B: Rest = sleep until tomorrow (current code), with a confirm ("Sleep the day away?").

**P3. Town work in the evening.** GDD §5 says "Evening = majlis and relationships"; `CalendarRules` lets
`town_outdoor` / `town_indoor` start in the evening. `[Proposal — Kayed to decide]`
- Option A: the evening offers majlis **or** one town task (current code), so bonding stays a choice with a cost.
- Option B: evenings are majlis only (or rest), matching the GDD wording; change `CalendarRules.ALLOWED`.

**P4. Which town tasks are indoor.** Week 1 is summer (S6), so afternoon work must be indoor. M10–M12 do not
say whether building, falaj laying or assigning residents are outdoor. `[Proposal — Kayed to decide]`
- Option A: building and falaj = `town_outdoor`; assigning residents / reading the district panel =
  `town_indoor` (and free, 0 slots, if it is only a menu). Summer afternoons then mean: the Well, rest, or
  indoor tasks.
- Option B: everything in town is outdoor in M14; summer afternoons are for the Well or rest until crafting
  (M20) adds real indoor work.

**P5. Afternoon-only delves.** The checklist says "Dungeon trip consumes Morning+Afternoon"; the calendar
lets a trip start in the afternoon and still end at evening (costing one slot). `[Proposal — Kayed to decide]`
- Option A: keep afternoon starts (a short delve after a town morning — useful in summer when the afternoon
  is closed for outdoor work).
- Option B: the Well opens only in the morning, so a trip always costs both slots.

**P6. Night summary across save/load.** The day's gains need a snapshot of the morning. Saves happen only at
safe spots (S8), so a load can land mid-day. `[Proposal — Kayed to decide]`
- Option A: store a small `day_start` snapshot in `GameState` (bag + storeroom totals, seal strength, bond
  points) taken at each morning — needs schema v11, a migration, validation and a test (S19).
- Option B: keep the snapshot in memory only; after a load the summary shows gains since the load, labelled
  "since you woke" vs "since you loaded".

**P7. Week summary.** `[Proposal — Kayed to decide]` On the 7th night (the night before a week start) the
night summary adds a week block: materials gathered this week, buildings finished, seal change over the
week, bonds that moved, and "The week's memory is kept" when the checkpoint is written on day 8 (S9).
- Option A: yes, a week block on the 7th night.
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

**P10. Days with no choice left.** If the morning choice is refused everywhere (night, missed moon) the loop
shows only the calendar's refusal text and "Sleep". (Restates `Calendar.can_do`; not a new rule.)

### 4. Sample week — the playtest script (week 1, 1–7 September, summer)

Party: Humaid + 2 of Mahra / Kayed / George (`dungeon-building.md` R10). Majlis characters: Mahra and Umm
Saif (M13 test conversations). Slots marked ☀ are summer afternoons: outdoor work refused (S6). This is a
**script for the autoplay and for a guided playtest**, not a rule; Kayed is free to play the week his own way
(M14 "How Kayed tests this", step 1). Town task details depend on the sibling documents.

| Day | Morning | Afternoon | Evening | Night | What it proves |
|---|---|---|---|---|---|
| 1 (1 Sep) | Down the Well: section A, take salvage piles, meet Khalfan (no shelter yet) | (in the Well) build a safe-room door + a short rest; climb out | Haul summary → majlis: Mahra | Sleep at home → night summary | S2 same-evening return; haul; first summary; day-1 checkpoint already exists (S9) |
| 2 | Town work: build on a plot (M10) | ☀ refused outdoor → indoor task or rest (P2, P4) | Majlis: Umm Saif | Sleep → summary | 1-slot cost (S3); summer rule (S6) |
| 3 | Town work: lay falaj to the new building (M11) | ☀ Down the Well (afternoon delve, P5): pit chest + coffee (daily, S13) | Haul summary → majlis: Mahra | Sleep → summary (seal change shown) | water → seal (M11/M12); daily rooms reset by day |
| 4 | Down the Well: build a shelter; Khalfan moves in; salvage piles empty (taken this week, S12) | (in the Well) climb out | Khalfan comes home (S14) → assign him a home (P3 evening task) or majlis | Sleep → summary | lost people → resident; weekly refill not yet due |
| 5 | Town work: build / rework a plot (refund, M10) | ☀ indoor task or rest | Majlis: Umm Saif | Sleep → summary | replace on a plot; bonds over days |
| 6 | Town work: extend the falaj; follow or ignore the blueprint overlay (M12) | ☀ Down the Well: fight respawned enemies (S7) | Haul summary → majlis: Mahra | Sleep → summary | respawn after long rest; alignment tracked |
| 7 | Town work | ☀ rest | Majlis: Umm Saif | Sleep → **week summary** (P7) | 7 nights; summary every night |
| 8 (8 Sep) | Wake: weekly checkpoint written (S9); salvage piles back (S12) | — | — | — | week boundary; end of script |

**Failure branches the script also runs (autoplay only):**
- **Defeat branch:** on day 3 the party loses a field battle → game over → "Wake at the start of the week"
  → day 1 morning, state as saved on day 1 (S10).
- **Moon branch (P8 Option A):** debug start day 43, moon task undone, sleep to day 46 through the day loop →
  game over (moon text) → rewind to day 43.

### 5. Pacing targets

- **Sourced:** "Kayed can play from the title screen to the Chapter 1 full moon, about 2–3 hours, and wants to
  keep going" (`docs/MASTER_PLAN.md` §8.1). Each chapter has ≈15–20 free days; quiet stretches are skipped by
  montage (GDD §7b); chapter 1 holds 18 free days (`chapter_1.tres`). Layer 1 section A is sized for about five
  minutes of walking (`dungeon-building.md`, 200–500 walkable cells).
- **Derived targets** `[Proposal — Kayed to decide]` (F6): about **7–10 real minutes per played day** and
  **50–70 real minutes per fully played week**; a delve about 15–25 minutes; a town slot about 3–5 minutes; a
  majlis evening about 2–4 minutes; each summary under 30 seconds to read.
  - Option A: adopt these as M14 tuning targets and time Kayed's playtest against them.
  - Option B: no targets until M41 (balance); M14 only records how long the week took.

### 6. Cultural care

The week shows daily life in Al-Nadra: the majlis over coffee and dates, falaj work, homes for neighbours
(`.claude/skills/cultural-care`). Slots are named Morning / Afternoon / Evening / Night only; no religious
practice is a mechanic, a slot, a timer or a reward. Summary and menu text uses the Gulf vocabulary the game
already uses (majlis, falaj, al-bir), transliterated, English only (GDD §7c). Any flavour line written for the
summaries is checked with the cultural-care skill before it ships.

---

## Formulas

Variables: `day` ≥ 1 (day 1 = 1 Sep); `W` = week number `week_of(day) = (day − 1) div 7 + 1` (`calendar.md`);
`moon_day` = 45 (chapter 1); slots per day = 4, of which 3 are working slots (Morning, Afternoon, Evening).

**F1. Weekly slot budget** (sourced rules; the bound is arithmetic):

`2·D_m + 1·D_a + T + M ≤ 21`, with `M ≤ 7`, `M + T_eve ≤ 7`

- `D_m` = delves started in the morning (cost 2 slots: Morning + Afternoon, S2), range 0–7
- `D_a` = delves started in the afternoon (cost 1 slot, only if P5 Option A), range 0–7, `D_m + D_a ≤ 7`
- `T` = town tasks (1 slot each, S3), of which `T_eve` in the evening (only if P3 Option A)
- `M` = majlis evenings (1 slot, evening only, S4), range 0–7
- Summer constraint (S6): afternoon slots used for outdoor town work = 0.

Worked example (sample week, §4): `D_m = 2` (days 1, 4) → 4 slots; `D_a = 2` (days 3, 6) → 2 slots;
`T = 6` (5 mornings + 1 evening on day 4, so `T_eve = 1`); `M = 6`; the 3 remaining summer afternoons
(days 2, 5, 7) are rest or indoor. `4 + 2 + 6 + 6 + 3 = 21` ✔, and `M + T_eve = 7 ≤ 7` ✔.

**F2. Days until the moon at the end of week W** (`calendar.md`): `days_left(W) = moon_day − 7·W`.
Week 1 → 45 − 7 = 38 days; week 6 → 3 days (HUD red ≤ 3); week 7 contains the moon (days 43–49).

**F3. Day's material gain** (night summary / haul summary) `[Proposal — Kayed to decide]`:

`gain[id] = (bag_end[id] + store_end[id]) − (bag_start[id] + store_start[id])`, shown only where `gain[id] ≠ 0`.

- `bag_*`, `store_*` from `Inventory` / `Storage` (`inventory-salvage.md`); counts 0–99 per stack, storeroom uncapped.
- Spent materials show as negative (building costs), so the line reads as the day's net.
- Worked example (day 1): start 0 timber; salvage +5 timber, build safe-room door −2 → `gain = +3 old timber`.
  (Exact pile and door amounts are in `inventory-salvage.md` / `dungeon-building.md`; these numbers are illustrative.)

**F4. Seal strength change** (night summary): `Δseal = seal_end − seal_start`, where `seal` is the district
strength defined in `design/gdd/residents-seal.md` (M12: water coverage gate × wellbeing, 0–1). Shown as a
signed percentage, e.g. 0.42 → 0.47 = "+5%". `[Proposal — Kayed to decide]` whether the number is shown or only a
word ("stronger / weaker / unchanged"), since M12 hides the panel from the player (debug-visible only).

**F5. Week totals** (P7) `[Proposal — Kayed to decide]`: `week_gain[id] = Σ_{d in week} gain_d[id]`;
`Δseal_week = seal(day 7 night) − seal(day 1 morning)`; `bonds_moved = {c : points_end[c] ≠ points_start[c]}`.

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
- `cost_typical_building` = from `design/gdd/town-district.md` (M10)
- `k` = buildings a week should afford, proposed 2–3 (range 1–4)
- Worked example: 2 pit visits → timber 9 + 4 = 13; if a home costs 4 timber + 2 coral (illustrative only),
  timber allows 3 homes and coral (6 + 2 = 8) allows 4 → `k = 3` ✔.

---

## Edge Cases

- **Climbing out in the evening or at night:** cannot happen in normal play (the Well is closed then); if it
  does, `return_from_dungeon` does not move the slot (`calendar.md`) and the loop shows the evening/night state it
  is in. The haul summary still shows.
- **Field defeat mid-week:** game over → rewind to the week's checkpoint (S10). The day loop resets from
  `state_loaded`; any in-memory day snapshot is discarded (P6). The night summary never shows the lost days.
- **Missed moon while a summary is open:** the summary is a screen inside the day loop; `SceneRouter.force_to`
  (terminal) replaces it with game over (`calendar.md`). No summary is shown for day 46.
- **Moon task done:** the countdown line reads "The moon's task is done" (calendar HUD text) and the summary
  uses the same text.
- **Loading a safe-spot save mid-day:** the loop enters the state for the loaded slot (e.g. In the Well, or
  Afternoon choice). The night summary follows P6.
- **Loading the weekly checkpoint (day 1/8 morning):** Morning choice.
- **Bag full during a delve:** salvage leftovers stay behind; one-time rewards go to the storeroom (S12). F3 counts
  bag + storeroom, so stored rewards are still shown as gains.
- **Second delve in the same week:** piles are empty (S12); only daily rooms (S13), chests not yet opened and
  enemy loot give materials. The haul summary may be small; this is intended pressure, not a bug.
- **Week turns while the party is in the Well:** cannot happen — a trip never crosses a night (S2).
- **Sleeping without going home:** sleeping happens at Humaid's home safe spot (calendar "The Well in the real
  game"). `[Proposal — Kayed to decide]` whether the evening majlis ends by walking home or by a "Go home and sleep"
  button (part of P1).
- **Summer afternoon outdoor task chosen:** refused with "Too hot to work outside on a summer afternoon. Rest, or
  work indoors." (calendar text); no slot spent.
- **Nobody present in the majlis:** M13 lists who is present by rule; if the list is empty the evening offers
  rest only. `[Proposal — Kayed to decide]` (M13 is silent on an empty majlis; see `design/gdd/majlis-bonds.md`).
- **Surge day inside the played week (e.g. a debug start at day 22):** chapter 1's surge day 23 is data only
  until M19; nothing happens and the summary shows no surge line (S11).
- **Autoplay in headless mode:** no screen waits for input; every summary and menu must accept a scripted
  "continue" so `tools/autoplay_week.gd` never stalls (M14 checklist).
- **Weekly checkpoint not eligible on day 8** (router mid-transition): `autosave()` returns `ERR_UNAVAILABLE`
  (`calendar.md`); `ensure_rewind_point` writes one on the next field arrival. The week summary must not claim
  the checkpoint was written unless `autosave()` returned OK.

---

## Dependencies

**This system uses (upstream):**

| System | Document | What the week needs from it |
|---|---|---|
| Calendar & time | `design/gdd/calendar.md` | slots, `can_do`/`spend`/`sleep`/`return_from_dungeon`, moon countdown, weekly checkpoint, rewind |
| Combat, encounters & party | `design/gdd/combat.md` | field battles, defeat → game over, `PartyVitals` rests, party of 3 |
| Dungeon exploration & building | `design/gdd/dungeon-building.md` | Well entry/climb out, safe spots, daily rooms, shelter → lost people home |
| Materials, inventory & salvage | `design/gdd/inventory-salvage.md` | bag + storeroom totals for F3, weekly salvage refill |
| Save & load | `design/gdd/save.md` | safe-spot saves, slot 0 checkpoint, schema/migration rule (P6) |
| Town district & plots (M10) | `design/gdd/town-district.md` | build/replace on plots, 1-slot cost, building costs (F7) |
| Falaj routing (M11) | `design/gdd/falaj-routing.md` | water to plots |
| Residents, seal & blueprints (M12) | `design/gdd/residents-seal.md` | residents, seal strength (F4), alignment |
| Majlis & basic bonds (M13) | `design/gdd/majlis-bonds.md` | evening majlis, presence list, bond points (F5) |
| Scene flow / input & pause | ADR-0001, ADR-0002, ADR-0004 | screen hand-offs, terminal game over, single time path |

**Systems that will use this (downstream):** Magic & Echo (M15: night drain shown in the night summary),
Party roster & XP (M18: roster choice before the Well, level-ups in the haul summary), Withering surges (M19:
surge lines in the summary), Crafting & gear (M20: indoor afternoon work), Economy (M24: weekly stipend in the
week summary), UI pass (M25: summary and menu layout), chapter content (M26–M35: the day loop is the frame of
every chapter).

**Bidirectional back-references needed** (not edited by this draft; for the owners to add):
- `design/gdd/calendar.md` already lists "day loop and night summary (M14)" under Dependents. ✔
- `design/gdd/dungeon-building.md` already lists "One full week (M14)" under Dependents. ✔
- `design/gdd/inventory-salvage.md`, `design/gdd/save.md`: add "One full week (M14)" as a dependent (F3; P6).
- `design/gdd/combat.md`: the open item "Grit/HP between-battle recovery … M14/M18" should point to P9.
- The four sibling drafts (M10–M13): each should list "One full week (M14)" as a dependent.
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
| Night summary auto-dismiss | off (button) | off / 3–10 s | friction at night | proposal |
| Summary lines shown | gains, seal change, moon countdown | + bonds, people home | information load | M14 checklist; P7 |
| Week summary on the 7th night | on | on / off | sense of a week completed | P7 |
| Debug start days | 1 (and 43 if P8 Option B) | any day ≥ 1 | playtest of the deadline | P8 |
| Autoplay scripts | normal week, defeat branch, moon branch | — | smoke coverage | §4 |
| Salvage yield per week | 9 timber, 4 rope, 4 nails, 6 coral | — (owned by M09) | supply side of F7 | `inventory-salvage.md` |
| Pit chest per day | 2 timber, 1 nails, 1 coral | — (owned by M08) | supply side of F7 | `dungeon-building.md` |
| Building costs | owned by M10 | — | demand side of F7 | `town-district.md` |

Knobs owned by other systems are listed for the M14 tuning pass but changed only in their own documents.

---

## Acceptance Criteria

Each is testable by an integration test (GUT, `tests/integration/` or the project's existing test folders), the
headless autoplay, or a scripted playtest step. Criteria that depend on a proposal name it.

**Sourced (M14 milestone):**
- **AC1 — Seven days without debug tools.** From "New game (debug)", a tester plays days 1–7 to the morning of
  day 8 using only in-game actions. Pass = day 8 morning reached with no console, debug key or test scene used.
  (Scripted playtest, Kayed.)
- **AC2 — Headless autoplay runs clean.** `tools/autoplay_week.gd` plays the §4 script headless and exits 0 with
  no errors or warnings in the log, ending on day 8 morning, week 2. (Run by `tools/check.sh`.)
- **AC3 — `bash tools/check.sh` green**, with screenshots of the morning choice, haul summary, majlis and night
  summary retained in `production/qa/evidence/`.

**Integration rules (sourced from built systems):**
- **AC4 — Delve costs the day's working slots.** Going down in the morning and climbing out lands on the evening of
  the same day; HP/Grit full, short rests reset (S2, S7). Integration test.
- **AC5 — Town task costs one slot** and a summer-afternoon outdoor task is refused with the calendar's text and
  spends nothing (S3, S6). Integration test.
- **AC6 — Majlis only in the evening** and choosing someone changes bond points (S4; M13). Integration test.
- **AC7 — Sleep → next morning; enemies respawn; daily rooms reset** (S5, S7, S13). Integration test.
- **AC8 — Week boundary.** Sleeping on day 7 writes the slot-0 checkpoint for day 8 and salvage piles are available
  again on day 8 (S9, S12). Integration test.
- **AC9 — Defeat rewinds the week.** A field defeat on day 3 → game over → rewind → day 1 morning with day-1 state
  (S10). Autoplay defeat branch.
- **AC10 — Moon deadline through the day loop.** Starting day 43 with the task undone, sleeping to day 46 shows the
  moon game over; rewind returns to day 43 (S10, S11; P8). Autoplay moon branch.
- **AC11 — Lost person comes home.** Sheltering Khalfan and climbing out makes him "home" and available to the
  resident system (S14). Integration test.
- **AC12 — Night summary content.** After a day where the test adds 3 timber and raises seal strength, the summary
  shows "+3 old timber", a positive seal change and the correct moon countdown (F2–F4). Integration test.
- **AC13 — Haul summary** appears on every return from the Well and lists the delve's material gain (F3). Integration test.
- **AC14 — Single time path.** During the autoplay no code outside `Calendar` writes `GameState.data["calendar"]`
  (assert via a signal-order/spy test, S17).
- **AC15 — Save round trip mid-week.** Saving at Humaid's home on day 4 evening and loading puts the loop in the
  evening state with the same day, slot, bag, buildings, water and bonds. Integration test (P6 decides the summary
  part).

**Playtest questions (M14 "How Kayed tests this", not pass/fail):** did Kayed want to keep going; what felt like a
chore; how long the week took in real minutes (compare with the pacing proposal, F6).

---

## Open Questions

All are `[Proposal — Kayed to decide]` items from the sections above.

1. **P1 Morning choice:** a menu on waking (A) or the town itself as the menu with a prompt (B)?
2. **P2 Rest:** pass one slot (A) or sleep the day away with a confirm (B)?
3. **P3 Evening work:** majlis or one town task (A, current code) vs majlis only (B, GDD wording)?
4. **P4 Indoor vs outdoor:** which town tasks count as indoor for summer afternoons (A: resident assignment indoor;
   B: all outdoor until M20)?
5. **P5 Afternoon delves:** keep the afternoon start (A) or Well opens only in the morning (B)?
6. **P6 Day snapshot:** persist a `day_start` snapshot (A, schema v11 + migration) or keep it in memory (B)?
7. **P7 Week summary** on the 7th night: yes (A) or no (B)?
8. **P8 Moon in the slice:** prove it by autoplay + debug start (A) or also offer a week-7 start for the playtest (B)?
9. **P9 Grit/HP between battles:** the 2026-12-01 rests decision is M14's answer (A), or add a new recovery (B)?
10. **Haul summary contents:** materials, people home, battles won, structures built — all, or fewer?
11. **F4 Seal display:** show the number in the night summary, or only a word, given M12 hides the panel?
12. **Pacing (F6):** adopt 7–10 min/day, 50–70 min/week as targets (A), or only record times until M41 (B)?
13. **Supply target (F7):** should one week's materials afford 2–3 buildings?
14. **Empty majlis:** what the evening offers if nobody is present (coordinate with `design/gdd/majlis-bonds.md`).
15. **Going to sleep:** walk home after the majlis, or a "Go home and sleep" button?

---

## Version History

| Date | Author | Changes |
|------|--------|---------|
| 2026-12-03 | Claude (draft for Kayed) | First draft for M14; awaiting Kayed's decisions on the open questions |
