#!/bin/bash
# Moves both packages to your own address namespace before deploying.
# Onyx and mainnet only accept packages under gno.land/{p,r}/<your g1 address>/.
# Usage: scripts/use-namespace.sh g1youraddress
set -e
NEW=$1
OLD=g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5
if [[ ! $NEW =~ ^g1[0-9a-z]{38}$ ]]; then
  echo "usage: $0 <g1 address>" >&2; exit 1
fi
cd "$(dirname "$0")/.."
for kind in p r; do
  if [ -d "gno.land/$kind/$OLD" ]; then git mv "gno.land/$kind/$OLD" "gno.land/$kind/$NEW"; fi
done
grep -rl "$OLD" --include='*.gno' --include='*.toml' --include='*.sh' --include='*.md' . | xargs sed -i "s/$OLD/$NEW/g"
echo "packages now live under gno.land/p/$NEW and gno.land/r/$NEW"
