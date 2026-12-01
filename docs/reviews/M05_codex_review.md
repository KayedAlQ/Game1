# M05 Codex review: results & resolution (2026-12-01)

Reviewer: Codex (cloud), commit `20da57a`. 131 tests + smoke + flow passed; screenshots skipped (no Xvfb).
Codex reproduced #7. Claude wrote regression tests first, then fixed.

| # | Finding (severity) | Verdict | Resolution |
|---|---|---|---|
| 1 | A party member with no legal action stalls the fight; `no_action` shown as "Stunned" (medium) | Valid | Engine `can_act()` / `pass_turn()` for either side; controller auto-passes instead of opening a dead menu; skip popup/message rendered by reason. Tests (engine both sides + scene) |
| 2 | Invalid ability data (unknown target/effect, bad cost) can be offered and consume resources (medium) | Valid | `AbilityDef.validate()` (targets, effects, cost ≥ 0 with a known resource, power ≥ 0); `available_abilities` excludes invalid abilities and abilities with no legal target; act() validates before spending or rolling. Test |
| 3 | Seed 0 secretly means random; resolved seed not kept (low) | Valid | `randomize_seed` flag separate from `rng_seed` (0 is a valid seed); `seed_used()` records the seed for replay; retry with a fixed seed uses seed+1. Test |
| 4 | Engine rejection still starts playback (medium) | Valid | `_execute` checks for an empty result: stays in the menu, rebuilt from current state, with "Can't do that right now."; confirming a disabled entry explains instead of silently ignoring. Test (skill becomes unaffordable after the menu opened) |
| 5 | Retry can strand the battle with both panels hidden (medium) | Valid | `_start_battle` resets phase, timers and selection before constructing the engine; empty roster falls back safely; defeat title has a fallback. Test: defeat → retry → fresh engine → ends again → exactly one result |
| 6 | Shipped balance file stored no numbers; generator kept going after a write failure (medium) | Valid | BattleBalance script defaults are now **neutral** (no spread/crits, ×1); the shipped values are written explicitly to `data/balance/battle.tres`; gameplay loads that file when no balance is passed; generator stops at the first failure and prints OK only at the end. Test reads the file |
| 7 | Out-of-order teardown strands a mode, disabling exploration (high) | **Valid, reproduced by Codex** | InputMode **owner tokens**: `push()` returns a token; `release(token)` removes exactly that entry wherever it is; double release is harmless. Battle and pause menu hold/release their own tokens; pause open/close idempotent; battle input only when BATTLE is the active mode. Tests: out-of-order release, idempotent release, battle freed mid-animation under an open menu → closing the menu restores exploration |
| 8 | Missing transition tests (medium) | Valid | Added: multi-target finisher (2 KOs, 1 end, no new round), no-action both sides, rapid confirm during playback (one action), rejected action, defeat → retry, teardown under a menu. 131 → 143 tests |
