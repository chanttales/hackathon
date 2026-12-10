// PKGPATH: gno.land/r/test/voidother
package voidother

import (
	"testing"

	"gno.land/p/nt/testutils/v0"
	tabkeep "gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep"
)

func main(cur realm) {
	alice := testutils.TestAddress("alice")
	bayu := testutils.TestAddress("bayu")

	testing.SetRealm(testing.NewUserRealm(alice))
	id := tabkeep.OpenTab(cross(cur), "Flat 2B", string(bayu))
	tabkeep.AddExpense(cross(cur), id, "30", "Groceries", "", "")

	testing.SetRealm(testing.NewUserRealm(bayu))
	tabkeep.VoidExpense(cross(cur), id, 1)
}

// Error:
// only the person who paid can void an expense
