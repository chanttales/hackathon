#!/bin/bash
# Fills a local gnodev chain with two demo tabs.
# Needs gnokey keys named alice, bayu, citra and dimas in $GNOKEY_HOME (empty password),
# each funded, e.g. with: gnodev local -add-account <addr>=1000000000ugnot ...
set -e
HOME_DIR=${GNOKEY_HOME:-$HOME/.config/gno}
REMOTE=${REMOTE:-127.0.0.1:26657}
CHAIN=${CHAIN:-dev}
PKG=${PKG:-gno.land/r/g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5/tabkeep}

addr() { gnokey list -home "$HOME_DIR" | grep " $1 " | sed 's/.*addr: \([a-z0-9]*\).*/\1/'; }
call() {
  local who=$1 fn=$2; shift 2
  local args=()
  for a in "$@"; do
    if [[ $a == --send=* ]]; then args+=(-send "${a#--send=}"); else args+=(-args "$a"); fi
  done
  echo "" | gnokey maketx call -home "$HOME_DIR" -insecure-password-stdin \
    -pkgpath "$PKG" -func "$fn" "${args[@]}" \
    -gas-fee 1000000ugnot -gas-wanted 20000000 -broadcast -chainid "$CHAIN" -remote "$REMOTE" "$who" >/dev/null
  echo "ok  $who $fn $*"
}

A=$(addr alice) Y=$(addr bayu) C=$(addr citra) D=$(addr dimas)

call alice OpenTab "Lisbon offsite" "$Y,$C,$D"
call alice SetNickname 1 alice
call bayu SetNickname 1 bayu
call citra SetNickname 1 citra
call dimas SetNickname 1 dimas
call bayu AddExpense 1 120 "Apartment, two nights" "" ""
call alice AddExpense 1 60 "Dinner at Taberna" "alice,bayu,citra" ""
call citra AddExpense 1 48 "Train tickets to Sintra" "" ""
call dimas Settle 1 "$Y" --send=42000000ugnot

call bayu OpenTab "Flat 2B groceries" "$C"
call citra AddExpense 2 31.40 "Weekly shop" "" ""
call citra RecordPayment 2 "$Y" 15.70
