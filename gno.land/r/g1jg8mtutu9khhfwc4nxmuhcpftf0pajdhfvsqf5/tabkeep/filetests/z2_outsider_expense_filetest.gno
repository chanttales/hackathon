// PKGPATH: gno.land/r/test/outsider
package outsider

import (
	"testing"

	"gno.land/p/nt/testutils/v0"
	tabkeep "gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep"
)

func main(cur realm) {
	alice := testutils.TestAddress("alice")
	eve := testutils.TestAddress("eve")

	testing.SetRealm(testing.NewUserRealm(alice))
	id := tabkeep.OpenTab(cross(cur), "Flat 2B", "")

	testing.SetRealm(testing.NewUserRealm(eve))
	tabkeep.AddExpense(cross(cur), id, "10", "Not my flat", "", "")
}

// Error:
// you are not a member of this tab
