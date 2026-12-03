# Majlis & Basic Bonds — Design Document

---
**Status**: Draft — needs Kayed's approval
**Milestone**: M13 (`docs/milestones/M13_majlis_bonds.md`)
**Date**: 2026-12-03
**Author**: drafted by Claude for Kayed (creative director, final say)
**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override anything older):
- `docs/design/GDD.md` v1.3 — §4 Relationships & romance (all three layers), §5 Calendar & time
  (daily slots), §3.1 bond skills, §1.2c pair attacks (bonds feed them later), §7b (no permanent loss),
  §7c Language & voice, §8 Core loop, §9 What makes this game ours
- `docs/design/DECISIONS.md` — 2026-11-30 relationships pillar, romance options are party members,
  study evenings, bond skills; 2026-12-01 saving only at safe spots; 2026-12-02 calendar
- `docs/MASTER_PLAN.md` — §1 Vision, §2 Pillar 4, §4 Systems table (Bonds row), §5.3 data architecture,
  §8.1 MVP, §8.3 cut order, §11 M13 / M14 / M16 / M21 / M22 / M23
- `docs/milestones/M13_majlis_bonds.md` (scope); `M14_one_week.md`, `M22_bond_tiers_gifts.md`
  (only to mark what is out of scope)
- `docs/story/CHARACTERS.md`, `docs/story/CHAPTERS.md`, `docs/story/WORLD.md`,
  `docs/story/characters/mahra.md`, `humaid_maitha.md`, `obaid.md`, `alyazia.md`
- Built systems: `design/gdd/calendar.md`, `design/gdd/save.md`, `design/gdd/combat.md` (party)
- `.claude/skills/cultural-care/SKILL.md` (mandatory for all majlis content)
---

> **How to read this draft.** Plain statements are rules the sources already set, with the source
> named. Anything the sources do not settle is marked **`[Proposal — Kayed to decide]`** with one or
> two options, and is repeated in **Open Questions**. Nothing tagged as a proposal is a rule until
> Kayed picks.

## Summary

Every evening the people of Al-Nadra gather in the majlis over coffee and dates. Humaid chooses one
person to sit with, has a short conversation with two or three choices, and the choice he makes moves
that person's bond points. M13 builds the minimal version: one grey-box majlis room, a rule-based list
of who is present, a temporary conversation format, a `BondService` that stores points and reads tiers
from data, and three test conversations each for Mahra and Umm Saif.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: Calendar & time, Save & load,
> Residents (who is in town), Town district (where the majlis stands)

---

## Overview

**Purpose.** Bonds are the fourth pillar ("Relationships & romance: shared work, majlis evenings,
gifts; Mahra and Obaid", MASTER_PLAN §2) and the third choice of the core loop: "go deeper (moon),
build (surge), or bond (evening)" (GDD §8). The majlis is the **daily hub** of that pillar: "Each
evening the town gathers in the rebuilt *majlis* over coffee and dates; choose who to sit with;
conversation choices shape bonds" (GDD §4).

**Scope of M13 (from the milestone checklist):**
- A majlis scene: grey-box room, cushions, coffee placeholder (`scenes/town/majlis.tscn`).
- Evening slot → majlis, with a list of the characters present, rule-based: who is in town.
- Conversation v0: a temporary simple format (`data/conversations_v0/*.json`) with 2–3 choices and
  bond effects. It is replaced by the Dialogue Manager in M23.
- `BondService` (`scripts/autoload/bond_service.gd`) with `add(char_id, points)` and
  `tier(char_id) -> int`; pure rules in `scripts/logic/bond_rules.gd`; thresholds in
  `data/balance/bonds.tres`.
- Three test conversations each for Mahra and Umm Saif.
- Tests for bond points and tiers (`tests/logic/test_bond_rules.gd`).

**Out of scope (pointers):**

| Not in M13 | Where it is built |
|---|---|
| Bonds from **shared work** (rebuilding someone's home, their requests, taking them down the Well, crafting for them) | M22 ("Shared-work bond gains", `M22_bond_tiers_gifts.md`); GDD §4 core layer |
| **Gifts**, likes/dislikes, occasions (GDD §4 light layer) | M22 |
| **Tier scenes** (tiered personal stories, e.g. Mahra's tier table in `mahra.md`) | M22 (story-scene stubs), content in chapter milestones |
| **Bond skills** (battle first, exploration later, GDD §3.1); pair unlocks and pair strength by tier (GDD §1.2c) | M22; Rope link strength reads bonds in M16 |
| **Romance** commitment, romance-tier pairs | M22 (romance-tier pairs), story content in chapters; never in M13 test conversations |
| **Study evenings** with Obaid (evening alternative to the majlis) | M22 (MASTER_PLAN §11, changelog v1.2) |
| **Mentor** trust and craft tiers | M21 (`MentorDef`) |
| **Dialogue Manager**, portraits, camera cutscenes, flag conditions in dialogue | M23 |
| Minor townsfolk "simpler friendship meter" (GDD §4 proposal) | not scheduled; see Open Questions |
| The day loop (morning menu, night summary) that leads into the evening | M14 (`design/gdd/one-week.md`) |
| Tier numbers per character and final balance | M21–M22 (GDD §3.1: "tier numbers set in M21–M22"), tuned M41 |

**Design intent.**
- The evening always belongs to people (calendar.md Player Fantasy; DECISIONS 2026-12-02: coming back
  up from the Well = the evening of the same day, so a dungeon day still ends in the majlis).
- One choice per evening is a real choice: sitting with Mahra tonight means not sitting with Umm Saif.
- The majlis is a place of welcome and belonging, drawn from lived Gulf hospitality, never exotic
  decoration (cultural-care).

---

## Player Fantasy

`[Proposal — Kayed to decide; drawn from the sources quoted]` After a day in the dark or on the
building site, Humaid steps into a warm, lantern-lit room ("warm lantern-lit evenings in the majlis",
MASTER_PLAN §1) where the town is gathered over coffee and dates. He has "never stayed anywhere long
enough to be anyone's friend, which is why the majlis matters so much to him" (`humaid_maitha.md`).
The player should feel what Humaid feels: shy, grateful to be let in, and slowly becoming someone the
town leans on. Choosing where to sit is the small, nervous act of reaching out; the answers he gives
sound like *him* — kind, apologetic, honest (CHARACTERS: "nervous and kind-hearted ... apologises too
much"). Kayed's playtest question for M13 is exactly this: "Tell me if the majlis feels cosy and if
the choices feel like *Humaid*" (M13 "How Kayed tests this").

What the player should **not** feel: that people are vending machines for points. Feedback is about
the person (a look, a warmer line), not a meter filling.

---

## Detailed Rules

### R1. When the majlis is open (sourced, built)
1. The majlis is the **Evening** activity: "Evening = majlis and relationships" (GDD §5).
2. The calendar already models it as the activity `social`: may start only in the evening; costs
   **1 slot** (evening → night); refusal text otherwise: "The majlis gathers in the evening."
   (`design/gdd/calendar.md`, Slots and activities; `scripts/logic/calendar_rules.gd`).
3. While a missed moon is latched, every activity is refused with "The moon has passed."
   (calendar.md), so the majlis cannot be entered.
4. Coming back up from the Well puts the player in the evening of the same day, so the majlis is
   open after a dungeon trip (DECISIONS 2026-12-02, Kayed confirmed).
5. Seasons do not close the evening: the summer rule only closes outdoor work on summer afternoons
   (GDD §5; calendar.md R4).
6. **Consequence of R1.1–R1.2:** at most **one majlis sitting per in-game day**. After it the slot is
   Night, where only sleep is allowed (calendar.md).

### R2. Getting to the majlis
- M13 builds the room as `scenes/town/majlis.tscn` (grey box: cushions, coffee placeholder; M13).
- The evening in the real day loop is wired in M14 ("evening majlis", `M14_one_week.md`).
- **Where the entrance is and whether the majlis must be rebuilt first** is not settled.
  GDD §4 calls it "the rebuilt *majlis*".
  `[Proposal — Kayed to decide]`
  - **Option A (recommended for M13):** the majlis stands from day 1 as a fixed place off the square
    (a modest, damaged room the town still uses); rebuilding it later is an upgrade owned by the town
    systems.
  - **Option B:** the majlis is a building on a plot that must be rebuilt (M10 `BuildingDef`) before
    evenings unlock.
- Entering the room does **not** spend the slot. The slot is spent only when a sitting finishes (R5).
  `[Proposal — Kayed to decide]` (the alternative is to spend it on entry).

### R3. Who is present ("rule-based: who's in town", M13)
1. Each character who can be sat with has a **presence rule** in data. The list shows everyone whose
   rule passes tonight.
2. The sources fix who is in town and when:
   - **Umm Saif and Mahra** are in Al-Nadra from the prologue (CHAPTERS: Mahra hauls Humaid out;
     he wakes in Umm Saif's house) → present from day 1.
   - **Obaid**, **Kayed & George** arrive during Chapter 1; **Alyazia** in Chapter 2 (CHAPTERS,
     `alyazia.md`). Their presence follows story flags set by chapter content.
   - **Maitha** is below the Well until she is freed in Chapter 4; she is never on the list before that.
   - Scripted crises can take someone out "for a few days at most" (GDD §7b) → absent on those days.
3. M13 ships content only for **Mahra** and **Umm Saif** (M13 checklist); other characters may appear
   on the list only once they have conversations (see R4.6).
4. `[Proposal — Kayed to decide]` Presence rule format: `present_if` = a list of flag conditions
   (`flag set` / `flag not set`) plus optional chapter range, read from `GameState` flags.
   Mahra and Umm Saif have an empty rule (always present) in M13.
5. `[Proposal — Kayed to decide]` Companions who went down the Well that day **are** present in the
   evening (they came back up with Humaid). Option B: they rest at home that night.
6. **Who counts for bonds** is a GDD §4 *proposal*, not a rule: "party members, both romances, the four
   elders, the prisoners' descendant, mentors and key townsfolk. Minor townsfolk use a simpler
   friendship meter." M13 needs only Mahra and Umm Saif; the full list is for Kayed (Open Questions).

### R4. Sitting with someone (conversation v0)
1. Humaid picks **one** present person to sit with (GDD §4: "choose who to sit with"; M13 playtest:
   "sit with Mahra, then another night with Umm Saif").
2. A short conversation plays in the **v0 format** (temporary; replaced by the Dialogue Manager in
   M23, MASTER_PLAN §5.3). It has lines, then **2–3 choices** (M13), each with a bond effect and a
   short reply.
3. English only; Arabic words transliterated (al-bir, majlis, *gahwa*...), Arabic script only as
   decoration (GDD §7c).
4. No full voice acting; at most short barks later (GDD §7c proposal).
5. Which conversation plays: `[Proposal — Kayed to decide]`
   - **Option A (recommended):** each character's conversations play **in a fixed order**, each once;
     the next unseen one plays.
   - **Option B:** pick the first unseen conversation whose condition (min tier / chapter) passes.
6. When a character has no unseen conversation left: `[Proposal — Kayed to decide]`
   - **Option A:** a short repeatable "quiet evening" exchange with no choices and a small gain
     (`G_repeat`, Formulas).
   - **Option B:** the character is still listed but greyed out ("Mahra is lost in thought tonight").
7. **Voice rules from the sources** (content, not code):
   - Mahra is at tiers 0–2 in Chapter 1: "ice" — short, flat sentences, no visible warmth yet
     (`mahra.md`: "Tiers 0–2: ice"). M13 test conversations stay in this register.
   - Umm Saif is the kindest elder, feeds Humaid and calls him "my son" (CHARACTERS). She is also the
     traitor; clues before the reveal must be "subtle, fair" (CHARACTERS, proposal). Whether the M13
     test conversations carry clues is an Open Question.
   - Humaid's choices are nervous and kind, never cruel or smug (CHARACTERS).
   - No romance content and no courtship lines in M13 test conversations; romance is a later,
     courtship-framed arc (CHARACTERS "romance framing [proposal]: courtship-style"; cultural-care).
8. **Backing out:** leaving before picking a choice ends the sitting with no points and no slot spent
   `[Proposal — Kayed to decide]`.

### R5. Bond points and tiers (`BondService`, `BondRules`)
1. Every bond character has an integer **bond points** value, starting at 0.
2. `BondService.add(char_id, points)` changes it (M13). Points are clamped to `[0, P_max]`
   `[Proposal — Kayed to decide: P_max and whether points can go down]`.
3. `BondService.tier(char_id) -> int` returns the tier reached for the current points, read from the
   thresholds in `data/balance/bonds.tres` (M13). Balance numbers live in data, never in code
   (MASTER_PLAN §5.3).
4. Tier 0 exists (Mahra "Tiers 0–2"); tiers 1–5 exist for Mahra (`mahra.md`); romance is a separate
   step tied to commitment, not a points tier (GDD §1.2c: "unlocks when he **commits**"). M13 does
   **not** model romance.
5. A finished sitting applies, in one step: the choice's bond effect (plus any sitting gain,
   Formulas), marks the conversation seen, then spends the `social` slot through
   `Calendar.spend(&"social")` (evening → night).
6. **In M13 a tier change has no gameplay effect.** Tier scenes, skills and pair strength come in
   M22 (and M16 for the Rope). `BondService` emits a signal when points or tier change so later
   systems can listen (MASTER_PLAN §4 rule: systems talk through `GameState` and the `EventBus`).
   `[Proposal — Kayed to decide]` signal name and payload: `EventBus.bond_changed(char_id, points, tier)`.
7. **Player feedback** in M13: `[Proposal — Kayed to decide]`
   - **Option A (recommended):** words only — a short line after the sitting ("Mahra nods. She
     doesn't say goodnight, but she doesn't leave first, either."); points visible only in a debug
     panel.
   - **Option B:** a small visible bond indicator per character (no numbers).
8. Tiers that the story locks (Mahra tier 4 is "Ch3 (story-locked)", `mahra.md`) are M22's job.
   What M13 does if points pass a locked tier's threshold early: `[Proposal — Kayed to decide]`
   - **Option A (recommended):** nothing in M13 (no tier effects exist yet); M22 adds a per-tier
     story gate that holds `tier()` below a locked tier until its flag is set.
   - **Option B:** add a per-chapter points cap to `bonds.tres` now.

### R6. Persistence
1. Bonds live in `GameState.data["bonds"]`, which already exists with default `{}` and "no rules yet"
   (`design/gdd/save.md` §1; `scripts/logic/state_schema.gd`).
2. Project rule (CLAUDE.md): any new `GameState` key ⇒ bump `SaveMigrations.CURRENT`, add a migration,
   validation and a test. The `bonds` key is not new, but M13 gives it a shape and validation for the
   first time. `[Proposal — Kayed to decide]` treat that the same way: bump to the next schema
   version at build time (siblings M10–M12 may bump first), migrate old `{}` / unknown shapes to the
   new shape, validate, test.
3. `[Proposal — Kayed to decide]` Shape:
   `bonds = { <char_id>: { "points": int, "seen": [<conversation_id>, ...] } }`.
   Missing character = 0 points, nothing seen.
4. Character ids follow the existing id style: fighters reuse `Party.ROSTER` ids (`humaid`, `mahra`,
   `kayed`, `george`, `combat.md` R1); others use the same snake-case style (`umm_saif`)
   `[Proposal — Kayed to decide]`. Save files store ids only (MASTER_PLAN §5.3).
5. Saving happens only at safe spots (DECISIONS 2026-12-01); the majlis is **not** a save point unless
   Kayed decides otherwise. Bond changes reach disk with the next safe-spot save or the weekly
   checkpoint, and roll back with a rewind like the rest of `GameState` (save.md §7).

### R7. Cultural care (binding for all M13 content)
From `.claude/skills/cultural-care/SKILL.md` and `docs/story/WORLD.md`:
- The majlis is a respected social space of hospitality. Coffee and dates are hospitality, shown with
  dignity; they are presentation, **not a mechanic or minigame** `[Proposal — Kayed to decide]`.
- No religious practice, text or symbol appears as a mechanic, reward or decoration in the majlis.
- No Orientalist or "Arabian Nights" clichés in the room, the props or the writing; no "mysterious
  East" narration.
- Khaleeji names, dialect flavour used respectfully; never mock dialect or make characters the
  punchline of their own culture.
- Seating, who serves coffee, and how men and women share the gathering are the town's customs, which
  "are ours to define" (CHARACTERS) and Kayed's call; the sources already place Mahra and Alyazia in
  the majlis (`mahra.md`, `alyazia.md`). See Open Questions.
- Maitha does not appear in the majlis in M13; nothing here touches her Chapter 4 look.
- Nothing is copied from other games: no names, terms, structures or UI borrowed from any other
  game's relationship system (DECISIONS 2026-12-01; cultural-care "Reference material").

### States and transitions (majlis visit)

```
[Town, Evening] --enter majlis--> [Majlis: list of present people]
   [Majlis list] --leave--> [Town, Evening]            (no slot spent)
   [Majlis list] --pick person--> [Conversation]
   [Conversation] --back out before choice--> [Majlis list]   (nothing applied)  [Proposal]
   [Conversation] --pick choice--> [Reply] --end--> apply points, mark seen, spend `social`
                                                     → [Town, Night] (only sleep allowed)
```

---

## Formulas

All numbers in this section are **`[Proposal — Kayed to decide]`** unless marked sourced. They live in
`data/balance/bonds.tres` (sourced: M13 checklist; MASTER_PLAN §5.3).

### Variables

| Variable | Meaning | Type / range | Proposed default |
|---|---|---|---|
| `P_c` | bond points of character `c` | int, `0 ≤ P_c ≤ P_max` | starts 0 |
| `P_max` | points cap | int, 50–500 | 100 |
| `T` | tier thresholds `[t_1 … t_n]`, strictly increasing, `t_1 > 0` | ints, `t_n ≤ P_max` | `[10, 25, 45, 70, 100]` (n = 5, matching Mahra's tiers 1–5) |
| `G_sit` | gain for finishing a sitting (any choice) | int, 0–5 | 2 |
| `d_k` | bond effect of choice `k` in the conversation data | int, −3 … +3 (Option B) or 0 … +3 (Option A) | per choice |
| `G_repeat` | gain for a "quiet evening" after all conversations are seen (R4.6 A) | int, 0–2 | 1 |

### F1. Gain from one sitting

```
gain = G_sit + d_k                (a new conversation, choice k picked)
gain = G_repeat                   (quiet evening, no choices)
P_c' = clamp(P_c + gain, 0, P_max)
```
Sitting range with defaults: Option A (no negatives) `2 … 5`; Option B (`d_k ≥ −3`) `−1 … 5`.

### F2. Tier

```
tier(c) = number of thresholds t_i in T with t_i ≤ P_c        → 0 … n
```
Equal to a threshold counts as reached. A missing character has `P_c = 0` → tier 0.

### F3. Per-slot and per-day limits (sourced from the calendar)
- One sitting costs 1 slot (`COST[&"social"] = 1`) and can start only in the evening → at most one
  sitting per day (R1.6).
- Max majlis gain per day = `G_sit + max(d_k)` (defaults: 5).

### Worked example (defaults, Option A)
Mahra starts at `P = 0`, tier 0.
- Evening of day 3: conversation `mahra_01`, choice with `d = +2` → `gain = 2 + 2 = 4` → `P = 4`, tier 0.
- Day 5: `mahra_02`, choice `d = +1` → `gain = 3` → `P = 7`, tier 0.
- Day 6: `mahra_03`, choice `d = +3` → `gain = 5` → `P = 12` ≥ `t_1 = 10` → **tier 1**.
- Day 8: all three seen, quiet evening → `+1` → `P = 13`, tier 1.

**Rationale for the defaults.** With majlis alone, tier 1 takes 2–5 sittings with one person and tier 2
(`t_2 = 25`) takes roughly 6–12, so a single week of evenings (M14) can reach tier 1 with someone but
not tier 2. The MVP target "bond tiers 1–2 for the party" in Chapter 1 (MASTER_PLAN §8.1) is then
reached once shared work and gifts add their gains in M22. Real tier numbers are set in M21–M22
(GDD §3.1) and tuned in M41.

---

## Edge Cases

1. **Not evening.** Entering the majlis outside the evening is refused with the calendar's text "The
   majlis gathers in the evening." Nothing changes.
2. **Missed moon latched.** Refused with "The moon has passed." (calendar.md). Nothing changes.
3. **Back from the Well.** The player arrives in the evening of the same day (DECISIONS 2026-12-02);
   the majlis is open as usual.
4. **Second visit the same day.** After a sitting it is Night; `social` is refused. The list cannot be
   reached until the next evening.
5. **Leaving the list without picking.** No slot spent, no points. The player can still go to the
   majlis later that evening. `[Proposal]`
6. **Backing out mid-conversation before a choice.** Nothing applied, back to the list. `[Proposal]`
7. **Nobody present** (every presence rule fails). The room shows "The majlis is quiet tonight." and
   only Leave; no slot spent. (Cannot happen in M13: Mahra and Umm Saif are always present.)
   `[Proposal]`
8. **All conversations seen for a character.** Behaviour per R4.6 (Option A quiet evening or Option B
   greyed out). `[Proposal]`
9. **Points would go above `P_max` or below 0.** Clamped (F1). A clamped `add` still marks the
   conversation seen and spends the slot.
10. **`add` with an unknown character id** (not in the bond character data). Refused: no entry is
    created, an error is logged; returns false. `[Proposal]`
11. **`add(char_id, 0)`.** No change, no signal.
12. **Threshold reached exactly.** Counts as the tier (F2).
13. **Bad `bonds.tres`** (thresholds not strictly increasing, `t_1 ≤ 0`, or `t_n > P_max`). Caught by a
    data test in the gate; at runtime the service logs an error and treats tiers as 0. `[Proposal]`
14. **Bad conversation JSON** (missing id, fewer than 2 or more than 3 choices, unknown character).
    Caught by a loader test in the gate; at runtime the file is skipped with an error and the next
    valid conversation plays. `[Proposal]`
15. **Old save without bond data, or `bonds = {}`.** Migrates to the new shape (everyone 0, nothing
    seen); validation accepts it.
16. **Corrupt bonds in a save** (negative points, non-int, `seen` not an array). Validation rejects the
    save with a readable reason, like other keys (save.md §3). `[Proposal: reject rather than repair]`
17. **Bond entry for a character no longer in the data** (content removed). Kept in the save, ignored
    by the list, `tier()` still works from points. `[Proposal]`
18. **Rewind after game over.** Bonds return to the weekly checkpoint's values with the rest of
    `GameState` (save.md §7); conversations seen after the checkpoint can be seen again.
19. **Quit without saving after a sitting.** The gain is lost with everything else since the last
    save (saving only at safe spots, DECISIONS 2026-12-01).
20. **Story-locked tier passed early** (e.g. Mahra above `t_4` before Chapter 3). No effect in M13;
    handled by R5.8.
21. **A character absent for a scripted crisis** (GDD §7b). Their presence rule fails on those days;
    their points are untouched.
22. **Summer evening.** Open as usual (the summer rule closes only outdoor afternoon work).

---

## Dependencies

**This system uses:**

| System | What it needs | Doc | Back-reference |
|---|---|---|---|
| Calendar & time | `can_do(&"social")`, `spend(&"social")`, evening/night slots, missed-moon latch | `design/gdd/calendar.md` | calendar.md already lists "majlis (M13)" under planned dependents; mark it built and link this doc when M13 lands |
| Save & load | `GameState.data["bonds"]`, `StateSchema.validate`, `SaveMigrations` (schema bump), weekly checkpoint rollback | `design/gdd/save.md` | save.md lists `bonds` as "no rules yet"; needs a row for the new shape and a design-dependency line to this doc |
| Residents, seal & blueprints (M12) | who lives in town, if presence reads resident state | `design/gdd/residents-seal.md` (sibling draft) | add Majlis & bonds as a dependent |
| Town district & plots (M10) | where the majlis stands; whether it is a rebuildable building (R2 Option B) | `design/gdd/town-district.md` (sibling draft) | add Majlis & bonds as a dependent |
| Story flags (`GameState.set_flag`, `EventBus.flag_set`) | presence rules (arrivals, crises) | save.md §1, calendar.md | — |
| Combat — party | character ids (`Party.ROSTER`) | `design/gdd/combat.md` R1 | combat.md lists "Party / relationships (GDD §4): pair attacks tied to bonds"; add this doc as the bond source |

**Systems that will use this:**

| System | What it reads | Milestone |
|---|---|---|
| One full week (day loop) | evening → majlis, night summary may report bond changes | M14 (`design/gdd/one-week.md`, sibling draft) |
| Signatures I (Mahra's Rope) | link strength by bond | M16 (MASTER_PLAN §11) |
| Mentors & Humaid's skills | friends' battle skills learned through bonds | M21 |
| Bond tiers & gifts | `add` for shared work and gifts, `tier()` for tier scenes, bond skills, pair unlocks/strength, study evenings | M22 |
| Dialogue & cutscenes | replaces conversation v0; conditions read bond tiers / flags | M23 |
| Endings / story | bonds → elders' confessions, descendant's trust → the Pact ending (GDD §8) | chapter milestones |

**Design dependencies:** GDD §4 (all three layers), §5 (slots), §3.1 and §1.2c (what bonds unlock
later), §8 (core loop).

**Content dependencies:** `data/balance/bonds.tres`; `data/conversations_v0/*.json` (3 for Mahra, 3
for Umm Saif); `scenes/town/majlis.tscn`.

---

## Tuning Knobs

All in `data/balance/bonds.tres` `[Proposal — Kayed to decide]`.

| Knob | Default | Safe range | Affects |
|---|---|---|---|
| `thresholds` (`T`) | `[10, 25, 45, 70, 100]` | strictly increasing, `t_1 ≥ 5`, `t_n ≤ P_max` | how many evenings each tier takes; pacing of tier scenes from M22 |
| `max_points` (`P_max`) | 100 | 50–500, ≥ `t_n` | headroom above the top tier |
| `sit_gain` (`G_sit`) | 2 | 0–5 | reward for showing up; at 0 only choices matter |
| choice effect range (`d_k`, in conversation data) | 0 … +3 | −3 … +3 | how much the right words matter vs just sitting |
| `repeat_gain` (`G_repeat`) | 1 | 0–2 | whether repeating evenings with someone is worth a slot |
| number of tiers (`n`, = length of `T`) | 5 | 3–6 per character (later per-character in `BondDef`, M22) | depth of each personal story |

Rule of thumb for tuning: a week of evenings spent on one person should reach tier 1 but not tier 2;
tier 2 should need shared work or gifts too (M22). Real values are set in M21–M22 and balanced in M41.

---

## Acceptance Criteria

Automated (GUT, `tests/logic/test_bond_rules.gd` and a majlis flow test; gate `bash tools/check.sh`):

1. **Tier from points:** with `T = [10, 25, 45, 70, 100]`, `tier` is 0 at 0 and 9 points, 1 at 10, 1 at
   24, 2 at 25, 5 at 100.
2. **Thresholds are data:** a test that injects a different threshold list gets different tiers with no
   code change.
3. **Clamp:** `add` that would pass `P_max` stores `P_max`; `add` that would go below 0 stores 0.
4. **Unknown id:** `add(&"nobody", 5)` returns false and creates no entry in `GameState.data["bonds"]`.
5. **Sitting applies once:** finishing a conversation with choice effect `d` adds exactly `G_sit + d`,
   marks the conversation seen, and moves the calendar from evening to night of the same day.
6. **One per day:** after a sitting, `Calendar.can_do(&"social")` returns "The majlis gathers in the
   evening." until the next evening.
7. **Outside the evening:** entering the majlis in the morning, afternoon or night is refused with the
   calendar's text; bonds and slot unchanged.
8. **No-cost leave:** leaving the list, or backing out before a choice, changes neither bonds nor slot.
9. **Order:** with Option A, Mahra's conversations play `mahra_01`, `mahra_02`, `mahra_03` in order,
   each once.
10. **Presence:** with a test character whose presence flag is unset, the list excludes them; after
    setting the flag the list includes them. Mahra and Umm Saif are listed on day 1.
11. **Content check:** every file in `data/conversations_v0/` loads, has a unique id, a known
    character and 2–3 choices; there are exactly 3 for `mahra` and 3 for `umm_saif`.
12. **Save:** a save → load round-trip keeps points and seen lists; a v10 save with `bonds = {}`
    migrates and validates; a save with negative or non-integer points is rejected with a reason.
13. **Rewind:** after a sitting, rewinding to the weekly checkpoint restores the checkpoint's bond
    values.
14. **Signal:** a change of points emits the bond-changed signal once with the new points and tier;
    `add(id, 0)` emits nothing.

Observed (run-and-observe rule; retained in `production/qa/evidence/`):

15. Screenshot of the majlis room with the present list (Mahra, Umm Saif), and one of a conversation
    showing its choices.
16. Kayed's playtest (M13): evening leads to the majlis; picking someone plays a conversation; bonds
    change (debug panel); he answers "does it feel cosy, do the choices feel like Humaid".
17. Cultural-care review of all six conversations and the room's props, checked against
    `.claude/skills/cultural-care/SKILL.md` before the milestone closes; any doubt flagged to Kayed.

---

## Open Questions

Each needs Kayed's decision. Recommended option first where there is one.

1. **Point scale and thresholds** (Formulas): `P_max = 100`, `T = [10, 25, 45, 70, 100]`, `G_sit = 2`,
   `G_repeat = 1` — accept, or set other values?
2. **Can a choice lower a bond?** A: never (effects 0 … +3). B: small negatives (−3 … +3) for choices
   that would hurt someone.
3. **Gain for just sitting** (`G_sit`): A: yes, showing up counts. B: 0, only the choice matters.
4. **Conversation order** (R4.5): A: fixed order per character. B: first unseen whose condition passes.
5. **After all conversations are seen** (R4.6): A: repeatable quiet evening with a small gain.
   B: listed but greyed out.
6. **Where the majlis is and whether it must be rebuilt** (R2; GDD §4 "rebuilt majlis"): A: stands from
   day 1, rebuilding is a later upgrade. B: a plot building that must be rebuilt first.
7. **When the slot is spent** (R2): A: when a sitting finishes (entering and leaving is free).
   B: on entering the majlis.
8. **Showing bond progress** (R5.7): A: words only, numbers in a debug panel. B: a small visible
   indicator per person.
9. **Story-locked tiers** (R5.8, Mahra tier 4 in Chapter 3): A: leave to M22's per-tier story gate.
   B: add a per-chapter cap now.
10. **Who counts for bonds** (R3.6; GDD §4 proposal): confirm the list (party, both romances, four
    elders, the descendant, mentors, key townsfolk) and whether minor townsfolk get a simpler meter.
11. **Companions after a Well trip** (R3.5): A: present in the evening. B: resting at home.
12. **Save shape and schema bump** (R6.2–R6.4): accept `{char_id: {points, seen}}`, a schema bump at
    build time, and rejecting corrupt bond data?
13. **Majlis customs** (R7): seating, who serves the coffee, and how the gathering is shared — the
    town's customs are ours to define; Kayed to set them before the room is dressed. Should coffee
    and dates stay pure presentation (recommended) rather than any mechanic?
14. **Umm Saif's test conversations** (R4.7): keep them warm and neutral in M13, or already plant one
    subtle, fair clue about the promise she hides?
15. **Signal** (R5.6): accept `EventBus.bond_changed(char_id, points, tier)`?
16. **Presence rule format** (R3.4): accept flag conditions plus optional chapter range?
