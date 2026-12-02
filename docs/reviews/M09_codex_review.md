# M09 Codex review: results & resolution (2026-12-02)

Reviewer: Codex (cloud), commit `841b325` (M09 + the "?????" playtest change). 341 tests + 9 smoke
scenes + flow passed; screenshots skipped (no Xvfb). Codex reproduced #3 and #6. Claude verified
every finding against the code, wrote regression tests first, then fixed. 341 → 352 tests.

| # | Finding (severity) | Verdict | Resolution |
|---|---|---|---|
| 1 | Full stacks silently discard battle loot and one-time rewards; messages show the original quantities (medium) | Valid | New rule: **one-time rewards never vanish**. `Inventory.give()` puts what fits in the bag and sends the rest to the storeroom, and returns what actually moved. It's used by battle loot, chests, the pit chest, the debug crate and build refunds. The victory panel and messages show what actually arrived plus "bag full: … sent to the storeroom". Salvage piles keep their rule: what doesn't fit stays behind. Tests (give, full-stack loot, chest overflow) |
| 2 | Battle write-back measures consumption against the live bag; defeat/retry rollback implicit (medium) | Valid | The attempt snapshots the bag's battle items at start. Items used = snapshot − what's left. Vitals, items, loot and XP are written **once** (`_commit_victory`) when the victory is accepted. A defeat or a retry writes nothing, so the attempt's HP, Grit and items roll back together (documented). Tests: a real Date Cake action then victory; the bag gaining a cake mid-fight; defeat → retry → defeat |
| 3 | A pile eligible on day 8 stays invisible in the open section (medium) | **Valid, reproduced** | `SalvageNode.refresh()` is idempotent and shows or removes the pile from the saved state. It runs on `_ready`, on `day_advanced` and on `state_loaded`. Tests: the week turns with the section open; a save/load round trip |
| 4 | v10 migration deletes legitimate materials above the new cap (medium) | Valid | The excess goes to the storeroom, on top of existing stash counts. Starter cakes stay a new-game default only. The test now asserts nothing is lost and the result validates |
| 5 | A future salvage week passes validation (low) | Valid | The schema rejects a salvage week later than the saved calendar's week. Test |
| 6 | The bag can take pause/input ownership during a hand-off (medium) | **Valid, reproduced** | The bag opens only if `may_open()` agrees: explore mode, not paused, no router fade, and the owning scene's `can_open` predicate. `DungeonField.can_open_bag()` requires no hand-off, no travel and no menu; Layer 1 also requires no build placement. Tests (predicate refusal takes no pause or input; section travel and placement) |
| 7 | Opening the bag leaves the mouse captured; footer lacks the gamepad button (low) | Valid | Open releases the capture. Close restores it only if the same scene may take control again. Footer reads "[I] / Esc / (Back) close". Test (footer) |
| 8 | Tests bypass the real paths (medium) | Valid | Added the real-path tests listed above (11 new; the stock-editing battle test was replaced) |
