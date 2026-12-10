package tabsplit

import "testing"

// apply runs a plan against the balances and reports anything left over.
func apply(t *testing.T, balances []Balance, plan []Transfer) {
	t.Helper()
	net := map[string]int64{}
	for _, b := range balances {
		net[b.Who] = b.Net
	}
	for _, p := range plan {
		if p.Amount <= 0 {
			t.Errorf("non-positive payment %v", p)
		}
		net[p.From] += p.Amount
		net[p.To] -= p.Amount
	}
	for who, n := range net {
		if n != 0 {
			t.Errorf("%s left with %d after the plan", who, n)
		}
	}
}

func TestSettleTripExample(t *testing.T) {
	// Dinner 120 paid by bayu for all four, taxi 60 paid by alice for
	// alice/bayu/citra, drinks 48 paid by citra for all four.
	balances := []Balance{
		{"alice", -2},
		{"bayu", 58},
		{"citra", -14},
		{"dimas", -42},
	}
	plan, err := Settle(balances)
	if err != nil {
		t.Fatal(err)
	}
	want := []Transfer{
		{"dimas", "bayu", 42},
		{"citra", "bayu", 14},
		{"alice", "bayu", 2},
	}
	if len(plan) != len(want) {
		t.Fatalf("got %v, want %v", plan, want)
	}
	for i := range want {
		if plan[i] != want[i] {
			t.Errorf("payment %d: got %v, want %v", i, plan[i], want[i])
		}
	}
	apply(t, balances, plan)
}

func TestSettleChainsThroughSeveralCreditors(t *testing.T) {
	balances := []Balance{
		{"a", -100},
		{"b", 30},
		{"c", 50},
		{"d", 20},
		{"e", 0},
	}
	plan, err := Settle(balances)
	if err != nil {
		t.Fatal(err)
	}
	if len(plan) > 3 {
		t.Errorf("4 people with a balance need at most 3 payments, got %d: %v", len(plan), plan)
	}
	apply(t, balances, plan)
}

func TestSettleIsDeterministicOnTies(t *testing.T) {
	a := []Balance{{"zed", -10}, {"amy", -10}, {"kim", 20}}
	b := []Balance{{"amy", -10}, {"kim", 20}, {"zed", -10}}
	pa, _ := Settle(a)
	pb, _ := Settle(b)
	if len(pa) != 2 || len(pb) != 2 || pa[0] != pb[0] || pa[1] != pb[1] {
		t.Errorf("input order changed the plan: %v vs %v", pa, pb)
	}
	if pa[0].From != "amy" {
		t.Errorf("tie should go to the name that sorts first, got %v", pa[0])
	}
}

func TestSettleNothingOwed(t *testing.T) {
	plan, err := Settle([]Balance{{"a", 0}, {"b", 0}})
	if err != nil || len(plan) != 0 {
		t.Errorf("got %v, %v", plan, err)
	}
	plan, err = Settle(nil)
	if err != nil || len(plan) != 0 {
		t.Errorf("nil input: got %v, %v", plan, err)
	}
}

func TestSettleRejectsUnbalanced(t *testing.T) {
	if _, err := Settle([]Balance{{"a", -5}, {"b", 4}}); err != ErrUnbalanced {
		t.Errorf("got %v", err)
	}
}

func TestSettleDoesNotModifyInput(t *testing.T) {
	balances := []Balance{{"a", -7}, {"b", 7}}
	Settle(balances)
	if balances[0].Net != -7 || balances[1].Net != 7 {
		t.Errorf("input changed: %v", balances)
	}
}
