# Design decisions log

Decisions made outside the GDD conversation, with dates. The GDD (Phase 2) will absorb these.

| Date | Decision | By |
|---|---|---|
| 2026-11-30 | **Pillar change:** combat is **turn-based, Persona-style** instead of real-time. Explore dungeons in real time in third person with visible enemies; first strike on the field gives an advantage, an ambush gives a disadvantage; battles are turn-based party combat. The battle twist is our own (designed in Phase 2), not copied from Persona. | Kayed |
| 2026-11-30 | **Party members:** romance options (Mahra, Obaid) are also party members. | Kayed |
| 2026-11-30 | **Relationships & romance** added as a core pillar (life-sim inspiration, our own system). 2 romance options + a town-wide friendship system. | Kayed |
| 2026-11-30 | **Setting:** Gulf (Khaleeji) inspired oasis town; Gulf names. | Kayed |
| 2026-11-30 | **Roster:** rotating party; Obaid is non-combat support (analysis, weaknesses). Fighters so far: Humaid, Mahra, Kayed, George. | Kayed |
| 2026-11-30 | **Magic/MP seed:** magic = the prisoners' stolen life. Obaid has his own spark and can refill allies' magic at a cost to himself → basis for the MP system (proposal: fighters spend MP, Obaid refills it from his own pool and tires). | Kayed |
| 2026-11-30 | **Humaid's weapon:** the widow's husband's hammer is his main weapon all game, never replaced, only upgraded/reforged via crafting (one big story reforging). | Kayed |
| 2026-11-30 | **Re-seen memory flashbacks:** each Maitha sign triggers a short two-pass flashback (as Humaid remembered it → as it really was). Needs the cutscene player (M23) to support replaying a scene with a different camera/state. | Kayed |
| 2026-11-30 | **Study evenings with Obaid:** an evening alternative to the majlis; raises the bond and teaches Humaid the prisoners' script step by step (he can then read short dungeon inscriptions himself). Fold into GDD §4 at the next GDD revision. | Kayed |
| 2026-11-30 | **Bond skills:** each bond unlocks a unique Humaid battle skill first, then an exploration/town skill at a later tier → backtracking into earlier layers for replay value. In GDD v1.1 §3.1. | Kayed |
| 2026-12-01 | **Character art technique:** hand-painted 128–256 px textures with painted-in shading under our toon shading; painted faces with texture-swap expressions; ~3–5k tris per character; environments keep palette strips. Toon shader gets a texture mode in M36. | Kayed |
| 2026-12-01 | **Rule:** reference material from existing games is studied for technique only; never copied, converted or added to the repo. | Kayed |
| 2026-12-01 | **Grit doesn't refill during a fight** (balance grit_regen 0); between-battle recovery designed in M14/M18. | Kayed |
| 2026-12-01 | **Battle camera:** third person, behind + above the acting hero, over the party toward the enemies. | Kayed |
| 2026-12-01 | **Pair attacks:** designed (GDD v1.3 §1.2c). Gauge + follow-ups; romance tier equal (Kayed+George, Humaid+Mahra, Humaid+Obaid); Humaid pairs with every fighter; Mahra+Alyazia; Obaid boosts all pairs; freed Maitha buffs the party through Obaid. | Kayed |
| 2026-12-01 | **Grit carries between field battles** and refills only at rest spots (water jars in the dungeon). Saved in `vitals` (save schema v3). HP still starts full each fight for now. | Kayed |
| 2026-12-01 | **Saving only at save points** (like safe rooms): rest spots in the dungeon + fixed spots in town (e.g. Humaid's home). The pause-menu save is a dev convenience until the save-point milestone; then it becomes read-only (load/quit). | Kayed |
| 2026-12-01 | **One action button** (Space / E / left click / A): interacts with what's in focus, otherwise swings the hammer (dungeon only). F removed. | Kayed |
| 2026-12-01 | **Level gaps in the field:** party ≥5 levels above an enemy → it flees, and a first strike routs it (instant win + XP, no battle). Within 4 levels → normal. Enemy ≥5 above → red "!!" (too strong). Party level/XP saved in `progress` (schema v4); real XP curve in M18. | Kayed |
| 2026-12-01 | **Saving ONLY at safe spots** (now: water jars; later: safe rooms). Safe-spot menu: Rest · Save · Go back to town · Leave. Pause menu: Resume · Load · Back. Supersedes the "pause-menu save as dev convenience" note above. | Kayed |
| 2026-12-01 | **Rests, D&D style:** HP and Grit both carry between fights. **Short rest** at a dungeon safe spot: 3 per delve, +50% of max HP and Grit. **Long rest** = going back to town (or sleeping at home): all full, short rests reset, **a day passes**. KO'd members get up with 1 HP after a won fight. (Constants in PartyVitals; tunable.) | Kayed |
| 2026-12-02 | **Enemy respawn:** beaten field enemies come back after a long rest (back to town / sleep = new day). | Kayed |
| 2026-12-02 | **Calendar (M07, Claude's calls, Kayed may override):** day 1 = 1 Sep; weeks = 7-day blocks; summer = May–Sep; chapter 1 moon = 15 Oct (day 45). Coming back up from the Well = long rest + **evening of the same day** (reconciles "trip = morning+afternoon" with "going back to town loses the day"); sleeping = next morning. Lost battles also rewind to the week's start. **Kayed confirmed the same-evening return (2026-12-02).** | Claude → Kayed |
| 2026-12-02 | **Hammer Blow feels like a weaker Strike** (16 power + stun chance vs Strike 18). Give Humaid's skills their own identity in Signatures I/II (M16–M17); not now. | Kayed |
| 2026-12-02 | **Dungeon kit (M08, Claude's calls):** sections are data on a 2 m grid built by a code kit (not per-piece .tscn); tests walk the data to prove shortcuts shorten the way back. Ladders are climbed by interacting (no free climbing). Falling into a pit puts Humaid back on the last ground (no damage). Rest spots are built; before that a section has no save point. Costs: ladder 2 timber + 1 rope; bridge 3 timber + 2 rope; brace 2 timber + 2 nails; rest spot 2 coral stone + 1 timber. | Claude |
| 2026-12-02 | **Free building (M08 playtest):** build mode snaps to any valid spot (ladders on any cliff, bridges over short gaps, one safe-room door per area in any wall). **Safe rooms** are separate rooms behind a built door (rest, save, home, party swap). **Party swap** in safe rooms: Humaid + 2 companions. **Fun rooms** per section: people, monster, design, build-in treasure rooms. | Kayed |
