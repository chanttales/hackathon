// PKGPATH: gno.land/r/test/trip
package trip

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/ufmt/v0"
	tabkeep "gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep"
)

var (
	alice = testutils.TestAddress("alice")
	bayu  = testutils.TestAddress("bayu")
	citra = testutils.TestAddress("citra")
	dimas = testutils.TestAddress("dimas")
)

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(alice))
	id := tabkeep.OpenTab(cross(cur), "Lisbon offsite", ufmt.Sprintf("%s,%s,%s", bayu, citra, dimas))

	testing.SetRealm(testing.NewUserRealm(bayu))
	tabkeep.AddExpense(cross(cur), id, "120", "Dinner on the first night", "", "")

	testing.SetRealm(testing.NewUserRealm(alice))
	tabkeep.AddExpense(cross(cur), id, "60", "Taxi from the airport", ufmt.Sprintf("%s %s %s", alice, bayu, citra), "")

	testing.SetRealm(testing.NewUserRealm(citra))
	tabkeep.AddExpense(cross(cur), id, "48", "Drinks at the bar", "", "")

	for _, a := range []address{alice, bayu, citra, dimas} {
		println(tabkeep.BalanceOf(id, a))
	}
	println(named(tabkeep.Plan(id)))
}

func named(s string) string {
	for name, a := range map[string]address{"alice": alice, "bayu": bayu, "citra": citra, "dimas": dimas} {
		s = strings.ReplaceAll(s, string(a), name)
	}
	return s
}

// Output:
// -2000000
// 58000000
// -14000000
// -42000000
// dimas pays bayu 42.00 GNOT
// citra pays bayu 14.00 GNOT
// alice pays bayu 2.00 GNOT
