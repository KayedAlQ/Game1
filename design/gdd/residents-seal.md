# Residents, Seal & Town Blueprints — Design Document

## Changes 2026-12-03

Kayed's decisions of 2026-12-03 (`docs/design/DECISIONS.md`) are folded in. In plain words:

- **New names.** The plans Humaid draws from rooms in the dungeon are now **room sketches**. The word
  **blueprints** means only Al-Muhsin's town layout.
- **No hidden bonus.** Al-Muhsin's layout is simply a good layout. It gives no extra seal strength, so a
  town the player designs can be just as strong. The old "small seal bonus" idea is gone.
- **Home + one job.** Every resident needs a home and one job. People without a home or without a job
  weaken the district a little (a small, capped penalty — not a collapse).
- **A real neighbourhood.** The Well quarter (Fereej al-Bir) holds about 15–20 residents when full. Many
  live there from day 1; more come home as lost people rescued from the dungeon, Khalfan first.
- **Builders.** Some residents are builders, and construction needs them. Their job is building; the
  construction rules live in `town-district.md` and are only referenced here.
- **The district checklist (new).** The district view shows words, numbers and a checklist: each
  resident's wishes, the district's needs, story goals, and hidden bonus goals that unlock when the
  player finds certain things in the dungeon.
- **Checklist rewards.** Ticking an item gives seal strength, bond points with the resident it belongs
  to, and sometimes a new building to build. It never gives materials.
- **New seal formula.** Seal strength is now water gate × (70% how well people fit their homes and jobs
  + 30% checklist progress) − the small penalty. Worked example in Formulas.
- **Open Questions updated.** Answered questions are marked with their answer; new questions about
  wishes, hidden goals and builders are added at the end.

**Kayed's answers, later on 2026-12-03** (DECISIONS rows "Checklist details", "Seal", "Checklist rewards
& scope", and "Helpers" from the town GDD):

- **One wish at a time.** Each resident shows one wish from a chain of 1–3; the next appears when one is
  done (R8.5).
- **Hidden goals** are revealed by old drawings, inscriptions or family keepsakes found in the dungeon —
  never religious objects, never anything taken from graves — about 3–5 per district (R8.3).
- **Elders and children** don't need a job. They may take an optional **light role** (elders: storyteller
  or advisor; children: apprentice) for a small bonus (R4, F3).
- **Ticks can be lost.** If a ticked condition breaks (e.g. a home is removed), the tick and its seal
  share are lost until it is fixed. This **replaces** the old "ticks stay ticked" proposal (R8.2).
- **One-time rewards stay.** Bond points and new buildings from an item are given **once only** and never
  taken back; only the seal share goes up and down with ticks (R8.2, R8.4).
- **Seal weights confirmed:** 70% homes/jobs fit + 30% checklist (F6). Seal shown as **word + 0–100**:
  Crumbling / Fragile / Holding / Strong at 25 / 50 / 75 (R9).
- **Day 1:** the 10 residents of day 1 live in the 3 lived-in houses; some already have jobs (Ustad Juma the
  builder, Hamdan the falaj keeper), the others are jobless until workshops are built (R3).
- **Rewards:** story goals and some hidden goals unlock new buildings; wishes give bond points (R8.4).
- **Announcements:** a tick is announced at once and again in the day summary (R8.2).
- **Alignment** stays a hidden record for the endings only; it never touches the seal (R7).
- **Scope:** one checklist per district, plus a short town-wide list later (R8.6).
- **Helpers (from `town-district.md`):** a resident's own job **pauses** while they help on a site, and
  the helper list shows what each person is currently doing (R4b; old OQ 26).
- **Status:** approved by Kayed; the questions still open are listed at the end.

---
**Status**: Approved by Kayed 2026-12-03 (remaining open questions listed)
**Milestone**: M12 (`docs/milestones/M12_residents_seal.md`)
**Doc type**: New design (the system is not built yet)
**Date**: 2026-12-03
**Author**: Claude (draft) · Kayed decides

**Sources** (Kayed's decisions in `docs/design/DECISIONS.md` override everything older)
- `docs/design/DECISIONS.md` — the **2026-12-03** rows (real town scene and the Well quarter; town
  building takes people and time; half refund on replacing; falaj; naming; district view and
  checklist; majlis; daily rhythm) and the 2026-12-02 rows (built rooms + room sketches, lost people,
  no spoilers).
- `docs/design/GDD.md` v1.3: §2.1 (water + people = the seal), §2.1b (Al-Muhsin's blueprints and the
  ending), §2.2 (placement), §2.3 (withering), §3.1 (mentors from rebuilt workshops), §4 (bonds through
  shared work), §5 (town work = 1 slot), §7 (stipend, goods), §7b, §8 (core loop), §9 (what makes it ours).
- `docs/MASTER_PLAN.md` §4 (Town row, Endings row), §5.3 (`ResidentDef`, balance in `data/balance/`),
  §8.1 (MVP: one district with residents and the blueprint overlay), §11 (M10–M14, M19, M21, M22, M24,
  M32, M35).
- `docs/milestones/M10_town_greybox.md`, `M11_falaj_routing.md`, `M12_residents_seal.md`,
  `M13_majlis_bonds.md`.
- `docs/story/CHAPTERS.md` (Prologue letter, Ch1 first district by the blueprints, Ch1 surge, Ch3 burn and
  "never punished"), `docs/story/CHARACTERS.md` (Barghash as Al-Muhsin; elders; Bu Majid's family fortune),
  `docs/story/PLOT.md` (endings), `docs/story/WORLD.md` (the town is the seal; the Withering).
- Built docs: `design/gdd/dungeon-building.md` (R6 room sketches — called "room blueprints" there before
  this rename; R7 lost people; `scripts/logic/people.gd`), `design/gdd/inventory-salvage.md`,
  `design/gdd/calendar.md`, `design/gdd/save.md`, `design/gdd/systems-index.md` (#12).
- Siblings drafted in parallel: `design/gdd/town-district.md` (M10 — plots, buildings, **construction
  with builders and helpers**), `design/gdd/falaj-routing.md` (M11), `design/gdd/majlis-bonds.md` (M13).
- Cultural care: `.claude/skills/cultural-care/SKILL.md`.
---

> **How to read this draft.** Plain statements are rules the sources state. Anything marked
> **`[Proposal — Kayed to decide]`** is Claude's suggestion where the sources are silent or ambiguous;
> each one is listed again in **Open Questions**. Nothing marked as a proposal should be built until Kayed
> picks an option.

> **Naming (decided 2026-12-03).**
> - **Blueprints** — only Al-Muhsin's original layout of Al-Nadra (GDD §2.1b): a glowing, suggested
>   layout over the town district. **This system (M12).**
> - **Room sketches** — what Humaid draws from hand-made rooms in the dungeon (M08,
>   `dungeon-building.md` R6). **Built; not changed here.** (Whether the code's `blueprint_<kind>` flag
>   names are renamed is for that system's owner; this doc never uses "blueprint" for them.)
>
> The two share nothing in code or data.

## Overview

Al-Nadra was built as a seal, and rebuilding it re-forms that seal (WORLD.md; GDD §2.1). This system
turns the district that M10 (plots, buildings, construction) and M11 (falaj water) produce into the
numbers the rest of the game reads: **seal strength** per district and a hidden **blueprint
alignment** score. It adds **residents** — the 15–20 named people of the Well quarter (Fereej al-Bir),
many living there from day 1 and more coming home as lost people rescued from the dungeon (Khalfan
first). Each needs **a home and one job**; some are **builders** whom construction needs. It adds the
**district checklist**: residents' wishes, district needs, story goals and hidden bonus goals (revealed
by things found in the dungeon); ticking items gives seal strength, bond points and new buildings. The
**district view** shows all of this to the player as words, numbers and the checklist. Al-Muhsin's
**blueprints** appear as a ghost overlay (toggle **B**): a good layout, nothing more — it carries **no
hidden seal bonus**, so the player's own design can be just as strong. The game quietly records how
closely the town follows his design (water to the Well, his favoured families housed) for the ending
(M35). M12 builds this for district 1 only; surges, the economy, bonds, the Chapter 3 burn and the
endings read these numbers later.

> **Quick reference** — Layer: Feature · Priority: MVP · Key deps: Town district, plots & construction
> (M10), Falaj routing (M11), Dungeon building / lost people (M08), Majlis & bonds (M13), Save & load.

## Player Fantasy

*"I gave them their homes back, and I can feel the town hold."*

- **People, not counters.** Each resident is a named person with a craft, a household and things they
  wish for. Putting the potter back beside his kiln, with water at the door, and seeing his wish ticked
  is the reward (GDD §2.1 "people first"; §4 "bonds through shared work"). Residents are full people
  with dignity (cultural care), never props to be optimised.
- **A town you can read.** The district view says in plain words and numbers how the quarter is doing,
  and the checklist says what its people want next — the player always knows a next good thing to do.
  The town also *shows* it (colour, whispers, elders' remarks — later milestones).
- **Your design is as good as his.** The ghost layout glows and is an easy, sound plan (GDD §2.1b,
  §9.2), but it hides no advantage. A player who designs the quarter around its people's wishes can
  hold the seal just as strongly. Early blueprint work is never punished: it stays useful and can be
  reworked (CHAPTERS.md Ch3).
- **Discovery pays in town.** Something found deep in the dungeon can reveal a hidden goal back home —
  the dungeon and the town feed each other.
- **The redesign is the spine.** Where the water goes and who gets a home quietly shapes which ending
  the player earns (GDD §8, MASTER_PLAN §8.3 "never cut: the redesign→ending link").

Kayed's M12 playtest question is the test of this fantasy: *"Tell me if housing people feels
meaningful."*

## Detailed Rules

### R1. Scope of M12
- One district (the Well quarter, district 1 from M10), its residents, homes and jobs, its seal
  strength, its checklist, its alignment, the blueprint overlay and the district view (M12 checklist;
  DECISIONS 2026-12-03).
- **Out of scope** (pointer → owner): construction itself, builders' and helpers' assignment to sites,
  build times and material payment (`town-district.md`, M10); surges and withering using seal strength
  (M19, GDD §2.3); bonus funding, stipend and goods (M24, GDD §7); bond points themselves, the bond
  view and the majlis (M13, `majlis-bonds.md` — this system only *awards* bond points through the
  checklist); mentors returning with rebuilt workshops (M21, GDD §3.1); colour/whispers/remarks (later);
  the Chapter 3 burn removing the overlay (M32); ending gating on alignment (M35); more districts (M27+).

### R2. Residents (`ResidentDef`)
- Each resident is a `ResidentDef` resource in `data/residents/*.tres` with a stable string `id`
  (MASTER_PLAN §5.3: saves store ids, never paths).
- Every resident needs **a home and one job** (DECISIONS 2026-12-03). They also have water and likes
  (M12 checklist) and **wishes** (checklist items, R8).
- Proposed field shape `[Proposal — Kayed to decide]` (OQ 4):
  `id`, `display_name`, `home_type` (a housing building category from M10's `BuildingDef`),
  `work_type` (a work building category, or `builder`, R4b), `needs_water: bool`,
  `likes: Array[StringName]` (tags), `household_id` (optional: people who live together),
  `favoured: bool` (one of Al-Muhsin's chosen families, R6), `arrives: "day1" | "rescued"`,
  `person_id` (for rescued residents: the `People` id, e.g. Khalfan),
  `life_stage: "adult" | "elder" | "child"` (elders and children need no job, R4).
- **Roster.** The Well quarter holds **about 15–20 residents when full** (DECISIONS 2026-12-03); the
  town decision fixes **10 people on day 1** in 3 lived-in houses and **about 18 when full**. Known
  so far: **one builder, the mason Ustad Juma, living in town from day 1**; **Hamdan, the falaj keeper**,
  also in the Well quarter from day 1 (`falaj-routing.md`, `town-district.md`); **Khalfan the potter**,
  the first rescued resident. Everyone else's names, crafts and stories come from Kayed / the narrative
  team, following cultural care (Gulf names, real crafts, full people). Children are residents in their
  own right (they can take an apprentice role, R4), living in their household's home. (OQ 5.)

### R3. Where residents come from
- **Day 1 residents.** Many townsfolk live in the quarter from day 1 (DECISIONS 2026-12-03 — answers
  old OQ 6 as option A). **The 10 day-1 residents live in the 3 lived-in houses** M10 provides. **Some
  already have jobs** — Ustad Juma (builder) and Hamdan (falaj keeper) for certain; **the others are
  jobless until workshops are built** (DECISIONS 2026-12-03 "Seal"; answers old OQ 31). So the quarter
  opens with a small jobless penalty (F5) and early "give X a job" goals. Elders and children among them
  count as fine without a job (R4). Exactly who else has a job on day 1 is narrative data (OQ 5).
- **Rescued residents.** A lost person whose state is `home` (`People.state(id) == "home"`, M08 R7)
  becomes a resident ("home … a resident in M12", `scripts/logic/people.gd`). Khalfan is the first.
  A newly rescued resident arrives **unhoused and jobless** until the player assigns them (R4).
- A resident who has no home is **unhoused**; one with no job is **jobless**. Both weaken the district a
  little (F5).

### R4. Homes and jobs
- The player assigns residents to homes and jobs (M12 checklist; GDD §2.2: the player chooses *what*
  goes on each plot and *who* lives or works there).
- **One home and one job per resident** (DECISIONS 2026-12-03 — answers old OQ 7).
- Capacity comes from M10's `BuildingDef` housing/work slots. A building cannot take more residents than
  its slots.
- A home or workplace that is planned or under construction has no slots yet; only finished buildings
  take residents (construction: `town-district.md`).
- Whether assigning costs time is open (OQ 8). The daily-rhythm decision (evening = majlis **or one
  town task**) makes this sharper: `[Proposal — Kayed to decide]` assigning homes and jobs is **free**
  and does not use the evening's town task.
- Re-assigning is always allowed and refunds nothing (there is nothing to refund) — "never punished".
- **Elders and children** (`life_stage` elder / child) **don't need a job** (DECISIONS 2026-12-03
  "Checklist details"): they are never counted as jobless (F5). They need a home like everyone else.
- **Light roles (optional).** An elder may take the light role **storyteller** or **advisor**; a child
  may take **apprentice**. A light role is optional and gives a **small bonus** to that person's fit
  (F3, `l_bonus`). `[Proposal — Kayed to decide]` (OQ 34): a light role uses **no work slot** and needs
  no building of its own (an apprentice names an adult resident whose craft they learn); elders and
  children can't take a full job; one light role per person; changing it is free like any assignment.

### R4b. Builders and helpers (reference only)
- **Some residents are builders**; small buildings need a builder, big ones a builder plus any helpers
  (DECISIONS 2026-12-03). The full construction rules — who is needed, build times, summer afternoons,
  Humaid's help, material payment — are owned by **`town-district.md`** and are not repeated here.
- What this system needs from it:
  - A builder's **job is "builder"** (`work_type = builder`) and a builder **counts as employed**
    whether or not a site is active — Ustad Juma "has a job" on day 1 (DECISIONS 2026-12-03 "Seal").
    Whether a builder needs a workplace building (e.g. a mason's yard) is still open (OQ 26).
  - A resident who **helps** on a site has their **own job paused** while they help (DECISIONS
    2026-12-03 "Helpers", owned by `town-district.md`). The **helper list shows what each person is
    currently doing** (their job, or already helping elsewhere) so the player knows what they pause.
    `[Proposal — Kayed to decide]` (OQ 35): a paused job still **counts as their job** for fit (F3) and
    the penalty (F5) — helping the town never makes someone "jobless".
  - The more builders the quarter has, the more it can build at once — so housing and employing builders
    is itself useful, and "more builders" is a natural district need on the checklist (R8).

### R5. Wellbeing and seal strength
- Each **housed** resident has a **wellbeing score** (M12 checklist): how well what they have fits them
  (home type, job type, water, likes) — F3.
- What residents **lack** (no home, no job) is a separate, small, capped **penalty** (F5), so it
  weakens the district "a little" (DECISIONS 2026-12-03) whatever the district's size.
- **Checklist progress** (R8) adds to seal strength (F4).
- `SealRules.district_strength(district) -> float` = **water gate × (fit + checklist) − penalty**, the
  sourced shape "water coverage gate × wellbeing" extended by the checklist; numbers in
  `data/balance/seal.tres` (MASTER_PLAN §5.3).
- Water decides what a district can be: no water → no homes, gardens or workshops working, and the
  district is vulnerable (GDD §2.1). A building is simply **watered or dry** (DECISIONS 2026-12-03).
- People decide how strong it holds (GDD §2.1).
- **No blueprint bonus.** Nothing in the strength formula reads alignment or the ghost layout
  (DECISIONS 2026-12-03 — answers old OQ 14 as option A). Following the blueprints is strong only
  because it is a sensible layout.
- Seal strength is a pure function of saved state (plots, buildings, water, assignments, ticked
  checklist items); it is not itself stored. `[Proposal — Kayed to decide]` (OQ 10).

### R6. Blueprints (Al-Muhsin's layout) and the overlay
- Al-Muhsin's blueprints arrive in the Prologue with his letter (CHAPTERS.md Prologue 7). Whether M12
  gates the overlay on a story flag or shows it always until M26 adds the letter is OQ 11.
- **Toggle B** shows a **glowing ghost layout** over the district (GDD §2.1b; M12 checklist): which
  building the blueprints put on each plot, the channel route they draw (including to the Well), and
  which household they put in which home.
- Building is **one free system from day one**; the overlay is a suggestion only.
- **It is just a good layout — no hidden bonus** (DECISIONS 2026-12-03). It does not raise seal
  strength by itself, does not complete checklist items by itself, and a player's own design can be as
  strong.
- GDD §2.1b also says following it earns **bonus funding** (M24, visible money, not seal strength). In
  M12 this stays a **stub** that pays nothing. Whether visible funding survives the "no hidden bonus"
  decision is OQ 29.
- The blueprints route water **to the Well** (feeding Barghash) and **favour his chosen families**
  (GDD §2.1). Who those families are is OQ 13. Cultural care: "favoured" means *chosen by Al-Muhsin*
  (patronage), never a real tribe, lineage or sect, and never a judgement on those families as people.
- After the Chapter 3 burn the overlay is gone, but the player can still build that way (GDD §2.1b).
  Alignment tracking keeps working with or without the overlay (R7).

### R7. Blueprint alignment (`BlueprintAlignment`)
- The game records **blueprint alignment**: water sent to the Well and his favoured families housed
  (GDD §2.1b) → a **0–1 score, saved** (M12 checklist).
- It is a **hidden story record for the endings only, not a bonus**: no seal, checklist or reward
  formula reads it (DECISIONS 2026-12-03 "Checklist rewards & scope"; answers that part of OQ 29). Later use: the Pact ending needs a redesigned water network
  and people well housed (GDD §2.1b) — read by M35.
- Alignment is tracked whether or not the overlay is shown, and is **hidden from the player**
  (M12 checklist: "hidden from the player; debug-visible").

### R8. The district checklist (new, DECISIONS 2026-12-03)
Our own design (Kayed named another game's town-request list as inspiration only; nothing is copied).

**R8.1 Item kinds.** Each item is a `ChecklistItemDef` in `data/checklist/*.tres` with a stable `id`,
a `kind`, a plain-words `text`, a `condition` (a typed condition id + parameters, evaluated by a pure
function), optional `resident_id`, optional `reward_building_id`, and (hidden goals) a `reveal_flag`.

| Kind | Belongs to | Examples (illustrative; real items from Kayed / narrative) |
|---|---|---|
| **Wish** | one resident | Khalfan: "a home next to the pottery"; an elder: "a shaded seat by the falaj" |
| **District need** | the district | "every home watered"; "two builders living in the quarter"; "no one waiting for a home" |
| **Story goal** | the story | "rebuild the majlis" (it starts in ruins; an early town goal — DECISIONS 2026-12-03, `majlis-bonds.md`) |
| **Hidden bonus goal** | the district | revealed by an unlockable found in the dungeon (R8.3) |

**R8.2 Ticking** (DECISIONS 2026-12-03 "Checklist details", "Seal", "Checklist rewards & scope";
answers old OQ 22 and OQ 30):
- An item ticks **automatically** when its condition becomes true. A tick is **announced at once** with a
  short message **and again in the night's day summary**.
- **Ticks can be lost.** If a ticked item's condition later breaks (e.g. a home it needs is removed, a
  channel it needs is rerouted), the item **un-ticks** and its **seal share is lost** (it leaves `K_d`,
  F4) **until the condition is true again**, when it re-ticks by itself. *(This replaces the earlier
  "ticks stay ticked" proposal.)*
- **One-time rewards are given once only and never taken back.** The first time an item ticks, its
  bond points and any new building are given; losing the tick later does not remove them, and
  re-ticking does not give them again. Only the seal share goes up and down with the tick.
- `[Proposal — Kayed to decide]` (OQ 36): a **lost tick is announced** too (a short message naming what
  broke, and a line in the day summary), and the checklist shows the item as "lost — fix: …" rather than
  hiding it, so the player always knows how to win it back.

**R8.3 Hidden bonus goals** (DECISIONS 2026-12-03 "Checklist details"; answers most of old OQ 21):
- A hidden goal's `reveal_flag` is set by finding an **unlockable** in the dungeon: an **old drawing**,
  an **inscription**, or a **family keepsake**. Cultural care: **never a religious object** and **never
  anything taken from a grave**.
- About **3–5 hidden goals per district**.
- `[Proposal — Kayed to decide]` (OQ 37): before it is revealed the goal shows as a **"?????"** line on
  the checklist (same no-spoilers rule as the room-sketch build menu), so the player knows something is
  waiting below.
- A hidden goal's condition cannot tick before it is revealed, even if already true; it ticks on reveal
  if true then.
- Hidden goals are **bonus**: they are not needed to reach full checklist progress (F4), they make it
  easier.

**R8.4 Rewards** (DECISIONS 2026-12-03: seal strength, bond points, new buildings — not materials;
"Checklist rewards & scope"):
- **Seal strength** — via checklist progress `K_d` (F4), **only while the item is ticked**. Every kind
  contributes.
- **Bond points** — **wishes give bond points** with the resident they belong to, once (R8.2). The
  amount and the bond scale belong to `majlis-bonds.md`. `[Proposal — Kayed to decide]` (OQ 24): needs,
  story goals and hidden goals give no bond points.
- **New buildings** — **story goals and some hidden goals** unlock a new building (`reward_building_id`
  → the town build menu, `town-district.md`), once; it stays unlocked even if the tick is later lost.
  `[Proposal — Kayed to decide]` (OQ 25): district needs and wishes don't unlock buildings. Never
  materials, money or items.

**R8.5 Wishes over time** (DECISIONS 2026-12-03 "Checklist details"; answers old OQ 19): each
resident shows **one wish at a time** from a chain of **1–3 wishes**; when one is done (first ticked),
the next appears. A rescued resident's first wish appears when they come home. Every resident has
wishes and a bond (`majlis-bonds.md`). `[Proposal — Kayed to decide]` (OQ 33): if an earlier wish's tick
is lost after the next wish has appeared, the earlier wish comes back on the list as "lost — fix: …"
beside the active one (its seal share is out until fixed); the chain does not step back.

**R8.6 Scope** (DECISIONS 2026-12-03 "Checklist rewards & scope"; answers old OQ 32): **one checklist
per district**; a **short town-wide list** comes later (not in M12). The data shape keeps a
`district_id` on each item so a town-wide list (`district_id = ""`) can be added without a migration of
item ids `[Proposal]`.

### R9. District view (player-facing)
- Shows **words + numbers + the checklist** (DECISIONS 2026-12-03):
  - **Seal strength** as a **word + a number 0–100** (DECISIONS 2026-12-03 "Seal"; answers old OQ 28):
    0–24 *Crumbling*, 25–49 *Fragile*, 50–74 *Holding*, 75–100 *Strong* (strength × 100, rounded down).
  - **Water**: watered buildings / buildings needing water.
  - **People**: residents in the quarter, housed, with a job; names of anyone waiting for a home or a
    job.
  - **People**: also shows what each person is doing (job, light role, or helping on a site — job
    paused) `[Proposal]`.
  - **The checklist**, grouped by kind, ticked items kept visible; lost ticks shown as "lost — fix: …"
    (R8.2); hidden goals as "?????" until revealed (OQ 37); each wish names its resident.
- The bond view lives in the **majlis guest list** and a **"People" page of this district view**
  (`majlis-bonds.md`, DECISIONS 2026-12-03 "Bonds & rewind"); it lists each person's active wish from
  this checklist.
- **Alignment is not shown** to the player (R7); a debug panel shows it alongside the full formula
  terms (old OQ 15 answered: the player sees the district view; only alignment and raw terms are
  debug-only).

### R10. Saving
- Any new `GameState` key ⇒ bump `SaveMigrations.CURRENT`, add a migration, validation and a test
  (CLAUDE.md "Saves"). The `town` key exists since v0 with no rules yet (`save.md` §1).
- Proposed shape under `town` `[Proposal — Kayed to decide]` (OQ 10):
  `town.residents: {resident_id: {home: plot_id | "", work: plot_id | "builder" | "", role:
  "" | "storyteller" | "advisor" | "apprentice"}}`,
  `town.checklist_done: {item_id: day_first_ticked}` (= "rewards already given"; never removed),
  `town.wish_step: {resident_id: int}` (R8.5 chains), and `town.alignment: {district_id: float}`.
  Whether an item is **ticked now** is not stored: it is derived live (revealed, appeared, and condition
  true), so a lost tick comes back by itself when fixed. Revealed hidden goals are derived from their
  reveal flags (already saved by the dungeon), not stored twice. Ids are untrusted on load and checked against the
  roster, the checklist data and the district's plots (as `world.built` is, ADR-0005).
- The schema version is the next one after whatever M10/M11 add.

## Formulas

All formulas below are **`[Proposal — Kayed to decide]`** unless marked sourced. Sourced shape: "water
coverage gate × wellbeing" (M12 checklist); unhoused/jobless weaken the district *a little*, checklist
items give seal strength, and the blueprints give *no bonus* (DECISIONS 2026-12-03). **Confirmed by
Kayed 2026-12-03:** the overall shape `S = water × (70% fit + 30% checklist) − small penalty`
(`c_w = 0.30`), the 0–100 display and the band edges 25/50/75; elders/children need no job; light roles
give a small bonus; ticks can be lost. Other terms, weights and numbers remain proposals. All numbers live in `data/balance/seal.tres`.

### F1. Water coverage of a district
```
W_d = watered_d / water_needing_d          (W_d = 0 if water_needing_d = 0 → see E5)
```
| Variable | Meaning | Range |
|---|---|---|
| `watered_d` | finished buildings that need water and are watered (yes/no per building, `WaterNetwork.solve`, M11) | 0..N |
| `water_needing_d` | finished buildings whose `BuildingDef` needs water | 0..N |
| `W_d` | water coverage | 0.0–1.0 |

### F2. Water gate `G(W_d)` — two options (OQ 9)
- **Option A — hard gate:** `G = 1 if W_d ≥ w_min else 0`.
- **Option B — ramp (default):** `G = clamp((W_d − w_lo) / (w_hi − w_lo), 0, 1)`.

| Knob | Proposed default | Safe range |
|---|---|---|
| `w_min` (A) | 0.5 | 0.25–0.9 |
| `w_lo`, `w_hi` (B) | 0.25, 0.9 | 0 ≤ w_lo < w_hi ≤ 1 |

### F3. Fit (wellbeing) of one housed resident
```
base_r = Σ_k (a_k · m_k) / Σ_k a_k    over k ∈ {home, work, water, likes};
                                      a jobless resident leaves out the work term (it is in F5 instead);
                                      an elder or child always leaves out the work term (no job needed)
wb_r   = min(1, base_r + l_bonus · role_r)
```
| Variable | Meaning | Range |
|---|---|---|
| `m_home` | 1 if their home is of their `home_type`; `partial_match` if another home type | {0.5, 1} |
| `m_work` | 1 if their job is of their `work_type`; `partial_match` if another job | {0.5, 1} |
| `m_water` | 1 if `needs_water` is false or their home is watered; 0 otherwise | {0, 1} |
| `m_likes` | liked tags present at/next to their home ÷ number of likes (1 if no likes) | 0.0–1.0 |
| `a_*` | weights `a_home 0.35, a_work 0.30, a_water 0.20, a_likes 0.15` | ≥ 0, sum > 0 |
| `role_r` | 1 if an elder or child holds a light role (storyteller, advisor, apprentice — R4); else 0 | {0, 1} |
| `l_bonus` | small fit bonus for a light role `[Proposal]` (sourced: "small bonus") | default 0.05, 0.0–0.10 |
| `wb_r` | fit | 0.0–1.0 |

Unhoused residents have no `wb_r` (they are in F5). "Next to" = adjacent plots in M10's `DistrictDef`.
A helper's paused job still counts as their job here (OQ 35, proposal).

*Light-role example:* an elder in the right home, watered, 1 of 2 likes, no job term:
`base = (0.35 + 0.20 + 0.075) / 0.70 = 0.893`; as the quarter's storyteller `wb = 0.893 + 0.05 = 0.943`.
An elder already at `base = 1.0` stays at 1.0 (the cap).

```
WB_d = (Σ wb_r over housed residents of d) / H_d        H_d = housed residents; WB_d = 0 if H_d = 0
```

### F4. Checklist progress
```
pts(item)  = p_wish | p_need | p_story | p_hidden          by kind
K_d = min(1, (Σ pts of items ticked NOW in d, all kinds incl. hidden) / (Σ pts of all non-hidden items in d))
```
"Ticked now" means the condition is true at this moment (R8.2): a lost tick drops out of the numerator
until it is fixed; the one-time rewards it gave stay.
| Variable | Meaning | Default | Range |
|---|---|---|---|
| `p_wish` | points per wish | 1 | 0.5–2 |
| `p_need` | points per district need | 2 | 1–4 |
| `p_story` | points per story goal | 3 | 1–5 |
| `p_hidden` | points per hidden bonus goal | 2 | 1–4 |
| `K_d` | checklist progress | — | 0.0–1.0 |

Hidden goals are left out of the denominator, so they are pure bonus: they let `K_d` reach 1 without
every wish being ticked, but are never required. Only wishes that have *appeared* (R8.5) count in the
denominator.

### F5. Penalty for what is lacking
```
P_d = min(p_cap, p_unhoused · U_d + p_jobless · J_d)
```
| Variable | Meaning | Default | Range |
|---|---|---|---|
| `U_d` | residents of d with no home | — | 0..20 |
| `J_d` | **housed adult** residents of d with no job (unhoused are counted once, in `U_d`; elders and children are never counted; a helper's paused job counts as a job) | — | 0..20 |
| `p_unhoused` | penalty per unhoused resident | 0.02 | 0.0–0.05 |
| `p_jobless` | penalty per jobless resident | 0.01 | 0.0–0.03 |
| `p_cap` | most the penalty can take | 0.10 | 0.0–0.2 |

A fixed amount per person (not an average) keeps it "a little" whether the district has 3 or 20 people;
the cap stops a wave of rescued people from crashing the seal.

### F6. Seal strength
```
S_d = clamp( G(W_d) × ((1 − c_w) · WB_d + c_w · K_d) − P_d , 0, 1 )
```
| Variable | Meaning | Default | Range |
|---|---|---|---|
| `c_w` | share of strength from the checklist — **confirmed by Kayed 2026-12-03** (70/30) | 0.30 | 0.1–0.5 |
| `S_d` | seal strength | — | 0.0–1.0 (shown ×100) |

No term reads the blueprints or alignment (no hidden bonus). The checklist sits inside the water gate:
a dry district cannot be held by ticks alone.

### F7. Blueprint alignment (story record, not used by F6)
```
F_well = flow_to_well_d / max(total_flow_d, ε)
F_fav  = favoured_housed_d / max(favoured_total_d, 1)
A_d    = b_well·F_well + b_fav·F_fav           b_well + b_fav = 1 (defaults 0.5 / 0.5)
```
| Variable | Meaning | Range |
|---|---|---|
| `flow_to_well_d` | flow reaching the Well channel (M11 "water to the Well") | ≥ 0 |
| `total_flow_d` | flow entering the district's network | ≥ 0 |
| `favoured_housed_d` | favoured households housed per the ghost (OQ 13) | 0..k |
| `A_d` | alignment | 0.0–1.0 |

### Worked example (the Well quarter around day 20 — all numbers are proposals)
- **Water:** 8 buildings need water, 7 are watered → `W = 0.875`. Ramp gate:
  `G = (0.875 − 0.25) / 0.65 = 0.9615`.
- **People:** 12 residents in the quarter; 10 housed, 2 unhoused (Khalfan, just rescued, and one
  other); of the housed, 1 is jobless.
  - 6 housed residents fit perfectly → `wb = 1.0` each.
  - 3 live in the wrong home type (0.5), right job, watered, 1 of 2 likes →
    `0.35·0.5 + 0.30·1 + 0.20·1 + 0.15·0.5 = 0.75` each.
  - 1 jobless: right home, watered, 1 of 2 likes; work term left out →
    `(0.35 + 0.20 + 0.075) / 0.70 = 0.893`.
  - `WB = (6 + 2.25 + 0.893) / 10 = 0.914`.
- **Checklist:** non-hidden items: 12 wishes (12 pts) + 4 needs (8) + 2 story goals (6) = **26 pts**.
  Ticked: 5 wishes (5) + 2 needs (4) + "rebuild the majlis" (3) + 1 revealed hidden goal (2) = **14** →
  `K = 14 / 26 = 0.538`.
- **Penalty:** `P = 2·0.02 + 1·0.01 = 0.05`.
- **Strength:** `S = 0.9615 × (0.7·0.914 + 0.3·0.538) − 0.05 = 0.9615 × 0.8016 − 0.05 = 0.721` →
  **72, "Holding"**.
- **Next evening** the player houses Khalfan beside the pottery and the other newcomer in a home of
  their type, both at their right jobs, and gives the jobless resident the right job. Two wishes tick
  (Khalfan's "a home next to the pottery" and one more): `WB = (6 + 2.25 + 1 + 1 + 1)/12 = 0.9375`,
  `K = 16/26 = 0.615`, `P = 0` → `S = 0.9615 × (0.656 + 0.185) = 0.809` → **80, "Strong"**. Each wish
  also gives bond points with its resident (amount per `majlis-bonds.md`).
- **A tick is lost.** Later the player removes a small shade structure that a neighbour's ticked wish
  ("shade by my door") needs — no one lives or works in it and it needs no water. The wish un-ticks:
  `K = 15/26 = 0.577` → `S = 0.9615 × (0.656 + 0.173) = 0.797` → **79, "Strong"**. The bond points that
  wish gave stay. Rebuilding the shade re-ticks it (`K` back to 16/26, `S` back to 0.809) and gives
  **no** second bond award.
- **Blueprints vs. own design:** two layouts with the same water, fit and ticks give the same `S`,
  whatever their alignment — the ghost layout has no bonus term.
- **Alignment** (hidden): 6 of 20 flow units to the Well (`F_well 0.3`), 1 of 2 favoured households
  housed where the ghost puts them (`F_fav 0.5`) → `A = 0.40`.

## Edge Cases

- **E1. A rescued resident comes home and no home is free.** They are unhoused: listed in the district
  view as "waiting for a home", add `p_unhoused` to `P_d` (F5), and are never removed or lost. A
  district need such as "no one waiting for a home" stays unticked until they are housed.
- **E2. A building is replaced or removed (M10; half its materials refunded, DECISIONS 2026-12-03)
  while residents live or work there.** They become unhoused / jobless at once; nobody is deleted; the
  view names who was displaced. Any ticked item whose condition this breaks **loses its tick and seal
  share** until fixed (R8.2); the bond points and buildings it already gave stay. Dungeon structures are
  permanent and never displace anyone.
- **E3. A home loses water** (channel rerouted). `m_water` becomes 0 for its residents on the next
  solve; strength drops; residents stay. A dry workplace "doesn't work" (M11): its workers count as
  **jobless** (F5) until it is watered again `[Proposal]`.
- **E4. District has no housed residents.** `WB_d = 0`, so `S_d = G × c_w × K_d − P_d`: water alone does
  not hold the seal ("people decide how strong", GDD §2.1).
- **E5. District has no building that needs water.** `W_d = 0` → `G = 0` → `S_d = 0` (no free gate).
  (OQ 9)
- **E6. No flow at all.** `F_well = 0` (ε guard).
- **E7. All water goes to the Well.** `F_well = 1`; homes are dry; `S_d` is low under the gate.
- **E8. A person is `sheltered` or `lost`.** Not a resident yet; no wish appears; does not count in `U_d`.
- **E9. Save has an unknown resident id, plot id or checklist item id.** The entry is dropped on load;
  the resident becomes unhoused / jobless; an unknown "rewards given" item id is forgotten (no reward
  replayed); an unknown light role is cleared.
- **E10. Legacy flag `found_khalfan`.** Counts as `home` (`People.state`), so Khalfan is a resident.
- **E11. Old save (before this schema).** Migration adds empty `town.residents`, `town.checklist_done`,
  `town.alignment`; day-1 residents are placed as on a new game; rescued people start unhoused;
  items whose conditions are already true tick on the first town load (rewards given then).
- **E12. Alignment stored vs. recomputed disagree.** Recompute on every change and store the latest.
  (OQ 10)
- **E13. Overlay toggle outside the town** (dungeon, battle). B keeps its dungeon meaning (build mode,
  M08 R3); the overlay toggle exists only in the town. Gamepad binding: OQ 17.
- **E14. Player follows the blueprints exactly, then reworks after Chapter 3.** Rework is always
  possible; nothing is locked; alignment falls as the layout changes; seal strength changes only through
  water, fit, ticks and the penalty — never because of alignment.
- **E15. A hidden goal's condition is already true when its unlockable is found.** It reveals and ticks
  in the same moment; rewards are given then.
- **E16. An unlockable is found before the district exists / the town is reached.** The reveal flag is
  saved; the goal appears revealed the first time the district view opens.
- **E17. More ticked points than the denominator** (many hidden goals). `K_d` is clamped to 1 (F4).
- **E18. A wish names a resident who has not come home.** It does not appear and is not in the
  denominator until they are a resident.
- **E19. The only builder is unhoused or jobless.** They still count as a builder for construction
  (`town-district.md` decides), but add to the penalty like anyone else `[Proposal]`.
- **E20. A rescue pushes past housing capacity** (more residents than slots). Allowed; the extra people
  wait unhoused; the penalty cap `p_cap` bounds the loss.
- **E21. A reward building is already unlocked** (by another item or another route). Nothing more
  happens; the item still gives its seal points and bond points.
- **E22. A tick is lost, then fixed.** The item re-ticks when its condition is true again; its seal
  share returns; the re-tick is announced, but **no reward is given a second time** (`checklist_done`
  already holds it).
- **E23. An item that unlocked a building loses its tick.** The building stays in the build menu, and a
  standing copy stays standing; only the seal share goes.
- **E24. A tick flickers within one action** (e.g. the player moves a resident out and straight back in
  the same assignment screen). Ticks are re-evaluated when the screen is closed / the action is
  confirmed, so no lost-and-regained messages are spammed `[Proposal]`.
- **E25. An earlier wish's tick is lost after the next wish has appeared.** Both show; the earlier one
  as "lost — fix: …" (R8.5, OQ 33). The chain never steps back.
- **E26. An elder or child with no light role.** Not jobless; no penalty; fit leaves out the work term
  (F3). Giving them a role raises their fit by `l_bonus` (capped at 1); taking it away lowers it by the
  same and never adds a penalty.
- **E27. A helper is on a site.** Their own job is paused (`town-district.md`) but still counts for F3
  and F5 (OQ 35); the helper list and the People page say "helping at …, job paused".
- **E28. Day 1.** The 10 day-1 residents are housed in the 3 lived-in houses; adults without a job add
  `p_jobless` each to `P_d` (capped); elders and children add nothing.

## Dependencies

**This system uses (upstream)**
- **Town district, plots & construction (M10)** — `design/gdd/town-district.md`: `DistrictDef`, `PlotDef`,
  `BuildingDef` (category, needs water, housing/work slots), plot adjacency for likes, replace/remove
  events with half refund (E2), **construction with builders and helpers** (R4b), and the build menu
  that checklist reward buildings are added to. *That doc must list Residents & seal as a dependent
  (who the builders are; reward buildings).*
- **Falaj routing (M11)** — `design/gdd/falaj-routing.md`: `WaterNetwork.solve` (watered yes/no per
  building; flow to the Well; total flow); Hamdan the falaj keeper is a resident. *That doc must list
  this system as a consumer.*
- **Dungeon building — lost people and unlockables (M08)** — `design/gdd/dungeon-building.md` R7,
  `scripts/logic/people.gd`: `People.state(id) == "home"`; and the reveal flags for hidden goals
  (R8.3, OQ 21). *Already lists M12 as a dependent; must add the unlockable flags.*
- **Save & load** — `design/gdd/save.md`: the `town` key, a new schema version, migration, validation.
- **Calendar & time** — `design/gdd/calendar.md`: day summary (where ticks are listed), and slot cost if
  assigning costs a town task (OQ 8).
- **Input** — ADR-0002: the B toggle in town.

**Systems that use this (downstream)**
- **Majlis & bonds (M13)** — `design/gdd/majlis-bonds.md`: residents (who is in town), wish ticks →
  bond points, the bond view showing a person's wishes, and the "rebuild the majlis" story goal. *That
  doc must list this system.*
- **One full week (M14)**: the town leg of the loop; the day/week summaries list ticks.
- **Withering surges (M19)**: reads `S_d` against a surge threshold (GDD §2.3).
- **Mentors (M21)**: rebuilt workshops bring masters back (GDD §3.1).
- **Economy (M24)**: bonus funding question (OQ 29); goods from districts.
- **Chapter 3 story (M32)**: the burn removes the overlay; alignment continues.
- **Endings (M35)**: alignment, water network and housing gate the Pact (GDD §2.1b).
- **Inventory & salvage** — no direct link (checklist rewards are never materials).

## Tuning Knobs

All in `data/balance/seal.tres`; all values are proposals (see Formulas).

| Knob | Default | Safe range | Affects |
|---|---|---|---|
| `gate_mode` | ramp (B) | hard / ramp | how sharply water matters (F2) |
| `w_min` | 0.5 | 0.25–0.9 | hard gate threshold |
| `w_lo`, `w_hi` | 0.25, 0.9 | 0 ≤ lo < hi ≤ 1 | ramp start/full |
| `a_home` | 0.35 | 0.1–0.6 | weight of the right home |
| `a_work` | 0.30 | 0.1–0.5 | weight of the right job |
| `a_water` | 0.20 | 0.0–0.4 | weight of a watered home |
| `a_likes` | 0.15 | 0.0–0.3 | weight of likes (light layer) |
| `partial_match` | 0.5 | 0.0–0.75 | credit for the wrong home/job type |
| `p_unhoused` | 0.02 | 0.0–0.05 | how much one unhoused person weakens the district |
| `p_jobless` | 0.01 | 0.0–0.03 | how much one jobless person weakens it |
| `p_cap` | 0.10 | 0.0–0.2 | the most lacking homes/jobs can cost ("a little") |
| `c_w` | 0.30 (confirmed by Kayed) | 0.1–0.5 | how much the checklist matters vs. fit |
| `l_bonus` | 0.05 | 0.0–0.10 | the small fit bonus of an elder's or child's light role (F3) |
| `p_wish` / `p_need` / `p_story` / `p_hidden` | 1 / 2 / 3 / 2 | see F4 | what each kind of item is worth |
| `band_edges` | 25 / 50 / 75 (confirmed by Kayed) | ascending, 0–100 | where the seal words change (R9) |
| `b_well` / `b_fav` | 0.5 / 0.5 | each 0.2–0.8, sum 1 | what alignment measures (story only) |

Checklist content (items, conditions, reward buildings, reveal flags) lives in `data/checklist/*.tres`,
not in balance. Bond points per wish are a `majlis-bonds.md` knob. Surge thresholds belong to M19.

## Acceptance Criteria

Logic (GUT, `tests/logic/test_seal_rules.gd`, `test_checklist.gd`, plus an alignment test):
1. `ResidentDef` loads for every file in `data/residents/`; ids are unique; every `home_type` /
   `work_type` names a building category in M10's data or `builder`; the roster has 15–20 residents.
2. A new game has the 10 day-1 residents present and housed in the 3 lived-in houses, with Ustad Juma
   employed as builder and Hamdan as falaj keeper and the other day-1 adults jobless unless the roster
   data gives them a job; a person whose `People.state` is `home` is a resident;
   `lost` and `sheltered` people are not; `found_khalfan = true` makes Khalfan a resident.
3. A resident holds at most one home and one job; assigning to a full building fails and changes
   nothing; a building with N slots accepts exactly N; an unfinished building accepts none.
4. `SealRules.district_strength` returns the worked-example values (0.721 and 0.809, ±0.001) for the
   example inputs under the defaults Kayed approves, and 0 when the gate is closed.
5. Monotonic: watering one more building, improving one resident's fit, ticking one more item, or
   housing / employing one more person never lowers `S_d`.
6. The penalty never exceeds `p_cap`: with 20 unhoused residents, `P_d = p_cap`.
7. Two districts identical in water, fit and ticks but with alignment 0.0 and 1.0 have equal `S_d`
   (no blueprint bonus).
8. Checklist: an item ticks when its condition becomes true; **un-ticks when its condition later
   becomes false** (its points leave `K_d` and `S_d` falls by exactly that share) and **re-ticks** when
   the condition is true again; a hidden goal cannot tick before its reveal flag is set and ticks on
   reveal if already true; hidden goals are not in the `K_d` denominator; `K_d` never exceeds 1. The
   worked example's lost tick gives 0.797 (±0.001) and fixing it gives 0.809 again.
9. Rewards once only: the first tick of a wish awards bond points to its own resident (through the
   `majlis-bonds.md` API) and to no one else; losing the tick does **not** remove those points;
   re-ticking does **not** award them again. An item with `reward_building_id` makes that building
   appear in the build menu on its first tick, and it stays there after the tick is lost. No item ever
   adds materials, money or items.
9b. Each resident shows exactly one active wish; ticking it makes the next wish in their chain (if any)
   appear; a chain has 1–3 wishes; a resident who is not yet home shows none.
9c. Elders and children never count in `J_d`; giving one a light role raises their `wb_r` by
   `l_bonus` (capped at 1); an adult cannot take a light role and an elder or child cannot take a full
   job (proposal OQ 34 — test follows Kayed's answer).
9d. A resident helping on a site still counts as employed in F3 and F5 (proposal OQ 35 — test follows
   Kayed's answer).
9e. Seal display: strength 0.24 → "24, Crumbling"; 0.25 → "25, Fragile"; 0.50 → "50, Holding";
   0.75 → "75, Strong"; 1.0 → "100, Strong".
10. `BlueprintAlignment` returns 0.0 with no Well flow and no favoured households housed, 1.0 with all
    flow to the Well and all favoured households placed per the ghost, the worked-example 0.40, and is
    always within 0–1.
11. All numbers are read from `data/balance/seal.tres`; changing a knob there changes the result.

Save:
12. Assignments (with light roles), "rewards given" items, wish steps and alignment survive save → load
    unchanged; current ticks are re-derived on load and match those before saving; a save from the
    previous schema migrates (E11), validates, and a test covers it; unknown ids are dropped (E9).

Integration / visual (retained screenshots in `production/qa/evidence/`):
13. In the town, **B** shows and hides the ghost layout; building off-layout is never blocked.
14. The district view shows the seal word + number, water, people (with who is waiting for a home or
    job) and the checklist with ticked items, active wishes and "?????" for unrevealed hidden goals;
    alignment does not appear in it (only in the debug panel).
15. Finding a test unlockable in the dungeon turns a "?????" line into a named hidden goal in the
    district view.
15b. A new tick shows a short message at once and is listed again in that night's day summary;
    removing a building a ticked item needs shows the item as lost in the checklist (and, per proposal
    OQ 36, a message and a summary line).
15c. The site helper list and the People page show what each resident is currently doing (job, light
    role, or helping — job paused).
16. Kayed's playtest: building the quarter once by the blueprints and once his own way can reach the
    same seal strength; housing a rescued Khalfan ticks his wish and raises the number; he reports
    whether housing people feels meaningful.
17. `bash tools/check.sh` is green.

## Open Questions

1. **Naming clash.** — **Answered 2026-12-03:** option A. Dungeon ones are **room sketches**;
   **blueprints** means only Al-Muhsin's town layout.
2. Is the GDD §2.1 split (water decides *what*, people decide *how strong*) — marked `[proposal, Kayed
   may correct]` in GDD v1.3 — confirmed as the M12 rule? *(Still open; "buildings are simply watered or
   dry" fits it.)*
3. Should the B key in town clash-proof against dungeon build mode (B/Y)? (Different scenes, so no
   runtime clash; confirm the gamepad button — see 17.) *(Still open.)*
4. `ResidentDef` fields (R2). — **Partly answered 2026-12-03:** every resident needs a home + one job
   (`home_type`, `work_type` stay; `builder` is a job); later the same day: elders and children need no
   job (new `life_stage` field, light roles). Still open: `household_id`, `favoured`, what "likes" are,
   and the new `arrives` / wish fields.
5. Who is on the district 1 roster? — **Partly answered 2026-12-03:** ~15–20 residents when full; the
   mason Ustad Juma (builder) from day 1; Khalfan is the first rescued; Hamdan is the falaj keeper and
   lives in the Well quarter from day 1; 10 people on day 1, about 18 when full. Still
   open: everyone else's names, crafts and households (narrative, under cultural care).
6. Where residents come from. — **Answered 2026-12-03:** option A. Many live there from day 1; more come
   home as rescued lost people.
7. One home and one workplace per resident? — **Answered 2026-12-03:** yes — a home + one job.
8. Does assigning cost a day slot? **A.** free; **B.** 1 town slot. And is re-assignment always free?
   *(Still open. New context: evening = majlis or **one** town task. Proposal: free, not a town task.)*
9. Water gate shape: **A.** hard threshold; **B.** ramp. And E5? *(Still open.)*
10. Seal strength derived, alignment stored (R5, R10, E12) — or store both / derive both? *(Still open;
    now also stores ticked checklist items.)*
11. Overlay availability in M12: gated on a "has the blueprints" flag, or always on until M26?
    *(Still open.)*
12. What counts as "following" for bonus funding (M24)? *(Still open — and see 29: does funding stay?)*
13. Who are Al-Muhsin's favoured families? Is Bu Majid's household one? Does "housed" mean in the ghost's
    home or anywhere? *(Still open.)*
14. How does "the easiest, strongest seal" show in numbers? — **Answered 2026-12-03:** option A. His
    layout is just a good layout; **no bonus term**; your own design can be as strong.
15. District panel visibility. — **Answered 2026-12-03:** the player sees a district view with words,
    numbers and the checklist. Alignment stays hidden (debug-only), per the M12 checklist.
16. Do unhoused residents lower `S_d`? — **Answered 2026-12-03:** yes, **a little** — and jobless ones
    too. The size is the proposal in F5 (see 23).
17. Gamepad button for the overlay toggle (B / Y are dungeon build mode). *(Still open.)*
18. Bidirectional links in `town-district.md`, `falaj-routing.md`, `majlis-bonds.md`, `dungeon-building.md`,
    `save.md`, `systems-index.md`. *(Still open — owners add them; `town-district.md` is being updated
    in parallel.)*

**New questions raised by the 2026-12-03 decisions**

19. **How many wishes per resident?** — **Answered 2026-12-03:** **one wish at a time** from a chain of
    **1–3** per person; the next appears when one is done (R8.5).
20. **Do wishes change over time?** — **Partly answered 2026-12-03:** the next wish in the chain appears
    when one is done. *Still open:* does a new wish also appear at a bond tier or a new chapter, and
    are seasonal wishes (summer shade) wanted later?
21. **How do dungeon unlockables reveal hidden goals?** — **Answered 2026-12-03:** old drawings,
    inscriptions or family keepsakes found in the dungeon (never religious objects, never from graves);
    about **3–5 per district**. *The "?????" line vs. fully invisible part is still open — see 37.*
22. **Do ticks stay ticked?** — **Answered 2026-12-03:** **no — ticks can be lost** when the condition
    breaks, and the seal share goes with them until fixed; one-time rewards (bond points, new buildings)
    are given once only and never taken back (R8.2).
23. **How much does the checklist matter?** — **Partly answered 2026-12-03:** **70% fit / 30%
    checklist** confirmed (`c_w = 0.30`). *Still open:* points per kind (wish 1 / need 2 / story 3 /
    hidden 2) and the penalty sizes (0.02 unhoused, 0.01 jobless, cap 0.10) remain proposals.
24. **Bond points per ticked wish.** — **Partly answered 2026-12-03:** wishes give bond points (once).
    *Still open:* how many, compared with a sitting and a quiet evening (owned by `majlis-bonds.md`), and
    whether needs, story goals or hidden goals give bond points to anyone (proposal: no).
25. **Which items unlock new buildings?** — **Answered 2026-12-03:** **story goals and some hidden
    goals** unlock new buildings; wishes give bond points. *Still open (small):* can a district need ever
    unlock a building (proposal: no)?
26. **Builders' job.** — **Answered 2026-12-03:** a builder counts as employed (Juma "has a job" on day 1);
    a helper's **own job pauses** while they help, and the helper list shows what each person is doing
    (decided in `town-district.md`). *Still open:* does a builder need a workplace building (e.g. a
    mason's yard)? And see 35.
27. **People who can't work** (elders, children). — **Answered 2026-12-03:** they don't need a job; they
    may take an optional **light role** (elders: storyteller, advisor; children: apprentice) for a small
    bonus (R4, F3). Details: see 34.
28. **Seal words and numbers.** — **Answered 2026-12-03:** word + 0–100, *Crumbling / Fragile / Holding /
    Strong* at 25 / 50 / 75.
29. **Alignment and funding after "no hidden bonus".** — **Partly answered 2026-12-03:** alignment stays a
    **hidden record for the endings only** and never affects the seal. *Still open:* does the visible
    **bonus funding** for following the blueprints (GDD §2.1b, M24) stay, shrink, or go?
30. **When is a tick announced?** — **Answered 2026-12-03:** at once **and** again in the day summary.
31. **Day-1 start state.** — **Answered 2026-12-03:** 10 residents on day 1 in 3 lived-in houses (about 18
    when full); some have jobs (Juma the builder, Hamdan the falaj keeper), others are jobless until
    workshops are built. *Still open:* exactly which other day-1 residents have jobs (narrative data,
    with 5).
32. **Checklist across districts.** — **Answered 2026-12-03:** one checklist **per district**, plus a short
    **town-wide list later** (R8.6).

**New questions raised by Kayed's later 2026-12-03 answers**

33. `[Proposal — Kayed to decide]` **A lost tick on an earlier wish.** If an earlier wish in a chain loses
    its tick after the next wish has appeared, proposal: it comes back as "lost — fix: …" beside the
    active wish; the chain never steps back (R8.5, E25).
34. `[Proposal — Kayed to decide]` **Light roles in detail.** Proposal: a light role uses no work slot
    and no building; an apprentice names an adult whose craft they learn; elders and children can't take
    a full job; one role each; bonus `l_bonus = 0.05` to fit. Alternatives: the storyteller needs the
    rebuilt majlis; an elder may take a full job if they wish.
35. `[Proposal — Kayed to decide]` **Does a paused job still count?** Proposal: a helper's paused job
    still counts as their job for fit and the penalty, so helping never makes anyone "jobless".
36. `[Proposal — Kayed to decide]` **Announcing a lost tick.** Proposal: a short message at once and a
    line in the day summary, with the item shown as "lost — fix: …" on the checklist.
37. `[Proposal — Kayed to decide]` **Unrevealed hidden goals:** shown as "?????" lines (proposal) or fully
    invisible until revealed?
