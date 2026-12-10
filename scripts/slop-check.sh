#!/bin/bash
# Fails if docs, realm code or scripts contain wording listed in docs/research/ai-slop.md.
# Usage: scripts/slop-check.sh [path ...]   (default: whole repo)
set -u
cd "$(dirname "$0")/.."
PATTERN='—|\bdelve|testament to|vital role|seamless|\bleverag|\brobust\b|cutting-edge|game.?changer|\belevate|\bunlock|worth noting|in today.s|\bfurthermore\b|\bmoreover\b|\bempower|\bstreamline|I hope this helps|Here is your|rich heritage|breathtaking'
paths=("$@")
[ ${#paths[@]} -eq 0 ] && paths=(.)
hits=$(grep -rniE "$PATTERN" --include='*.md' --include='*.gno' --include='*.sh' \
  --exclude-dir=.git --exclude-dir=research --exclude=slop-check.sh --exclude=SKILL.md "${paths[@]}")
if [ -n "$hits" ]; then
  echo "$hits"
  echo "slop-check: rewrite these lines with something specific (see docs/research/ai-slop.md)" >&2
  exit 1
fi
echo "slop-check: clean"
