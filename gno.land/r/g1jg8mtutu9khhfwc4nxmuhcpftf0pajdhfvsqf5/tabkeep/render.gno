package tabkeep

import (
	"strconv"
	"strings"

	"gno.land/p/nt/markdown/sanitize/v0"
	"gno.land/p/nt/ufmt/v0"
)

const (
	homeListSize = 30
	barWidth     = 8
)

// Render serves two pages: the home page ("") and one tab ("tab/<id>").
// Anything else gets a short not-found page; Render never panics on a path.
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
	}
	return renderNotFound("This page does not exist.")
}

func renderHome() string {
	var b strings.Builder
	b.WriteString("# Tabkeep\n\n")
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
		b.WriteString("No tabs yet. The first one opened will be listed here.\n")
		return b.String()
	}
	b.WriteString("| Tab | Members | Expenses | Left to settle |\n")
	b.WriteString("| --- | ---: | ---: | --- |\n")
	shown := 0
	for id := lastTabID; id >= 1 && shown < homeListSize; id-- {
		t, ok := getTab(id)
		if !ok {
			continue
		}
		shown++
		b.WriteString(ufmt.Sprintf("| [%s](%s) | %d | %d | %s |\n",
			sanitize.TableCell(t.Name), tabLink(t.ID), len(t.members), t.liveExpenses(), outstanding(t)))
	}
	if lastTabID > shown {
		b.WriteString(ufmt.Sprintf("\nShowing the newest %d of %d tabs.\n", shown, lastTabID))
	}
	return b.String()
}

func renderTab(t *Tab) string {
	var b strings.Builder
	b.WriteString(ufmt.Sprintf("[Tabkeep](%s) / tab %d\n\n", realmPath, t.ID))
	b.WriteString("# " + sanitize.InlineText(t.Name) + "\n\n")
	b.WriteString(ufmt.Sprintf("Opened by %s at block %d · %d members · %d expenses · %s GNOT logged\n\n",
		t.label(t.Creator), t.Opened, len(t.members), t.liveExpenses(), formatGNOT(t.spent())))

	bals := t.balances()
	b.WriteString("## Balances\n\n")
	b.WriteString("```\n" + t.ledger() + "```\n\n")
	b.WriteString("Plus means the tab owes them; minus means they owe.\n\n")

	b.WriteString("## Squaring up\n\n")
	plan := t.plan()
	switch {
	case len(t.expenses) == 0:
		b.WriteString("Nothing logged yet. Add the first expense below.\n\n")
	case len(plan) == 0:
		b.WriteString("Everyone is square.\n\n")
	default:
		if len(plan) == 1 {
			b.WriteString("One payment squares the tab.\n\n")
		} else {
			b.WriteString(ufmt.Sprintf("These %d payments square the tab.\n\n", len(plan)))
		}
		for _, p := range plan {
			from, to := address(p.From), address(p.To)
			pay := ufmt.Sprintf("%s$help&func=Settle&tabID=%d&to=%s&.send=%dugnot", realmPath, t.ID, to, p.Amount)
			got := ufmt.Sprintf("%s$help&func=RecordPayment&tabID=%d&from=%s&amount=%s", realmPath, t.ID, from, formatGNOT(p.Amount))
			b.WriteString(ufmt.Sprintf("- **%s → %s** %s GNOT: [pay in GNOT](%s) or [%s got it in cash](%s)\n",
				t.label(from), t.label(to), formatGNOT(p.Amount), pay, t.label(to), got))
		}
		b.WriteString("\n*Pay in GNOT* opens the call with everything filled in; gnoweb asks you to confirm adding the amount, then you sign with Adena or gnokey. ")
		b.WriteString("Only the person being paid can mark a cash payment.\n\n")
	}

	b.WriteString("## Log an expense\n\n")
	b.WriteString("<gno-form exec=\"AddExpense\">\n")
	b.WriteString(ufmt.Sprintf("  <gno-input name=\"tabID\" value=\"%d\" readonly=\"true\" description=\"Tab\" />\n", t.ID))
	b.WriteString("  <gno-input name=\"amount\" placeholder=\"Amount in GNOT, e.g. 48 or 12.5\" />\n")
	b.WriteString("  <gno-input name=\"memo\" placeholder=\"What it was for\" />\n")
	b.WriteString("  <gno-input name=\"between\" placeholder=\"Who shares it, by nickname or address. Empty: everyone\" />\n")
	b.WriteString("  <gno-input name=\"shares\" placeholder=\"Weights in the same order, e.g. 2,1,1. Empty: equal\" />\n")
	b.WriteString("</gno-form>\n\n")
	b.WriteString("The person who signs is recorded as the one who paid.\n\n")

	if len(t.expenses) > 0 {
		b.WriteString("## Expenses\n\n")
		for i := len(t.expenses) - 1; i >= 0; i-- {
			b.WriteString("- " + t.expenseLine(t.expenses[i]) + "\n")
		}
		b.WriteString("\n")
	}

	if len(t.payments) > 0 {
		b.WriteString("## Payments\n\n")
		for i := len(t.payments) - 1; i >= 0; i-- {
			p := t.payments[i]
			how := "through the realm"
			if !p.OnChain {
				how = "in cash, marked by " + t.label(p.To)
			}
			b.WriteString(ufmt.Sprintf("- %s paid %s **%s GNOT** %s, block %d\n",
				t.label(p.From), t.label(p.To), formatGNOT(p.Amount), how, p.Height))
		}
		b.WriteString("\n")
	}

	b.WriteString("## Members\n\n")
	for i, m := range t.members {
		name := m.nick
		if name == "" {
			name = "*no nickname*"
		}
		b.WriteString(ufmt.Sprintf("- %s, %s GNOT, [%s](/u/%s)\n", name, signed(bals[i].Net), short(m.addr), m.addr))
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

func renderNotFound(msg string) string {
	return "# Not found\n\n" + msg + " [See all tabs](" + realmPath + ")\n"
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
	return line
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
