# Progress

## Done
- **Phase 0, tooling (2026-11-30):** Godot 4.7.2 and Blender 5.3 installed headless in the cloud.
  Blender→.glb→Godot pipeline and Xvfb screenshots verified. TOOLING.md written,
  with PC setup steps for Blender MCP, Godot MCP and the Codex review flow.

- **Phase 1, story (2026-11-30):** WORLD, CHARACTERS, PLOT and CHAPTERS drafted together with Kayed;
  all four story files approved (Phase 1 complete). Pillar change logged: turn-based Persona-style combat (docs/design/DECISIONS.md).

- **Phase 2, game design (2026-11-30):** GDD v1.0 approved (builder-checked).
- **Phase 3 (2026-11-30):** title *The Echoes Beneath*; MASTER_PLAN v1.0 approved.
- **Phase 4 (2026-11-30):** 43 milestone files in `docs/milestones/` (M01 fully detailed).
- **M01 · Project skeleton (2026-11-30):** Godot 4.7.2 project (Compatibility renderer), boot scene,
  autoload stubs, GUT v9.7.1 + 9 tests, perf baseline + F3 overlay, `tools/check.sh` gate → CHECK OK.
  Codex review: 9 findings → 8 fixed, 1 deferred to M04; gate hardened (13 tests, flow smoke).
  **GTX 980 baseline (Kayed, 2026-11-30): 116 FPS / 8.6 ms at the full budget (≈154k tris, 763 draw calls incl. 2-cascade shadows).** ~2× headroom over 60 FPS.
  Colour pass only (fixed camera, shadows off): **8.3 ms median / 8.3 ms p95, 120 FPS (VSync-capped at 1920×1080), 408 draws, 166k prims**: no stutter.

- **M02 · Cel-shader & outlines (2026-11-30):** toon shader (3 bands, violet shadow glaze, rim),
  coloured inverted-hull outlines, `withered` 0–1, `ToonMaterial` factory, 12-colour town palette,
  shader lab (slider/outline toggle/light). Screenshots reviewed and tuned.
  Codex review: 10 findings, all valid, all fixed (2 reproduced with new render tests); shadow acne found
  and fixed. Shared materials, shadowless outline hulls, key/fill lighting. 21 tests + 3 render checks.

- **M03 · Player & camera (2026-12-01):** Humaid capsule walks/runs (camera-relative, smooth accel/turn,
  slopes, 0.2 m steps), third-person orbit camera (spring-arm collision, zoom, recentre, mouse + pad),
  Interactables with prompts, grey-box courtyard. Physics interpolation for 120 Hz. Playtest fixes: slower camera, robust stairs. Codex review: 10 findings fixed (render-rate camera
  collision, landing-checked step-up, single deadzone, Start works, LOS interaction, device-aware prompts). 63 tests.

- **M04 · Save/load (2026-12-01):** versioned JSON envelopes, atomic writes + .bak, all-or-nothing loading
  with migrations (v0→v1) and validation, int-faithful JSON, safe flag values, pause menu with Save/Load,
  courtyard remembers position + crate. Codex review: 11 findings fixed (verified staging + auto-recovery,
  strict format detection, exact numbers, bounded validation). 97 tests; CHECK OK.

- **M05 · Battle core (2026-12-01):** Persona-style turn-based battles: speed order, advantage/ambush,
  Attack/Skills/Items/Guard, Grit costs, stun, weak/resist, crits, seeded RNG, enemy AI, victory (XP+loot)
  and defeat screens; shipped data (Humaid, Mahra, Kayed vs 2 Rot-crawlers); InputMode scoping.
  Playtest changes: tougher crawlers, faster pacing, over-the-shoulder camera, no Grit refill, WASD menus.
  Codex review: 8 findings fixed (InputMode owner tokens, auto-pass, data validation, explicit balance file,
  safe retry). 143 tests.

- **M06 · Field encounters (2026-12-01):** roaming Rot-crawlers (patrol/chase/give-up), Humaid's hammer strike
  (advantage), rear-contact ambush, fade to battle and back to the same spot with invulnerability, defeated
  enemies saved (save schema v2 + migration), placeholder game over. 167 tests.
  Playtest 1 (Kayed): "ambush felt like 0 chance; enemies should walk to you when they see you; attack needs a
  dash". Battle sim showed the ambush *battle* is fair (38/40 wins); the cause was in the field (crawlers chased
  faster than Humaid walks, wide rear arc, no strike reach). Fixed: chase 3.6 → 2.9 m/s (below walk 3.2), rear
  arc 120° → 135°, "!" alert (0.6 s, turns to face, then walks over), 2.2 m strike lunge with stretch, contact
  mid-swing = advantage. 173 tests.
  Playtest 2 (Kayed): Grit kept between fights and refilled only at rest spots (new water-jar rest spot; save
  schema v3 "vitals" + migration); one action button Space/E/click/A (use, else strike), F removed. Wants saving
  only at save points later (recorded in DECISIONS). 184 tests.
  Playtest 3 (Kayed): level gaps (outclassed enemies flee, first strike = instant rout + XP; red "!!" for enemies
  5+ levels above), party level/XP in save schema v4 (curve in M18; PgUp/PgDn dev keys in the test room). Saving
  ONLY at safe spots: water-jar menu Rest · Save · Go back to town · Leave; pause menu lost Save; Load returns
  you to the saved spot. Town (courtyard) got a home safe spot. 193 tests.
  Playtest 4 (Kayed): HP carries too; D&D-style rests — short rest at dungeon safe spots (3 per delve, +50% HP and
  Grit), long rest = back to town or sleep at home (full, next day). Save schema v5 (delve). 196 tests.
  Playtest 5 (Kayed): rests confirmed working. Ally targeting (Date Cake) was unreadable → camera turns to face the
  party, prompt line "Date Cake → Mahra (HP x/y)", target's panel outlined green with ». 197 tests.
  Kayed: beaten enemies come back after a long rest (WorldState.respawn_all). 198 tests.
  Codex review: 10 findings, all valid, all fixed (one-transition router + battle tokens, safe resume
  fallback, PauseLock, one claim per swing, no strikes through walls, flee/chase unstuck, range
  validation, click capture, tests). See docs/reviews/M06_codex_review.md. 214 tests.

- **M07 · Calendar & day slots (2026-12-02):** CalendarRules (dates from 1 Sep, slots, weeks, summer
  afternoons, activity rules, moon phase, deadline), ChapterDef + chapter 1 (moon 15 Oct), Calendar
  autoload (spend/sleep/return-from-Well/montage skip, weekly autosave, missed moon → game over →
  rewind), calendar HUD (date, slot, week, moon icon, countdown), Calendar test scene, "Go down the
  Well" in town, save schema v6. Fixed: town ignored a load made in another scene. 243 tests.
  Playtest 1: the Well could never be focused (focus point on the rim blocked line of sight). Fixed. 244 tests.
  Codex review: 10 findings, all valid, all fixed (one time path with deadline-first + latch, vetted
  checkpoints via SaveService.peek, safe rewind, terminal game-over transition, chapter registry,
  sandboxed calendar test, HUD/moon fixes). See docs/reviews/M07_codex_review.md. 262 tests.

- **M08 · Dungeon kit & building shortcuts (2026-12-02):** DungeonField base (from the test room),
  DungeonLayout (2 m grid data + path checks), DungeonKit v0, Buildable (ghost, cost, permanent),
  ladder/bridge/brace/rest spot, Layer 1 section A (long way round; bridge and ladder shortcuts proven
  shorter: 108 m → 60 m / 80 m), rope up the Well, fall guard, inventory + build rules, save v7
  (world.built). Courtyard Well → Layer 1. 284 tests.
  Playtest 1 (Kayed): stairs fixed (ramp lip); FREE BUILD MODE [B]/(Y) (ladders, bridges, safe-room
  door snap to any valid spot); safe rooms = separate rooms behind a wall door (rest/save/home + party
  board); party swap (Humaid + 2; George placeholder); fun rooms: old coffee house, lost potter Khalfan,
  crawler nest, build-in loft. 305 tests.
  Playtest 2 (Kayed): rooms are buildable too — sketch the hand-made rooms for blueprints, then build a
  monster pit (fights on demand, daily chest), shelter (lost people wait, come home with you), coffee
  house (daily Grit) or storeroom (stash; save v8) through any wall, one of each per area. 310 tests.
  Playtest 3: Khalfan talkable (prompt was inside his body; ignore_bodies + every-prompt sweep test),
  visible exit doors, room names/colours/door signs (placeholders). 311 tests.
  Playtest 4: blueprints are visible stands with a glow + label (were bare prompts). 312 tests.
  Codex review: 11 findings, all valid, all fixed (validated placements, floor-end bridges, ladders
  open rails, build rechecks + prepare-before-pay, Esc while paused, travel ownership, safe fall
  recovery, save v9 legacy ids, party validation, spot cache, real-flow tests). 325 tests.

- **M09 · Materials & inventory (2026-12-02):** ItemDef + item data, Items registry, stack-capped
  Inventory, 10 weekly salvage piles in Layer 1 with "+N" pop-ups, battles use the bag's date cakes
  and add loot, bag screen [I], save v10 (world.salvage). 341 tests.
  Playtest 1: undiscovered blueprints show as "?????" in the build menu (no spoilers).
  Codex review: 8 findings fixed (rewards overflow to the storeroom, battle bag snapshot, piles refill in place, migration keeps excess, bag waits for hand-offs); 352 tests. See `docs/reviews/M09_codex_review.md`.

- **Design pass (2026-12-03):** Kayed answered ~60 design questions and walked through every M10–M14 GDD;
  all approved (`design/gdd/`, DECISIONS 2026-12-03). Deep-past lore proposal `docs/story/DEEP_PAST.md`.
  Decided code changes built: morning-only delves, rout = full loot, no field Retry (practice battle keeps
  it), hidden room name + "room sketch" text, ladders on braced rubble. 371 tests.

- **M10 · Town grey-box (2026-12-03):** Al-Nadra scene (square + Well, Umm Saif's house = home/save, the
  Well quarter with 8 plots, 3 lived-in day-1 houses). Plans are free; site crates (put in from the bag /
  fill from storeroom, reserved, "In site crates" line in the bag); the word + helpers; Ustad Juma builds
  over work shifts (2 + 1 per helper + 1 if Humaid helps; summer = morning only); replace/remove/stop =
  half back; cancel a plan = crate back in full. TownData/TownRules/ConstructionRules (pure), save v11
  (town). The town is now the router's town and the boot's "New game". 428 tests.
  Codex review: 8 findings fixed (queue rechecks every start rule, per-shift builder days, town clock never
  ahead of the calendar, stricter help/helper validation, hidden crates never take focus, run-tied checkpoints,
  town_changed per changed plot); 439 tests. See `docs/reviews/M10_codex_review.md`.
  Playtest 1 (Kayed): "works"; building now grows at the start of each shift (wake up to higher walls). 440 tests.

- **M11 · Falaj routing (2026-12-03):** a 2 m routing grid over the Well quarter (falaj head at the north end,
  the Well a destination); Hamdan's planning board opens an overhead planner: drag a path (mouse or
  stick/keys) = one falaj job with a site crate at its start, dug by Hamdan over shifts in the shared
  construction queue (Juma builds, Hamdan digs, each may help the other). WaterNetwork (pure BFS): gates,
  splits, loops, cisterns (hub + water within 2 cells), wet/dry buildings, head capacity 6 nearest-first,
  water to the Well. Gates toggle free; remove a stretch = half back; [B]/(Y) piece list; [Z]/(X) undo.
  Save v12 (town.falaj). 479 tests. Self-playtest fixes (mouse aiming, prompts, HUD, path colour, gate choice): 482 tests. Playtest 1 (Kayed): erase planned channel (right mouse/X/LB, [B] Remove this piece). 491 tests.

- **M12 · Residents, seal & blueprints (2026-12-03):** 18 residents drafted (10 on day 1 in the 3 houses, 8
  rescued: Khalfan first), each needing a home and one job (elders/children: light roles). The quarter board
  (seal word + 0–100, water, people, checklist, People page) and talking to residents assign homes and jobs.
  District checklist (wish chains, needs, story, a hidden goal revealed by an old drawing in Layer 1): live
  ticks that can be lost, one-time rewards (bond points, the arish seat). Seal = ramp water gate × (70% fit +
  30% checklist) − capped penalty. Al-Muhsin's blueprint overlay ([B]/(Y)), alignment derived and hidden.
  The M10 stand-in helpers are real residents now. Save v13. 519 tests. Playtest 1: bulletin-board UI (cards + badges), everyone starts jobless (Juma/Hamdan taken on in person), profiles show what suits them. 522 tests. Playtest 2: menus free a captured mouse (board tabs/cards clickable). 524 tests. Playtest 3: the board only shows; homes/work are given by talking to the person.

- **M13 · Majlis & basic bonds (2026-12-03):** the quarter's majlis lies in ruins on a fixed plot on the
  square (house-sized, 8 work points; "Rebuild the majlis" is a story goal; repaired, never replaced). Rebuilt,
  it opens each evening: a lantern-lit room with Mahra, Umm Saif and every resident gathered, a guest list with
  each bond's word + number + points to the next tier; sit with someone → a talk (v0 JSON, 2–3 answers, bonds
  only go up) or a quiet evening (+1). The evening is spent when a sitting ends. 3 talks each for Mahra and Umm
  Saif (her third plants one fair clue). BondRules (tiers from data/balance/bonds.tres, cap 100), wishes give
  bond points through the cap, "Rest until evening" at home (stand-in until M14). Save v14 (talks). 549 tests.

## Next
- Kayed: follow docs/TOOLING.md §2 on the PC and confirm the Blender/Godot MCP tests pass.
- Decide on image generation (provider + key), see TOOLING.md §3.
- M01 complete ✅ (playtest + Codex review). Re-check done ✅.
- Kayed: playtest M02 (Shader lab), Codex review done ✅.
- M03 playtest ✅ (Kayed, 2026-12-01: camera speed and stairs fixed, "all is good"). Codex review done ✅.
- Kayed: playtest M04 (pause menu save/load in the courtyard). Codex review done ✅.
- M05 playtest ✅ + Codex review ✅.
- M06 playtests ✅ + Codex review ✅ (fixes need a quick re-check by Kayed).
- M07 playtest ✅ + Codex review ✅.
- M08 playtests ✅ + Codex review ✅.
- M09 Codex review processed ✅.
- M10 playtest ✅ + Codex review ✅.
- M11 playtest ✅ (erase added).
- M12 playtests ✅ (3 rounds). Codex prompt `docs/reviews/M12_codex_prompt.md` (answer pending).
- Kayed: playtest **M13 · Majlis & basic bonds**; Codex prompt `docs/reviews/M13_codex_prompt.md`.
  Then **M14 · One full week** on "next".

## Known issues
- Save safety under a *real* Windows file lock (antivirus/OneDrive) is modelled by fault injection, not tested on Windows.
- Cloud FPS numbers are meaningless (software rendering); GTX 980 numbers come from Kayed (baseline above).
- Codex runs only on the PC; reviews go through docs/reviews/ (see TOOLING.md §2.4).
- Image generation is not set up yet.
- The cloud container is temporary; the reinstall snippet is in TOOLING.md §1.
- Export (M43): the conversation files are plain JSON (data/conversations_v0/*.json); add them to the export include filter, or they will be missing from the build.
