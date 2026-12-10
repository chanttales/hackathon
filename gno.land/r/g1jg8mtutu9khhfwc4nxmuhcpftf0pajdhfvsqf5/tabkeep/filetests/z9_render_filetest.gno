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
	println(tabkeep.Render("member/" + string(citra)))
	println("=====")
	println(tabkeep.Render("member/" + string(testutils.TestAddress("nobody"))))
	println("=====")
	println(tabkeep.Render("member/g1nope"))
	println(tabkeep.Render("tab/99"))
	println(tabkeep.Render("tab/x<script>"))
}

// Output:
// # <gno-icon name="receipt" /> Tabkeep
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
// > [!NOTE]
// > No tabs yet. The first one opened will be listed here.
//
// =====
// # <gno-icon name="receipt" /> Tabkeep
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
// <gno-columns>
//
// <gno-frame>
//
// **[Lisbon offsite](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep:tab/1)**
//
// 4 members · 3 expenses · 228.00 GNOT logged
//
// <gno-icon name="coins" /> 56.00 GNOT in 2 payments left
//
// </gno-frame>
//
// <gno-columns-sep>
//
// </gno-columns>
//
//
// =====
// [Tabkeep](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep) / tab 1
//
// # Lisbon offsite
//
// Opened by alice at block 123 · 4 members
//
// <gno-columns>
//
// <gno-frame>
//
// <gno-icon name="receipt" /> Logged
//
// **228.00 GNOT** · 3 expenses
//
// </gno-frame>
//
// <gno-columns-sep>
//
// <gno-frame>
//
// <gno-icon name="coins" /> Left to settle
//
// **56.00 GNOT** · 2 payments
//
// </gno-frame>
//
// <gno-columns-sep>
//
// <gno-frame>
//
// <gno-icon name="check-circle" /> Paid back
//
// **2.00 GNOT** · 1 payment
//
// </gno-frame>
//
// </gno-columns>
//
// ## Who owes what
//
// ```
// alice          0.00          |
// bayu         +56.00          |++++++++
// citra        -14.00        --|
// g1v35k…l0eu  -42.00    ------|
// ```
//
// <gno-columns>
//
// <gno-frame>
//
// <gno-icon name="user" /> **alice**
//
// <gno-icon name="check-circle" /> Square, nothing to pay or collect
//
//
// </gno-frame>
//
// <gno-columns-sep>
//
// <gno-frame>
//
// <gno-icon name="user" /> **bayu**
//
// Is owed **56.00 GNOT**: 42.00 from g1v35k…l0eu, 14.00 from citra
//
// <gno-button href="/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=RecordPayment&tabID=1&from=g1v35k6ctnta047h6lta047h6lta047h6lxwl0eu&amount=42.00" label="Got 42.00 in cash from g1v35k…l0eu" variant="outline" />
//
// <gno-button href="/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=RecordPayment&tabID=1&from=g1vd5hgunpta047h6lta047h6lta047h6lr4mlzp&amount=14.00" label="Got 14.00 in cash from citra" variant="outline" />
//
//
// </gno-frame>
//
// </gno-columns>
//
// <gno-columns>
//
// <gno-frame>
//
// <gno-icon name="user" /> **citra**
//
// Owes **14.00 GNOT** to bayu
//
// <gno-button href="/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=Settle&tabID=1&to=g1vfshja2lta047h6lta047h6lta047h6lca9k5r&.send=14000000ugnot" label="Pay bayu 14.00 GNOT" variant="success" />
//
//
// </gno-frame>
//
// <gno-columns-sep>
//
// <gno-frame>
//
// <gno-icon name="user" /> **g1v35k…l0eu**
//
// Owes **42.00 GNOT** to bayu
//
// <gno-button href="/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=Settle&tabID=1&to=g1vfshja2lta047h6lta047h6lta047h6lca9k5r&.send=42000000ugnot" label="Pay bayu 42.00 GNOT" variant="success" />
//
//
// </gno-frame>
//
// </gno-columns>
//
// Paying opens gnoweb's call page with everything filled in; gnoweb asks you to confirm adding the GNOT, then you sign with Adena or gnokey. A cash payment can only be marked by the person who received it.
//
// ## Log an expense
//
// <gno-columns>
//
// <gno-form exec="AddExpense">
//   <gno-input name="tabID" value="1" readonly="true" description="Tab" />
//   <gno-input name="amount" placeholder="Amount in GNOT, e.g. 48 or 12.5" />
//   <gno-input name="memo" placeholder="What it was for" />
//   <gno-input name="between" placeholder="Who shares it. Empty: everyone" />
//   <gno-input name="shares" placeholder="Weights, e.g. 2,1. Empty: equal" />
// </gno-form>
//
// <gno-columns-sep>
//
// **How the fields work**
//
// - The person who signs is recorded as the one who paid.
// - Leave *who shares it* empty to split between everyone.
// - `alice, bayu` splits it between those two only.
// - With weights `2,1`, alice carries two thirds and bayu one third.
// - Amounts take up to 6 decimals: `12.5` or `12,5`.
//
// </gno-columns>
//
// ## Expenses (3)
//
// - ~~**Wrong receipt** 5.00 GNOT, paid by alice, split between everyone. Block 123, #4~~ (voided by alice)
// - **Taxi from the airport** 60.00 GNOT, paid by alice, split between alice, bayu, citra. Block 123, #3 · [void](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=VoidExpense&tabID=1&expenseID=3)
// - **Drinks at the bar** 48.00 GNOT, paid by citra, split between everyone. Block 123, #2 · [void](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=VoidExpense&tabID=1&expenseID=2)
// - **Dinner on the first night** 120.00 GNOT, paid by bayu, split between everyone. Block 123, #1 · [void](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=VoidExpense&tabID=1&expenseID=1)
//
// Only the person who paid can void an expense.
//
// ## Payments
//
// - <gno-icon name="coins" /> alice paid bayu **2.00 GNOT** through the realm · block 123
//
// ## Members
//
// - <gno-icon name="user" /> alice · [g1v9kx…40gh](/u/g1v9kxjcm9ta047h6lta047h6lta047h6lzd40gh) · [all their tabs](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep:member/g1v9kxjcm9ta047h6lta047h6lta047h6lzd40gh)
// - <gno-icon name="user" /> bayu · [g1vfsh…9k5r](/u/g1vfshja2lta047h6lta047h6lta047h6lca9k5r) · [all their tabs](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep:member/g1vfshja2lta047h6lta047h6lta047h6lca9k5r)
// - <gno-icon name="user" /> citra · [g1vd5h…mlzp](/u/g1vd5hgunpta047h6lta047h6lta047h6lr4mlzp) · [all their tabs](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep:member/g1vd5hgunpta047h6lta047h6lta047h6lr4mlzp)
// - <gno-icon name="user" /> *no nickname* · [g1v35k…l0eu](/u/g1v35k6ctnta047h6lta047h6lta047h6lxwl0eu) · [all their tabs](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep:member/g1v35k6ctnta047h6lta047h6lta047h6lxwl0eu)
//
// <gno-details summary="Set your nickname or add someone">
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
// </gno-details>
//
// =====
// [Tabkeep](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep) / member
//
// # Tabs for g1vd5h…mlzp
//
// Every tab that g1vd5hgunpta047h6lta047h6lta047h6lr4mlzp is on, with what is left for them to pay or collect.
//
// <gno-columns>
//
// <gno-frame>
//
// <gno-icon name="receipt" /> On
//
// **1 tab**
//
// </gno-frame>
//
// <gno-columns-sep>
//
// <gno-frame>
//
// <gno-icon name="coins" /> To pay
//
// **14.00 GNOT** · across all tabs
//
// </gno-frame>
//
// <gno-columns-sep>
//
// <gno-frame>
//
// <gno-icon name="check-circle" /> To collect
//
// **0.00 GNOT** · across all tabs
//
// </gno-frame>
//
// </gno-columns>
//
// ## Their tabs
//
// <gno-columns>
//
// <gno-frame>
//
// **[Lisbon offsite](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep:tab/1)** as citra
//
// Owes **14.00 GNOT** to bayu
//
// <gno-button href="/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep$help&func=Settle&tabID=1&to=g1vfshja2lta047h6lta047h6lta047h6lca9k5r&.send=14000000ugnot" label="Pay bayu 14.00 GNOT" variant="success" />
//
//
// </gno-frame>
//
// <gno-columns-sep>
//
// </gno-columns>
//
//
// =====
// [Tabkeep](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep) / member
//
// # Tabs for g1dehk…rgyl
//
// Every tab that g1dehkymmy09047h6lta047h6lta047h6ljgrgyl is on, with what is left for them to pay or collect.
//
// > [!NOTE]
// > This address is not on any tab yet. A member of a tab can add it.
//
// =====
// # Not found
//
// That is not a valid address. [See all tabs](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep)
//
// # Not found
//
// There is no tab 99. [See all tabs](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep)
//
// # Not found
//
// That is not a tab number. [See all tabs](/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep)
