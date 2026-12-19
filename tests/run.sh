#!/bin/bash
# Runs every tests/test_*.sh function named test_* in its own subshell and sandbox.
# Usage: bash tests/run.sh [name-filter]
cd "$(dirname "$0")/.." || exit 1
. tests/lib.sh
for f in tests/test_*.sh; do . "$f"; done
passed=0; failed=0; out=$(mktemp)
for t in $(declare -F | awk '{print $3}' | grep '^test_' | grep -- "${1:-}"); do
  ( sandbox; "$t" ) > "$out" 2>&1
  if [ $? -eq 0 ]; then passed=$((passed + 1)); else
    failed=$((failed + 1)); echo "--- $t"; sed 's/^/    /' "$out"
  fi
done
echo "$passed passed, $failed failed"
[ "$failed" -eq 0 ]
