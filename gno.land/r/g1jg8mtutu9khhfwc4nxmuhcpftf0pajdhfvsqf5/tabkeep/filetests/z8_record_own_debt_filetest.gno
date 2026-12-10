// PKGPATH: gno.land/r/test/owndebt
package owndebt

import (
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/ufmt/v0"
	tabkeep "gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep"
)

// dimas tries to clear his own debt by "recording" a payment to himself.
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
	tabkeep.RecordPayment(cross(cur), id, bayu, "30")
}

// Error:
// the payer does not owe anything on this tab
