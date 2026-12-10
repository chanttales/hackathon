package tabkeep

import (
	"strconv"
	"strings"

	"gno.land/p/nt/markdown/sanitize/v0"
	"gno.land/p/nt/ufmt/v0"

	"gno.land/p/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabsplit"
)

const (
	homeListSize = 20
	barWidth     = 8
)

// Render serves the home page (""), one tab ("tab/<id>") and the tabs of one
// address ("member/<address>"). Anything else gets a short not-found page;
// Render never panics on a path.
func Render(path string) string {
	parts := strings.Split(strings.Trim(path, "/"), "/")
	switch {
	case path == "":
		return renderHome()
	case len(parts) == 2 && parts[0] == "tab":
		id, err := strconv.Atoi(parts[1])
		if err != nil {
			return renderNotFound("That is not a tab number.")
		}
		t, ok := getTab(id)
		if !ok {
			return renderNotFound(ufmt.Sprintf("There is no tab %d.", id))
		}
		return renderTab(t)
	case len(parts) == 2 && parts[0] == "member":
		a := address(parts[1])
		if !a.IsValid() {
			return renderNotFound("That is not a valid address.")
		}
		return renderMember(a)
	}
	return renderNotFound("This page does not exist.")
}

func renderHome() string {
	var b strings.Builder
	b.WriteString("# <gno-icon name=\"receipt\" /> Tabkeep\n\n")
	b.WriteString("A shared tab for people who split costs. Whoever pays logs it here, ")
	b.WriteString("Tabkeep keeps everyone's balance, and when it is time to square up it lists who pays whom. ")
	b.WriteString("Debts can be paid in GNOT through the realm, which moves the coins and marks them paid in one transaction.\n\n")

	b.WriteString("## Open a tab\n\n")
	b.WriteString("<gno-form exec=\"OpenTab\">\n")
	b.WriteString("  <gno-input name=\"name\" placeholder=\"What the tab is for, e.g. Lisbon offsite\" />\n")
	b.WriteString("  <gno-input name=\"members\" placeholder=\"Everyone else's g1 address, separated by commas\" />\n")
	b.WriteString("</gno-form>\n\n")
	b.WriteString("You are added as the first member. More people can be added later.\n\n")

	b.WriteString("## Tabs\n\n")
	if lastTabID == 0 {
		b.WriteString("> [!NOTE]\n> No tabs yet. The first one opened will be listed here.\n")
		return b.String()
	}
	var cards []string
	for id := lastTabID; id >= 1 && len(cards) < homeListSize; id-- {
		if t, ok := getTab(id); ok {
			cards = append(cards, tabCard(t))
		}
	}
	b.WriteString(grid(cards, 2))
	if lastTabID > len(cards) {
		b.WriteString(ufmt.Sprintf("Showing the newest %d of %d tabs.\n", len(cards), lastTabID))
	}
	return b.String()
}

func tabCard(t *Tab) string {
	var b strings.Builder
	b.WriteString(ufmt.Sprintf("**[%s](%s)**\n\n", sanitize.InlineText(t.Name), tabLink(t.ID)))
	b.WriteString(ufmt.Sprintf("%s · %s · %s GNOT logged\n\n", plural(len(t.members), "member"), plural(t.liveExpenses(), "expense"), formatGNOT(t.spent())))
	b.WriteString(statusLine(t) + "\n")
	return b.String()
}

// statusLine says in one line where a tab stands.
func statusLine(t *Tab) string {
	plan := t.plan()
	switch {
	case t.liveExpenses() == 0:
		return "<gno-icon name=\"clock\" /> Nothing logged yet"
	case len(plan) == 0:
		return "<gno-icon name=\"check-circle\" /> Square"
	}
	return "<gno-icon name=\"coins\" /> " + outstanding(t) + " left"
}

func renderTab(t *Tab) string {
	var b strings.Builder
	plan := t.plan()
	b.WriteString(ufmt.Sprintf("[Tabkeep](%s) / tab %d\n\n", realmPath, t.ID))
	b.WriteString("# " + sanitize.InlineText(t.Name) + "\n\n")
	b.WriteString(ufmt.Sprintf("Opened by %s at block %d · %d members\n\n", t.label(t.Creator), t.Opened, len(t.members)))

	switch {
	case t.liveExpenses() == 0:
		b.WriteString("> [!NOTE]\n> Nothing logged yet. Whoever paid for something adds it below, and balances appear here.\n\n")
	case len(plan) == 0:
		b.WriteString("> [!SUCCESS]\n> Everyone is square. New expenses will open new balances.\n\n")
	}

	var left, paid int64
	for _, p := range plan {
		left += p.Amount
	}
	for _, p := range t.payments {
		paid += p.Amount
	}
	b.WriteString(grid([]string{
		stat("receipt", "Logged", t.spent(), plural(t.liveExpenses(), "expense")),
		stat("coins", "Left to settle", left, plural(len(plan), "payment")),
		stat("check-circle", "Paid back", paid, plural(len(t.payments), "payment")),
	}, 3))

	if t.liveExpenses() > 0 {
		b.WriteString("## Who owes what\n\n")
		b.WriteString("```\n" + t.ledger() + "```\n\n")
		var cards []string
		for i := range t.members {
			cards = append(cards, t.personCard(i, plan, false))
		}
		b.WriteString(grid(cards, 2))
		if len(plan) > 0 {
			b.WriteString("Paying opens gnoweb's call page with everything filled in; gnoweb asks you to confirm adding the GNOT, then you sign with Adena or gnokey. ")
			b.WriteString("A cash payment can only be marked by the person who received it.\n\n")
		}
	}

	b.WriteString("## Log an expense\n\n")
	b.WriteString("<gno-columns>\n\n")
	b.WriteString("<gno-form exec=\"AddExpense\">\n")
	b.WriteString(ufmt.Sprintf("  <gno-input name=\"tabID\" value=\"%d\" readonly=\"true\" description=\"Tab\" />\n", t.ID))
	b.WriteString("  <gno-input name=\"amount\" placeholder=\"Amount in GNOT, e.g. 48 or 12.5\" />\n")
	b.WriteString("  <gno-input name=\"memo\" placeholder=\"What it was for\" />\n")
	b.WriteString("  <gno-input name=\"between\" placeholder=\"Who shares it. Empty: everyone\" />\n")
	b.WriteString("  <gno-input name=\"shares\" placeholder=\"Weights, e.g. 2,1. Empty: equal\" />\n")
	b.WriteString("</gno-form>\n\n")
	b.WriteString("<gno-columns-sep>\n\n")
	b.WriteString("**How the fields work**\n\n")
	b.WriteString("- The person who signs is recorded as the one who paid.\n")
	b.WriteString("- Leave *who shares it* empty to split between everyone.\n")
	a, c := t.exampleNames()
	b.WriteString(ufmt.Sprintf("- `%s, %s` splits it between those two only.\n", a, c))
	b.WriteString(ufmt.Sprintf("- With weights `2,1`, %s carries two thirds and %s one third.\n", a, c))
	b.WriteString("- Amounts take up to 6 decimals: `12.5` or `12,5`.\n\n")
	b.WriteString("</gno-columns>\n\n")

	if len(t.expenses) > 0 {
		b.WriteString(ufmt.Sprintf("## Expenses (%d)\n\n", t.liveExpenses()))
		for i := len(t.expenses) - 1; i >= 0; i-- {
			b.WriteString("- " + t.expenseLine(t.expenses[i]) + "\n")
		}
		b.WriteString("\nOnly the person who paid can void an expense.\n\n")
	}

	if len(t.payments) > 0 {
		b.WriteString("## Payments\n\n")
		for i := len(t.payments) - 1; i >= 0; i-- {
			p := t.payments[i]
			icon, how := "coins", "through the realm"
			if !p.OnChain {
				icon, how = "check-circle", "in cash, marked by "+t.label(p.To)
			}
			b.WriteString(ufmt.Sprintf("- <gno-icon name=\"%s\" /> %s paid %s **%s GNOT** %s · block %d\n",
				icon, t.label(p.From), t.label(p.To), formatGNOT(p.Amount), how, p.Height))
		}
		b.WriteString("\n")
	}

	b.WriteString("## Members\n\n")
	for _, m := range t.members {
		name := m.nick
		if name == "" {
			name = "*no nickname*"
		}
		b.WriteString(ufmt.Sprintf("- <gno-icon name=\"user\" /> %s · [%s](/u/%s) · [all their tabs](%s)\n",
			name, short(m.addr), m.addr, memberLink(m.addr)))
	}
	b.WriteString("\n<gno-details summary=\"Set your nickname or add someone\">\n\n")
	b.WriteString("<gno-form exec=\"SetNickname\">\n")
	b.WriteString(ufmt.Sprintf("  <gno-input name=\"tabID\" value=\"%d\" readonly=\"true\" description=\"Tab\" />\n", t.ID))
	b.WriteString("  <gno-input name=\"nick\" placeholder=\"Your nickname on this tab: a-z, 0-9, - or _\" />\n")
	b.WriteString("</gno-form>\n\n")
	b.WriteString("<gno-form exec=\"AddMember\">\n")
	b.WriteString(ufmt.Sprintf("  <gno-input name=\"tabID\" value=\"%d\" readonly=\"true\" description=\"Tab\" />\n", t.ID))
	b.WriteString("  <gno-input name=\"who\" placeholder=\"Address of someone to add\" />\n")
	b.WriteString("</gno-form>\n\n")
	b.WriteString("</gno-details>\n")
	return b.String()
}

// personCard shows one member's position and the actions that are theirs to
// take: paying what they owe, or marking cash they received. On a member's
// own page the card is titled with the tab instead of the person.
func (t *Tab) personCard(i int, plan []tabsplit.Transfer, titleIsTab bool) string {
	m := t.members[i]
	net := t.net(m.addr)
	var b strings.Builder
	if titleIsTab {
		b.WriteString(ufmt.Sprintf("**[%s](%s)** as %s\n\n", sanitize.InlineText(t.Name), tabLink(t.ID), t.label(m.addr)))
	} else {
		b.WriteString(ufmt.Sprintf("<gno-icon name=\"user\" /> **%s**\n\n", t.label(m.addr)))
	}
	var owes, owed []tabsplit.Transfer
	for _, p := range plan {
		if p.From == string(m.addr) {
			owes = append(owes, p)
		}
		if p.To == string(m.addr) {
			owed = append(owed, p)
		}
	}
	switch {
	case len(owes) > 0:
		parts := make([]string, len(owes))
		for j, p := range owes {
			parts[j] = formatGNOT(p.Amount) + " to " + t.label(address(p.To))
		}
		if len(owes) == 1 {
			b.WriteString(ufmt.Sprintf("Owes **%s GNOT** to %s\n\n", formatGNOT(-net), t.label(address(owes[0].To))))
		} else {
			b.WriteString(ufmt.Sprintf("Owes **%s GNOT**: %s\n\n", formatGNOT(-net), strings.Join(parts, ", ")))
		}
		for _, p := range owes {
			b.WriteString(ufmt.Sprintf("<gno-button href=\"%s\" label=\"Pay %s %s GNOT\" variant=\"success\" />\n\n",
				t.payLink(address(p.To), p.Amount), t.label(address(p.To)), formatGNOT(p.Amount)))
		}
	case len(owed) > 0:
		parts := make([]string, len(owed))
		for j, p := range owed {
			parts[j] = formatGNOT(p.Amount) + " from " + t.label(address(p.From))
		}
		if len(owed) == 1 {
			b.WriteString(ufmt.Sprintf("Is owed **%s GNOT** by %s\n\n", formatGNOT(net), t.label(address(owed[0].From))))
		} else {
			b.WriteString(ufmt.Sprintf("Is owed **%s GNOT**: %s\n\n", formatGNOT(net), strings.Join(parts, ", ")))
		}
		for _, p := range owed {
			b.WriteString(ufmt.Sprintf("<gno-button href=\"%s\" label=\"Got %s in cash from %s\" variant=\"outline\" />\n\n",
				t.cashLink(address(p.From), p.Amount), formatGNOT(p.Amount), t.label(address(p.From))))
		}
	default:
		b.WriteString("<gno-icon name=\"check-circle\" /> Square, nothing to pay or collect\n\n")
	}
	return b.String()
}

func renderMember(a address) string {
	var b strings.Builder
	b.WriteString(ufmt.Sprintf("[Tabkeep](%s) / member\n\n", realmPath))
	b.WriteString("# Tabs for " + short(a) + "\n\n")
	b.WriteString(ufmt.Sprintf("Every tab that %s is on, with what is left for them to pay or collect.\n\n", a))
	ids := TabsOf(a)
	if len(ids) == 0 {
		b.WriteString("> [!NOTE]\n> This address is not on any tab yet. A member of a tab can add it.\n")
		return b.String()
	}
	var owe, due int64
	var cards []string
	for j := len(ids) - 1; j >= 0; j-- {
		t, ok := getTab(ids[j])
		if !ok {
			continue
		}
		n := t.net(a)
		if n < 0 {
			owe -= n
		} else {
			due += n
		}
		for i, m := range t.members {
			if m.addr == a {
				cards = append(cards, t.personCard(i, t.plan(), true))
			}
		}
	}
	b.WriteString(grid([]string{
		stat("receipt", "On", -1, plural(len(cards), "tab")),
		stat("coins", "To pay", owe, "across all tabs"),
		stat("check-circle", "To collect", due, "across all tabs"),
	}, 3))
	b.WriteString("## Their tabs\n\n")
	b.WriteString(grid(cards, 2))
	return b.String()
}

func renderNotFound(msg string) string {
	return "# Not found\n\n" + msg + " [See all tabs](" + realmPath + ")\n"
}

// grid lays cards out in rows of perRow framed cards. gnoweb wraps the
// columns on narrow screens, so a phone gets one card per row.
func grid(cards []string, perRow int) string {
	var b strings.Builder
	for i := 0; i < len(cards); i += perRow {
		b.WriteString("<gno-columns>\n\n")
		for j := i; j < i+perRow; j++ {
			if j > i {
				b.WriteString("<gno-columns-sep>\n\n")
			}
			if j < len(cards) {
				b.WriteString("<gno-frame>\n\n" + cards[j] + "\n</gno-frame>\n\n")
			}
		}
		b.WriteString("</gno-columns>\n\n")
	}
	return b.String()
}

// stat is a small summary card. An amount below zero means "show only the
// note", for counts that are not money.
func stat(icon, title string, amount int64, note string) string {
	value := note
	if amount >= 0 {
		value = "**" + formatGNOT(amount) + " GNOT** · " + note
	} else {
		value = "**" + note + "**"
	}
	return ufmt.Sprintf("<gno-icon name=\"%s\" /> %s\n\n%s\n", icon, title, value)
}

func plural(n int, word string) string {
	if n == 1 {
		return "1 " + word
	}
	return ufmt.Sprintf("%d %ss", n, word)
}

func (t *Tab) payLink(to address, amount int64) string {
	return ufmt.Sprintf("%s$help&func=Settle&tabID=%d&to=%s&.send=%dugnot", realmPath, t.ID, to, amount)
}

func (t *Tab) cashLink(from address, amount int64) string {
	return ufmt.Sprintf("%s$help&func=RecordPayment&tabID=%d&from=%s&amount=%s", realmPath, t.ID, from, formatGNOT(amount))
}

func memberLink(a address) string {
	return ufmt.Sprintf("%s:member/%s", realmPath, a)
}

// exampleNames picks two member names for the help text, so the examples use
// people from this tab.
func (t *Tab) exampleNames() (string, string) {
	a, c := "alice", "bob"
	if len(t.members) > 0 && t.members[0].nick != "" {
		a = t.members[0].nick
	}
	if len(t.members) > 1 && t.members[1].nick != "" {
		c = t.members[1].nick
	}
	if a == c {
		c = "bob"
	}
	return a, c
}

// ledger draws balances as a chalkboard-style tally in monospace: owing as
// "-" to the left of the line, owed as "+" to the right. Plain ASCII keeps the
// columns aligned in every font, and the bars are short enough for a phone.
func (t *Tab) ledger() string {
	bals := t.balances()
	nameW, amtW := 4, 4
	var max int64
	names := make([]string, len(bals))
	amts := make([]string, len(bals))
	for i, bl := range bals {
		names[i] = t.label(address(bl.Who))
		amts[i] = signed(bl.Net)
		if n := len([]rune(names[i])); n > nameW {
			nameW = n
		}
		if n := len(amts[i]); n > amtW {
			amtW = n
		}
		if a := abs(bl.Net); a > max {
			max = a
		}
	}
	var b strings.Builder
	for i, bl := range bals {
		n := 0
		if max > 0 && bl.Net != 0 {
			n = int((abs(bl.Net)*barWidth + max - 1) / max) // round up so tiny debts still show
		}
		left, right := "", ""
		if bl.Net < 0 {
			left = strings.Repeat("-", n)
		} else {
			right = strings.Repeat("+", n)
		}
		b.WriteString(padRight(names[i], nameW) + "  " + padLeft(amts[i], amtW) + "  ")
		b.WriteString(padLeft(left, barWidth) + "|" + right + "\n")
	}
	return b.String()
}

func (t *Tab) expenseLine(e *Expense) string {
	who := "everyone"
	if len(e.Between) != len(t.members) {
		names := make([]string, len(e.Between))
		for i, a := range e.Between {
			names[i] = t.label(a)
		}
		who = strings.Join(names, ", ")
	}
	equal := true
	for _, s := range e.Shares {
		if diff := s - e.Shares[0]; diff > 1 || diff < -1 {
			equal = false
		}
	}
	split := "split between " + who
	if !equal {
		parts := make([]string, len(e.Shares))
		for i, s := range e.Shares {
			parts[i] = t.label(e.Between[i]) + " " + formatGNOT(s)
		}
		split = "split as " + strings.Join(parts, ", ")
	}
	line := ufmt.Sprintf("**%s** %s GNOT, paid by %s, %s. Block %d, #%d",
		sanitize.InlineText(e.Memo), formatGNOT(e.Amount), t.label(e.Payer), split, e.Height, e.ID)
	if e.Voided {
		return "~~" + line + "~~ (voided by " + t.label(e.Payer) + ")"
	}
	return line + ufmt.Sprintf(" · [void](%s$help&func=VoidExpense&tabID=%d&expenseID=%d)", realmPath, t.ID, e.ID)
}

// label is how a member is shown: their nickname on this tab, or a
// shortened address.
func (t *Tab) label(a address) string {
	if m := t.find(a); m != nil && m.nick != "" {
		return m.nick
	}
	return short(a)
}

func short(a address) string {
	s := string(a)
	if len(s) > 12 {
		return s[:6] + "…" + s[len(s)-4:]
	}
	return s
}

func (t *Tab) liveExpenses() int {
	n := 0
	for _, e := range t.expenses {
		if !e.Voided {
			n++
		}
	}
	return n
}

func outstanding(t *Tab) string {
	plan := t.plan()
	if len(plan) == 0 {
		if t.liveExpenses() == 0 {
			return "nothing logged"
		}
		return "square"
	}
	var sum int64
	for _, p := range plan {
		sum += p.Amount
	}
	if len(plan) == 1 {
		return formatGNOT(sum) + " GNOT in 1 payment"
	}
	return ufmt.Sprintf("%s GNOT in %d payments", formatGNOT(sum), len(plan))
}

func tabLink(id int) string {
	return ufmt.Sprintf("%s:tab/%d", realmPath, id)
}

func signed(u int64) string {
	if u > 0 {
		return "+" + formatGNOT(u)
	}
	return formatGNOT(u)
}

func abs(n int64) int64 {
	if n < 0 {
		return -n
	}
	return n
}

func padRight(s string, w int) string {
	if n := len([]rune(s)); n < w {
		return s + strings.Repeat(" ", w-n)
	}
	return s
}

func padLeft(s string, w int) string {
	if n := len([]rune(s)); n < w {
		return strings.Repeat(" ", w-n) + s
	}
	return s
}
