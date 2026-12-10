# Submission draft (DoraHacks, Gnome Tavern)

Copy what you need into the DoraHacks form. Links marked "fill in" are added after deploy.

## Name

Tabkeep

## One line (for the short description field)

A shared tab for small groups on Gno.land: log who paid, see who owes whom, and settle the debt in GNOT in one transaction.

## Short description (about 80 words)

Tabkeep is a Gno.land realm for splitting costs in a group. Whoever pays for something logs it; the realm keeps every member's balance in exact integer ugnot and plans the payments that square the tab, at most one fewer than the number of members. Each person sees only the buttons that are theirs: pay what you owe in GNOT, which the realm forwards to the receiver and records in the same transaction, or mark cash you received. The splitting and settlement logic is a separate pure package that any realm can import.

## Details (longer field)

**What it does**

A group opens a tab with their g1 addresses. Whoever pays for dinner, the apartment or the train logs the expense, split equally or by weights such as `2,1,1`. Tabkeep keeps every balance up to date and lists the payments that square the tab, at most one fewer than the number of members.

Paying is on chain. `Settle` takes the GNOT attached to the call, checks that the payer really owes it and is not paying more than the debt, forwards the exact coins to the person being paid, and records the payment, all in one transaction. The realm keeps nothing. Debts paid in cash are marked by the person who received the money, so nobody can clear their own debt.

**How it is built**

- `p/<addr>/tabsplit`: a stateless package. `Split` divides an amount by weights without losing a single ugnot. `Settle` turns balances into a payment plan. `Split` is tested on odd amounts, uneven weights and amounts up to 9,000,000,000,000,000 ugnot; `Settle` on chained creditors, ties and unbalanced input.
- `r/<addr>/tabkeep`: the realm. Tabs, members, nicknames, expenses, voiding, payments, and `BalanceOf`, `Plan` and `TabsOf` for other realms to read.
- The interface is the realm's own `Render` page in gnoweb: summary cards, a balance tally, one card per member with their own pay or cash buttons, an expense form, history, and a page per address listing all of that person's tabs.
- Unit tests plus filetests that run multi-user scenarios as real transactions from different addresses, including refused overpayments and outsiders.

**Why it matters**

A split app can tell you that you owe bayu 14 GNOT; paying him still happens somewhere else, and nothing links the payment back to the debt. On Gno.land the ledger and the payment are one transaction, and the record is public: an expense can be voided, but it stays in the history, struck through, with the name of whoever voided it.

Limits: up to 20 members and 400 expenses per tab, settlement in ugnot only, and every tab is public.

**Links**

- Live realm: `https://gno.land/r/<your-address>/tabkeep` (fill in after deploy; check the exact Onyx gnoweb host)
- Repo: https://github.com/chanttales/hackathon
- Demo video: (fill in)

## Tags

Gno.land, realm, payments, GNOT, social, utility

---

# Demo video script (about 3 minutes)

## Before recording

- Deploy both packages to Onyx under your address.
- Have three wallets in Adena with test GNOT: call them **you**, **bayu** and **citra**. Give each a nickname on the tab in the first take so the cards show names, not addresses.
- Seed one tab beforehand ("Lisbon offsite", three expenses) so the video does not spend a minute typing. Keep one expense to log live.
- Browser at 1280 px wide, zoom 110 to 125 percent so text is readable. Close other tabs and notifications.
- Record voice separately if you prefer, then lay it over the screen recording.

## Scene 1: the problem (0:00 to 0:15)

**Screen:** the Tabkeep home page on gnoweb, tab cards visible.

**Say:** "When a group travels together, one person pays for the flat, another for dinner, someone else for the train. At the end nobody is sure who owes whom, and paying back means switching to a bank app. Tabkeep keeps that tab on Gno.land, and lets you pay it back in the same place."

## Scene 2: open a tab (0:15 to 0:35)

**Screen:** fill the *Open a tab* form with a name and two addresses, submit, sign in Adena, land on the new empty tab with the blue note.

**Say:** "A tab is a group of addresses. I open one and add my friends. It starts empty, and the page says so."

## Scene 3: log an expense (0:35 to 1:05)

**Screen:** switch to the seeded "Lisbon offsite" tab. Point at the three summary cards. Scroll to *Log an expense*, point at the help box, fill `24`, `Museum tickets`, `bayu, citra`, submit and sign.

**Say:** "Whoever paid logs it. You can split between everyone, between some people, or by weights: the help next to the form uses the names on this tab. Amounts are kept in exact ugnot, so 100 split three ways still adds up to 100, to the last unit."

## Scene 4: who owes what (1:05 to 1:35)

**Screen:** scroll to *Who owes what*. Show the tally, then the person cards.

**Say:** "Every member gets a card. If you owe, it says how much and to whom, with a button to pay. If you are owed, you get buttons to mark cash you received. Tabkeep plans the payments that square the tab, at most one fewer than the number of members."

## Scene 5: pay in GNOT (1:35 to 2:15)

**Screen:** as citra, click her pay button (the amount depends on your seeded data). On gnoweb's call page, point at the warning, switch on *Add to the command*, sign with Adena. Go back to the tab: citra's card shows square, the *Paid back* card went up, the payment is in the history.

**Say:** "Paying opens the call with everything filled in. gnoweb asks me to confirm the coins, which protects the payer. The realm checks I owe this much, forwards the GNOT straight to bayu and records it in the same transaction. If I try to pay more than I owe, it refuses."

Optional, if time allows: show bayu's balance in Adena before and after.

## Scene 6: one page per person (2:15 to 2:35)

**Screen:** click "all their tabs" next to a member. Show the member page with the To pay and To collect cards.

**Say:** "Each address has its own page with every tab it is on and what is left to pay or collect across all of them."

## Scene 7: under the hood (2:35 to 3:00)

**Screen:** the repo on GitHub: the two package folders, then the filetests folder, then the README.

**Say:** "The splitting and settlement math is a separate package any realm can import. The realm is covered by unit tests and multi-user filetests, including refused overpayments and outsiders. Everything is in the repo. That is Tabkeep."

## Notes

- Keep the cursor still while you talk; move only to point.
- If a transaction is slow, cut the wait in editing rather than talking over it.
- Say "GNOT", not "tokens", and do not promise features that are not in the code (no removing members, no other currencies).
