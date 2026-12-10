// PKGPATH: gno.land/r/test/overpay
package overpay

import (
	"chain"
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

	testing.SetRealm(testing.NewUserRealm(dimas))
	testing.SetOriginCaller(dimas)
	testing.SetOriginSend(chain.Coins{{"ugnot", 31_000_000}})
	tabkeep.Settle(cross(cur), id, bayu)
}

// Error:
// that is more than is owed; the most this payment can be is 30.00 GNOT
