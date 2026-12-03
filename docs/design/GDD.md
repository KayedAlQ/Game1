# GAME DESIGN DOCUMENT — v1.3 APPROVED by Kayed (2026-12-01)

> Built system by system with Kayed. **[Kayed]** = Kayed's decision; **[proposal]** = Claude's
> suggestion. Story source of truth: `docs/story/`. Earlier decisions: `DECISIONS.md`.

---

## 1. Combat [Kayed]

### 1.1 Base
- **Explore in real time** (third person) through dungeon layers with **visible enemies**.
- **Field strike:** hit an enemy first on the field → advantage (e.g. a free first turn).
  Get hit first → ambush (enemies act first).
- **Grit doesn't refill during a fight [Kayed, M05 playtest]:** skills are a real choice; HP and Grit
  **carry between battles** and recover by resting (short rests at dungeon safe rooms, a full rest
  back in town); see DECISIONS 2026-12-01 and `design/gdd/combat.md`.
- **Battle camera [Kayed, M05 playtest]:** close over the acting hero's left shoulder, focused on the
  attacker, looking toward the enemies; pulls well back behind the whole party on enemy turns.
- **Turn-based party battles:** **3 fighters** at a time from a roster of 5 (4 built so far; the 5th arrives with M18), plus **Obaid**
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

### 1.2b Who uses magic [Kayed]
- **Every fighter has some magic**, a small set that fits them [proposal examples: Humaid a spark
  for his devices, Mahra a binding thread, Kayed a ward, Alyazia a wind dive with Shaheen].
- **George is the mage:** the big, flexible water magic.
- **Humaid can learn magic** (from George, through their bond), like his other borrowed skills.
- All magic draws on Echo (later Obaid's store). Non-magic signatures (Tinker, Rope, Bulwark,
  Mark) use a separate, non-magic resource [proposal].

### 1.2c Pair attacks [Kayed, 2026-12-01]
- **Pair gauge:** each pair in the battle party shares a gauge that fills when either partner acts or
  is hit. When full, either partner can launch the **pair attack** on their turn (uses that one turn,
  empties the gauge).
- **Follow-ups:** when a partner hits a weakness or crits, the other may **jump in** with a quick
  follow-up, which also adds to the gauge. **Obaid's callouts raise the follow-up chance.**
- **Romance tier: the strongest, all three EQUAL**, each completely different:
  | Pair | Character |
  |---|---|
  | **Kayed + George** (married) | **Force**: Kayed braces, George unleashes a crushing tide; raw power, big area |
  | **Humaid + Mahra** (if romanced) | **Fire**: her rope whips him through the air, a fierce joint flurry while she shouts her verse; hits all enemies hard |
  | **Humaid + Obaid** (if romanced) | **Precision**: Obaid reads the deepest weakness aloud and pours his own magic into Humaid's hammer; one perfect blow, a huge single hit that always counts as a weakness |
  Humaid's romance pair unlocks when he **commits** to that romance; only the chosen one exists.
- **Friend pairs** (strong, below romance tier): **Mahra + Alyazia** (rope + falcon), **Humaid + Mahra
  (friendship)**: kept all game if she isn't romanced, upgraded to the romance-tier attack if she is, **Humaid + Kayed**, **Humaid + George**, **Humaid + Alyazia**. Humaid pairs with
  every fighter.
- **Obaid:** always present, so never a normal pair partner (would always be available). He boosts
  every pair: hits on enemies he has analysed are stronger; after Ch3 he can pour his magic into a pair
  attack at a cost to himself; his callouts are strongest for Humaid as their bond grows. Exception:
  the Humaid + Obaid romance pair, which exists only if chosen.
- **Maitha (after Ch4):** doesn't fight; joins Obaid at the back. **Yumma's Watch** (passive: party takes
  a little less damage, pair gauges fill faster) and **Yumma's Voice** once per battle through Obaid
  (clears stun/fear, small party heal). Humaid's own bond skill of the same name stays separate.
- **Bonds:** higher bond tiers → faster gauges, stronger pair attacks.
- **Build:** gauge + follow-ups with signatures (M16–M17); pair unlocks/strength with bonds (M22);
  Maitha's support with Ch4 (M34). Numbers tuned in M41.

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

### 2.1b Blueprints & how the ending is decided [Kayed]
- **One free building system from day one.** Al-Muhsin's blueprints are a **glowing
  suggested layout**; following them earns **bonus funding**, so they're tempting.
- The game tracks **blueprint alignment**: water sent to the Well, his favoured families housed.
- **After the burn (Ch3)** the overlay is gone, but the player can still build that way
  (it's the easiest, strongest seal).
- **Final choice at the seal, among endings the player has earned:**
  - **The Cage:** always available.
  - **The Breaking:** needs enough prisoners' trust that they want out.
  - **The Pact:** needs a redesigned water network, people well housed, deep bonds and the
    descendant's trust.
- [proposal] Subtle on-track feedback: the town's colour, the prisoners' whispers, elders' remarks.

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
- **Bond skills: battle first, then exploration [Kayed, v1.1].** The closer Humaid gets to each
  person, the more unique skills he unlocks. Each bond unlocks its **battle skill at an earlier
  tier** and its **exploration/town skill at a later tier**, so players **return to earlier
  layers** to reach what they couldn't before (replay value). Every main path stays reachable
  without them; they open shortcuts, secrets and extra rewards.
  | Bond | Battle skill (earlier tier) | Exploration / town skill (later tier) |
  |---|---|---|
  | Mahra | *Snare*: rope traps that pin an enemy | **Rope swing** across gaps |
  | Obaid | *Read the Weave*: Humaid spots one weakness himself | **Read inscriptions** (via study evenings): sealed doors, clues |
  | Kayed | *Stand Firm*: shield an ally | **Heave**: move heavy blocks and rubble |
  | George | *Splash*: a small water spell | **Fill channels**: water into dry falaj/cisterns, wash away rot |
  | Alyazia & Shaheen | *Falcon Call*: Shaheen dives for Humaid once per battle | **Scout**: falcon's-eye map view |
  | Maitha (after freed) | *Yumma's Voice*: party-wide rally | **The whistle**: reveals hidden paths in the deepest layer |
  (Skill names/effects: proposal; tier numbers set in M21–M22.)
- **Study evenings with Obaid [Kayed, v1.1]:** an evening alternative to the majlis (see §4).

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
- **Study evenings with Obaid [Kayed, v1.1]:** alternative to the majlis; bond + Humaid learns
  the prisoners' script step by step.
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
## 7. Crafting & economy [Kayed]
- **Materials are salvaged from the dungeon**, each layer yielding its era's materials:
  | Layer | Materials [proposal] |
  |---|---|
  | 1. Recent ruin | coral stone, old timber, rope, iron nails |
  | 2. Pearling boom | pearls, brass, fine cloth, glass |
  | 3. Founders | ancient bronze, carved stone, old falaj tiles |
  | 4. Prisoners' city | the prisoners' own materials, **taking them is a moral choice** affecting their trust |
- **Money:** Al-Muhsin's **stipend** until Humaid burns the blueprints (Chapter 3), then
  **the funding stops**. Rebuilt districts produce goods (dates, cloth, pottery, coffee)
  traded in the **souq**.
  - [proposal] Tune the Chapter 3 cut so it bites without stalling: by then 2–3 districts
    should already produce goods.
- **Crafting uses:** buildings and falaj parts (town), dungeon structures (ladders, bridges,
  lifts, safe rooms), party gear (weapons, charms, tools), gifts.

## 7b. Builder-check calls (Claude's calls, Kayed may override)
- **Calendar density:** not every day is played in full. Each chapter has a set number of
  **free days** (≈15–20); quiet stretches are skipped with a short montage ("a week of
  building passes…"). Total ≈ 90–110 playable days. Moon and surge dates sit on the calendar.
- **No permanent loss of party members.** Crises (Mahra in Ch3, George's day of silence)
  can take someone out of the party for a few days at most, scripted. A romance can fail,
  but the character stays in the party and the town.
- **Layers stay open to revisit** after their chapter (materials of each era stay available).
  "Changed by what you did" in Chapter 5 = state flags: lighting, props, NPCs, built
  shortcuts. No separate level versions.
- **Prisoners' trust:** using Echo before the reveal does *not* count against the player.
  Taking the prisoners' materials in Layer 4 (after the reveal) does. Trust is tracked as a
  number + key flags, and shown to the player (subtly) from Chapter 4 on.

## 7c. Language & voice
- **English only [Kayed].** No Arabic localisation planned. Arabic words used in-world
  (al-bir, al-yabas, majlis…) appear transliterated, with Arabic script only as decorative art.
- **No full voice acting** [proposal]: short voiced barks/reactions and ambient Emirati soundscape.

## 8. Core loop
```
            ┌──────────────── the calendar (moon + surge deadlines) ────────────────┐
            ▼                                                                       │
  MORNING/AFTERNOON: DOWN THE WELL                    TOWN SLOTS: REBUILD AL-NADRA  │
  explore a hand-crafted layer, build shortcuts,      route the falaj, fill plots,  │
  fight turn-based battles, salvage materials,  ───►  house residents, craft gear,  │
  find Maitha's signs and the truth                   learn from mentors            │
            ▲            materials, clues, XP          │  water + people = seal     │
            │                                          ▼                           │
            │   battle skills, bond tiers      EVENING: MAJLIS & BONDS             │
            └──────────────────────────────── shared work, conversations, gifts ───┘
```
- **Down the Well** gives materials, clues, XP and new areas → **town building** and **story**.
- **Town building** strengthens the seal (beats surges), brings mentors back (Humaid's crafts),
  makes goods (money after Chapter 3), and gives people to bond with.
- **Bonds** unlock battle skills (party signatures, Humaid's learned skills, Rope links) and
  the elders' confessions → **story**, and the descendant's trust → **the Pact ending**.
- **The calendar** makes every slot a choice: go deeper (moon), build (surge), or bond (evening).
- **The redesign** is the spine: how you route water and house people decides the ending.

## 9. What makes this game ours
1. **The town is the seal:** building water routes and homes literally decides who the oasis serves and which ending you get.
2. **Funded by the villain:** you rebuild with Al-Muhsin's money and blueprints until you learn the truth, then redesign and earn your own way.
3. **Magic that changes with the truth:** Echo (stolen) becomes Obaid's given magic.
4. **Dungeon as buried history:** layers are older versions of the same town, told in reverse.
5. **Two clocks:** the moon for Maitha, the surges for the town.
6. **Every party member plays differently:** Tinker, Rope, Bulwark, water magic, Mark, Tells.
7. **An Emirati oasis setting:** rarely seen in RPGs, celebrated with care.

## Changelog
- 2026-11-30 v1.0: approved.
- 2026-12-01 v1.3: pair attacks (§1.2c): gauge + follow-ups, romance tier equal (Kayed+George, Humaid+Mahra, Humaid+Obaid), friend pairs, Obaid/Maitha support roles (Kayed).
- 2026-12-01 v1.2: Grit doesn't refill in battle; third-person battle camera (Kayed, M05 playtest).
- 2026-11-30 v1.1: bond skills (battle first, then exploration, for backtracking); study evenings with Obaid; Humaid's hammer as permanent main weapon (see DECISIONS.md). All Kayed's decisions.
