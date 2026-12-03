# THE ECHOES BENEATH — MASTER PLAN

> **Status:** v1.0 APPROVED by Kayed (2026-11-30). This is the source of truth; every
> change gets a dated entry in the Changelog at the bottom.
> **Built from:** `docs/story/*` (approved) and `docs/design/GDD.md` v1.0 (approved).
> Detailed, test-first task lists live in `docs/milestones/M##_*.md` (Phase 4).

---

## 1. Vision
A cel-shaded, cosy-but-creepy RPG set in **Al-Nadra**, a ruined Emirati-coded oasis town built
as a seal over people it stole from. **Humaid**, an ordinary, nervous young craftsman, goes
down the Well after his sister **Maitha**. Above, he rebuilds the town's water and homes,
and how he rebuilds decides who the oasis serves. Below, he digs through the town's buried
past, in reverse, toward the founder who never died.

**The feeling:** warm lantern-lit evenings in the majlis; a creeping dread at the bottom of
the Well; the satisfaction of water flowing back to people who need it.

## 2. Pillars
1. **Dungeon crawling:** hand-crafted sunken layers, real-time exploration, Persona-style
   turn-based party combat (3 fighters + Obaid in support).
2. **Town building:** water + people = the seal. Free falaj routing, fixed plots, residents.
3. **Progression:** Humaid the jack of all trades (mentors + friends); party XP, bonds, gear.
4. **Relationships & romance:** shared work, majlis evenings, gifts; Mahra and Obaid.
5. **Story campaign:** prologue + 5 chapters on a calendar with two clocks (moon + surges),
   three earned endings.

## 3. Core loop
See GDD §8. In one line: **each day, choose: go deeper (moon), build (surge), or bond
(evening)**. Each feeds the others: dungeon → materials, clues and XP; town → seal, mentors and
goods; bonds → battle skills, confessions and the ending.

## 4. Systems and how they connect
| System | Owns | Reads from | Writes to |
|---|---|---|---|
| **Calendar** | date, slot, moon & surge schedule, weekly autosave | — | triggers deadlines, Echo drain, Obaid rest |
| **Battle** | turn order, abilities, damage, victory/defeat | party, gear, bonds, magic resource | XP, loot, story flags |
| **Magic** | Echo meter → Obaid's store | calendar (night drain/refill), story flag `magic_switched` | enemy scaling for next day |
| **Dungeon** | layers, built shortcuts, safe rooms, signs | crafting (what can be built) | materials, encounters, flags |
| **Town** | districts, plots, buildings, falaj grid, residents, seal score, blueprint alignment | inventory, calendar (surges) | seal strength, withered state, mentors, goods |
| **Crafting & economy** | recipes, inventory, money, souq | skills, materials | gear, structures, gifts |
| **Progression** | party XP/levels, Humaid's craft & learned skills | battle, crafting, bonds | stats, abilities |
| **Bonds** | relationship points, tiers, majlis, gifts | town (homes rebuilt), dungeon (taken down), crafting | battle skill unlocks, story scenes, ending requirements |
| **Story** | flags, chapter state, cutscenes, dialogue | everything | unlocks, endings |
| **Endings** | which endings are earned | town (alignment, water network, housing), bonds, prisoners' trust | final choice |

**Rule:** systems talk through the `GameState` (data) and an `EventBus` (signals), never by
reaching into each other's nodes.

## 5. Technical architecture

### 5.1 Engine & rendering
- **Godot 4.7.2 stable, GDScript only.** Typed GDScript everywhere (`var hp: int`).
- **Renderer: Compatibility (OpenGL 3.3).** Lightest on the GTX 980, and it renders the same in
  the cloud (Xvfb + Mesa) as on Kayed's PC, so screenshot checks are trustworthy. Cel-shading,
  outlines, shadows from one directional light and glow all work in it. Revisit only if a
  needed feature is missing (changelog entry required).
- **Performance budget (1080p, 60 fps on GTX 980):** ≤150k visible tris, ≤500 draw calls,
  1 shadowed directional light, ≤256–512 px palette textures, inverted-hull outlines on
  characters/props only. Each dungeon layer is split into streamed sections if needed.
- **Shadows (added M01):** directional light uses **2 PSSM cascades, 60 m max distance**.
  Only characters, buildings and large props cast shadows; small clutter and terrain
  details don't. The draw-call budget counts the colour pass; shadow passes add up to
  ~2× on top (M01 baseline: 400 meshes = 1,101 draws with 4 cascades, 770 with 2).
- **Toon rendering rules (added M02):** outlines are separate shadowless hull nodes (never
  `next_pass`); materials are shared per palette entry + group (district); the sun uses
  `shadow_bias 0.15`, `shadow_normal_bias 2.5`; local lights (lanterns) are soft fills that fade
  to zero; rendered output is asserted in `tools/check.sh` (image checks).

### 5.2 Code structure
- **Autoloads (singletons):**
  - `GameState`: the one serialisable state (party, inventory, town, bonds, flags, calendar).
  - `EventBus`: global signals (`day_advanced`, `slot_changed`, `battle_finished`, `surge_hit`…).
  - `SaveService`: JSON save/load, versioned, with a migration step per version.
  - `Calendar`, `MagicService`, `TownService`, `BondService`, `StoryService`: logic that
    operates on `GameState`.
  - `SceneRouter`: scene changes and transitions (town ↔ dungeon ↔ battle).
- **Logic/scene split:** game rules live in plain `RefCounted` classes under `scripts/logic/`
  with no node dependencies, so they're unit-testable headless. Scenes only display and call logic.
- **State machines** for player, battle flow and the day cycle.

### 5.3 Data architecture (data-driven content)
- **Definitions = Godot custom Resources** (`class_name … extends Resource`) in
  `scripts/data/`, with content saved as `.tres` in `data/`:
  `CharacterDef`, `AbilityDef`, `EnemyDef`, `EncounterDef`, `ItemDef`, `RecipeDef`,
  `BuildingDef`, `DistrictDef`, `PlotDef`, `ResidentDef`, `MentorDef`, `BondDef` (tiers),
  `ChapterDef` (moon dates, surge dates, free days), `LayerDef`.
- **Every definition has a stable string `id`** (e.g. `&"ability_george_tide"`). Save files
  store ids, never resource paths.
- **Dialogue:** the **Dialogue Manager** addon (nathanhoad, Godot 4) with `.dialogue` files
  in `data/dialogue/`; conditions read `GameState` flags. (Version check in M23; if it doesn't
  support 4.7, fallback is a small JSON dialogue format, logged in the changelog.)
- **Balance numbers** (Echo thresholds, drain rates, prices) live in `data/balance/*.tres`,
  never hard-coded.
- **Save format:** `user://saves/slot_N.json` + `slot_N.png` thumbnail.
  `{ "schema_version": N, "game_version": "…", "state": {…} }` (schema v10 as of M09; see
  `design/gdd/save.md`). Weekly autosave (rewind point for a missed moon); otherwise saving happens
  only at save spots (dungeon safe rooms, Humaid's home), never from the pause menu.

### 5.4 Testing
- **GUT (Godot Unit Test)** addon for unit tests of `scripts/logic/` (calendar, Echo, water
  flow, seal score, damage, save round-trip). Run headless:
  `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`.
- **Smoke test:** boot every main scene headless, with zero errors in the log.
- **Screenshot checks:** Xvfb + opengl3 render of key scenes, viewed by Claude before
  Kayed's playtest.
- `tools/check.sh` runs all of the above; it must pass before every milestone commit.

## 6. Folder structure
```
Game1/
├─ project.godot
├─ addons/              gut/, dialogue_manager/ (third-party, pinned versions)
├─ assets/
│  ├─ models/           *.glb exported from Blender (characters/, town/, dungeon/, props/)
│  ├─ textures/         palette strips, gradients, painted art (ui/, portraits/, skies/)
│  ├─ shaders/          toon.gdshader, outline.gdshader, withered.gdshader
│  ├─ audio/            music/, sfx/, voice_barks/
│  └─ fonts/
├─ data/                *.tres definitions, dialogue/, balance/
├─ scenes/
│  ├─ main/             boot, title, game root
│  ├─ player/           humaid controller, camera rig
│  ├─ battle/           battle scene, UI
│  ├─ dungeon/          layer_1 … layer_4, modular kit scenes
│  ├─ town/             al_nadra, districts, plots, falaj grid
│  └─ ui/               HUD, menus, majlis, calendar
├─ scripts/
│  ├─ autoload/         GameState, EventBus, SaveService, services
│  ├─ logic/            pure rules (testable)
│  ├─ data/             Resource class definitions
│  └─ components/       reusable node scripts
├─ tests/               GUT tests mirroring scripts/logic/
├─ tools/
│  ├─ blender/          Python scripts that generate models → assets/models
│  └─ check.sh          tests + smoke + screenshots
└─ docs/                story/, design/, milestones/, reviews/, art/, MASTER_PLAN.md, PROGRESS.md
```

## 7. Asset pipeline
- **3D (Blender 5.3):** models built from Python scripts in `tools/blender/` (reproducible,
  reviewable in git), or by hand/MCP on Kayed's PC. Low-poly, bevelled, chunky silhouettes;
  materials = flat colours/palette strip UVs. Export `.glb` (Y-up, applied transforms,
  meters) to `assets/models/<category>/<name>.glb`.
- **Rigs & animation:** one shared humanoid rig for all humans (Humaid, party, NPCs), so
  animations are reused. Animations as NLA actions → glb animation tracks. Names:
  `idle`, `walk`, `run`, `attack_1`, `cast`, `hit`, `ko`, `victory`, `talk`.
- **Godot import:** an import script applies the toon material and the outline to `.glb` scenes
  automatically; collision via `-col` suffix naming.
- **Textures:** 256–512 px palette strips per area (8–12 colours), per `docs/ART_STYLE.md`.
  The withered look is a shader parameter (desaturate + flatten bands), not separate textures.
- **Painted art (image model):** only skies, UI, portraits and key art. Every prompt reuses
  the ART_STYLE prompt block. Image generation is not set up yet (TOOLING §3); until then,
  prompts are written to `docs/art/` for Kayed to run in Codex.
- **Naming:** `snake_case`, category prefixes (`chr_humaid.glb`, `bld_house_small.glb`,
  `dng_l1_wall_a.glb`, `prp_lantern.glb`).

## 8. Scope: MVP vs full

### 8.1 MVP = the vertical slice (milestone M28)
Prologue + Chapter 1, fully playable with placeholder art (primitives + cel-shader):
- Humaid, Mahra, Kayed, George as fighters (3 in battle) + Obaid's Tells.
- Layer 1 (one hand-crafted layer, grey-boxed), its moon boss.
- One district rebuilt with falaj routing, residents and the blueprint overlay; one surge.
- Calendar with day slots, the first moon deadline (with game-over rewind), weekly autosave.
- Echo meter (fill, lock, next-day scaling).
- 3 crafts with mentors (carpentry, smithing, weaving), basic gear crafting, salvage.
- Majlis evenings and bond tiers 1–2 for the party; gifts.
- Save/load.

**Success test:** Kayed can play from the title screen to the Chapter 1 full moon, about 2–3 hours,
and wants to keep going.

### 8.2 Full game
All 5 chapters, 4 layers, 5 fighters + Obaid, the magic switch, three earned endings,
mentors and crafts across all districts, full bond tiers and romances, the art pass, audio, polish.

### 8.3 Cut order (if time runs short, cut from the top)
1. Number of crafts/mentors beyond 6.
2. Side requests and minor-townsfolk content.
3. Extra bond tiers for non-romance characters (keep core story tiers).
4. Gift system depth (keep likes/dislikes only).
5. Layer size (shrink, don't remove).
**Never cut:** the 4 layers, the 3 endings, the two clocks, the redesign→ending link, either romance.

## 9. Team & routing
| Who | Does |
|---|---|
| **Opus (main)** | architecture, milestone plans, hard bugs, integration, final say on merges |
| **Sonnet subagents** | routine implementation tasks inside an approved milestone |
| **Haiku subagents** | quick searches, sweeps, boilerplate, data entry (`.tres` content) |
| **Codex (Kayed's PC)** | reviews every milestone before playtest (`docs/reviews/M##_codex_prompt.md`); isolated coding tasks; Opus checks its output |
| **Blender** | headless scripts in the cloud; MCP on Kayed's PC for hands-on modelling |
| **Image model** | painted art only, ART_STYLE prompt block every time |

**Milestone ritual (Phase 5):** re-read MASTER_PLAN + milestone file → build (TDD) →
`tools/check.sh` green → screenshots checked → Codex review prompt written → Kayed runs
the review → fixes checked → tick the checklist → update PROGRESS.md → commit + push →
**STOP**, tell Kayed how to playtest, and wait for "next".

## 10. Risks
| Risk | Impact | Mitigation |
|---|---|---|
| **Scope:** RPG + town builder + life sim | could never finish | vertical slice first (M28); cut order §8.3; each milestone playable |
| **Falaj routing feels fiddly** | the core twist is unfun | grey-box and playtest the routing early (M11), iterate before content |
| **Balance across two clocks** (moon + surges) | stress, not cosiness | all numbers in `data/balance`; balance pass M41; deadlines generous in the slice |
| **Echo "stronger tomorrow" frustrates players** | punishing feel | capped scaling tiers; tested in M15; telegraphed by whispers |
| **Writing volume** (majlis, bonds, 5 chapters) | slows everything | dialogue tool early (M23); tiered stories kept short; montage skips |
| **Cultural representation** | misrepresenting real heritage | ART_STYLE do-not list; heritage details researched; Kayed reviews all culture-heavy content |
| **Performance on GTX 980** | stutter | Compatibility renderer, budgets §5.1, perf check in every milestone, perf pass M42 |
| **Cloud ≠ PC differences** | "works here, not there" | Compatibility renderer in both; Kayed playtests every milestone on PC |
| **Codex/MCP only on PC** | review bottleneck | review prompts written ahead; Kayed batches reviews |
| **Save compatibility** | broken saves between versions | versioned schema + migrations from M04 |

## 11. Milestones (build order)
Each milestone = one focused session, playable when done. Detailed files come in Phase 4.
Big story milestones may be split further in Phase 4.

### Foundations
- **M01 · Project skeleton:** Godot project (Compatibility), folders, autoload stubs, GUT, `tools/check.sh`, perf baseline scene.
- **M02 · Cel-shader & outlines:** toon shader (2–3 bands, cool shadows), inverted-hull outline, withered shader parameter, test scene + screenshot.
- **M03 · Player & camera:** Humaid capsule controller (walk/run/interact), third-person camera with collision, in a grey-box courtyard.
- **M04 · Game state & save/load:** `GameState`, `SaveService` (versioned JSON, migrations), save/load round-trip tests.
- **M05 · Battle core:** turn order, attack/skill/item/guard, HP/MP, victory/defeat, data-driven abilities and enemies, battle UI (placeholder).
- **M06 · Field encounters:** visible roaming enemies, field strike (advantage) / ambush, transition to battle and back.

### Core loop slice (minimal version of every system, then one week end-to-end)
- **M07 · Calendar & day slots:** Morning/Afternoon/Evening/Night, chapter dates, moon deadline + game-over rewind, weekly autosave, summer-afternoon rule.
- **M08 · Dungeon kit & building shortcuts:** modular layer-1 kit, a grey-box section, build ladder/bridge (persistent), a rest spot.
- **M09 · Materials & inventory:** salvage nodes, inventory, item definitions.
- **M10 · Town grey-box:** one district, plots, place/replace buildings.
- **M11 · Falaj routing:** grid channels, gates, splits, water-flow simulation, buildings need water. **(Playtest checkpoint: is routing fun?)**
- **M12 · Residents, seal & blueprints:** residents in homes/workplaces, wellbeing, seal strength, blueprint overlay + alignment tracking.
- **M13 · Majlis & basic bonds:** evening majlis, sit with someone, conversation choices, bond points.
- **M14 · One full week:** an integrated loop (dungeon → materials → build → majlis → night) playable for 7 in-game days.

### Systems depth
- **M15 · Magic & Echo:** everyone's small spell sets, Echo fill/lock/drain, next-day enemy scaling tiers.
- **M16 · Signatures I:** Humaid Tinker, Kayed Bulwark, Mahra Rope (links by bond).
- **M17 · Signatures II:** George water magic, Alyazia & Shaheen Mark (two actors), Obaid Tells (support slot).
- **M18 · Party & XP:** roster of 5, 3 in battle, rotation, XP and levels.
- **M19 · Withering surges:** surge events, withered/restored districts, shaken residents, the withered shader in use.
- **M20 · Crafting & gear:** recipes, crafted weapons/charms/tools, dungeon structures from recipes.
- **M21 · Mentors & Humaid's skills:** craft skill trees by use, mentor tiers; learning friends' battle skills and George's magic.
- **M22 · Bond tiers & gifts:** tiered personal stories, bond skills (battle first, then exploration skills that open earlier layers), study evenings, gifts, likes/dislikes.
- **M23 · Dialogue & cutscenes:** Dialogue Manager integration, portraits, simple camera cutscenes, flag conditions.
- **M24 · Economy:** Al-Muhsin's stipend + blueprint bonus, goods production, souq trading.
- **M25 · UI/UX pass:** HUD, calendar UI, battle UI, town UI, menus, readable at 1080p.

### Story chapters
- **M26 · Prologue:** arrival → the fall → tutorial descent → Mahra → Umm Saif → the letter → the clock.
- **M27 · Chapter 1 town & story:** first district by the blueprints, Mahra/Obaid/Kayed & George join, Umm Saif's confession, signs.
- **M28 · Chapter 1 Layer 1 + moon boss:** full Layer 1, first surge, Barghash's first step, the end-turn letter. **→ VERTICAL SLICE (MVP) COMPLETE.**
- **M29 · Chapter 2 Layer 2:** the pearling-boom layer, drowned banquet boss.
- **M30 · Chapter 2 story:** Bu Majid, Alyazia & Shaheen join, Kayed & George switch sides, the mural.
- **M31 · Chapter 3 Layer 3:** the founders' layer, sealing chamber.
- **M32 · Chapter 3 story:** Hamdan's ritual, Barghash's name, Umm Saif's betrayal, Saif, Mahra breaks, the blueprints burn, Obaid's spark, stipend ends.
- **M33 · Chapter 4 Layer 4 + magic switch:** the prisoners' city, the descendant, the switch to Obaid's store, prisoners' trust, material choice.
- **M34 · Chapter 4 story + Maitha:** the truth, the prisoners speak, the Maitha fight (free, not kill).
- **M35 · Chapter 5 & endings:** final redesign, Umm Saif's choice, the descent, Barghash, ending gating, Cage/Breaking/Pact, epilogue variants.

### Art pass
- **M36 · Characters:** Blender models, the shared rig, animations for the party, the elders, Barghash and Maitha.
- **M37 · Town environment:** Al-Nadra buildings, falaj, palms, fort, souq, withered/restored states; **house interiors you can walk into** (Kayed, 2026-12-03), residents at home inside.
- **M38 · Dungeon layers:** modular art kits for the 4 layers.
- **M39 · Painted art:** portraits, UI frames and icons, skies, title/key art.
- **M40 · Audio:** music, SFX, voice barks, ambient soundscape.

### Polish
- **M41 · Balance:** Echo, economy, deadlines, battles, progression curves.
- **M42 · Performance:** profiling and fixes on the GTX 980.
- **M43 · Polish & release build:** bug bash, accessibility basics, Windows export, final playtest.

---

## Changelog
- 2026-11-30 v0.1: first draft from approved story + GDD.
- 2026-11-30 v1.0: approved by Kayed.
- 2026-12-01 v1.3: §5.1 toon rendering rules from the M02 review.
- 2026-11-30 v1.2: M22 scope adds bond exploration skills + study evenings (GDD v1.1).
- 2026-11-30 v1.1: §5.1 shadow rule added from the M01 perf baseline (4 cascades nearly tripled draw calls).
