package tabsplit

import "testing"

func sum(xs []int64) int64 {
	var s int64
	for _, x := range xs {
		s += x
	}
	return s
}

func eq(a, b []int64) bool {
	if len(a) != len(b) {
		return false
	}
	for i := range a {
		if a[i] != b[i] {
			return false
		}
	}
	return true
}

func TestEqualEvenSplit(t *testing.T) {
	got, err := Equal(120_000_000, 4)
	if err != nil {
		t.Fatal(err)
	}
	if !eq(got, []int64{30_000_000, 30_000_000, 30_000_000, 30_000_000}) {
		t.Errorf("got %v", got)
	}
}

func TestEqualRemainderGoesToFirst(t *testing.T) {
	got, err := Equal(10, 3)
	if err != nil {
		t.Fatal(err)
	}
	if !eq(got, []int64{4, 3, 3}) {
		t.Errorf("got %v, want [4 3 3]", got)
	}
	got, _ = Equal(11, 3)
	if !eq(got, []int64{4, 4, 3}) {
		t.Errorf("got %v, want [4 4 3]", got)
	}
}

func TestSplitWeighted(t *testing.T) {
	// One person had the double room.
	got, err := Split(500, []int64{2, 1, 1, 1})
	if err != nil {
		t.Fatal(err)
	}
	if !eq(got, []int64{200, 100, 100, 100}) {
		t.Errorf("got %v", got)
	}
}

func TestSplitAlwaysSumsToAmount(t *testing.T) {
	cases := []struct {
		amount  int64
		weights []int64
	}{
		{1, []int64{1, 1, 1}},
		{7, []int64{3, 5}},
		{999_999_999, []int64{7, 11, 13, 1000}},
		{9_000_000_000_000_000, []int64{1000, 1000, 999, 1}},
		{0, []int64{1, 2}},
	}
	for _, c := range cases {
		got, err := Split(c.amount, c.weights)
		if err != nil {
			t.Fatalf("Split(%d, %v): %v", c.amount, c.weights, err)
		}
		if sum(got) != c.amount {
			t.Errorf("Split(%d, %v) = %v, sums to %d", c.amount, c.weights, got, sum(got))
		}
		for i, s := range got {
			if s < 0 {
				t.Errorf("negative share %d at %d", s, i)
			}
		}
	}
}

func TestSplitRejectsBadInput(t *testing.T) {
	if _, err := Split(10, nil); err != ErrNoParticipants {
		t.Errorf("empty weights: %v", err)
	}
	if _, err := Split(-1, []int64{1}); err != ErrNegativeAmount {
		t.Errorf("negative amount: %v", err)
	}
	if _, err := Split(10, []int64{1, 0}); err != ErrBadWeight {
		t.Errorf("zero weight: %v", err)
	}
	if _, err := Split(10, []int64{1001}); err != ErrBadWeight {
		t.Errorf("weight over cap: %v", err)
	}
	if _, err := Equal(10, 0); err != ErrNoParticipants {
		t.Errorf("Equal with nobody: %v", err)
	}
}
