# Tabkeep

A shared tab for small groups on Gno.land. Whoever pays for something logs it, Tabkeep keeps everyone's balance in exact integer ugnot, and when it is time to square up it lists the payments that clear the tab, at most one fewer than the number of members. A debt can be paid in GNOT through the realm, which forwards the coins and marks the debt paid in the same transaction, or marked as paid in cash by the person who received it.

Everything lives in the realm's own `Render` page. There is no separate frontend: gnoweb shows the tab, and its forms and action buttons do the writing.

The realm serves three pages:

- the home page, with a form to open a tab and a card for each recent tab;
- `:tab/<id>`, with summary cards (logged, left to settle, paid back), a balance tally, one card per member with the buttons that are theirs to press (pay what you owe, or mark cash you received), the expense form, and the history;
- `:member/<address>`, every tab one address is on, with what it has left to pay or collect across all of them.

![Tab page, desktop](docs/tab-desktop.png)

## What is in this repo

| Path | What it is |
| --- | --- |
| `gno.land/p/<addr>/tabsplit` | Pure package. `Equal` and `Split` divide an amount by weights without losing a single ugnot; `Settle` turns balances into a payment plan of at most n-1 transfers. No state, importable by any realm. |
| `gno.land/r/<addr>/tabkeep` | The realm: tabs, members, nicknames, expenses, payments, and the gnoweb page. |
| `gno.land/r/<addr>/tabkeep/filetests` | Multi-user scenarios run as real transactions from different addresses. |
| `scripts/seed-local.sh` | Fills a local gnodev chain with the two demo tabs shown in the screenshots. |
| `scripts/use-namespace.sh` | Moves both packages to your own address before you deploy. |
| `docs/design.md` | Why the page looks the way it does, and the checks it was held to. |
| `scripts/slop-check.sh` | Fails on filler wording and em dashes in docs, realm code and scripts. |
| `AGENTS.md`, `CLAUDE.md`, `.claude/` | Rules, a review skill and an edit hook for coding agents working on this repo. |
| `docs/research/ai-slop.md` | The research those rules come from, with sources. |

## How it works

A tab is a list of members (g1 addresses, up to 20) and a list of expenses. Each expense records who paid, how much, and who shares it, with optional weights such as `2,1,1`. Balances are not stored; they are recomputed from the expenses and payments, so voiding an expense corrects every balance at once.

Splitting uses integer arithmetic only. 100 GNOT between three people becomes 33.333334, 33.333333 and 33.333333: the leftover ugnot goes to the first person in the list, and the shares always add up to the amount paid. `tabsplit` has tests for this with weights, odd amounts and large numbers.

The plan matches the largest debtor with the largest creditor until everyone is at zero. That needs at most n-1 payments. It is not always the shortest possible plan (when a group splits into independent subgroups a cleverer plan can be shorter), and the package documentation says so.

Paying is `Settle(tabID, to)` with GNOT attached. The realm checks that the call came straight from a wallet (`IsUserCall` plus `OriginSend`), that both people are members, that the payer owes and the receiver is owed, and that the amount is not more than the payer's debt or the receiver's credit. Then it forwards the exact coins to the receiver with the realm banker and records the payment. The realm keeps nothing. Cash is `RecordPayment(tabID, from, amount)`, and only the person being paid can call it, so nobody can mark their own debt as cleared.

### Public functions

| Function | Who can call it |
| --- | --- |
| `OpenTab(name, members)` | anyone; the caller becomes the first member |
| `AddMember(tabID, who)` | any member |
| `SetNickname(tabID, nick)` | any member, for themselves |
| `AddExpense(tabID, amount, memo, between, shares)` | any member; recorded as paid by the caller |
| `VoidExpense(tabID, expenseID)` | only the member who logged it |
| `Settle(tabID, to)` with GNOT attached | a member who owes, from a wallet |
| `RecordPayment(tabID, from, amount)` | the member who received cash |
| `BalanceOf(tabID, who)`, `Plan(tabID)`, `TabsOf(who)` | read-only, for other realms or scripts |

Amounts are written in GNOT (`48`, `12.5`, `12,5`), up to 6 decimals. `between` takes nicknames or addresses separated by commas; empty means everyone.

## Run it locally

You need Go and the `gno`, `gnodev` and `gnokey` binaries from [gnolang/gno](https://github.com/gnolang/gno).

```bash
gno test ./gno.land/p/... ./gno.land/r/...
```

```bash
gnodev local -paths gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep
```

Open http://127.0.0.1:8888/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep. To get the demo tabs, create four keys named `alice`, `bayu`, `citra` and `dimas`, fund them with `-add-account <addr>=1000000000ugnot` on the gnodev command line, and run:

```bash
scripts/seed-local.sh
```

## Deploy to the Onyx testnet

Onyx (`onyx-1`) only accepts packages under your own address, so first move the packages to it:

```bash
scripts/use-namespace.sh g1youraddress
```

Get test GNOT from the faucet linked on gno.land, then publish the package before the realm that imports it:

```bash
gnokey maketx addpkg -pkgpath gno.land/p/g1youraddress/tabsplit -pkgdir gno.land/p/g1youraddress/tabsplit -gas-fee 10000000ugnot -gas-wanted 50000000 -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 yourkey
```

```bash
gnokey maketx addpkg -pkgpath gno.land/r/g1youraddress/tabkeep -pkgdir gno.land/r/g1youraddress/tabkeep -gas-fee 10000000ugnot -gas-wanted 80000000 -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 yourkey
```

Live deployment: *link added after deploy*.

## Limits, stated plainly

- Up to 20 members and 400 expenses per tab, tab names up to 48 characters, memos up to 80. These keep gas and the page size predictable.
- Amounts are in GNOT and only `ugnot` can be settled on chain.
- Anyone can read every tab: this is a public chain. Do not log anything you would not put on a receipt pinned to a wall.
- Members cannot be removed, and an expense can only be voided by the person who logged it. A wrong entry is fixed by voiding and logging it again.
- The tests for `Settle` that need a non-wallet caller are unit tests, because filetests always run as a wallet. The guard follows the Gno docs' advice to use `IsUserCall()` rather than `IsUser()` when coins are attached.

## Design

![Home page](docs/home-desktop.png)

![Member page](docs/member-desktop.png)


The first Figma pass looked like a fintech landing page: stat cards with made-up numbers, a "How it works" row, a connect-wallet button gnoweb cannot render. It was thrown away. The current screens in [Figma](https://www.figma.com/design/Zx941dMLVu3ZvIEqHyj6Dc) (page "v2 · matches gnoweb") are drawn from what `Render` actually produces, including the empty home, the member page, the action page that a pay button opens, and the not-found page. The reasoning is in [docs/design.md](docs/design.md).
