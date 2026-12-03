# Majlis & Basic Bonds — Design Document

## Changes 2026-12-03

Kayed decided these today (`docs/design/DECISIONS.md`, rows dated 2026-12-03). They override the
first draft.

- **The majlis starts in ruins.** Rebuilding it is an early town goal, done with the town's normal
  building system (plan it, pay materials, a builder works on it over days). No sittings until it
  stands again.
- **Bonds only go up.** No conversation choice ever lowers a bond.
- **Quiet evenings.** When someone has no new talks left, Humaid can still spend a quiet evening with
  them for a small gain.
- **Bonds are shown to the player** as a word and a number, plus that person's wishes on the district
  checklist. Finishing a wish on the checklist gives bond points.
- **The evening is a choice:** the majlis, or one town task.
- Several open questions are now answered (see Open Questions); new ones the decisions raise are
  added at the end, tagged `[Proposal — Kayed to decide]`.

**Kayed's answers, later on 2026-12-03** (DECISIONS rows "Majlis", "Bonds & rewind", "Daily flow
details"):

- **Before the majlis is rebuilt**, evenings offer **one town task or rest** — no sittings, no stand-in
  gathering (N1, R2.4).
- **The majlis is house-sized:** **8 work points** (about 2 days for Ustad Juma alone; twice that in
  summer), a **modest cost**, on a **fixed plot**; it can be **repaired but never replaced**.
  **"Rebuild the majlis" is a story goal** on the district checklist (N2, R2).
- **Every resident has wishes and a bond** — not only the main characters (N5, R3.6, R5.9).
- **Bond words confirmed:** Stranger · Known · Friendly · Close · Trusted · Like family (N6).
- **A weekly rewind takes back the bond points gained that week** — time goes back; no choice ever
  lowers a bond (N7, R6.6).
- **The bond view** lives in the **majlis guest list** and a **"People" page of the district view**, and
  shows the **points to the next tier** (N3, R5.7).
- **Status:** approved by Kayed; the questions still open are listed at the end.

---
**Status**: Approved by Kayed 2026-12-03 (remaining open questions listed)
**Milestone**: M13 (`docs/milestones/M13_majlis_bonds.md`)
**Date**: 2026-12-03
**Author**: drafted by Claude for Kayed (creative director, final say)
**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override anything older):
- `docs/design/GDD.md` v1.3 — §4 Relationships & romance (all three layers), §5 Calendar & time
  (daily slots), §3.1 bond skills, §1.2c pair attacks (bonds feed them later), §7b (no permanent loss),
  §7c Language & voice, §8 Core loop, §9 What makes this game ours
- `docs/design/DECISIONS.md` — 2026-11-30 relationships pillar, romance options are party members,
  study evenings, bond skills; 2026-12-01 saving only at safe spots; 2026-12-02 calendar;
  **2026-12-03 town building takes people and time, district view & checklist, majlis, daily rhythm**
- `docs/MASTER_PLAN.md` — §1 Vision, §2 Pillar 4, §4 Systems table (Bonds row), §5.3 data architecture,
  §8.1 MVP, §8.3 cut order, §11 M13 / M14 / M16 / M21 / M22 / M23
- `docs/milestones/M13_majlis_bonds.md` (scope); `M14_one_week.md`, `M22_bond_tiers_gifts.md`
  (only to mark what is out of scope)
- `docs/story/CHARACTERS.md`, `docs/story/CHAPTERS.md`, `docs/story/WORLD.md`,
  `docs/story/characters/mahra.md`, `humaid_maitha.md`, `obaid.md`, `alyazia.md`
- Built systems: `design/gdd/calendar.md`, `design/gdd/save.md`, `design/gdd/combat.md` (party)
- Siblings being revised in parallel (referenced, not redefined): `design/gdd/town-district.md`
  (construction: plans, builders, build time), `design/gdd/residents-seal.md` (district checklist and
  wishes), `design/gdd/one-week.md` (the day loop)
- `.claude/skills/cultural-care/SKILL.md` (mandatory for all majlis content)
---

> **How to read this draft.** Plain statements are rules the sources already set, with the source
> named. Anything the sources do not settle is marked **`[Proposal — Kayed to decide]`** with one or
> two options, and is repeated in **Open Questions**. Nothing tagged as a proposal is a rule until
> Kayed picks.

## Summary

The majlis of Al-Nadra lies in ruins when Humaid arrives. Rebuilding it is one of the town's first
goals. Once it stands, the town gathers there each evening over coffee and dates; Humaid chooses one
person to sit with and has a short conversation with two or three choices, and every choice moves
that person's bond up by some amount — never down. When someone has nothing new to say, Humaid can
still spend a quiet evening with them. Bonds are shown as a word and a number, and each person's
wishes appear on the district checklist; finishing a wish also raises the bond. M13 builds the
minimal version: the majlis room, a rule-based list of who is present, a temporary conversation
format, a `BondService` that stores points and reads tiers from data, a bond view, and three test
conversations each for Mahra and Umm Saif.

> **Quick reference** — Layer: `Feature` · Priority: `MVP` · Key deps: Calendar & time, Save & load,
> Town district (the majlis is a town building that must be rebuilt), Residents & seal (the district
> checklist and wishes)

---

## Overview

**Purpose.** Bonds are the fourth pillar ("Relationships & romance: shared work, majlis evenings,
gifts; Mahra and Obaid", MASTER_PLAN §2) and the third choice of the core loop: "go deeper (moon),
build (surge), or bond (evening)" (GDD §8). The majlis is the **daily hub** of that pillar: "Each
evening the town gathers in the rebuilt *majlis* over coffee and dates; choose who to sit with;
conversation choices shape bonds" (GDD §4). Kayed's 2026-12-03 decision makes "rebuilt" literal: the
majlis starts in ruins and rebuilding it is an early town goal.

**Scope of M13 (from the milestone checklist, updated by the 2026-12-03 decisions):**
- A majlis scene: grey-box room, cushions, coffee placeholder (`scenes/town/majlis.tscn`), reached
  only once the majlis building is rebuilt (R2).
- Evening slot → majlis, with a list of the characters present, rule-based: who is in town.
- Conversation v0: a temporary simple format (`data/conversations_v0/*.json`) with 2–3 choices and
  bond effects (never negative). It is replaced by the Dialogue Manager in M23.
- Quiet evenings with anyone whose conversations are used up (R4.6).
- `BondService` (`scripts/autoload/bond_service.gd`) with `add(char_id, points)` and
  `tier(char_id) -> int`; pure rules in `scripts/logic/bond_rules.gd`; thresholds and gains in
  `data/balance/bonds.tres`.
- A **bond view**: word + number per person, plus their wishes from the district checklist (R5.7).
- Three test conversations each for Mahra and Umm Saif.
- Tests for bond points and tiers (`tests/logic/test_bond_rules.gd`).

**Out of scope (pointers):**

| Not in M13 | Where it is built |
|---|---|
| **Rebuilding the majlis** as a construction job (plan, materials, builder, days) | Town construction system, `design/gdd/town-district.md`; M13 only reads "is the majlis rebuilt?" |
| **The district checklist and residents' wishes** (what a wish is, how it is completed) | `design/gdd/residents-seal.md`; M13 only gives the bond points when a wish completes (R5.9) |
| Bonds from other **shared work** (taking someone down the Well, crafting for them) | M22 ("Shared-work bond gains", `M22_bond_tiers_gifts.md`); GDD §4 core layer. Wishes on the checklist now cover part of this earlier (R5.9). |
| **Gifts**, likes/dislikes, occasions (GDD §4 light layer) | M22 |
| **Tier scenes** (tiered personal stories, e.g. Mahra's tier table in `mahra.md`) | M22 (story-scene stubs), content in chapter milestones |
| **Bond skills** (battle first, exploration later, GDD §3.1); pair unlocks and pair strength by tier (GDD §1.2c) | M22; Rope link strength reads bonds in M16 |
| **Romance** commitment, romance-tier pairs | M22 (romance-tier pairs), story content in chapters; never in M13 test conversations |
| **Study evenings** with Obaid (evening alternative to the majlis) | M22 (MASTER_PLAN §11, changelog v1.2) |
| **Mentor** trust and craft tiers | M21 (`MentorDef`) |
| **Dialogue Manager**, portraits, camera cutscenes, flag conditions in dialogue | M23 |
| Minor townsfolk "simpler friendship meter" (GDD §4 proposal) | dropped: every resident has a full bond (Kayed 2026-12-03, N5) |
| The day loop (town as the menu, day summary, sleep) that leads into the evening | M14 (`design/gdd/one-week.md`) |
| Tier numbers per character and final balance | M21–M22 (GDD §3.1: "tier numbers set in M21–M22"), tuned M41 |

**Design intent.**
- The evening always belongs to people (calendar.md Player Fantasy; DECISIONS 2026-12-02: coming back
  up from the Well = the evening of the same day, so a dungeon day still ends with an evening choice).
- One choice per evening is a real choice: sitting with Mahra tonight means not sitting with Umm Saif,
  and not doing a town task (DECISIONS 2026-12-03: evening = majlis or one town task).
- Rebuilding the majlis is the town's first shared act of welcome: the place where bonds grow is
  something Humaid helps put back (DECISIONS 2026-12-03).
- Bonds never fall. Effort with people is never wasted (DECISIONS 2026-12-03).
- The majlis is a place of welcome and belonging, drawn from lived Gulf hospitality, never exotic
  decoration (cultural-care).

---

## Player Fantasy

`[Proposal — Kayed to decide; drawn from the sources quoted]` In the first days the majlis is a
broken room the town walks past. Humaid places the plan, the old mason starts work, and a few evenings
later the lanterns are lit again. After a day in the dark or on a building site, Humaid steps into a
warm, lantern-lit room ("warm lantern-lit evenings in the majlis", MASTER_PLAN §1) where the town is
gathered over coffee and dates. He has "never stayed anywhere long enough to be anyone's friend, which
is why the majlis matters so much to him" (`humaid_maitha.md`). The player should feel what Humaid
feels: shy, grateful to be let in, and slowly becoming someone the town leans on. Choosing where to sit
is the small, nervous act of reaching out; the answers he gives sound like *him* — kind, apologetic,
honest (CHARACTERS: "nervous and kind-hearted ... apologises too much"). Kayed's playtest question
for M13 is exactly this: "Tell me if the majlis feels cosy and if the choices feel like *Humaid*" (M13
"How Kayed tests this").

What the player should **not** feel: that people are vending machines for points. The bond view shows
a word and a number (DECISIONS 2026-12-03), but the moment after a sitting is about the person (a look,
a warmer line). Because bonds only go up, the player never fears "picking wrong"; the choices are about
who Humaid is, and some answers simply mean more to that person than others.

---

## Detailed Rules

### R1. When the majlis is open (sourced, built)
1. The majlis is an **Evening** activity: "Evening = majlis and relationships" (GDD §5). The evening
   offers **the majlis or one town task** (DECISIONS 2026-12-03, daily rhythm). The town task side is
   owned by `design/gdd/town-district.md` and `design/gdd/one-week.md`.
2. The calendar already models it as the activity `social`: may start only in the evening; costs
   **1 slot** (evening → night); refusal text otherwise: "The majlis gathers in the evening."
   (`design/gdd/calendar.md`, Slots and activities; `scripts/logic/calendar_rules.gd`).
3. While a missed moon is latched, every activity is refused with "The moon has passed."
   (calendar.md), so the majlis cannot be entered.
4. Coming back up from the Well puts the player in the evening of the same day, so the majlis is
   open after a dungeon trip (DECISIONS 2026-12-02, Kayed confirmed).
5. Seasons do not close the evening: the summer rule only closes outdoor work on summer afternoons
   (GDD §5; calendar.md R4; DECISIONS 2026-12-03: workers don't work summer afternoons).
6. **Consequence of R1.1–R1.2:** at most **one majlis sitting per in-game day**, and a sitting means
   no town task that evening. After it the slot is Night: day summary, then sleep (DECISIONS
   2026-12-03; `design/gdd/one-week.md`).
7. **New (2026-12-03):** the majlis is open only once it has been **rebuilt** (R2). Before that, the
   `social` activity is refused with `[Proposal — Kayed to decide]` "The majlis is still in ruins."

### R2. The majlis building: starts in ruins (Kayed, 2026-12-03)
1. **The majlis starts in ruins; rebuilding it is an early town goal** (DECISIONS 2026-12-03). It is
   a town building rebuilt through the town construction system in `design/gdd/town-district.md`:
   the player places a plan (free), fills its **site crate** by hand from the bag or with one "fill
   from storeroom" button (crate contents are reserved for it; work starts once the word is given, the
   crate is full and a builder is free, otherwise the plan waits; organising costs no slot), the mason
   **Ustad Juma** works on it over days, helpers speed up big buildings, Humaid
   can help for a slot, and summer is slower because workers don't work afternoons (DECISIONS
   2026-12-03, town building). This document does not redefine any of that.
2. The ruined majlis stands on its own **fixed plot** in the district from day 1 (the town's majlis has
   always been there; it is broken, not missing). **It is house-sized: 8 work points** — about 2 days
   for Ustad Juma alone, about 4 in summer (morning shifts only) — with a **modest material cost**
   (Kayed, 2026-12-03 "Majlis"; answers N2). As a medium building it takes up to 2 helpers and Humaid's
   help (`town-district.md`), so it can stand by the middle of week 1 even in summer. `[Proposal —
   Kayed to decide]` (N10) "modest" = about what one first delve brings home; exact materials live in
   town-district.md's building data.
3. **"Rebuild the majlis" is a story goal on the district checklist** (Kayed, 2026-12-03 "Majlis"; rules
   in `design/gdd/residents-seal.md`). Like every story goal it adds to the seal while ticked and may
   unlock a building once (`residents-seal.md` R8.4).
4. **Before it is rebuilt:** no majlis sittings and no stand-in gathering. The evening offers **one town
   task or rest** (Kayed, 2026-12-03 "Majlis"; answers N1). Bonds can still grow from residents' wishes
   on the checklist (R5.9).
5. **Repairable, never replaceable** (Kayed, 2026-12-03 "Majlis"): the majlis plot is fixed; the
   majlis can be **repaired** (rebuilt from ruins, or mended later if damaged) but **never replaced** by
   another building, because the evening hub must always exist. `[Proposal — Kayed to decide]` (N11):
   it also can't be removed, and the town's "replace/remove" menu entries are disabled on its plot with
   "The majlis stays." Whether it can be upgraded later is open (N11).
6. M13 build order: M10 (town district) and its construction system come before M13, so M13 uses the
   real rebuild. For playtests and tests that start later, "New game (debug)" can start with the
   majlis rebuilt `[Proposal — Kayed to decide]`.
7. Entering the room does **not** spend the slot. The slot is spent only when a sitting or quiet
   evening finishes (R5). `[Proposal — Kayed to decide]` (the alternative is to spend it on entry).

### R3. Who is present ("rule-based: who's in town", M13)
1. Each character who can be sat with has a **presence rule** in data. The list shows everyone whose
   rule passes tonight.
2. The sources fix who is in town and when:
   - **Umm Saif and Mahra** are in Al-Nadra from the prologue (CHAPTERS: Mahra hauls Humaid out;
     he wakes in Umm Saif's house) → present from the first evening the majlis stands.
   - The Well quarter (Fereej al-Bir) has many townsfolk living there from day 1 (10 people on day 1),
     more coming home as rescued lost people, about 15–20 residents when fully built (DECISIONS
     2026-12-03). **Every resident has wishes and a bond** (Kayed, 2026-12-03 "Majlis"); which of them
     have conversations to sit with follows R3.6 and R4.6.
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
6. **Who counts for bonds** (Kayed, 2026-12-03 "Majlis"; answers N5 as option B): **every resident**
   has a bond and wishes, plus the party, both romances, the four elders, the prisoners' descendant
   and mentors (GDD §4). There is no separate "simpler friendship meter" for minor townsfolk — they use
   the same bond points and tiers. M13 still ships **conversations** only for Mahra and Umm Saif;
   `[Proposal — Kayed to decide]` (N12) other residents appear on the majlis guest list with their word
   + number, and sitting with someone who has no conversation yet plays a quiet evening (R4.6).

### R4. Sitting with someone (conversation v0)
1. Humaid picks **one** present person to sit with (GDD §4: "choose who to sit with"; M13 playtest:
   "sit with Mahra, then another night with Umm Saif").
2. A short conversation plays in the **v0 format** (temporary; replaced by the Dialogue Manager in
   M23, MASTER_PLAN §5.3). It has lines, then **2–3 choices** (M13), each with a bond effect and a
   short reply. **Every choice's effect is 0 or more** (bonds only go up, DECISIONS 2026-12-03).
3. English only; Arabic words transliterated (al-bir, majlis, *gahwa*...), Arabic script only as
   decoration (GDD §7c).
4. No full voice acting; at most short barks later (GDD §7c proposal).
5. Which conversation plays: `[Proposal — Kayed to decide]`
   - **Option A (recommended):** each character's conversations play **in a fixed order**, each once;
     the next unseen one plays.
   - **Option B:** pick the first unseen conversation whose condition (min tier / chapter) passes.
6. **Quiet evening (decided, Kayed 2026-12-03).** When a character has no unseen conversation left,
   Humaid can still spend a **quiet evening** with them: a short repeatable exchange with no choices
   and a small gain (`G_repeat`, Formulas). It costs the evening like a sitting. The list marks such a
   person so the player knows there is nothing new (e.g. "a quiet evening") `[Proposal — Kayed to
   decide: the marker text]`. The quiet-evening lines come from a small per-character pool, picked in
   order and looping `[Proposal — Kayed to decide]`.
7. **Voice rules from the sources** (content, not code):
   - Mahra is at tiers 0–2 in Chapter 1: "ice" — short, flat sentences, no visible warmth yet
     (`mahra.md`: "Tiers 0–2: ice"). M13 test conversations stay in this register.
   - Umm Saif is the kindest elder, feeds Humaid and calls him "my son" (CHARACTERS). She is also the
     traitor; clues before the reveal must be "subtle, fair" (CHARACTERS, proposal). Whether the M13
     test conversations carry clues is an Open Question.
   - Humaid's choices are nervous and kind, never cruel or smug (CHARACTERS). Since no choice lowers a
     bond, a "weaker" choice is one that means less to that person (effect 0 or +1), not one that
     hurts them.
   - No romance content and no courtship lines in M13 test conversations; romance is a later,
     courtship-framed arc (CHARACTERS "romance framing [proposal]: courtship-style"; cultural-care).
8. **Backing out:** leaving before picking a choice ends the sitting with no points and no slot spent
   `[Proposal — Kayed to decide]`. A quiet evening has no choice to back out of; it applies when its
   lines end.

### R5. Bond points, tiers and the bond view (`BondService`, `BondRules`)
1. Every bond character has an integer **bond points** value, starting at 0.
2. **Bonds only go up** (DECISIONS 2026-12-03). `BondService.add(char_id, points)` accepts only
   `points ≥ 0`; a negative value is refused (returns false, logs an error, changes nothing). Points
   stop at `P_max` `[Proposal — Kayed to decide: P_max]`. Stopping at the cap is not "going down".
3. `BondService.tier(char_id) -> int` returns the tier reached for the current points, read from the
   thresholds in `data/balance/bonds.tres` (M13). Balance numbers live in data, never in code
   (MASTER_PLAN §5.3). Because points never fall during play, a tier once reached is never lost.
4. Tier 0 exists (Mahra "Tiers 0–2"); tiers 1–5 exist for Mahra (`mahra.md`); romance is a separate
   step tied to commitment, not a points tier (GDD §1.2c: "unlocks when he **commits**"). M13 does
   **not** model romance.
5. A finished sitting applies, in one step: the choice's bond effect (plus the sitting gain,
   Formulas), marks the conversation seen, then spends the `social` slot through
   `Calendar.spend(&"social")` (evening → night). A finished quiet evening applies `G_repeat` and
   spends the slot the same way.
6. **In M13 a tier change has no gameplay effect.** Tier scenes, skills and pair strength come in
   M22 (and M16 for the Rope). `BondService` emits a signal when points or tier change so later
   systems can listen (MASTER_PLAN §4 rule: systems talk through `GameState` and the `EventBus`).
   `[Proposal — Kayed to decide]` signal name and payload: `EventBus.bond_changed(char_id, points, tier)`.
7. **Bond view (decided, Kayed 2026-12-03):** for each bond character the player sees
   - a **word** for the current tier — **Stranger · Known · Friendly · Close · Trusted · Like family**
     (Kayed, 2026-12-03 "Majlis"; answers N6),
   - the **number**: bond points **and the points needed for the next tier** (Kayed, 2026-12-03 "Bonds &
     rewind"; answers that part of N3),
   - **their wishes on the district checklist** (the active one and those done), read from the checklist
     owned by `design/gdd/residents-seal.md` (one wish at a time from a chain of 1–3).
   **Where it lives** (Kayed, 2026-12-03 "Bonds & rewind"; answers N3 as option A): in the **majlis
   guest list** (next to each name) and on a **"People" page of the district view** (the same district
   view that shows the checklist). After a sitting the warm reply line still plays first; the number
   update shows after it.
8. Tiers that the story locks (Mahra tier 4 is "Ch3 (story-locked)", `mahra.md`) are M22's job.
   What M13 does if points pass a locked tier's threshold early: `[Proposal — Kayed to decide]`
   - **Option A (recommended):** nothing in M13 (no tier effects exist yet); M22 adds a per-tier
     story gate that holds `tier()` below a locked tier until its flag is set. Note: with the bond
     view now visible, the word shown follows the gated tier, so the player sees no tier jump that is
     later held back.
   - **Option B:** add a per-chapter points cap to `bonds.tres` now.
9. **Wishes give bond points (decided, Kayed 2026-12-03).** When a resident's wish on the district
   checklist is completed (rules in `design/gdd/residents-seal.md`), that resident's bond gains
   `G_wish` points through `BondService.add`. This document owns only the bond gain; what a wish is,
   how it is offered and how it completes are the checklist's rules. `[Proposal — Kayed to decide]`
   `G_wish` lives in `bonds.tres` (one value for all wishes in M13; per-wish values later).
   Every resident has a bond (R3.6), so every resident's wish gives bond points. The points are given
   **once**, the first time the wish is ticked; if the wish's tick is later lost (its condition breaks,
   `residents-seal.md` R8.2) the points stay, and re-ticking gives nothing more.

### R6. Persistence
1. Bonds live in `GameState.data["bonds"]`, which already exists with default `{}` and "no rules yet"
   (`design/gdd/save.md` §1; `scripts/logic/state_schema.gd`).
2. Project rule (CLAUDE.md): any new `GameState` key ⇒ bump `SaveMigrations.CURRENT`, add a migration,
   validation and a test. The `bonds` key is not new, but M13 gives it a shape and validation for the
   first time. `[Proposal — Kayed to decide]` treat that the same way: bump to the next schema
   version at build time (siblings M10–M12 may bump first), migrate old `{}` / unknown shapes to the
   new shape, validate, test.
3. `[Proposal — Kayed to decide]` Shape:
   `bonds = { <char_id>: { "points": int, "seen": [<conversation_id>, ...], "quiet": int } }`
   (`quiet` = index of the next quiet-evening line, R4.6). Missing character = 0 points, nothing seen.
4. Character ids follow the existing id style: fighters reuse `Party.ROSTER` ids (`humaid`, `mahra`,
   `kayed`, `george`, `combat.md` R1); others use the same snake-case style (`umm_saif`)
   `[Proposal — Kayed to decide]`. Save files store ids only (MASTER_PLAN §5.3).
5. Whether the majlis is rebuilt is **town state**, saved by the town construction system
   (`design/gdd/town-district.md`), not in `bonds`.
6. Saving happens only at safe spots (DECISIONS 2026-12-01); the majlis is **not** a save point unless
   Kayed decides otherwise. Bond changes reach disk with the next safe-spot save or the weekly
   checkpoint, and roll back with a rewind like the rest of `GameState` (save.md §7). **A weekly rewind
   takes back the bond points gained that week** (Kayed, 2026-12-03 "Bonds & rewind"; answers N7 as
   option A): it is time going back, not a bond going down — no choice ever lowers a bond. The week is
   replayed and the same evenings can be spent again.

### R7. Cultural care (binding for all M13 content)
From `.claude/skills/cultural-care/SKILL.md` and `docs/story/WORLD.md`:
- The majlis is a respected social space of hospitality. Coffee and dates are hospitality, shown with
  dignity; they are presentation, **not a mechanic or minigame** `[Proposal — Kayed to decide]`.
- The ruined majlis is shown as a community space fallen into disrepair and lovingly rebuilt — loss
  and repair, never a spooky or exotic ruin.
- No religious practice, text or symbol appears as a mechanic, reward or decoration in the majlis.
- No Orientalist or "Arabian Nights" clichés in the room, the props or the writing; no "mysterious
  East" narration.
- Khaleeji names, dialect flavour used respectfully; never mock dialect or make characters the
  punchline of their own culture.
- Seating, who serves coffee, and how men and women share the gathering are the town's customs, which
  "are ours to define" (CHARACTERS) and Kayed's call; the sources already place Mahra and Alyazia in
  the majlis (`mahra.md`, `alyazia.md`). See Open Questions.
- Bond words (R5.7) and quiet-evening lines are checked with the cultural-care skill before they ship.
- Maitha does not appear in the majlis in M13; nothing here touches her Chapter 4 look.
- Nothing is copied from other games: no names, terms, structures or UI borrowed from any other
  game's relationship or town-request system (DECISIONS 2026-12-01; DECISIONS 2026-12-03 — another
  game's checklist was cited as inspiration only; cultural-care "Reference material").

### States and transitions (evening, majlis visit)

```
[Town, Evening] --majlis still in ruins--> refused "The majlis is still in ruins."  [Proposal text]
[Town, Evening] --one town task--> (town-district.md / one-week.md) --> [Town, Night]
[Town, Evening] --enter rebuilt majlis--> [Majlis: list of present people, bond word + number]
   [Majlis list] --leave--> [Town, Evening]            (no slot spent)
   [Majlis list] --pick person with unseen talk--> [Conversation]
   [Majlis list] --pick person, talks used up--> [Quiet evening] --end--> +G_repeat, spend `social`
   [Conversation] --back out before choice--> [Majlis list]   (nothing applied)  [Proposal]
   [Conversation] --pick choice--> [Reply] --end--> apply points, mark seen, spend `social`
[Town, Night] --> day summary --> sleep   (one-week.md)
```

---

## Formulas

All numbers in this section are **`[Proposal — Kayed to decide]`** unless marked sourced. They live in
`data/balance/bonds.tres` (sourced: M13 checklist; MASTER_PLAN §5.3).

### Variables

| Variable | Meaning | Type / range | Proposed default |
|---|---|---|---|
| `P_c` | bond points of character `c` | int, `0 ≤ P_c ≤ P_max`, never decreases in play (sourced: DECISIONS 2026-12-03) | starts 0 |
| `P_max` | points cap | int, 50–500 | 100 |
| `T` | tier thresholds `[t_1 … t_n]`, strictly increasing, `t_1 > 0` | ints, `t_n ≤ P_max` | `[10, 25, 45, 70, 100]` (n = 5, matching Mahra's tiers 1–5) |
| `G_sit` | gain for finishing a sitting (any choice) | int, 0–5 | 2 |
| `d_k` | bond effect of choice `k` in the conversation data | int, **0 … +3** (sourced lower bound 0: bonds only go up) | per choice |
| `G_repeat` | gain for a quiet evening (talks used up; sourced: "small gain") | int, 1–2 (≥ 1 so it is a gain; ≤ `G_sit` so new talks are worth more) | 1 |
| `G_wish` | gain when one of `c`'s wishes on the district checklist is completed for the first time (sourced: wishes give bond points, once only) | int, 2–10 | 4 |
| `WORDS` | bond word per tier, index 0 … n | strings | Stranger · Known · Friendly · Close · Trusted · Like family (**confirmed by Kayed 2026-12-03**) |

### F1. Gain from one evening

```
gain = G_sit + d_k                (a new conversation, choice k picked)      → 2 … 5
gain = G_repeat                   (quiet evening, no choices)                → 1
P_c' = min(P_c + gain, P_max)     (gain ≥ 0 always; no lower clamp needed)
```

### F2. Gain from a wish

```
P_c' = min(P_c + G_wish, P_max)   (once per wish, on its first tick only)    → +4
```
A wish whose tick is lost and later regained gives nothing the second time (`residents-seal.md` R8.2).
Wishes do not cost the evening themselves; the work they need costs whatever the town or dungeon
task costs (owned by `residents-seal.md` / `town-district.md`).

### F3. Tier and word

```
tier(c) = number of thresholds t_i in T with t_i ≤ P_c        → 0 … n
word(c) = WORDS[tier(c)]
to_next(c) = t_{tier(c)+1} − P_c   (shown in the bond view — Kayed 2026-12-03; not shown at tier n)
```
Equal to a threshold counts as reached. A missing character has `P_c = 0` → tier 0.

### F4. Per-day limits (sourced from the calendar and the 2026-12-03 daily rhythm)
- One sitting or quiet evening costs 1 slot (`COST[&"social"] = 1`) and can start only in the
  evening → at most one per day (R1.6), and only once the majlis is rebuilt (R2).
- Max majlis gain per day = `G_sit + max(d_k)` (defaults: 5). Wishes add on top (F2), with no daily
  cap from this system.

### Worked example (defaults; week 1, majlis rebuilt on day 4 as in `one-week.md`'s sample week)
Mahra starts at `P = 0`, "Stranger" (tier 0).
- Days 1–3: the majlis is in ruins. Plan placed and its crate filled on day 1; it needs **8 work points**;
  summer = morning shifts only. Day 2: Ustad Juma 2 + Humaid's help 1 + a neighbour helping 1 = 4; day 3:
  Juma 2 + the neighbour 1 = 7; day 4 morning: Juma 2 → 9 ≥ 8 → **rebuilt on day 4**
  (`town-district.md` F2). Juma alone would take 4 summer mornings (days 2–5). No sittings yet. `P = 0`.
- Evening of day 4: conversation `mahra_01`, choice with `d = +2` → `gain = 2 + 2 = 4` → `P = 4`, tier 0.
- Day 6: the evening town task completes Mahra's wish on the checklist → `+G_wish = 4` → `P = 8`. The bond
  view shows "Stranger · 8 (2 to the next)".
- Day 7: `mahra_02`, choice `d = +1` → `gain = 3` → `P = 11` ≥ `t_1 = 10` → **tier 1** ("Known").
- Week 2: `mahra_03`, `d = +3` → `+5` → `P = 16`; later, all three seen → quiet evening → `+1` → `P = 17`.
- **Rewind instead:** had the party lost a field battle on day 7 before the sitting, the rewind to day 1
  would set Mahra back to `P = 0` (the week's points go with the week, R6.6); replaying the week can earn
  them again.

**Rationale for the defaults.** With the majlis alone, tier 1 takes 2–5 sittings with one person and
tier 2 (`t_2 = 25`) takes roughly 6–12. Because the majlis must be rebuilt first, week 1 has fewer
evenings in it (about 3–4 instead of 7), so majlis alone rarely reaches tier 1 in week 1; one
completed wish closes that gap (`G_wish = 4` ≈ one good sitting). Tier 2 in Chapter 1 (MVP target
"bond tiers 1–2 for the party", MASTER_PLAN §8.1) needs majlis + wishes over several weeks, and later
gifts and shared work (M22). `G_repeat = 1` keeps quiet evenings worth something without making them
as good as a new talk. Real tier numbers are set in M21–M22 (GDD §3.1) and tuned in M41.

---

## Edge Cases

1. **Not evening.** Entering the majlis outside the evening is refused with the calendar's text "The
   majlis gathers in the evening." Nothing changes.
2. **Majlis not yet rebuilt** (plan not placed, waiting for materials, or still being built). Entering
   is refused with "The majlis is still in ruins." `[Proposal text]`; no slot spent. The evening offers
   one town task or rest (decided, Kayed 2026-12-03).
3. **Majlis finishes during the day.** The construction system marks it rebuilt (town-district.md);
   the same evening it is open. If it finishes overnight, it is open from the next evening.
4. **Missed moon latched.** Refused with "The moon has passed." (calendar.md). Nothing changes.
5. **Back from the Well.** The player arrives in the evening of the same day (DECISIONS 2026-12-02);
   the majlis is open if rebuilt.
6. **Second visit the same day.** After a sitting it is Night; `social` is refused. The list cannot be
   reached until the next evening.
7. **Town task done in the evening.** It is Night; the majlis is refused for the day (evening = majlis
   **or** one town task, DECISIONS 2026-12-03).
8. **Leaving the list without picking.** No slot spent, no points. The player can still go to the
   majlis or do a town task later that evening. `[Proposal]`
9. **Backing out mid-conversation before a choice.** Nothing applied, back to the list. `[Proposal]`
10. **Nobody present** (every presence rule fails). The room shows "The majlis is quiet tonight." and
    only Leave; no slot spent. (Cannot happen in M13: Mahra and Umm Saif are always present.)
    `[Proposal]`
11. **All conversations seen for a character.** A quiet evening is offered (R4.6): `+G_repeat`, slot
    spent, no choices. Quiet evenings can repeat any number of evenings.
12. **Everyone's talks used up.** Every listed person offers a quiet evening; the majlis still works.
13. **Points would go above `P_max`.** Stopped at `P_max` (F1). The sitting still marks the
    conversation seen and spends the slot.
14. **Negative value passed to `add`** (bad data or code). Refused: returns false, logs an error,
    points unchanged (R5.2). A conversation file with a negative `d_k` fails the content test (AC11).
15. **`add` with an unknown character id** (not in the bond character data). Refused: no entry is
    created, an error is logged; returns false. `[Proposal]`
16. **`add(char_id, 0)`.** No change, no signal.
17. **Threshold reached exactly.** Counts as the tier (F3).
18. **Wish completed for someone without bond data.** Cannot happen in content: every resident has a
    bond (R3.6). If data is missing (a bug), no points are given, an error is logged, and the
    checklist's other rewards still apply (residents-seal.md).
19. **Wish completed at `P_max`.** No change; the wish still counts as done on the checklist.
20. **Two wishes for the same person completed on the same day.** Each gives `G_wish` once.
21. **Bad `bonds.tres`** (thresholds not strictly increasing, `t_1 ≤ 0`, `t_n > P_max`, `G_repeat < 1`,
    or `WORDS` length ≠ n + 1). Caught by a data test in the gate; at runtime the service logs an error
    and treats tiers as 0. `[Proposal]`
22. **Bad conversation JSON** (missing id, fewer than 2 or more than 3 choices, a negative effect,
    unknown character). Caught by a loader test in the gate; at runtime the file is skipped with an
    error and the next valid conversation plays. `[Proposal]`
23. **Old save without bond data, or `bonds = {}`.** Migrates to the new shape (everyone 0, nothing
    seen); validation accepts it.
24. **Corrupt bonds in a save** (negative points, non-int, `seen` not an array). Validation rejects the
    save with a readable reason, like other keys (save.md §3). `[Proposal: reject rather than repair]`
25. **Bond entry for a character no longer in the data** (content removed). Kept in the save, ignored
    by the list and the bond view, `tier()` still works from points. `[Proposal]`
26. **Rewind to the start of the week** (missed moon or a field loss — a field loss no longer offers
    Retry, DECISIONS 2026-12-03). Bonds return to the weekly checkpoint's values with the rest of
    `GameState` (save.md §7) — **the week's bond points are taken back** (decided, Kayed 2026-12-03,
    N7); conversations seen after the checkpoint can be seen again; if the majlis was rebuilt after the
    checkpoint, it is back in its checkpoint state too.
27. **Quit without saving after a sitting.** The gain is lost with everything else since the last
    save (saving only at safe spots, DECISIONS 2026-12-01).
28. **Story-locked tier passed early** (e.g. Mahra above `t_4` before Chapter 3). No effect in M13;
    handled by R5.8.
29. **A character absent for a scripted crisis** (GDD §7b). Their presence rule fails on those days;
    their points are untouched; their wishes stay on the checklist.
30. **Summer evening.** Open as usual (the summer rule closes only afternoon work).
31. **A wish's tick is lost** (its condition breaks, `residents-seal.md` R8.2). The bond points it gave
    stay; when it re-ticks, no second `G_wish`.
32. **Trying to replace or remove the majlis.** Refused — the plot is fixed (R2.5); `[Proposal]` text
    "The majlis stays."
33. **The rebuilt majlis is damaged later** (e.g. by a surge, M19, if surges damage buildings). It can be
    repaired through the town construction system; `[Proposal — Kayed to decide]` (N11) sittings pause
    while it is damaged, and the evening offers one town task or rest as before it was rebuilt.
34. **A resident with no conversations is picked** (every resident has a bond, R3.6). A quiet evening
    plays (`+G_repeat`) — `[Proposal]` (N12).

---

## Dependencies

**This system uses:**

| System | What it needs | Doc | Back-reference |
|---|---|---|---|
| Calendar & time | `can_do(&"social")`, `spend(&"social")`, evening/night slots, missed-moon latch | `design/gdd/calendar.md` | calendar.md already lists "majlis (M13)" under planned dependents; mark it built and link this doc when M13 lands |
| Save & load | `GameState.data["bonds"]`, `StateSchema.validate`, `SaveMigrations` (schema bump), weekly checkpoint rollback | `design/gdd/save.md` | save.md lists `bonds` as "no rules yet"; needs a row for the new shape and a design-dependency line to this doc |
| Town district & construction (M10) | the majlis as a ruined building on a fixed plot; "is the majlis rebuilt?"; plans, builders, materials, build time | `design/gdd/town-district.md` (being revised in parallel) | add Majlis & bonds as a dependent; add the ruined majlis to the building data |
| Residents, seal & checklist (M12) | who lives in town; the district checklist; residents' wishes and a "wish completed" event; the district view that hosts the bond view | `design/gdd/residents-seal.md` (being revised in parallel) | add Majlis & bonds as a dependent: wish completion → `BondService.add(c, G_wish)`; "Rebuild the majlis" as a story goal |
| Story flags (`GameState.set_flag`, `EventBus.flag_set`) | presence rules (arrivals, crises) | save.md §1, calendar.md | — |
| Combat — party | character ids (`Party.ROSTER`) | `design/gdd/combat.md` R1 | combat.md lists "Party / relationships (GDD §4): pair attacks tied to bonds"; add this doc as the bond source |

**Systems that will use this:**

| System | What it reads | Milestone |
|---|---|---|
| One full week (day loop) | the evening choice (majlis or one town task); the day/week summary reports bond changes | M14 (`design/gdd/one-week.md`) |
| Residents & checklist | the bond view shows wishes from the checklist; the checklist shows bond rewards | M12 (`design/gdd/residents-seal.md`) |
| Signatures I (Mahra's Rope) | link strength by bond | M16 (MASTER_PLAN §11) |
| Mentors & Humaid's skills | friends' battle skills learned through bonds | M21 |
| Bond tiers & gifts | `add` for shared work and gifts, `tier()` for tier scenes, bond skills, pair unlocks/strength, study evenings | M22 |
| Dialogue & cutscenes | replaces conversation v0; conditions read bond tiers / flags | M23 |
| Endings / story | bonds → elders' confessions, descendant's trust → the Pact ending (GDD §8) | chapter milestones |

**Design dependencies:** GDD §4 (all three layers), §5 (slots), §3.1 and §1.2c (what bonds unlock
later), §8 (core loop); DECISIONS 2026-12-03 (town building, district view & checklist, majlis, daily
rhythm).

**Content dependencies:** `data/balance/bonds.tres`; `data/conversations_v0/*.json` (3 for Mahra, 3
for Umm Saif, plus quiet-evening lines for each); `scenes/town/majlis.tscn`; the ruined-majlis
building entry in the town building data (town-district.md).

---

## Tuning Knobs

All in `data/balance/bonds.tres` `[Proposal — Kayed to decide]` unless noted.

| Knob | Default | Safe range | Affects |
|---|---|---|---|
| `thresholds` (`T`) | `[10, 25, 45, 70, 100]` | strictly increasing, `t_1 ≥ 5`, `t_n ≤ P_max` | how many evenings and wishes each tier takes; pacing of tier scenes from M22 |
| `max_points` (`P_max`) | 100 | 50–500, ≥ `t_n` | headroom above the top tier |
| `sit_gain` (`G_sit`) | 2 | 0–5 | reward for showing up; at 0 only choices matter |
| choice effect range (`d_k`, in conversation data) | 0 … +3 | 0 … +5 (never negative — Kayed 2026-12-03) | how much the right words matter vs just sitting |
| `repeat_gain` (`G_repeat`) | 1 | 1 … `G_sit` | whether a quiet evening is worth the evening vs a town task |
| `wish_gain` (`G_wish`) | 4 | 2–10 | how much the checklist feeds bonds vs the majlis; at 10 wishes dominate |
| `tier_words` (`WORDS`, n + 1 entries) | Stranger · Known · Friendly · Close · Trusted · Like family (**confirmed by Kayed 2026-12-03**) | any plain-English words, checked with cultural-care | how the bond view reads; tone of the relationship display |
| number of tiers (`n`, = length of `T`) | 5 | 3–6 per character (later per-character in `BondDef`, M22) | depth of each personal story |
| Majlis size class, cost, build time | house-sized, **8 work points** (~2 days for Ustad Juma; ~4 in summer), modest cost — **fixed by Kayed 2026-12-03** | materials owned by `town-district.md` | how early in week 1 sittings begin; in summer it stands by about day 4 with Humaid's help once and one neighbour helping two mornings (2+1+1, 2+1, 2 = 9 ≥ 8), day 5 with Juma alone |

Rule of thumb for tuning: a week of evenings spent on one person, plus one of their wishes, should
reach tier 1 but not tier 2; tier 2 should need several weeks or gifts and shared work too (M22). Real
values are set in M21–M22 and balanced in M41.

---

## Acceptance Criteria

Automated (GUT, `tests/logic/test_bond_rules.gd` and a majlis flow test; gate `bash tools/check.sh`):

1. **Tier from points:** with `T = [10, 25, 45, 70, 100]`, `tier` is 0 at 0 and 9 points, 1 at 10, 1 at
   24, 2 at 25, 5 at 100.
2. **Thresholds are data:** a test that injects a different threshold list gets different tiers with no
   code change.
3. **Only up:** `add(c, -1)` returns false and leaves points unchanged; `add` that would pass `P_max`
   stores `P_max`.
4. **Unknown id:** `add(&"nobody", 5)` returns false and creates no entry in `GameState.data["bonds"]`.
5. **Sitting applies once:** finishing a conversation with choice effect `d` adds exactly `G_sit + d`,
   marks the conversation seen, and moves the calendar from evening to night of the same day.
6. **Quiet evening:** with all of Mahra's conversations seen, picking Mahra plays a quiet evening that
   adds exactly `G_repeat`, shows no choices, and moves evening to night; it can be repeated on the
   next evening.
7. **One per day:** after a sitting or quiet evening, `Calendar.can_do(&"social")` returns "The majlis
   gathers in the evening." until the next evening; after an evening town task, the majlis is likewise
   refused that day.
8. **Outside the evening:** entering the majlis in the morning, afternoon or night is refused with the
   calendar's text; bonds and slot unchanged.
9. **Ruins:** on a new game (majlis not rebuilt), entering the majlis in the evening is refused with
   the ruins text and spends nothing; after the town construction system marks it rebuilt, the same
   action opens the list.
10. **No-cost leave:** leaving the list, or backing out before a choice, changes neither bonds nor slot.
11. **Content check:** every file in `data/conversations_v0/` loads, has a unique id, a known
    character, 2–3 choices and **no negative effect**; there are exactly 3 for `mahra` and 3 for
    `umm_saif`, and each has at least one quiet-evening line.
12. **Order:** with Option A, Mahra's conversations play `mahra_01`, `mahra_02`, `mahra_03` in order,
    each once.
13. **Presence:** with a test character whose presence flag is unset, the list excludes them; after
    setting the flag the list includes them. Mahra and Umm Saif are listed the first evening the
    majlis stands.
14. **Wish gain:** emitting the checklist's "wish completed" event for Mahra (first tick) adds exactly
    `G_wish`; emitting it again for the same wish (a lost tick regained) adds nothing; every resident
    in `data/residents/` has bond data (content test).
15. **Bond view data:** for Mahra at 11 points the view model returns word "Known", number 11, 14
    to the next tier, and her wishes from the checklist (active and done); the same data is shown in
    the majlis guest list and on the district view's "People" page.
16. **Save:** a save → load round-trip keeps points, seen lists and the quiet-evening index; a save
    with `bonds = {}` from the previous schema migrates and validates; a save with negative or
    non-integer points is rejected with a reason.
17. **Rewind:** after a sitting and a wish gain, rewinding to the weekly checkpoint restores the
    checkpoint's bond values — the week's points are gone (decided, N7).
17b. **Majlis plot fixed:** replace / remove on the majlis plot are refused; a new game has the majlis
    in ruins on its plot with "Rebuild the majlis" listed as a story goal on the checklist; the majlis
    building data has 8 work points (medium).
18. **Signal:** a change of points emits the bond-changed signal once with the new points and tier;
    `add(id, 0)` emits nothing.

Observed (run-and-observe rule; retained in `production/qa/evidence/`):

19. Screenshots of: the ruined majlis in town; the rebuilt majlis room with the guest list (Mahra,
    Umm Saif) showing word + number + points to the next tier; a conversation showing its choices; a
    quiet evening; the district view's "People" page with a wish from the checklist.
20. Kayed's playtest (M13): the majlis is rebuilt through the town; the evening offers majlis or a
    town task; picking someone plays a conversation; the bond view's word and number change; he
    answers "does it feel cosy, do the choices feel like Humaid".
21. Cultural-care review of all six conversations, quiet-evening lines, bond words, and the room's
    props (ruined and rebuilt), checked against `.claude/skills/cultural-care/SKILL.md` before the
    milestone closes; any doubt flagged to Kayed.

---

## Open Questions

Each needs Kayed's decision. Recommended option first where there is one. Answered items keep their
original wording, with the answer added.

1. **Point scale and thresholds** (Formulas): `P_max = 100`, `T = [10, 25, 45, 70, 100]`, `G_sit = 2`,
   `G_repeat = 1` — accept, or set other values? *(Still open; `G_wish = 4` added, see N4.)*
2. **Can a choice lower a bond?** A: never (effects 0 … +3). B: small negatives (−3 … +3) for choices
   that would hurt someone.
   **ANSWERED (Kayed, 2026-12-03): A — bonds only go up.** No negative effects anywhere (R4.2, R5.2).
3. **Gain for just sitting** (`G_sit`): A: yes, showing up counts. B: 0, only the choice matters.
   *(Still open.)*
4. **Conversation order** (R4.5): A: fixed order per character. B: first unseen whose condition passes.
   *(Still open.)*
5. **After all conversations are seen** (R4.6): A: repeatable quiet evening with a small gain.
   B: listed but greyed out.
   **ANSWERED (Kayed, 2026-12-03): A — a quiet evening with a small gain** (`G_repeat`).
6. **Where the majlis is and whether it must be rebuilt** (R2; GDD §4 "rebuilt majlis"): A: stands from
   day 1, rebuilding is a later upgrade. B: a plot building that must be rebuilt first.
   **ANSWERED (Kayed, 2026-12-03): it starts in ruins and rebuilding it is an early town goal**, built
   with the town construction system (`town-district.md`) — closest to B. Size and cost: see N2.
7. **When the slot is spent** (R2.7): A: when a sitting finishes (entering and leaving is free).
   B: on entering the majlis. *(Still open.)*
8. **Showing bond progress** (R5.7): A: words only, numbers in a debug panel. B: a small visible
   indicator per person.
   **ANSWERED (Kayed, 2026-12-03): word + number + their wishes on the district checklist**, visible to
   the player. Where it lives: see N3.
9. **Story-locked tiers** (R5.8, Mahra tier 4 in Chapter 3): A: leave to M22's per-tier story gate.
   B: add a per-chapter cap now. *(Still open.)*
10. **Who counts for bonds** (R3.6; GDD §4 proposal): confirm the list (party, both romances, four
    elders, the descendant, mentors, key townsfolk) and whether minor townsfolk get a simpler meter.
    **PARTLY ANSWERED (Kayed, 2026-12-03, N5): every resident has wishes and a bond**, so there is no
    separate simpler meter for minor townsfolk. Still open: who besides residents (mentors, the
    descendant) and the per-character tier counts (M22).
11. **Companions after a Well trip** (R3.5): A: present in the evening. B: resting at home.
    *(Still open.)*
12. **Save shape and schema bump** (R6.2–R6.4): accept `{char_id: {points, seen}}`, a schema bump at
    build time, and rejecting corrupt bond data? *(Still open; shape now adds `quiet`, R6.3.)*
13. **Majlis customs** (R7): seating, who serves the coffee, and how the gathering is shared — the
    town's customs are ours to define; Kayed to set them before the room is dressed. Should coffee
    and dates stay pure presentation (recommended) rather than any mechanic? *(Still open.)*
14. **Umm Saif's test conversations** (R4.7): keep them warm and neutral in M13, or already plant one
    subtle, fair clue about the promise she hides? *(Still open.)*
15. **Signal** (R5.6): accept `EventBus.bond_changed(char_id, points, tier)`? *(Still open.)*
16. **Presence rule format** (R3.4): accept flag conditions plus optional chapter range?
    *(Still open.)*

**New questions raised by the 2026-12-03 decisions:**

- **N1. Evenings before the majlis is rebuilt** (R2.4).
  A (recommended): no sittings; the evening is one town task or rest; bonds grow only from wishes
  until it stands. B: a small stand-in gathering (e.g. in Umm Saif's courtyard) that offers quiet
  evenings only, so day-1 evenings still belong to people.
  **ANSWERED (Kayed, 2026-12-03): A — one town task or rest; no sittings.**
- **N2. The majlis as a building** (R2.2, R2.3, R2.5). A (recommended):
  house-sized (~2 working days, 1 builder), modest cost a first delve covers, on a fixed plot that can
  be rebuilt or upgraded but never replaced, listed as a story goal on the district checklist. B: big
  (3+ days, builder + helpers) as the first real project.
  **ANSWERED (Kayed, 2026-12-03): A — house-sized, 8 work points (~2 days for Ustad Juma), modest cost,
  fixed plot, can be repaired but never replaced; "Rebuild the majlis" is a story goal on the
  checklist.** (Upgrades were not part of the answer — see N11.)
- **N3. Where the bond view lives** (R5.7). A (recommended): word +
  number next to each name in the majlis list, and a "People" page of the district view with wishes.
  B: district view only. Also: show "points to the next tier" or only the total?
  **ANSWERED (Kayed, 2026-12-03): A — the majlis guest list and a "People" page of the district view,
  with the points to the next tier.**
- **N4. Wish bond gain** (R5.9, F2). `[Proposal — Kayed to decide]` `G_wish = 4` for every wish in M13
  (about one good sitting), per-wish values later — or a different number? Coordinate with the
  checklist rewards in `residents-seal.md`. *(Still open. Kayed confirmed wishes give bond points once
  only, never taken back.)*
- **N5. Who has wishes that give bond points** (R5.9, R3.6). A: only
  bond characters (party, elders, key townsfolk); other residents' wishes give the checklist's other
  rewards. B: every resident gets a simple bond so all wishes count.
  **ANSWERED (Kayed, 2026-12-03): every resident has wishes and a bond** (B, using the same bond
  points and tiers).
- **N6. Bond words** (Tuning Knobs). "Stranger · Known · Friendly ·
  Close · Trusted · Like family" — accept, or choose others (one set for everyone, or per-character
  sets later)?
  **ANSWERED (Kayed, 2026-12-03): accepted — Stranger · Known · Friendly · Close · Trusted · Like
  family.**
- **N7. Does a week rewind take bonds back?** (R6.6, Edge 26).
  A (recommended): yes, like all `GameState` — it is time rewinding, not a bond going down, and keeps
  saves simple. B: bonds survive a rewind (people "remember"), which needs a split save and a new rule.
  **ANSWERED (Kayed, 2026-12-03): A — a weekly rewind takes back the bond points gained that week**
  (time goes back; no choice ever lowers a bond).
- **N8. Quiet-evening details** (R4.6). `[Proposal — Kayed to decide]` the list marker text ("a quiet
  evening"), and whether lines come from a small looping per-character pool (recommended) or one fixed
  line.
- **N9. Ruins refusal text** (R1.7). `[Proposal — Kayed to decide]` "The majlis is still in ruins." —
  accept or reword.

**New questions raised by Kayed's later 2026-12-03 answers:**

- **N10. The majlis's materials** (R2.2). `[Proposal — Kayed to decide]` "Modest cost" = about what
  one first delve brings home (e.g. in the range of a small house's cost), set in `town-district.md`'s
  building data — or a specific list?
- **N11. Damage and upgrades** (R2.5, Edge 33). `[Proposal — Kayed to decide]` The majlis can't be
  removed either (menu entries disabled, "The majlis stays."); if it is damaged later (surges, M19),
  sittings pause until it is repaired. Can it ever be upgraded (a bigger majlis), or only repaired?
- **N12. Residents without conversations** (R3.6, Edge 34). `[Proposal — Kayed to decide]` Every
  resident has a bond, but M13 writes conversations only for Mahra and Umm Saif. Do other residents
  appear on the guest list in M13 (sitting with them plays a quiet evening), or only once they have
  conversations?
- **N13. Cross-doc follow-up.** `town-district.md` Q32 still describes the majlis rebuild as a large,
  unique building outside the plots; Kayed's N2 answer makes it house-sized (medium, 8 work points) on a
  fixed plot. That doc's owner should mark Q32 answered to match.
