#!/bin/bash
# The start banner: the midnight palace on a colour UTF-8 terminal, one plain line anywhere else.

test_banner_palace_mode_draws_the_palace() {
  . "$K/lib/common.sh"
  MP_BANNER=palace mp_banner > "$SANDBOX/b.out"
  assert_contains "$SANDBOX/b.out" "$(printf '\033[38;5;')"
  assert_contains "$SANDBOX/b.out" "M E M O R Y"
  assert_contains "$SANDBOX/b.out" "☾"
  assert_contains "$SANDBOX/b.out" "Infinite memory for your Claude Code."
  assert_contains "$SANDBOX/b.out" "by Ritvik Dayal"
  assert_not_contains "$SANDBOX/b.out" "{"
  grep -v '^$' "$SANDBOX/b.out" | tail -1 | grep -q "$(printf '\033')\[0m$" || fail "banner does not end with a colour reset"
}

test_banner_auto_is_plain_off_a_terminal() {
  . "$K/lib/common.sh"
  mp_banner > "$SANDBOX/b.out"
  assert_contains "$SANDBOX/b.out" "MemoryPalace - Infinite memory for your Claude Code."
  LC_ALL=C grep -q "$(printf '[^\t -~]')" "$SANDBOX/b.out" && fail "plain banner has non-ASCII or escape bytes"
  return 0
}

test_banner_off_prints_nothing() {
  . "$K/lib/common.sh"
  type mp_banner > /dev/null 2>&1 || fail "mp_banner is not defined"
  assert_eq "$(MP_BANNER=off mp_banner)" "" "MP_BANNER=off output"
}

test_banner_fits_80_columns() {
  . "$K/lib/common.sh"
  MP_BANNER=palace mp_banner | python3 -c '
import re, sys
for n, line in enumerate(sys.stdin.read().split("\n"), 1):
    w = len(re.sub(r"\x1b\[[0-9;]*m", "", line))
    if w > 80: sys.exit(f"line {n} is {w} columns")
if n < 15: sys.exit(f"only {n} lines")' || fail "palace is wider than 80 columns"
}

test_install_prints_banner_but_not_for_help() {
  fake_modules
  bash "$K/install.sh" --only vault --dry-run > "$SANDBOX/i.out" 2>&1
  assert_eq "$(grep -c 'Infinite memory for your Claude Code' "$SANDBOX/i.out")" 1 "banner lines in install output"
  bash "$K/install.sh" --help > "$SANDBOX/h.out" 2>&1
  assert_not_contains "$SANDBOX/h.out" "Infinite memory for your Claude Code"
}
