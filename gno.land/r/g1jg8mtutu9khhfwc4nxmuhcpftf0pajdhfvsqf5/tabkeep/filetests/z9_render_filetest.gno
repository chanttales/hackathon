// PKGPATH: gno.land/r/test/render
package render

import (
	"chain"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/ufmt/v0"
	tabkeep "gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep"
)

const realmPath = "gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep"

func main(cur realm) {
	alice := testutils.TestAddress("alice")
	bayu := testutils.TestAddress("bayu")
	citra := testutils.TestAddress("citra")
	dimas := testutils.TestAddress("dimas")

	println(tabkeep.Render(""))
	println("=====")

	testing.SetRealm(testing.NewUserRealm(alice))
	id := tabkeep.OpenTab(cross(cur), "Lisbon offsite", ufmt.Sprintf("%s,%s,%s", bayu, citra, dimas))
	tabkeep.SetNickname(cross(cur), id, "alice")
	testing.SetRealm(testing.NewUserRealm(bayu))
	tabkeep.SetNickname(cross(cur), id, "bayu")
	tabkeep.AddExpense(cross(cur), id, "120", "Dinner on the first night", "", "")
	testing.SetRealm(testing.NewUserRealm(citra))
	tabkeep.SetNickname(cross(cur), id, "citra")
	tabkeep.AddExpense(cross(cur), id, "48", "Drinks at the bar", "", "")
	testing.SetRealm(testing.NewUserRealm(alice))
	tabkeep.AddExpense(cross(cur), id, "60", "Taxi from the airport", "alice bayu citra", "")
	tabkeep.AddExpense(cross(cur), id, "5", "Wrong receipt", "", "")
	tabkeep.VoidExpense(cross(cur), id, 4)

	pay := chain.Coins{{"ugnot", 2_000_000}}
	testing.SetOriginCaller(alice)
	testing.SetOriginSend(pay)
	testing.IssueCoins(chain.PackageAddress(realmPath), pay)
	tabkeep.Settle(cross(cur), id, bayu)

	println(tabkeep.Render(""))
	println("=====")
	println(tabkeep.Render(ufmt.Sprintf("tab/%d", id)))
	println("=====")
	println(tabkeep.Render("tab/99"))
	println(tabkeep.Render("tab/x<script>"))
}

// Output:
// # Tabkeep
//
// A shared tab for people who split costs. Whoever pays logs it here, Tabkeep keeps everyone's balance, and when it is time to square up it lists who pays whom. Debts can be paid in GNOT through the realm, which moves the coins and marks them paid in one transaction.
//
// ## Open a tab
//
// <gno-form exec="OpenTab">
//   <gno-input name="name" placeholder="What the tab is for, e.g. Lisbon offsite" />
//   <gno-input name="members" placeholder="Everyone else's g1 address, separated by commas" />
// </gno-form>
//
// You are added as the first member. More people can be added later.
//
// ## Tabs
//
// No tabs yet. The first one opened will be listed here.
//
// =====
// # Tabkeep
//
// A shared tab for people who split costs. Whoever pays logs it here, Tabkeep keeps everyone's balance, and when it is time to square up it lists who pays whom. Debts can be paid in GNOT through the realm, which moves the coins and marks them paid in one transaction.
//
// ## Open a tab
//
// <gno-form exec="OpenTab">
//   <gno-input name="name" placeholder="What the tab is for, e.g. Lisbon offsite" />
//   <gno-input name="members" placeholder="Everyone else's g1 address, separated by commas" />
// </gno-form>
//
// You are added as the first member. More people can be added later.
//
// ## Tabs
//
// | Tab | Members | Expenses | Left to settle |
// | --- | ---: | ---: | --- |
// | [Lisbon offsite](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep:tab/1) | 4 | 3 | 56.00 GNOT in 2 payments |
//
// =====
// [Tabkeep](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep) / tab 1
//
// # Lisbon offsite
//
// Opened by alice at block 123 · 4 members · 3 expenses · 228.00 GNOT logged
//
// ## Balances
//
// ```
// alice          0.00                |
// bayu         +56.00                |██████████████
// citra        -14.00            ░░░░|
// g1v35k…l0eu  -42.00     ░░░░░░░░░░░|
// ```
//
// Plus means the tab owes them; minus means they owe.
//
// ## Squaring up
//
// These 2 payments square the tab.
//
// | Who pays | To | Amount | |
// | --- | --- | ---: | --- |
// | g1v35k…l0eu | bayu | 42.00 GNOT | [Pay in GNOT](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=Settle&tabID=1&to=g1vfshja2lta047h6lta047h6lta047h6lca9k5r&.send=42000000ugnot) · [bayu got it in cash](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=RecordPayment&tabID=1&from=g1v35k6ctnta047h6lta047h6lta047h6lxwl0eu&amount=42.00) |
// | citra | bayu | 14.00 GNOT | [Pay in GNOT](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=Settle&tabID=1&to=g1vfshja2lta047h6lta047h6lta047h6lca9k5r&.send=14000000ugnot) · [bayu got it in cash](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=RecordPayment&tabID=1&from=g1vd5hgunpta047h6lta047h6lta047h6lr4mlzp&amount=14.00) |
//
// *Pay in GNOT* opens the call with the amount attached; sign it with Adena or gnokey. Only the person being paid can mark a cash payment.
//
// ## Log an expense
//
// <gno-form exec="AddExpense">
//   <gno-input name="tabID" value="1" readonly="true" description="Tab" />
//   <gno-input name="amount" placeholder="Amount in GNOT, e.g. 48 or 12.5" />
//   <gno-input name="memo" placeholder="What it was for" />
//   <gno-input name="between" placeholder="Who shares it, by nickname or address. Empty: everyone" />
//   <gno-input name="shares" placeholder="Weights in the same order, e.g. 2,1,1. Empty: equal" />
// </gno-form>
//
// The person who signs is recorded as the one who paid.
//
// ## Expenses
//
// - ~~**Wrong receipt** 5.00 GNOT, paid by alice, split between everyone. Block 123, #4~~ (voided by alice)
// - **Taxi from the airport** 60.00 GNOT, paid by alice, split between alice, bayu, citra. Block 123, #3
// - **Drinks at the bar** 48.00 GNOT, paid by citra, split between everyone. Block 123, #2
// - **Dinner on the first night** 120.00 GNOT, paid by bayu, split between everyone. Block 123, #1
//
// ## Payments
//
// - alice paid bayu **2.00 GNOT** through the realm, block 123
//
// ## Members
//
// | Name | Address | Balance |
// | --- | --- | ---: |
// | alice | [g1v9kxjcm9ta047h6lta047h6lta047h6lzd40gh](/u/g1v9kxjcm9ta047h6lta047h6lta047h6lzd40gh) | 0.00 |
// | bayu | [g1vfshja2lta047h6lta047h6lta047h6lca9k5r](/u/g1vfshja2lta047h6lta047h6lta047h6lca9k5r) | +56.00 |
// | citra | [g1vd5hgunpta047h6lta047h6lta047h6lr4mlzp](/u/g1vd5hgunpta047h6lta047h6lta047h6lr4mlzp) | -14.00 |
// | no nickname | [g1v35k6ctnta047h6lta047h6lta047h6lxwl0eu](/u/g1v35k6ctnta047h6lta047h6lta047h6lxwl0eu) | -42.00 |
//
// <gno-form exec="SetNickname">
//   <gno-input name="tabID" value="1" readonly="true" description="Tab" />
//   <gno-input name="nick" placeholder="Your nickname on this tab: a-z, 0-9, - or _" />
// </gno-form>
//
// <gno-form exec="AddMember">
//   <gno-input name="tabID" value="1" readonly="true" description="Tab" />
//   <gno-input name="who" placeholder="Address of someone to add" />
// </gno-form>
//
// =====
// # Not found
//
// There is no tab 99. [See all tabs](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep)
//
// # Not found
//
// That is not a tab number. [See all tabs](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep)
