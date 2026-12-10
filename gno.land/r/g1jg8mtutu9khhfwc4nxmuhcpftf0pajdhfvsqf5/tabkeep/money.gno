package tabkeep

import (
	"errors"
	"strings"
)

const ugnotPerGNOT = 1_000_000

var errBadAmount = errors.New("write the amount in GNOT, like 48 or 12.5, with at most 6 decimals")

// parseGNOT reads "12.5" or "12,5" as GNOT and returns ugnot. It does integer
// parsing only; floats would round.
func parseGNOT(s string) (int64, error) {
	s = strings.TrimSpace(s)
	s = strings.TrimSuffix(strings.TrimSuffix(s, "GNOT"), "gnot")
	s = strings.TrimSpace(strings.ReplaceAll(s, ",", "."))
	if s == "" {
		return 0, errBadAmount
	}
	whole, frac := s, ""
	if i := strings.IndexByte(s, '.'); i >= 0 {
		whole, frac = s[:i], s[i+1:]
	}
	if whole == "" {
		whole = "0"
	}
	if len(whole) > 10 || len(frac) > 6 {
		return 0, errBadAmount
	}
	for len(frac) < 6 {
		frac += "0"
	}
	var n int64
	for _, r := range whole + frac {
		if r < '0' || r > '9' {
			return 0, errBadAmount
		}
		n = n*10 + int64(r-'0')
	}
	return n, nil
}

// formatGNOT shows ugnot as GNOT with at least two decimals and no trailing
// zeros beyond that: 42000000 -> "42.00", 1234567 -> "1.234567".
func formatGNOT(u int64) string {
	sign := ""
	if u < 0 {
		sign, u = "-", -u
	}
	whole, frac := u/ugnotPerGNOT, u%ugnotPerGNOT
	digits := []byte{'0', '0', '0', '0', '0', '0'}
	for i := 5; i >= 0; i-- {
		digits[i] = byte('0' + frac%10)
		frac /= 10
	}
	end := 6
	for end > 2 && digits[end-1] == '0' {
		end--
	}
	return sign + itoa(whole) + "." + string(digits[:end])
}

func itoa(n int64) string {
	if n == 0 {
		return "0"
	}
	var b []byte
	for n > 0 {
		b = append([]byte{byte('0' + n%10)}, b...)
		n /= 10
	}
	return string(b)
}
