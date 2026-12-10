# Avoiding AI slop: research notes

Notes behind the rules in `AGENTS.md`. "Slop" here means output that looks finished but carries no information specific to this project: filler prose, invented numbers, decorative UI, code that guards against cases that cannot happen.

## What the sources say

**Writing tells are patterns, not proof.** Wikipedia's field guide "Signs of AI writing" (WikiProject AI Cleanup) catalogues phrasing seen across thousands of AI-written edits: puffery ("stands as a testament", "plays a vital role", "underscores its importance"), travel-brochure words ("rich heritage", "breathtaking"), text addressed to the reader ("Here is your article on..."), citations that point at the wrong source, and heavy use of lists, bold and emoji. The guide asks editors to look for several signs together, and warns that each model writes differently.

**Long agent instructions make agents worse.** An ETH Zurich study, as summarised by Phil Schmid, found that auto-generated AGENTS.md files lowered task success by about 3% and raised cost by over 20%; human-written ones helped only about 4%. Unneeded rules raised reasoning tokens by 14 to 22%. Augment Code reports that files with long lists of "don't" and no "do" made agents over-explore and do less, and that a large reference section pulled an agent into reading dozens of files and inventing abstractions. Common advice: keep the file short (under 300 lines, some teams under 60), pair every prohibition with what to do instead, and move style rules into linters.

**Design slop has a known shape.** The anti-slop rules (miqdadbadjuber/anti-slop) this project already used in `docs/design.md` reject: stat cards with made-up figures, three-step "How it works" rows, controls that do nothing, pill badges and tracked uppercase labels added for decoration, and em dashes in copy. The rules end with a delivery gate: every claim on a screen must be checked against what ships.

## What we take from it

1. **Specific beats general.** A sentence earns its place if it could only be written about this project. "Tabkeep keeps balances in integer ugnot" passes; "a robust, seamless experience" does not.
2. **Every number has a source.** Figures in docs, screenshots and the submission come from tests, `scripts/seed-local.sh` or the chain. Nothing is estimated for effect.
3. **Every control does something.** If gnoweb cannot render it or the realm has no function behind it, it is not drawn.
4. **Checks are scripts, not reminders.** Wording that a grep can catch is caught by `scripts/slop-check.sh`, so `AGENTS.md` stays short.
5. **Say limits plainly.** README's "Limits, stated plainly" section is the model: what it does not do, in one line each.
6. **Code is as small as the problem.** No helper for a single call site, no wrapper over the standard library, no handling for states the realm cannot reach, comments only for why.

## Sources

- Wikipedia, "Signs of AI writing", via TechCrunch: https://techcrunch.com/2025/11/20/the-best-guide-to-spotting-ai-writing-comes-from-wikipedia/
- The Decoder, "Here's how to spot AI writing, according to Wikipedia editors": https://the-decoder.com/heres-how-to-spot-ai-writing-according-to-wikipedia-editors/
- Phil Schmid, "Writing a Good AGENTS.md": https://www.philschmid.de/writing-good-agents
- Augment Code, "How to write good AGENTS.md files": https://www.augmentcode.com/blog/how-to-write-good-agents-dot-md-files
- miqdadbadjuber/anti-slop README: https://raw.githubusercontent.com/miqdadbadjuber/anti-slop/main/README.md
