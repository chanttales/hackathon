# Design notes

## What the page has to do

Four people are back from a trip. One of them opens the tab on a phone and wants three answers: how much do I owe, to whom, and can I pay it now. Everything else on the page serves those three answers or gets out of the way.

The page is rendered by gnoweb from the realm's Markdown. That fixes most of the visual language (type, colours, form styling) and rules out anything gnoweb cannot draw: no custom buttons, no charts, no wallet state, no "signed in as", because `Render` never knows who is looking. The design work is choosing what to say, in what order, with the elements gnoweb gives.

Dials used for this page: energy 2 (a ledger with clear calls to act, not a launch page), rhythm 2 (short sections, each with one job), motion 1 (none; gnoweb has no animation and the page does not need it).

The first build used only headings, lists and one code block, and read as a plain document. The second pass uses the blocks gnoweb on Onyx can draw: `gno-frame` cards, `gno-columns` grids, `gno-button`, `gno-icon` and alerts. Each one was added for a job on the page, listed below.

## Decisions

**Balances as a monospace tally.** A code block is the one place gnoweb keeps columns aligned. Each member gets a signed amount and a bar: `-` to the left of the line when they owe, `+` to the right when they are owed. It reads like chalk marks on a bar's tab, which is where the name comes from. The bars use plain ASCII because the first version used block characters, and gnoweb's monospace fallback drew them at a different width so the axis drifted. Bars are 8 characters wide so the block fits a 390 px phone without scrolling.

**Summary cards answer "where do we stand" first.** Three cards: total logged, left to settle, paid back. All three are computed from the tab; on an empty or square tab an alert says so in words instead.

**One card per person, with only their own buttons.** The old plan list asked readers to find their own line among everyone's. Now each member's card says what they owe or are owed and carries the buttons that are theirs to press: "Pay bayu 14.00 GNOT" for a debtor, "Got 14.00 in cash from citra" for a creditor, because only the receiver may mark cash. Square members get a check and no buttons. Cards sit two per row and stack on a phone.

**A page per address.** `:member/<address>` lists every tab one address is on, with what is left to pay or collect across all of them, so someone in several groups does not have to open each tab. Member names on a tab link to it.

**Help next to the form, with this tab's names.** The expense form shares a row with a short list that explains the fields using two real member nicknames from the tab, so the example `alice, bayu` with weights `2,1` matches the people on screen.

**Why not a table for the plan.** An early version put the payment plan in a four-column table; on a phone it squeezed "Amount" into three lines. That is why the plan now lives inside the person cards as one short sentence each.

**Pay buttons are links, not forms.** gnoweb forms cannot attach coins. The link opens gnoweb's own action page for `Settle` with the tab, the receiver and `.send` filled in. gnoweb then shows a warning that the link requests coins and makes the payer switch on "Add to the command" before signing. That extra step is gnoweb protecting the payer, so the page text tells people to expect it. The cash link prefills `RecordPayment` for the person being paid, the only one allowed to call it.

**One form open, two folded.** Logging an expense is the common write, so its form is open. Setting a nickname and adding a member happen once per person, so they sit inside a `gno-details` block at the bottom.

**Copy that says what happens.** Labels describe the effect ("The person who signs is recorded as the one who paid"), errors say how to fix the input ("write the amount in GNOT, like 48 or 12.5, with at most 6 decimals", "the most this payment can be is 42.00 GNOT"). Empty states exist for the home page with no tabs, a tab with no expenses, and a tab that is square.

## What was cut

The first Figma pass was rejected against the [anti-slop](https://github.com/miqdadbadjuber/anti-slop) rules it was checked with. It had stat cards with invented numbers, a three-step "How it works" row, a "Connect wallet" button and pill badges that gnoweb cannot render, uppercase tracked labels, and em dashes in the copy. It is kept on its own Figma page, marked discarded, so the change is visible.

## Delivery check

| Check | Result | Evidence |
| --- | --- | --- |
| No invented numbers or testimonials | pass | every figure on the screens comes from `scripts/seed-local.sh` running against gnodev |
| Every control does something | pass | each form maps to a realm function; pay, cash, void, member and tab-card links clicked through with Playwright on gnodev and land on the right prefilled call or page |
| Empty, error and not-found states | pass | `filetests/z9_render_filetest.gno` covers empty home, populated home, tab page, member page, an address on no tab, a bad address, and not-found for `tab/99` and bad paths |
| Phone layout | pass | Playwright at iPhone 13 size: no horizontal overflow, ledger fits, see `tab-phone.png` |
| No console errors | pass | Playwright console listener on home, two tabs and not-found |
| No em dashes in UI or docs | pass | `grep` over `*.gno` and `*.md` |
| Figma matches what ships | pass | v2 screens drawn from the rendered Markdown of the same demo data |

![Tab page on a phone](tab-phone.png)
