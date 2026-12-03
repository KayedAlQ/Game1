# M13 · Majlis & basic bonds

**Phase:** Core loop slice · **Depends on:** M12 · **Spec:** `design/gdd/majlis-bonds.md` (approved by Kayed
2026-12-03) · Decisions: DECISIONS rows dated 2026-12-03 ("Majlis", "Bonds & rewind", "Daily flow details",
"M13 setup").

## Goal
The majlis of the Well quarter lies in ruins on the square. Rebuilding it (house-sized, 8 work points) is a
story goal on the checklist. Once it stands, each **evening** Humaid can walk in, see who is gathered (each
with their bond **word + number + points to the next tier**), sit with one person and have a short
conversation with 2–3 choices. Every choice raises the bond (never lowers it). When someone has nothing new
to say, a **quiet evening** gives a small gain. The evening is spent only when a sitting ends.

## Steps (test-first)
### Step 1 — Data
- [x] `BuildingDef` "majlis" (category `majlis`, medium, 8 work points, modest cost, no water) on a new
  **fixed plot** on the square (`PlotDef.fixed`): repairable, never replaced or removed ("The majlis stays.").
- [x] Checklist story goal "Rebuild the majlis" (`built_building majlis`).
- [x] `BondBalance` (`data/balance/bonds.tres`): thresholds `[10, 25, 45, 70, 100]`, cap 100, sit 2, quiet
  1, words Stranger · Known · Friendly · Close · Trusted · Like family, the non-resident bond people
  (Mahra, Umm Saif). Wish gain stays `seal.tres` `bond_per_wish` (4).
- [x] Conversations v0 (`data/conversations_v0/*.json`): 3 for Mahra (ice, tiers 0–2 voice), 3 for Umm Saif
  (warm; the third carries one subtle, fair clue), quiet-evening lines for both, and a shared pool for
  residents without talks yet. Cultural-care checked.
### Step 2 — Rules (pure) + save
- [x] `BondRules`: points / add (only up, capped, known people only) / tier / word / to_next / view.
- [x] `MajlisRules`: open? (built + evening + moon), guests (Mahra, Umm Saif, residents present), next talk
  (fixed order, each once) or quiet evening, finish a sitting (sit gain + choice), finish a quiet evening.
- [x] Wish gains go through `BondRules.add` (cap).
- [x] Save v14: `talks` = {person: {seen: [ids], quiet: int}}; bonds may name Mahra / Umm Saif; validation.
### Step 3 — Town
- [x] The ruined majlis on the square (broken walls), plan "Majlis" on its plot like any building.
- [x] The rebuilt majlis: a door into a lantern-lit room (cushions along the walls, coffee pot, dates), the
  gathered people seated, a guest list with word + number + to the next tier.
- [x] Sit with someone → conversation panel (lines → 2–3 choices → reply → bond update); quiet evening.
- [x] "Rest until evening" at Umm Saif's house (stand-in until the M14 day loop) so evenings are reachable.
- [x] Bonds show "word · number (n to the next)" on the quarter board's profile cards.
### Step 4 — Finish
- [x] Gate green; screenshots; Codex prompt; docs; commit; STOP for Kayed's playtest.

## Kayed's answers at the start (2026-12-03)
Umm Saif's third talk plants **one subtle, fair clue**; the gathering is **one shared room** (elders at the
head, the host pours coffee; coffee and dates are presentation only); **every resident present** is on the
guest list (no talks yet → a quiet evening); the evening is spent **when a sitting ends** (walking in and out
is free).

## Claude's defaults (Kayed may overrule after playtest)
Conversations play in a fixed order, each once. Backing out before a choice costs nothing. Bond points stay
a flat `bonds = {person: points}`; what was seen lives in a new `talks` key. No BondService autoload: pure
`BondRules` (dependency injection over singletons); `EventBus.bond_changed(person, points, tier)` is emitted
by the scene. Companions after a Well trip are present. Story-locked tiers are M22's.

## How Kayed tests this
0. `cd $HOME\Documents\Game1`, `git pull`, reopen Godot, **F5**, **New game — Al-Nadra**.
1. Find the ruined majlis on the square (opposite Umm Saif's house). Plan it, fill its crate, give the word
   (Ustad Juma must be the quarter's builder). Help on it or sleep until it stands.
2. In the morning or afternoon, go home to Umm Saif's house → **Rest until evening** (or come back up from
   the Well, which is evening).
3. Enter the majlis: who is there, with their bond word and number. Sit with **Mahra**; pick an answer.
4. Another evening, sit with **Umm Saif**. Then with a resident (a quiet evening).
5. Tell me: does the majlis feel cosy, and do the choices feel like *Humaid*?
