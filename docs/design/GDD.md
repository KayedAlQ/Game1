# GAME DESIGN DOCUMENT — DRAFT (in progress, Phase 2)

> Built system by system with Kayed. **[Kayed]** = Kayed's decision; **[proposal]** = Claude's
> suggestion. Story source of truth: `docs/story/`. Earlier decisions: `DECISIONS.md`.

---

## 1. Combat [Kayed]

### 1.1 Base
- **Explore in real time** (third person) through dungeon layers with **visible enemies**.
- **Field strike:** hit an enemy first on the field → advantage (e.g. a free first turn).
  Get hit first → ambush (enemies act first).
- **Turn-based party battles:** **3 fighters** at a time from a roster of 5, plus **Obaid**
  as non-combat support behind them.

### 1.2 Character signatures [Kayed]
| Character | Signature | Summary |
|---|---|---|
| Humaid | **Tinker** | Builds things mid-battle (barricades, traps, lanterns, levers). As the jack of all trades, he can learn watered-down versions of friends' skills. |
| Mahra | **The Rope** | Ties allies together. Linked pairs protect each other, swap places and do joint attacks; link strength depends on the pair's relationship. |
| Kayed | **Bulwark** | Front-liner: guards, takes hits, counterattacks. Linked to George → couple moves, stronger than any other pair. |
| George | **Water magic** | The strongest spells. After the reveal he learns to reshape water that's already there: weaker but clean [proposal]. |
| Alyazia & Shaheen | **Mark** | Shaheen acts on his own turn: marks weak points, scouts formations, intercepts. Two actors in one slot. |
| Obaid (support) | **Tells + given magic** | Reads enemies' upcoming actions; after the switch, he is the party's magic source. |

### 1.3 Magic resource: Echo → Obaid's store [Kayed]
**Phase 1, Echo (from the start until the magic reveal):**
- Echo *is* the magic: power drawn from below. It looks like an ordinary meter that **fills as
  the party casts**.
- **High Echo → enemies are stronger the next day.**
- **When Echo is full, it locks:** no room for more magic, so no spells until it drains.
- **Slow regen:** Echo drains slowly over time.

**Phase 2, Obaid's store (after the reveal):**
- The party stops drawing on Echo. All magic comes from **Obaid's store**, his own magic,
  freely given.
- **When Obaid runs out, he's exhausted and must rest**; until then nobody can cast.
- **Slow regen:** the store refills slowly.

**Open [proposal, to tune in the build]:**
- How "next day stronger" scales (e.g. tiers at 50% / 75% / 90%).
- Drain and refill rates; what "rest" means for Obaid (a night in town? a camp spot in the dungeon?).
- When exactly the switch happens: the magic reveal is in Chapter 4, Obaid's spark in
  Chapter 3 (proposal: the switch happens at the Chapter 4 reveal).
- Non-magic skills (Tinker, Rope, Bulwark, Mark) use a separate, non-magic resource so
  battles stay playable when magic is locked [proposal].

---

## 2. Town building [Kayed]

### 2.1 Core: water + people = the seal [Kayed]
- **The falaj network is the seal.** The player rebuilds Al-Nadra's *aflaj* and decides where
  the water flows.
- **People first.** Residents' wellbeing is what makes the seal hold.
- Split [proposal, Kayed may correct]:
  - **Water decides *what* a district can be.** No water → no homes, gardens or workshops,
    and the district is vulnerable to surges.
  - **People decide *how strong* it holds.** Matching residents to the right homes and
    workplaces and meeting their needs strengthens the seal. This keeps elders, townsfolk
    and relationships inside the building system.
- **Blueprints vs redesign [story]:** Al-Muhsin's blueprints route water to the Well (feeding
  Barghash) and favour his chosen families. The redesign sends water to people and looks after
  everyone. Final layout → ending (Cage / Breaking / Pact).

### 2.2 Placement [Kayed]
- **Fixed building plots** per district (houses, shops, gardens, elders' homes): the player
  chooses *what* goes on each plot and *who* lives or works there.
- **Free falaj routing** on a grid between plots: channels, splits, gates, cisterns.
- Keeps the town hand-crafted and cohesive; the creativity goes into water and people.

### 2.3 Withering surges [Kayed]
- A failed district **withers, never gets destroyed**: colour drains, buildings stop working,
  residents shelter elsewhere. Nothing is deleted.
- Restore it with water and materials; people return, some shaken (a small relationship dip,
  new story requests).

## 3. Progression [Kayed]

### 3.1 Humaid: jack of all trades [Kayed]
- **Craft skills come from mentors in the rebuilt town.** Every rebuilt workshop brings a
  master back (carpenter, blacksmith, *sadu* weaver, potter, dhow-builder, coffee roaster…).
  Each teaches a craft skill tree.
  - Skills improve **by use**; mentors unlock the next tier once their trust is earned.
  - [proposal] First playable slice: 3–4 crafts only.
- **Battle skills come from his friends.** Each bond teaches him a watered-down version of a
  friend's skill (Kayed's guard, Alyazia's marking, Mahra's knots…), feeding his **Tinker**
  signature.

### 3.2 Party members [Kayed]
- **XP levels** from battles (HP, stats).
- **Signature skills deepen through bond tiers** with Humaid (e.g. a stronger bond with Alyazia
  → Shaheen learns new dives).
- **Gear Humaid crafts** (weapons, charms, tools) is a major source of their power.
  - [proposal] Balance so levels alone keep the party viable; crafted gear is the big
    boost, not a hard gate.
## 4. Relationships & romance [Kayed: all three layers]
- **Core: bonds through shared work.** Rebuilding someone's home or workshop, their requests,
  taking them down the Well, crafting for them. Each major character has a **tiered personal
  story**; higher tiers unlock their battle skills (§3.2). Romance (Mahra, Obaid) grows the same
  way, through shared work and commitment (courtship framing).
- **Daily hub: majlis evenings.** Each evening the town gathers in the rebuilt *majlis* over
  coffee and dates; choose who to sit with; conversation choices shape bonds.
- **Light layer: gifts.** Small gifts, likes/dislikes, occasions: they show you paid attention.
- [proposal] Who counts: party members, both romances, the four elders, the prisoners'
  descendant, mentors and key townsfolk. Minor townsfolk use a simpler friendship meter.
## 5. Calendar & time [Kayed]
- Calendar: prologue + 5 chapters, late August → April (see `docs/story/PLOT.md`). Two clocks:
  full moons (dungeon deadlines) and Withering surges (town deadlines).
- **Daily slots [Kayed]:** Morning · Afternoon · Evening, then Night.
  - **Dungeon trip** = Morning + Afternoon.
  - **Town work** (building, crafting, requests) = 1 slot each.
  - **Evening** = majlis and relationships.
  - **Night** = rest: Echo drains, Obaid recovers.
- **Seasons change the days [Kayed]:** in summer, afternoons are too hot to work outdoors
  (rest or indoor crafting only); in winter every slot is open and the town lives outside.
- **Missed moon deadline [Kayed]:** game over. Barghash completes the step; a short, chilling
  scene of Maitha lost; then **rewind to about a week before the moon**.
  - [proposal] Autosave at the start of each in-game week so the rewind point is clear.
- **Missed surge:** the district withers (§2.3), no game over.
## 6. Dungeon exploration [Kayed]
- **Hand-crafted layers:** each of the 4 layers is one interconnected space, a sunken town
  to explore, not a stack of floors. The town's buried past: familiar streets made wrong.
- **Build your way through:** Humaid's craft skills build **permanent shortcuts and routes**:
  rope ladders, bridges, pulley lifts, braces for collapsed passages. What you build stays;
  each trip down gets faster, and craft progress opens new areas.
- **Rest spots** are places you build and fortify (where Obaid can recover).
- Visible enemies, field strikes (§1.1), Maitha's signs, a moon-deadline boss chamber per layer.
- [proposal] Built from reusable modular kits per layer (performance + art budget).
## 7. Crafting & economy
## 8. Core loop
