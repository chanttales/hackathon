package tabkeep

// In these unit tests every crossing call comes from the same test caller, so
// they cover input handling. Flows between several people live in
// filetests/, where each step can run as a different user.

import (
	"chain"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
)

var (
	bayu  = testutils.TestAddress("bayu")
	citra = testutils.TestAddress("citra")
	eve   = testutils.TestAddress("eve")
)

func list(as ...address) string {
	s := ""
	for _, a := range as {
		s += string(a) + ", "
	}
	return s
}

func TestOpenTabAddsCallerFirst(cur realm, t *testing.T) {
	id := OpenTab(cross(cur), "  Flat 2B  ", list(bayu, bayu, citra))
	tab := mustTab(id)
	uassert.Equal(t, "Flat 2B", tab.Name)
	uassert.Equal(t, 3, len(tab.members))
	uassert.Equal(t, string(tab.Creator), string(tab.members[0].addr))
	uassert.Equal(t, string(bayu), string(tab.members[1].addr))
}

func TestOpenTabRejectsBadInput(cur realm, t *testing.T) {
	uassert.AbortsContains(t, cur, "tab name", func() {
		OpenTab(cross(cur), "   ", "")
	})
	uassert.AbortsContains(t, cur, "not a valid address", func() {
		OpenTab(cross(cur), "Trip", "g1notanaddress")
	})
}

func TestUnevenSplitLosesNothing(cur realm, t *testing.T) {
	id := OpenTab(cross(cur), "Coffee", list(bayu, citra))
	me := mustTab(id).Creator
	AddExpense(cross(cur), id, "0.000010", "Three espressos", "", "")
	// 10 ugnot between 3: the payer's own share is 4, the others 3 each.
	uassert.Equal(t, int64(6), mustTab(id).net(me))
	uassert.Equal(t, int64(-3), mustTab(id).net(bayu))
	uassert.Equal(t, int64(-3), mustTab(id).net(citra))
}

func TestWeightedShares(cur realm, t *testing.T) {
	id := OpenTab(cross(cur), "Cabin weekend", list(bayu, citra))
	SetNickname(cross(cur), id, "Host")
	me := mustTab(id).Creator
	// bayu had the double room: two shares of four.
	AddExpense(cross(cur), id, "400", "Cabin, two nights", "@host "+string(bayu)+" "+string(citra), "1,2,1")
	uassert.Equal(t, int64(300_000_000), mustTab(id).net(me))
	uassert.Equal(t, int64(-200_000_000), mustTab(id).net(bayu))
	uassert.Equal(t, int64(-100_000_000), mustTab(id).net(citra))
}

func TestExpenseValidation(cur realm, t *testing.T) {
	id := OpenTab(cross(cur), "Groceries", list(bayu))

	uassert.AbortsContains(t, cur, "in GNOT", func() {
		AddExpense(cross(cur), id, "twelve", "Bread", "", "")
	})
	uassert.AbortsContains(t, cur, "in GNOT", func() {
		AddExpense(cross(cur), id, "1.0000001", "Bread", "", "")
	})
	uassert.AbortsContains(t, cur, "more than 0", func() {
		AddExpense(cross(cur), id, "0", "Bread", "", "")
	})
	uassert.AbortsContains(t, cur, "what it was for", func() {
		AddExpense(cross(cur), id, "3", "  ", "", "")
	})
	uassert.AbortsContains(t, cur, "not a member", func() {
		AddExpense(cross(cur), id, "3", "Bread", string(eve), "")
	})
	uassert.AbortsContains(t, cur, "listed twice", func() {
		AddExpense(cross(cur), id, "3", "Bread", list(bayu, bayu), "")
	})
	uassert.AbortsContains(t, cur, "2 shares given for 1 people", func() {
		AddExpense(cross(cur), id, "3", "Bread", string(bayu), "1,1")
	})
	uassert.AbortsContains(t, cur, "whole number", func() {
		AddExpense(cross(cur), id, "3", "Bread", string(bayu), "0")
	})
	uassert.AbortsContains(t, cur, "no tab 999", func() {
		AddExpense(cross(cur), 999, "3", "Bread", "", "")
	})
}

func TestVoidExpense(cur realm, t *testing.T) {
	id := OpenTab(cross(cur), "Snacks", list(bayu))
	AddExpense(cross(cur), id, "9", "Chips", "", "")
	uassert.AbortsContains(t, cur, "no such expense", func() {
		VoidExpense(cross(cur), id, 2)
	})
	VoidExpense(cross(cur), id, 1)
	uassert.True(t, mustTab(id).expenses[0].Voided)
	uassert.Equal(t, int64(0), mustTab(id).spent())
	uassert.Equal(t, int64(0), mustTab(id).net(bayu))
	uassert.AbortsContains(t, cur, "already voided", func() {
		VoidExpense(cross(cur), id, 1)
	})
}

func TestMembersAndNicknames(cur realm, t *testing.T) {
	id := OpenTab(cross(cur), "Band practice", "")
	AddMember(cross(cur), id, bayu)
	uassert.AbortsContains(t, cur, "already a member", func() {
		AddMember(cross(cur), id, bayu)
	})
	uassert.AbortsContains(t, cur, "not a valid address", func() {
		AddMember(cross(cur), id, "g1nope")
	})
	SetNickname(cross(cur), id, "drums")
	uassert.Equal(t, "drums", mustTab(id).members[0].nick)
	uassert.AbortsContains(t, cur, "a-z", func() {
		SetNickname(cross(cur), id, "bass guitar")
	})
	uassert.AbortsContains(t, cur, "a-z", func() {
		SetNickname(cross(cur), id, "")
	})
}

func TestTabsOfFollowsMembership(cur realm, t *testing.T) {
	before := len(TabsOf(bayu))
	a := OpenTab(cross(cur), "Rent", bayu.String())
	OpenTab(cross(cur), "Snacks", "")
	c := OpenTab(cross(cur), "Gym", "")
	AddMember(cross(cur), c, bayu)
	got := TabsOf(bayu)
	uassert.Equal(t, before+2, len(got))
	uassert.Equal(t, a, got[len(got)-2])
	uassert.Equal(t, c, got[len(got)-1])
	uassert.Equal(t, 0, len(TabsOf(eve)))
}

func TestParseAndFormatGNOT(t *testing.T) {
	cases := map[string]int64{
		"48":       48_000_000,
		"12.5":     12_500_000,
		"12,5":     12_500_000,
		".25":      250_000,
		"3 GNOT":   3_000_000,
		"0.000001": 1,
		" 7.10 ":   7_100_000,
	}
	for in, want := range cases {
		got, err := parseGNOT(in)
		if err != nil || got != want {
			t.Errorf("parseGNOT(%q) = %d, %v; want %d", in, got, err, want)
		}
	}
	for _, bad := range []string{"", "-1", "1.2.3", "abc", "1e6", "99999999999"} {
		if _, err := parseGNOT(bad); err == nil {
			t.Errorf("parseGNOT(%q) should fail", bad)
		}
	}
	uassert.Equal(t, "42.00", formatGNOT(42_000_000))
	uassert.Equal(t, "1.234567", formatGNOT(1_234_567))
	uassert.Equal(t, "0.50", formatGNOT(500_000))
	uassert.Equal(t, "-2.00", formatGNOT(-2_000_000))
	uassert.Equal(t, "0.00", formatGNOT(0))
}

// In unit tests the caller seen by a crossing function is a package realm,
// not a wallet. That is exactly the case Settle must refuse: a realm or a
// maketx run script could have spent the sent coins before calling.
func TestSettleRefusesNonWalletCaller(cur realm, t *testing.T) {
	id := OpenTab(cross(cur), "Pizza", list(bayu))
	testing.SetOriginSend(chain.Coins{{"ugnot", 5_000_000}})
	uassert.AbortsContains(t, cur, "directly from your wallet", func() {
		Settle(cross(cur), id, bayu)
	})
}
