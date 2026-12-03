# M12 · Residents, seal & blueprints

**Phase:** Core loop slice · **Depends on:** M11 · **Spec:** `design/gdd/residents-seal.md` (approved by Kayed
2026-12-03) · Decisions: DECISIONS rows dated 2026-12-03 ("Checklist details", "Seal", "Checklist rewards &
scope", "M12 setup", "Helpers").

## Goal
People live in the Well quarter. Each resident needs **a home and one job**; how well what they have fits
them, plus the **district checklist**, behind a **water gate**, gives the district's **seal strength**
(shown as a word + 0–100). Al-Muhsin's **blueprints** show as a tempting ghost overlay (just a good
layout, no hidden bonus), and the game quietly records how closely you follow them (for the endings).

## Steps (test-first)
### Step 1 — Data
- [x] `ResidentDef` + the Well quarter's roster: 10 living there on day 1 (in the 3 day-1 houses), 8
  rescued (Khalfan first; the rest arrive in later chapters). Names, crafts, likes, wishes drafted by
  Claude under the cultural-care rules — Kayed reviews in playtest.
- [x] `ChecklistItemDef` + the quarter's checklist: wishes (1–3 per resident, one at a time), district
  needs, a story goal, a hidden goal revealed by an old drawing found in Layer 1.
- [x] `SealBalance` (`data/balance/seal.tres`): weights, ramp, penalty, points, bond award.
- [x] `BlueprintDef`: Al-Muhsin's layout (a building per plot, a channel to the Well, his favoured household).
### Step 2 — Rules (pure) + save
- [x] `ResidentRules`: presence (day 1 / rescued home), homes and jobs (slots, built only), light roles,
  unhoused/jobless, helpers are now real residents (the M10 stand-in neighbours become residents).
- [x] `ChecklistRules`: conditions, live ticks (can be lost), hidden goals ("?????" until revealed), wish
  chains, one-time rewards (bond points, an unlocked building).
- [x] `SealRules`: F1–F6 (ramp gate, fit, checklist, penalty, strength, word).
- [x] `BlueprintAlignment` (hidden, derived): water to the Well + favoured household housed per the ghost.
- [x] Save v13: `town.residents`, `town.checklist_done`, `town.wish_step`, `bonds` (resident points).
### Step 3 — Town
- [x] The **quarter board** in the square: district view (seal word + number, water, people, checklist) and
  a People page (home / job / role for everyone).
- [x] Residents walk the quarter as figures at their homes (or waiting in the square); **talk** to one to
  see their wish and give them a home or job.
- [x] **B** toggles the blueprint overlay (ghost buildings, the channel to the Well, "his" household).
- [x] Tick / lost-tick / arrival messages; the old drawing in Layer 1; the reward building unlocks.
### Step 4 — Finish
- [x] Gate green; screenshots; Codex prompt; docs; commit; STOP for Kayed's playtest.

## Claude's defaults (Kayed may overrule after playtest)
Assigning homes/jobs is free (no slot). A job is a slot at a finished workplace (shop, workshop, garden);
Ustad Juma's job is "builder" and Hamdan's "falaj keeper". A helper's paused job still counts as a job.
Elders/children need no job; light roles (storyteller/advisor/apprentice) use no slot. Alignment is derived
from saved state (not stored twice). Lived-in houses can be replaced once everyone has moved out.

## How Kayed tests this
0. `cd $HOME\Documents\Game1`, `git pull`, reopen Godot, **F5**, **New game — Al-Nadra**.
1. Walk to the **quarter board** in the square: read the seal word and number, the people and the checklist.
2. Build a workshop, a shop and a garden (materials: Home in the dungeon). Water them (falaj). Give people
   jobs there (board or talk to them). Watch the seal rise and checklist items tick.
3. Bring Khalfan home from Layer 1; give him a home and a job.
4. Find the **old drawing** in Layer 1: a hidden checklist goal appears.
5. Press **B** in town: Al-Muhsin's blueprints. Build one area his way, one your own way; compare.
6. Tell me if housing people feels meaningful, and how the residents read (names, crafts, wishes).

## Playtest 1 changes (Kayed, 2026-12-03)
- "It looks so busy and too much… like in boxes or circles, a bulletin-board vibe." The board was one text
  page. Now `QuarterBoard` (scripts/ui/quarter_board.gd): a cork board with pinned paper cards and round
  badges — Overview (seal / water / people cards, badges for who waits for a home or work), Checklist (one
  pinned note per item with ✓ / lost / ?????), People (a card per resident → their profile card with the
  home/work/role lists beside it). Talking to someone opens their card on the board.
- "Everyone should be unemployed by default and what job works for them is on their profile… they all start
  jobless so you can be introduced to them." New games start with nobody working — the mason and the falaj
  keeper too; nothing is built/dug until Humaid asks Ustad Juma / Hamdan to take up their trade (their card
  offers it; the waiting reason says so). Profiles show "Suits work", "Home" and "Likes living near".
  Old saves keep the leads working (migration). 522 tests.

## Playtest 2 changes (Kayed, 2026-12-03)
- "I can't look through the tabs, nothing is clicking." Real cause: in town the camera captures the mouse
  (first click), and the quarter board, unlike the bag, never freed it, so a captured pointer's clicks
  never reached the cards or tabs. Fixed once for every menu: `CameraRig` frees a captured pointer
  whenever a menu or battle takes input (`InputMode` leaves explore) and takes it back when exploring
  resumes, only if it had it. Tests: tests/player/test_camera_rig.gd (2 new). 524 tests.

## Playtest 3 changes (Kayed, 2026-12-03)
- "We shouldn't be able to give jobs at the board, you have to find and talk to them… we can see it on the
  board but talking to them we can assign." The board now only reads: a profile opened from the board shows
  everything but offers no home / work / trade / role, and says where to find the person. Talking to someone
  opens their card with the choices (`QuarterBoard.open(page, who, face_to_face)`; "Goodbye" / Esc ends the
  talk). Tests in tests/town/test_quarter.gd. 524 tests.
- "Eventually we need to be able to go in the houses." Recorded for M37 (town environment): house interiors.
