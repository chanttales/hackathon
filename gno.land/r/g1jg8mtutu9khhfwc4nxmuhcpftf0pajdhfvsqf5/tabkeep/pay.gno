package tabkeep

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"

	"gno.land/p/nt/ufmt/v0"
)

// Settle pays a member you owe, through the realm. Attach the payment with
// -send, in ugnot. The realm forwards the coins to `to` in the same
// transaction and records the payment on the tab.
//
// You can pay up to whichever is smaller: what you owe the tab or what the
// tab owes them. Sending more fails the whole transaction, so no coins move.
func Settle(cur realm, tabID int, to address) {
	// These two checks are a pair. Only a direct call from a wallet
	// (maketx call) guarantees that the coins in OriginSend actually arrived
	// at this realm; a maketx run script or another realm could have spent
	// them before calling here.
	if !cur.Previous().IsUserCall() {
		panic("call Settle directly from your wallet, so the coins you send reach the realm")
	}
	sent := unsafe.OriginSend()
	if len(sent) != 1 || sent[0].Denom != "ugnot" || sent[0].Amount <= 0 {
		panic("attach the payment in ugnot, for example -send 42000000ugnot")
	}
	amount := sent[0].Amount

	from := cur.Previous().Address()
	t := mustTab(tabID)
	t.mustMember(from)
	checkPayment(t, from, to, amount)

	bank := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	bank.SendCoins(cur.Address(), to, chain.Coins{{"ugnot", amount}})

	t.payments = append(t.payments, &Payment{
		From:    from,
		To:      to,
		Amount:  amount,
		Height:  runtime.ChainHeight(),
		OnChain: true,
	})
}

// RecordPayment notes that `from` paid the caller outside the realm, in cash
// or by a plain transfer. Only the person who received the money can record
// it, so nobody can mark their own debt as paid. amount is in GNOT.
func RecordPayment(cur realm, tabID int, from address, amount string) {
	to := cur.Previous().Address()
	amt, err := parseGNOT(amount)
	if err != nil {
		panic(err.Error())
	}
	t := mustTab(tabID)
	t.mustMember(to)
	checkPayment(t, from, to, amt)
	t.payments = append(t.payments, &Payment{
		From:   from,
		To:     to,
		Amount: amt,
		Height: runtime.ChainHeight(),
	})
}

func checkPayment(t *Tab, from, to address, amount int64) {
	if !t.isMember(from) {
		panic("the payer is not a member of this tab")
	}
	if !t.isMember(to) {
		panic("the person being paid is not a member of this tab")
	}
	if from == to {
		panic("you cannot pay yourself")
	}
	if amount <= 0 {
		panic("the amount must be more than 0")
	}
	owes := -t.net(from)
	if owes <= 0 {
		panic("the payer does not owe anything on this tab")
	}
	due := t.net(to)
	if due <= 0 {
		panic("the person being paid is not owed anything on this tab")
	}
	limit := owes
	if due < limit {
		limit = due
	}
	if amount > limit {
		panic(ufmt.Sprintf("that is more than is owed; the most this payment can be is %s GNOT", formatGNOT(limit)))
	}
}
