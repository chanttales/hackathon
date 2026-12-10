// PKGPATH: gno.land/r/test/settle
package settle

import (
	"chain"
	"chain/banker"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/ufmt/v0"
	tabkeep "gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep"
)

const realmPath = "gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep"

func main(cur realm) {
	alice := testutils.TestAddress("alice")
	bayu := testutils.TestAddress("bayu")
	dimas := testutils.TestAddress("dimas")

	// bayu pays 90 for three; alice and dimas each owe him 30.
	testing.SetRealm(testing.NewUserRealm(alice))
	id := tabkeep.OpenTab(cross(cur), "Lisbon offsite", ufmt.Sprintf("%s %s", bayu, dimas))
	testing.SetRealm(testing.NewUserRealm(bayu))
	tabkeep.AddExpense(cross(cur), id, "90", "Dinner", "", "")

	// dimas pays his 30 through the realm. The chain moves -send coins to the
	// realm before the call runs; IssueCoins stands in for that here.
	pay := chain.Coins{{"ugnot", 30_000_000}}
	testing.SetRealm(testing.NewUserRealm(dimas))
	testing.SetOriginCaller(dimas)
	testing.SetOriginSend(pay)
	testing.IssueCoins(chain.PackageAddress(realmPath), pay)
	tabkeep.Settle(cross(cur), id, bayu)

	bank := banker.NewReadonlyBanker()
	println("bayu received:", bank.GetCoins(bayu).AmountOf("ugnot"))
	println("realm keeps:", bank.GetCoins(chain.PackageAddress(realmPath)).AmountOf("ugnot"))
	println("dimas:", tabkeep.BalanceOf(id, dimas))
	println("bayu:", tabkeep.BalanceOf(id, bayu))
	println("plan:", tabkeep.Plan(id) == ufmt.Sprintf("%s pays %s 30.00 GNOT", alice, bayu))
}

// Output:
// bayu received: 30000000
// realm keeps: 0
// dimas: 0
// bayu: 30000000
// plan: true
