// Package tabsplit holds the arithmetic behind a shared tab: dividing a cost
// between people and turning net balances into a short list of payments.
//
// Everything is integer arithmetic on the smallest unit (ugnot for GNOT), so
// a split always adds back up to the exact total and no unit is created or
// lost. The package keeps no state; realms import it and store what they need.
package tabsplit

import "errors"

// MaxWeight caps a single share weight. With it, every intermediate product in
// Split stays far below the int64 range.
const MaxWeight int64 = 1000

var (
	ErrNoParticipants = errors.New("tabsplit: nobody to split between")
	ErrNegativeAmount = errors.New("tabsplit: amount must not be negative")
	ErrBadWeight      = errors.New("tabsplit: weights must be between 1 and 1000")
)

// Equal divides amount between n people. See Split for how the remainder is
// handed out.
func Equal(amount int64, n int) ([]int64, error) {
	if n <= 0 {
		return nil, ErrNoParticipants
	}
	weights := make([]int64, n)
	for i := range weights {
		weights[i] = 1
	}
	return Split(amount, weights)
}

// Split divides amount in proportion to weights. Each person gets the floor of
// their exact share; the units left over (always fewer than len(weights)) go
// one each to the first people in the list. The result has the same length as
// weights and sums to amount.
func Split(amount int64, weights []int64) ([]int64, error) {
	if len(weights) == 0 {
		return nil, ErrNoParticipants
	}
	if amount < 0 {
		return nil, ErrNegativeAmount
	}
	var total int64
	for _, w := range weights {
		if w < 1 || w > MaxWeight {
			return nil, ErrBadWeight
		}
		total += w
	}

	// amount = q*total + r, so amount*w/total = q*w + r*w/total. Splitting it
	// this way keeps r*w below total*MaxWeight and avoids overflow.
	q, r := amount/total, amount%total
	shares := make([]int64, len(weights))
	var given int64
	for i, w := range weights {
		shares[i] = q*w + r*w/total
		given += shares[i]
	}
	for i := 0; given < amount; i++ {
		shares[i]++
		given++
	}
	return shares, nil
}
