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

## 2. Town building
*Next.*

## 3. Progression
## 4. Relationships & romance
## 5. Calendar & time
## 6. Dungeon exploration
## 7. Crafting & economy
## 8. Core loop
