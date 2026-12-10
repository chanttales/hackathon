package tabsplit

import "errors"

var ErrUnbalanced = errors.New("tabsplit: balances must sum to zero")

// Balance is one person's net position on a tab. Positive means the others
// owe them; negative means they owe.
type Balance struct {
	Who string
	Net int64
}

// Transfer is one payment in a settlement plan.
type Transfer struct {
	From   string
	To     string
	Amount int64
}

// Settle returns payments that bring every balance to zero.
//
// It matches the largest debt with the largest credit, pays off whichever is
// smaller, and repeats. Each payment clears at least one person, so a tab
// with n people needs at most n-1 payments. Finding the true minimum is
// NP-hard, so when the group splits into smaller groups that owe only each
// other, this plan can be longer than the best possible one.
//
// The plan is deterministic: ties are broken by Who, so every node and every
// reader computes the same list.
func Settle(balances []Balance) ([]Transfer, error) {
	var total int64
	var debtors, creditors []Balance
	for _, b := range balances {
		total += b.Net
		switch {
		case b.Net < 0:
			debtors = append(debtors, Balance{b.Who, -b.Net})
		case b.Net > 0:
			creditors = append(creditors, b)
		}
	}
	if total != 0 {
		return nil, ErrUnbalanced
	}
	sortLargestFirst(debtors)
	sortLargestFirst(creditors)

	var plan []Transfer
	i, j := 0, 0
	for i < len(debtors) && j < len(creditors) {
		d, c := &debtors[i], &creditors[j]
		amt := d.Net
		if c.Net < amt {
			amt = c.Net
		}
		plan = append(plan, Transfer{From: d.Who, To: c.Who, Amount: amt})
		d.Net -= amt
		c.Net -= amt
		if d.Net == 0 {
			i++
		}
		if c.Net == 0 {
			j++
		}
	}
	return plan, nil
}

// sortLargestFirst orders by Net descending, then Who ascending. Tabs are
// small, so insertion sort is enough and keeps the package free of imports.
func sortLargestFirst(bs []Balance) {
	for i := 1; i < len(bs); i++ {
		for k := i; k > 0 && before(bs[k], bs[k-1]); k-- {
			bs[k], bs[k-1] = bs[k-1], bs[k]
		}
	}
}

func before(a, b Balance) bool {
	if a.Net != b.Net {
		return a.Net > b.Net
	}
	return a.Who < b.Who
}
