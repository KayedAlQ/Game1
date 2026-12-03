# Materials, Inventory & Salvage — Design Document

## Changes 2026-12-03

Kayed decided these today (DECISIONS 2026-12-03). They touch the bag and the storeroom; where the code
still does the old thing, the change is marked **Decided 2026-12-03 — code change pending** below. **All of these were built on 2026-12-03** (gate green, 371 tests).

- **A rout gives full loot.** Loot from a routed enemy goes into the bag like battle loot (overflow to
  the storeroom, never lost). The code gives no loot on a rout yet. Code change pending.
- **No Retry after a field loss.** A field defeat always rewinds to the start of the week, so the bag is
  never "retried"; a lost battle still spends nothing. Code change pending (the Retry button still exists).
- **Town builds use site crates** (DECISIONS 2026-12-03 "Site crates"; replaces the earlier "bag first, then
  storeroom when work starts"). Each planned building (and each falaj plan) gets a small site crate. Humaid
  fills it by hand from the bag, or with one "fill from storeroom" button; nothing is ever taken from the bag
  or storeroom automatically. What is in a crate is **reserved** for that plan: it no longer counts in the bag
  or the storeroom and cannot be spent on anything else. The bag screen shows one line "In site crates: …"
  (totals per item). Rules: `design/gdd/town-district.md` R6a/F5. Town building is not built yet (M10+).

---
**Status**: Implemented (M09) — Reverse-Documented
**Source**: `scripts/data/item_def.gd`, `data/items/*.tres`, `scripts/logic/items.gd`,
`scripts/logic/inventory.gd`, `scripts/logic/storage.gd`, `scripts/logic/world_state.gd` (salvage),
`scripts/dungeon/salvage_node.gd`, `scripts/components/floating_text.gd`,
`scripts/ui/inventory_screen.gd`, `scripts/battle/battle_controller.gd` (`_commit_victory`),
`scripts/dungeon/layer1_section_a_layout.gd` (`SALVAGE`), `scripts/dungeon/store_room.gd`,
`scripts/dungeon/dungeon_field.gd` (bag hook-up, dev Home key), `scripts/logic/state_schema.gd`,
`scripts/logic/save_migrations.gd` (v10)
**Design sources**: `docs/design/GDD.md` §7 Crafting & economy, §7b; `docs/design/DECISIONS.md`
(2026-12-02 "Inventory (M09)", "Full bag (M09 review)"); `docs/milestones/M09_materials_inventory.md`;
`docs/reviews/M09_codex_review.md`
**Date**: 2026-12-02
**Verified By**: pending review (Kayed)
**Implementation Status**: Partially implemented — the bag, salvage and storeroom exist; crafting
(M20), economy/souq (M24), gear (M20) and gifts (M22) are not yet built
---

> **Reverse-Documentation Notice**
>
> This document was written **after** the implementation existed. It records what the code does
> and what Kayed's logged decisions say. Kayed's decisions (DECISIONS.md) override older docs and
> are stated here as rules. Anything the code does not settle is marked "unspecified in code".

---

## Summary

Humaid carries one bag everywhere — field, dungeon and battle. Materials are salvaged from piles in
the dungeon (Layer 1 era: old timber, rope, iron nails, coral stone), each pile refilling once per
in-game week; battles eat date cakes out of the same bag and drop loot into it. One-time rewards
never vanish: what the bag can't hold goes to the storeroom. The bag is viewed on [I] / (Back).

---

## Overview

**Purpose**: give the dungeon something to gather and the build system (M08) something to spend,
with one shared, persistent bag so a trip down the Well has a material result.

**Scope (built, M09)**:
- Item definitions (`ItemDef`) and the `Items` registry; five items exist.
- The bag (`Inventory`): add with stack caps, give (overflow to storeroom), remove, count, has_all,
  ordered entries.
- The storeroom stash (`Storage`): store all, take all (a built room, M08 playtest 2).
- Salvage piles in Layer 1 section A, refilling each in-game week; "+N item" floating text.
- Battles draw consumables from the bag, write results back once on victory, roll back on
  defeat/retry.
- The bag screen ([I] / (Back)), modal, with opening rules.
- Save schema v10 (`world.salvage`, inventory stack validation, v9→v10 migration).
- Dev Home key tops every material up to a full stack.

**Out of scope / Not yet built**:
- Crafting recipes, crafted weapons/charms/tools, structures from recipes — **Not yet built (M20)**.
- Gear (party weapons, charms, tools; Humaid's hammer reforging) — **Not yet built (M20)**.
- Money: Al-Muhsin's stipend, goods production, souq trading — **Not yet built (M24)**.
- Gifts as items (`category = &"gift"` is declared but no gift item exists) — **Not yet built (M22)**.
- Key items (`category = &"key"` declared, none exist) — unspecified in code.
- Materials of Layers 2–4 (GDD §7 table is a [proposal]) — not built; only Layer 1 materials exist.
- Layer 4 "taking the prisoners' materials is a moral choice" (GDD §7, §7b) — **Not yet built**
  (Layer 4 is M33).
- Final bag/inventory UI (current screen is a placeholder grid) — **Not yet built (M25 UI pass)**.

**Design intent**:
- Materials come from the dungeon, each layer yielding its era's materials (GDD §7).
- Materials are what the free-building system spends (ladder, bridge, brace, rooms; M08 costs).
- A finite, weekly-refilling world supply ties gathering to the calendar (M07).

---

## Player Fantasy

`[inferred — confirm]` Humaid is a scavenging craftsman in his own buried town: he pulls usable
beams, rope, nails and coral blocks out of the ruins, sees each pickup pop up ("+3 old timber"),
carries them home, and turns them into ladders and rooms that make the next trip faster. The bag is
honest — what you eat in a fight is gone, what you earn is kept — and nothing the game gives you
is silently thrown away. M09's playtest question to Kayed was "tell me if the pickups feel
rewarding"; his answer is not recorded in the sources.

---

## Detailed Rules

### R1. Items (`ItemDef`, `Items`)
- An item is an `ItemDef` resource in `data/items/<id>.tres` (generated by `tools/make_items.gd`)
  with fields: `id`, `display_name` (lower case, reads in a sentence), `category`
  (`&"material" | &"consumable" | &"key" | &"gift"`, default material), `era` (dungeon layer of
  origin, 0 = town; default 1), `stack_max` (default 99), `icon_color` (placeholder palette index
  into `town.png`), `description`.
- `Items.def(id)` loads `res://data/items/<id>.tres`; an id that is not a valid identifier or has no
  file is **not an item** (cached as null). `Items.exists`, `Items.stack_max` (0 for unknown),
  `Items.display_name` (falls back to the id with `_` → space).
- Display order is `Items.ORDER`: old timber, rope, iron nails, coral stone, date cake; unknown ids
  sort after, alphabetically.

### R2. The bag (`Inventory`) — one bag everywhere (Kayed/Claude decision, M09)
- State: `GameState.data["inventory"]` = `{item id → count}`, each count 1..stack_max; zero counts
  are erased.
- **Only registered items can be held.**
- **Stacks:** 99 for materials, 9 for date cakes (decision, M09).
- **New game:** starts with **3 date cakes** (`state_schema.gd` default; decision, M09).
- `add(id, n)`: adds up to the room left in the stack; returns how many were taken; the rest is
  *not* stored anywhere (caller decides). Non-positive `n` or unknown id → 0.
- `give(items)`: **one-time rewards never vanish** (decision, M09 review). What fits goes in the
  bag, the rest goes to the storeroom. Returns `{"bag": {id→n}, "stored": {id→n}}` with only what
  actually moved; unknown items and non-positive counts are skipped. Used by: battle loot, the two
  Layer 1 chests, the monster pit chest, the debug supplies crate, and the build refund on a failed
  placement.
- `given_text(given)`: e.g. `"2 rope (bag full: 1 rope sent to the storeroom)"`, or `"nothing"`.
- `remove(id, n)`: all-or-nothing; returns false and removes nothing if fewer than `n` are held.
- `has_all(costs)`: true iff every `{id → count}` is held (used by build costs).
- `entries()`: `[{id, count, def}]` in display order.

### R3. The storeroom (`Storage`)
- State: `GameState.data["storage"]` = `{item id → count ≥ 1}` (save v8); no stack cap.
- The storeroom is a built room (one per area, M08 playtest 2) with two interactables:
  - "Store all materials" → `Storage.store_all()`: moves **everything in the bag** into storage;
    says "Stored N."
  - "Take everything" → `Storage.take_all()`: moves storage into the bag as far as stacks allow;
    the rest stays stored; says "Took N."
- The bag screen footer shows the storeroom total ("In the storeroom: N"), hidden when 0.
- "Shared with town later" (code comment). **Decided 2026-12-03 (Kayed), not built yet (M10+):** town
  building and falaj plans take materials through **site crates**, filled by hand from the bag or with one
  "fill from storeroom" button; crate contents are reserved and leave the bag/storeroom counts; the bag
  screen shows "In site crates: …" (`design/gdd/town-district.md` R6a).

### R4. Salvage piles
- Layer 1 section A has **10 piles** (`SALVAGE` table): 3 old timber piles of 3, 2 rope piles of 2,
  2 iron nails piles of 2, 3 coral stone piles of 2.
- Interact ("Salvage <item>") → `SalvageNode.take()`:
  - If the pile is not available, nothing happens (0).
  - `Inventory.add(item, amount)`. If 0 fit: message "You can't carry any more <item>." and **the
    pile stays** (not marked taken).
  - Otherwise the pile is marked taken for this week, a floating "+N <item>" pops above it, the
    pile is removed; if only part fit: "Your bag is full: K <item> left behind." — **salvage
    leftovers stay behind and are lost** (they do not go to the storeroom; decision, M09 review).
- **Refill:** each pile comes back the next in-game week (decision, M09). Saved as
  `world.salvage[scene path][node id] = week taken` (save v10).
- `SalvageNode.refresh()` is idempotent and runs on `_ready`, on `EventBus.day_advanced` and on
  `EventBus.state_loaded`, so piles appear/disappear in an open section when the week turns or a
  save is loaded (M09 review #3).
- Placeholder look per material (planks, rope coils, nail box, coral blocks), coloured by
  `icon_color`.

### R5. Pickup feedback
- `FloatingText.pop(parent, at, text)`: a billboard Label3D that rises 1.0 m over 1.2 s, starts
  fading at 40% of that time, then frees itself. Default colour warm yellow. Used by salvage only;
  chests and crates report via an on-screen message instead.
- Layer 1 section A also shows a "Materials: …" HUD line refreshed after chests/supplies.

### R6. Battles use the bag (decision, M09 + M09 review)
- **Field battles** (`carry_vitals = true`) take their item stock from the bag: every held item
  whose category is `consumable` (today: date cakes). The **practice battle** from the boot menu
  keeps its own stock (`items = {"date_cake": 3}`) and never touches the bag.
- At the start of each attempt the controller **snapshots** that stock (`_bag_start`).
- **Victory** is written **once** (`_commit_victory`, guarded by `_committed`): party vitals stored,
  consumables used removed from the bag, loot given via `Inventory.give`, XP added.
- **Defeat or retry writes nothing**: HP, Grit and items roll back together; a retry starts from
  the same saved state ("a lost or retried battle spends nothing" — decision, M09 review).
  **Built 2026-12-03:** no Retry after a field loss (a loss rewinds to the start of the week); the
  practice battle keeps its Retry (`allow_retry`).
- **Rout** (no battle, outclassed enemy): XP plus the enemies' full loot (`EncounterDef.total_loot()`) via
  `Inventory.give` (bag first, overflow to the storeroom), shown in the "Routed!" message (built 2026-12-03).
- The victory panel shows what actually arrived in the bag, plus "Bag full: … sent to the
  storeroom" when loot overflowed; "No loot" if neither. Practice battles show the raw drop.
- Date cake (battle ability): heals a single ally for 30 HP.
- Loot today: rot crawler drops 1 coral stone.

### R7. The bag screen (`InventoryScreen`)
- Opens on the `inventory` action — [I] / (Back) — in the dungeon and in town (courtyard).
- **Opening rules** (`may_open`): input mode is explore, the tree is not paused, no scene-router
  fade, and the owning scene's `can_open` predicate (if set) agrees. In the dungeon that predicate
  is `DungeonField.can_open_bag()`: not busy (no hand-off, no travel) and no menu open; Layer 1 also
  refuses during build placement (M09 review #6). The town screen sets no predicate.
- Never opens over another menu; while open it is modal (holds a `PauseLock` token and pushes
  `InputMode.MENU`).
- Opening frees a captured mouse; closing recaptures it only if it was captured and the same scene
  may take control again (M09 review #7).
- Closes on [I], Esc (`ui_cancel`) or `pause` / (Back). Footer: "[I] / Esc / (Back) close".
- Content: title "Bag", a 3-column grid of buttons (colour swatch, capitalised name, "×count"),
  the focused item's description below, the storeroom total, or "Nothing in the bag." when empty.

### R8. Save data
- Save schema v10 (`SaveMigrations.CURRENT = 10`): `world.salvage` added.
- Validation: inventory and storage hold only known items with integer counts ≥ 1; inventory
  counts ≤ stack_max; salvage weeks are integers ≥ 1 and **not later than the saved day's week**
  (M09 review #5).
- v9→v10 migration: unknown items dropped; inventory above a stack is capped and **the excess is
  added to the storeroom** (nothing lost, M09 review #4). Starter cakes are a new-game default only
  (not added by migration).

### R9. Dev Home key
- In any `DungeonField`, **Home** (during explore, not busy, no menu/bag open) calls `fill_bag()`:
  every non-consumable item in `Items.ORDER` is topped up to its full stack (99); message
  "DEV: every material is at a full stack (99)." Purpose: testing full bags.
- The "debug supplies" crate in Layer 1 (one-time, flag-gated) gives 8 timber, 4 rope, 3 nails,
  3 coral via `give`.

---

## Formulas

| Formula | Expression (from code) | Purpose | Verified? |
|---|---|---|---|
| Stack capping (`add`) | `room = stack_max(id) − count(id)`; `taken = clamp(n, 0, max(room, 0))`; `count += taken` | How much of an add fits | ✅ `test_add_caps_at_the_stack` |
| Give split (`give`) | `bag[id] = add(id, n)`; `stored[id] = n − bag[id]`; `storage[id] += stored[id]` (only entries > 0 recorded) | One-time rewards: bag first, overflow to storeroom | ✅ `test_give_sends_what_doesnt_fit_to_the_storeroom` |
| Salvage take | `taken = add(item, amount)`; if `taken = 0` pile stays; else `left_behind = amount − taken` is lost | Salvage leaves the rest behind | ✅ `test_a_full_bag_takes_what_fits` |
| Take all (`take_all`) | per id: `took = add(id, stored)`; `stored −= took` (erase at 0) | Storeroom → bag within stacks | ✅ `test_storage_take_respects_stacks` |
| Week of a day | `week_of(day) = (max(day, 1) − 1) div 7 + 1` (`CalendarRules`) | Weekly buckets (days 1–7 = week 1) | ✅ |
| Salvage availability | `available = taken_week == null OR taken_week < week_of(today)`; on take: `taken_week = week_of(today)` | Pile refills at the next week boundary (not 7 days after taking) | ✅ `test_salvage_comes_back_next_week_not_before` |
| Battle consumption | `used[id] = bag_start[id] − engine_left[id]`; if `used > 0`: `remove(id, min(used, count(id)))` | Items eaten in a won battle, measured from the attempt's snapshot, never the live bag | ✅ `test_consumption_is_measured_from_the_start_not_the_live_bag` |
| Migration overflow (v9→v10) | `storage[id] += max(0, inv[id] − stack_max(id))`; `inv[id] = min(inv[id], stack_max(id))` | Nothing lost when stacks were introduced | ✅ `test_v9_save_migrates_to_v10` |
| Floating text | `y(t)` eases from `at.y` to `at.y + 1.0` over 1.2 s (quad out); alpha 1 → 0 from 0.48 s to 1.68 s | Pickup pop | not tested (visual) |

**Variables**: `n` = amount offered (int ≥ 1); `count(id)` = held, 0..stack_max; `stack_max(id)`
= 99 materials / 9 date cakes; `stored` = storeroom count, ≥ 0, uncapped; `day` = calendar day ≥ 1;
`taken_week` = week a pile was last taken (≥ 1, ≤ current week); `bag_start[id]` = consumable count
at the attempt's start (0..9 for date cakes); `engine_left[id]` = the battle engine's remaining
stock at victory.

**Worked examples** (values from the tests):
- Rope: held 5, `add(rope, 200)` → room 94, taken 94, held 99; a further `add(rope, 1)` → 0.
- Date cakes: held 3, `add(date_cake, 10)` → taken 6; `take_all` with 9 stored and 3 held → 6 move, 3 stay stored.
- Battle: start snapshot 2 cakes, 1 eaten (engine left 1), bag gains 1 mid-fight (3) → used 1 → bag 2.
- Salvage: taken on day 1 (week 1); day 2–7 → unavailable; day 8 (week 2) → available.

**Note on the weekly refill**: because availability compares calendar weeks, a pile taken on day 7
is back on day 8; a pile taken on day 1 is also back on day 8.

---

## Edge Cases

**Handled in code**:
- ✅ Unknown item id: not an item; `add`/`give` ignore it; schema rejects it in saves; migration drops it.
- ✅ Non-positive amounts: `add` returns 0, `give` skips, `remove` with `n < 0` returns false.
- ✅ Bag full on salvage, nothing fits: message, pile stays available.
- ✅ Bag partially full on salvage: takes what fits, pile emptied, the rest left behind with a message.
- ✅ Bag full on a one-time reward: overflow to the storeroom, message/panel says so (M09 review #1).
- ✅ Bag gains items mid-battle: consumption uses the start snapshot (M09 review #2).
- ✅ Bag holds fewer than `used` at commit: removal clamped to what is held.
- ✅ Defeat, then retry, then defeat: bag unchanged, no XP (M09 review #2).
- ✅ Victory committed twice: guarded by `_committed`.
- ✅ Week turns while the section is open / save loaded: piles refresh (M09 review #3).
- ✅ Save with a salvage week after the saved day: rejected (M09 review #5).
- ✅ Old save with more than a stack: excess moved to the storeroom (M09 review #4).
- ✅ Bag open request during hand-off, travel, build placement, another menu, pause or a scene fade:
  refused without taking pause or input (M09 review #6).
- ✅ Build placement accepted by `can_place` but rejected by the layout: cost refunded with `give`.

**Not handled / observations**:
- ⚠️ `store_all` moves **every** bag item, including date cakes, although its interactable is
  labelled "Store all materials" and its doc comment says "every material". Intent unspecified.
- ⚠️ The town bag screen sets no `can_open` predicate; only the generic explore/pause/fade checks
  apply there.
- ❓ Whether consumables other than date cakes, key items or gifts may be stored, stacked or used in
  battle: unspecified in code (none exist yet).
- ❓ Storeroom has no cap; whether it should: unspecified.

---

## Dependencies

**Technical**:
- `GameState` (`data["inventory"]`, `data["storage"]`, `data["world"]["salvage"]`), `StateSchema`,
  `SaveMigrations` (v10).
- `Calendar` / `CalendarRules.week_of` (M07) for weekly refill; `EventBus.day_advanced`,
  `EventBus.state_loaded`.
- `WorldState.salvage_available` / `take_salvage`.
- `InputMode`, `PauseLock`, `SceneRouter.is_transitioning()` for bag modality.
- `BuildRules` (`pay`, `missing`, `cost_text`) — spends materials (M08).
- `BattleEngine` item stock; `PartyVitals.store_after_battle`; `Progress.add_xp`.
- `DungeonKit` (pile grey-box), `Interactable`.

**Design**:
- Dungeon kit & free building (M08): costs — ladder 2 timber + 1 rope; bridge 3 timber + 2 rope;
  brace 2 timber + 2 nails; rest spot 2 coral stone + 1 timber (DECISIONS 2026-12-02).
- Built rooms (M08 playtest 2): the storeroom is one of the rooms built through wall doors.
- Calendar (M07): weeks are 7-day blocks from day 1; long rests advance days.
- Battle (M05/M06): field battles, rests, retry; Grit/HP carry (DECISIONS).
- Future: Crafting & gear (M20), Bond gifts (M22), Economy/souq (M24), UI pass (M25).

**Content**:
- `data/items/{old_timber,rope,iron_nails,coral_stone,date_cake}.tres`.
- `data/abilities/date_cake.tres` (heal 30, single ally).
- `data/enemies/*` loot tables (rot crawler: 1 coral stone).
- `assets/textures/palettes/town.png` (swatch colours).

---

## Tuning Knobs

| Parameter | Current value | Where | Rationale |
|---|---|---|---|
| Material stack | 99 | `ItemDef.stack_max` default; 4 material .tres | Decision (M09) |
| Date cake stack | 9 | `data/items/date_cake.tres` | Decision (M09) |
| New-game date cakes | 3 | `state_schema.gd` default `inventory` | Decision (M09) |
| Practice battle stock | `{"date_cake": 3}` | `BattleController.items` | Boot-menu practice only |
| Date cake heal | 30 HP | `data/abilities/date_cake.tres` `power` | unspecified rationale |
| Salvage refill period | 1 in-game week (calendar week) | `WorldState` + `CalendarRules.week_of` | Decision (M09) |
| Salvage piles (L1 section A) | 10: timber ×3 (3 each), rope ×2 (2 each), nails ×2 (2 each), coral ×3 (2 each) | `layer1_section_a_layout.gd` `SALVAGE` | M09 milestone |
| Chest contents | nest: 3 timber, 3 nails, 2 coral; loft: 2 rope, 3 timber, 2 coral | `layer1_section_a.gd` `CHESTS` | — |
| Monster pit chest | 2 timber, 1 nails, 1 coral | `pit_room.gd` `CHEST` | — |
| Debug supplies crate | 8 timber, 4 rope, 3 nails, 3 coral | `layer1_section_a.gd` `DEBUG_SUPPLIES` | testing aid |
| Rot crawler loot | 1 coral stone | enemy .tres `loot` | — |
| Floating text rise / time | 1.0 m / 1.2 s | `FloatingText.RISE`, `TIME` | feel |
| Display order | timber, rope, nails, coral, date cake | `Items.ORDER` | — |
| Bag grid | 3 columns, 250×56 slots | `InventoryScreen._build/_refresh` | placeholder until M25 |

**Safe ranges**: none are stated in code or decisions (unspecified in code). Hard constraints the
code imposes: `stack_max` ≥ 1 (saved counts must be ≥ 1 and ≤ stack_max); pile `amount` ≥ 1;
lowering a stack below what a save holds makes that save fail validation (no migration re-caps
it outside v9→v10). Gameplay aspect: stacks and pile sizes set how long a delve can gather before
the storeroom is needed; the refill period sets how often a layer is worth revisiting for materials.

**Balance**: no balance pass yet (M41). Salvage yield per week across the 10 piles = 9 timber,
4 rope, 4 nails, 6 coral (sum of the table).

---

## Acceptance Criteria

**Built (each backed by an existing test)**:
- ✅ The registry knows the five items; unknown ids are not items — `tests/logic/test_inventory.gd::test_items_registry`.
- ✅ A new game holds 3 date cakes — `test_inventory.gd::test_new_game_starts_with_date_cakes`.
- ✅ `add` caps at 99 (materials) and 9 (date cakes) and returns the amount taken; unknown items add 0 — `test_add_caps_at_the_stack`.
- ✅ `remove` is all-or-nothing and erases zero counts — `test_remove_and_insufficient`.
- ✅ `has_all` checks every cost — `test_has_all`.
- ✅ Entries come out in display order — `test_entries_are_in_display_order`.
- ✅ `take_all` respects stacks and keeps the rest stored — `test_storage_take_respects_stacks`.
- ✅ `give` sends overflow to the storeroom and reports it — `test_give_sends_what_doesnt_fit_to_the_storeroom`.
- ✅ v9 saves migrate to v10 with no material lost — `test_v9_save_migrates_to_v10`.
- ✅ Schema rejects bad inventories and future salvage weeks — `test_schema_rejects_bad_inventories`, `test_schema_rejects_a_salvage_week_in_the_future`.
- ✅ Layer 1 has salvage of every material — `tests/dungeon/test_salvage.gd::test_layer1_has_salvage_of_every_material`.
- ✅ Taking a pile adds to the bag and pops "+N" — `test_salvage.gd::test_taking_salvage_adds_to_the_bag_and_pops_feedback`.
- ✅ A pile is empty for the rest of the week and back on day 8 — `test_salvage_comes_back_next_week_not_before`.
- ✅ A full bag takes what fits — `test_a_full_bag_takes_what_fits`.
- ✅ Piles refill in an open section when the week turns; loading restores them as saved — `test_a_pile_refills_in_the_open_section_when_the_week_turns`, `test_a_loaded_save_puts_piles_back_as_saved`.
- ✅ Chest overflow goes to the storeroom — `test_salvage.gd::test_chest_overflow_goes_to_the_storeroom`.
- ✅ Storeroom stores, returns and saves materials — `tests/dungeon/test_layer1_section.gd::test_storeroom_stashes_and_returns_materials_and_saves`.
- ✅ A won field battle removes the eaten cake and adds loot — `tests/battle/test_battle_controller.gd::test_field_victory_takes_the_eaten_cake_and_adds_loot`.
- ✅ Consumption is measured from the attempt's start — `test_consumption_is_measured_from_the_start_not_the_live_bag`.
- ✅ Full-stack loot goes to the storeroom and the panel says so — `test_full_stack_loot_goes_to_the_storeroom_and_the_panel_says_so`.
- ✅ Defeat and retry roll the attempt back (bag and XP unchanged) — `test_defeat_and_retry_roll_the_attempt_back`.
- ✅ [I] opens the bag, Esc closes it — `tests/main/test_inventory_screen.gd::test_i_opens_the_bag_and_esc_closes_it`.
- ✅ The bag doesn't open over another menu or while its scene is busy — `test_the_bag_doesnt_open_over_another_menu`, `test_the_bag_stays_shut_while_its_scene_is_busy`, `test_layer1_section.gd::test_the_bag_waits_for_travel_and_build_placement`.
- ✅ The footer names the gamepad button — `test_inventory_screen.gd::test_the_bag_footer_names_the_gamepad_button`.
- ✅ Gate: `bash tools/check.sh` green at M09 close (milestone checklist).

**Not covered by an automated test**: dev Home key fill; floating text visuals; the bag in town
(courtyard); the "Materials:" HUD line.

**Not yet built**:
- ❌ Crafting recipes and crafted gear — Not yet built (M20).
- ❌ Gifts as items — Not yet built (M22).
- ❌ Money, goods, souq — Not yet built (M24).
- ❌ Materials for Layers 2–4 and the Layer 4 moral-choice materials — Not yet built (M29/M31/M33).
- ❌ Final inventory UI — Not yet built (M25).

---

## Open Questions and Follow-Up Work

1. Should "Store all materials" leave date cakes in the bag (label) or store everything (code)?
2. Should the town bag get a `can_open` predicate like the dungeon's?
3. Did the pickups feel rewarding (M09 playtest question)? Answer not recorded.

## Version History

| Date | Author | Changes |
|---|---|---|
| 2026-12-02 | Claude (reverse-doc) | Initial reverse-documentation from M09 code, decisions and review |
| 2026-12-03 | Claude | Kayed's decisions: rout = full loot, no field Retry (code changes pending); town builds pay bag then storeroom (M10+) |
| 2026-12-03 | Claude | Superseded by Kayed's "Site crates" decision: materials go into per-plan site crates (by hand or "fill from storeroom"), reserved; bag screen line "In site crates: …" |
