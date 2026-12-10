---
name: slop-review
description: Review a diff, doc, Render page or submission text in this repo for AI slop before it is committed or submitted. Use when asked to review, polish or "check for slop", and before editing README.md, docs/ or docs/submission.md.
---

# Slop review

Run `scripts/slop-check.sh` first; fix every line it prints. Then read the change against the questions below. The reasons for each are in `docs/research/ai-slop.md`.

1. **Specific?** Could each sentence be pasted into another project's README unchanged? If so, rewrite it with a name, a number or a function from this repo, or delete it.
2. **Sourced?** For every figure, find where it comes from: a test, `scripts/seed-local.sh`, or the chain. If there is no source, replace it with `(fill in)`.
3. **Real?** For every button, link and form on a `Render` page or in a Figma screen, name the realm function or page it reaches. Cut anything without one.
4. **Honest about limits?** Is anything the realm cannot do implied to work? Add it to the README "Limits" list.
5. **Code the size of the problem?** Look for helpers with one caller, error handling for unreachable states, comments that restate the code, and new files that could have been a few lines in an existing one.
6. **Formatting earns its place?** Lists for things that are lists, bold for terms a reader scans for, no emoji, no headings over one paragraph.

Report each finding as `file:line`, what is wrong, and the replacement text. If nothing is wrong, say so in one line.
