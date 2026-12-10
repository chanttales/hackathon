// PKGPATH: gno.land/r/test/cash
package cash

import (
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/ufmt/v0"
	tabkeep "gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep"
)

func main(cur realm) {
	alice := testutils.TestAddress("alice")
	bayu := testutils.TestAddress("bayu")
	dimas := testutils.TestAddress("dimas")

	// bayu pays 90 for three; alice and dimas each owe him 30.
	testing.SetRealm(testing.NewUserRealm(alice))
	id := tabkeep.OpenTab(cross(cur), "Lisbon offsite", ufmt.Sprintf("%s %s", bayu, dimas))
	testing.SetRealm(testing.NewUserRealm(bayu))
	tabkeep.AddExpense(cross(cur), id, "90", "Dinner", "", "")

	// alice hands bayu cash; bayu records it.
	tabkeep.RecordPayment(cross(cur), id, alice, "30")
	println("alice:", tabkeep.BalanceOf(id, alice))
	println("bayu:", tabkeep.BalanceOf(id, bayu))
}

// Output:
// alice: 0
// bayu: 30000000
