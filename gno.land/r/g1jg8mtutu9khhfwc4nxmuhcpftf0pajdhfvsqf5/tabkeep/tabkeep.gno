// Package tabkeep keeps shared tabs: a group logs who paid for what, the realm
// keeps every member's running balance, and members settle up by paying
// through the realm in GNOT, which moves the coins and records the payment in
// the same transaction.
package tabkeep

import (
	"chain/runtime"
	"strings"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/ufmt/v0"

	"gno.land/p/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabsplit"
)

const (
	maxMembers    = 20
	maxExpenses   = 400
	maxNameLen    = 48
	maxMemoLen    = 80
	maxNickLen    = 16
	maxAmountUgno = 1_000_000_000_000_000 // one billion GNOT
)

type member struct {
	addr address
	nick string
}

// Expense is one cost paid by one member and split between some members.
type Expense struct {
	ID      int
	Payer   address
	Amount  int64
	Memo    string
	Between []address
	Shares  []int64
	Height  int64
	Voided  bool
}

// Payment is money that moved from a debtor to a creditor. OnChain payments
// went through Settle; the others were recorded by the person who received
// them.
type Payment struct {
	From    address
	To      address
	Amount  int64
	Height  int64
	OnChain bool
}

// Tab is a shared tab between a fixed group of members.
type Tab struct {
	ID       int
	Name     string
	Creator  address
	Opened   int64
	members  []*member
	expenses []*Expense
	payments []*Payment
}

var (
	tabs      avl.Tree // tabKey(id) -> *Tab
	byMember  avl.Tree // address -> []int, the tabs an address is on
	lastTabID int
	realmPath string // e.g. /r/g1.../tabkeep, for links in Render
)

func init(cur realm) {
	realmPath = strings.TrimPrefix(cur.PkgPath(), "gno.land")
}

// OpenTab opens a tab with the caller and the given members, and returns its
// ID. members is a list of addresses separated by commas or spaces; it may be
// empty if others will be added later.
func OpenTab(cur realm, name string, members string) int {
	caller := cur.Previous().Address()
	name = strings.TrimSpace(name)
	if name == "" || len(name) > maxNameLen {
		panic(ufmt.Sprintf("a tab name needs 1 to %d characters", maxNameLen))
	}

	lastTabID++
	t := &Tab{
		ID:      lastTabID,
		Name:    name,
		Creator: caller,
		Opened:  runtime.ChainHeight(),
	}
	t.addMember(caller)
	for _, f := range fields(members) {
		a := address(f)
		if !a.IsValid() {
			panic(ufmt.Sprintf("%q is not a valid address", f))
		}
		if t.isMember(a) {
			continue
		}
		t.addMember(a)
	}
	tabs.Set(tabKey(t.ID), t)
	return t.ID
}

// AddMember adds someone to a tab. Only members can add members.
func AddMember(cur realm, tabID int, who address) {
	t := mustTab(tabID)
	t.mustMember(cur.Previous().Address())
	if !who.IsValid() {
		panic("not a valid address")
	}
	if t.isMember(who) {
		panic("already a member of this tab")
	}
	t.addMember(who)
}

// SetNickname sets the name the caller is shown under on one tab. Nicknames
// use lowercase letters, digits, - and _, and are unique within the tab.
func SetNickname(cur realm, tabID int, nick string) {
	t := mustTab(tabID)
	caller := cur.Previous().Address()
	m := t.mustMember(caller)
	nick = strings.ToLower(strings.TrimSpace(nick))
	if !validNick(nick) {
		panic(ufmt.Sprintf("a nickname uses 1 to %d of a-z, 0-9, - and _", maxNickLen))
	}
	for _, other := range t.members {
		if other != m && other.nick == nick {
			panic("someone on this tab already uses that nickname")
		}
	}
	m.nick = nick
}

// AddExpense records that the caller paid amount (in GNOT, for example "48"
// or "12.5") and returns the expense ID.
//
// between lists who shares the cost, by nickname or address, separated by
// commas or spaces; empty means every member. shares gives each of them a
// weight, in the same order (for example "2,1,1" when one person had the
// double room); empty means equal shares.
func AddExpense(cur realm, tabID int, amount, memo, between, shares string) int {
	t := mustTab(tabID)
	payer := cur.Previous().Address()
	t.mustMember(payer)
	if len(t.expenses) >= maxExpenses {
		panic("this tab is full; settle it and open a new one")
	}

	amt, err := parseGNOT(amount)
	if err != nil {
		panic(err.Error())
	}
	if amt <= 0 || amt > maxAmountUgno {
		panic("the amount must be more than 0")
	}
	memo = strings.TrimSpace(memo)
	if memo == "" || len(memo) > maxMemoLen {
		panic(ufmt.Sprintf("say what it was for, in 1 to %d characters", maxMemoLen))
	}

	who := t.resolveAll(between)
	weights := make([]int64, len(who))
	if strings.TrimSpace(shares) == "" {
		for i := range weights {
			weights[i] = 1
		}
	} else {
		ws := fields(shares)
		if len(ws) != len(who) {
			panic(ufmt.Sprintf("%d shares given for %d people", len(ws), len(who)))
		}
		for i, w := range ws {
			n, ok := parseSmallInt(w)
			if !ok {
				panic(ufmt.Sprintf("share %q is not a whole number from 1 to %d", w, tabsplit.MaxWeight))
			}
			weights[i] = n
		}
	}
	split, err := tabsplit.Split(amt, weights)
	if err != nil {
		panic(err.Error())
	}

	e := &Expense{
		ID:      len(t.expenses) + 1,
		Payer:   payer,
		Amount:  amt,
		Memo:    memo,
		Between: who,
		Shares:  split,
		Height:  runtime.ChainHeight(),
	}
	t.expenses = append(t.expenses, e)
	return e.ID
}

// VoidExpense cancels an expense the caller logged. It stays in the history,
// struck through, and stops counting toward balances.
func VoidExpense(cur realm, tabID, expenseID int) {
	t := mustTab(tabID)
	caller := cur.Previous().Address()
	if expenseID < 1 || expenseID > len(t.expenses) {
		panic("no such expense on this tab")
	}
	e := t.expenses[expenseID-1]
	if e.Payer != caller {
		panic("only the person who paid can void an expense")
	}
	if e.Voided {
		panic("already voided")
	}
	e.Voided = true
}

// BalanceOf returns who's net position on a tab in ugnot. Positive means the
// tab owes them. Other realms can read it without crossing.
func BalanceOf(tabID int, who address) int64 {
	return mustTab(tabID).net(who)
}

// Plan returns the payments that would settle a tab right now, one per line,
// as "<from> pays <to> <amount> GNOT". It is empty when everyone is square.
func Plan(tabID int) string {
	var b strings.Builder
	for i, p := range mustTab(tabID).plan() {
		if i > 0 {
			b.WriteString("\n")
		}
		b.WriteString(p.From + " pays " + p.To + " " + formatGNOT(p.Amount) + " GNOT")
	}
	return b.String()
}

// ---- tab helpers

func tabKey(id int) string {
	return ufmt.Sprintf("%010d", id)
}

func getTab(id int) (*Tab, bool) {
	v := tabs.Get(tabKey(id))
	if v == nil {
		return nil, false
	}
	return v.(*Tab), true
}

func mustTab(id int) *Tab {
	t, ok := getTab(id)
	if !ok {
		panic(ufmt.Sprintf("there is no tab %d", id))
	}
	return t
}

func (t *Tab) addMember(a address) {
	if len(t.members) >= maxMembers {
		panic(ufmt.Sprintf("a tab holds at most %d members", maxMembers))
	}
	t.members = append(t.members, &member{addr: a})
	var ids []int
	if v := byMember.Get(string(a)); v != nil {
		ids = v.([]int)
	}
	byMember.Set(string(a), append(ids, t.ID))
}

// TabsOf returns the IDs of the tabs an address is on, oldest first.
func TabsOf(who address) []int {
	v := byMember.Get(string(who))
	if v == nil {
		return nil
	}
	ids := v.([]int)
	out := make([]int, len(ids))
	copy(out, ids)
	return out
}

func (t *Tab) find(a address) *member {
	for _, m := range t.members {
		if m.addr == a {
			return m
		}
	}
	return nil
}

func (t *Tab) isMember(a address) bool { return t.find(a) != nil }

func (t *Tab) mustMember(a address) *member {
	m := t.find(a)
	if m == nil {
		panic("you are not a member of this tab")
	}
	return m
}

// resolve finds a member by nickname or address.
func (t *Tab) resolve(s string) (address, bool) {
	s = strings.TrimPrefix(s, "@")
	for _, m := range t.members {
		if string(m.addr) == s || (m.nick != "" && m.nick == strings.ToLower(s)) {
			return m.addr, true
		}
	}
	return "", false
}

func (t *Tab) resolveAll(list string) []address {
	fs := fields(list)
	if len(fs) == 0 {
		out := make([]address, len(t.members))
		for i, m := range t.members {
			out[i] = m.addr
		}
		return out
	}
	var out []address
	for _, f := range fs {
		a, ok := t.resolve(f)
		if !ok {
			panic(ufmt.Sprintf("%q is not a member of this tab", f))
		}
		for _, prev := range out {
			if prev == a {
				panic(ufmt.Sprintf("%q is listed twice", f))
			}
		}
		out = append(out, a)
	}
	return out
}

// balances returns each member's net position in ugnot, in member order.
// Positive means the tab owes them.
func (t *Tab) balances() []tabsplit.Balance {
	net := map[address]int64{}
	for _, e := range t.expenses {
		if e.Voided {
			continue
		}
		net[e.Payer] += e.Amount
		for i, a := range e.Between {
			net[a] -= e.Shares[i]
		}
	}
	for _, p := range t.payments {
		net[p.From] += p.Amount
		net[p.To] -= p.Amount
	}
	out := make([]tabsplit.Balance, len(t.members))
	for i, m := range t.members {
		out[i] = tabsplit.Balance{Who: string(m.addr), Net: net[m.addr]}
	}
	return out
}

func (t *Tab) net(a address) int64 {
	for _, b := range t.balances() {
		if b.Who == string(a) {
			return b.Net
		}
	}
	return 0
}

// plan is the list of payments that would square the tab right now.
func (t *Tab) plan() []tabsplit.Transfer {
	p, err := tabsplit.Settle(t.balances())
	if err != nil {
		// Balances are built from splits that sum to their totals and from
		// payments that move equal amounts, so this cannot happen.
		panic("tabkeep: unbalanced tab " + tabKey(t.ID))
	}
	return p
}

func (t *Tab) spent() int64 {
	var s int64
	for _, e := range t.expenses {
		if !e.Voided {
			s += e.Amount
		}
	}
	return s
}

// ---- small parsers

// fields splits on commas and whitespace and drops empty entries.
func fields(s string) []string {
	s = strings.ReplaceAll(s, ",", " ")
	return strings.Fields(s)
}

func validNick(s string) bool {
	if len(s) == 0 || len(s) > maxNickLen {
		return false
	}
	for _, r := range s {
		if !(r >= 'a' && r <= 'z' || r >= '0' && r <= '9' || r == '-' || r == '_') {
			return false
		}
	}
	return true
}

func parseSmallInt(s string) (int64, bool) {
	if s == "" || len(s) > 4 {
		return 0, false
	}
	var n int64
	for _, r := range s {
		if r < '0' || r > '9' {
			return 0, false
		}
		n = n*10 + int64(r-'0')
	}
	return n, n >= 1 && n <= tabsplit.MaxWeight
}
