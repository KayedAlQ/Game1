---
name: codex-review
description: Write the Codex review prompt for a milestone and process Codex's findings — verify every finding against the code before fixing, regression test first, record the outcome. Use at the end of a milestone and when Kayed pastes a Codex answer.
---

# Codex review

Codex runs in Kayed's ChatGPT Codex cloud ("game1" environment). Kayed pastes the prompt, then
pastes the answer back. Codex reviews; Claude decides and fixes.

## Writing `docs/reviews/MXX_codex_prompt.md`
Follow the existing prompts (M01–M06) exactly in shape:
- One-paragraph summary of what the milestone (and every playtest round) added.
- "Review ONLY the MXX changes:" — **every** file touched, grouped (logic / flow / scenes / player /
  tools / tests). Re-check with `git diff --stat <milestone start>..HEAD` so nothing is missing.
- "Look for, in priority order:" 4–5 numbered areas specific to the milestone's risks
  (hand-offs, rules correctness, save safety, feel/AI, tests).
- The gate command, then: "Output: numbered findings with file:line, severity (high/medium/low),
  problem, concrete fix. Say "no findings" for an empty category. Do not change files or open a
  pull request."

## Processing the answer
1. Save Kayed's paste into `docs/reviews/MXX_codex_review.md` as a table:
   `# | Finding (severity) | Verdict | Resolution`, plus reviewer/commit/test-count header.
2. **Verify each finding yourself** against the current code (it may be stale or wrong). Verdicts:
   Valid / Valid, reproduced / Partly valid / Not valid (say why, with file:line).
3. For each valid finding: regression test first, then the fix. Several findings in one area can
   share a design fix (e.g. InputMode owner tokens fixed three).
4. Gate green, update PROGRESS.md ("Codex review: N findings fixed"), commit, push, report to Kayed
   in plain words.
