# Working on Tabkeep

Tabkeep is a Gno.land realm for splitting costs in a group. Read `README.md` for what it does and `docs/design.md` for why the page looks the way it does.

## Layout

- `gno.land/p/<addr>/tabsplit`: pure split and settle logic, no state.
- `gno.land/r/<addr>/tabkeep`: the realm and its `Render` page.
- `gno.land/r/<addr>/tabkeep/filetests`: multi-user scenarios as real transactions.
- `scripts/`: local seeding, namespace move, slop check.

## Before you say a change is done

```bash
gno test ./gno.land/p/... ./gno.land/r/...
```

```bash
scripts/slop-check.sh
```

If you changed `Render`, update `filetests/z9_render_filetest.gno` and check the page in gnodev.

## How to write here

Do these. Each one replaces a habit that produced slop in earlier drafts; the reasons are in `docs/research/ai-slop.md`.

- Write sentences that could only be about Tabkeep. Name the function, the amount, the page.
- Take every number from a test, `scripts/seed-local.sh` or the chain. If you do not have one, leave a `(fill in)` marker.
- Draw only what gnoweb renders and what a realm function backs. A button without a call behind it is cut.
- State limits in one plain line each, as in the README's "Limits" section.
- Use commas, colons or full stops where you would reach for an em dash.
- Keep code as small as the problem: inline single-use helpers, handle only states the realm can reach, comment only why.
- Keep amounts in integer ugnot in code and GNOT in anything a person reads.

## Commits

One logical change per commit, subject line only, imperative ("Add", "Fix"), no body.
