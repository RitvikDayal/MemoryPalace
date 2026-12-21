#!/bin/bash
# Personal-data scan for this repo before anything is pushed. Exit 1 on any hit, 2 if anything could not be read.
# Always checks home-folder paths and common token shapes; with ~/.config/memory-palace/private-terms.txt it also
# checks your own names and words. --history also scans every commit, author and message, not just current files.
# A line that must keep a match (a test fixture) ends with: mp-scan: allow
# scan-allow.txt lists exact phrases the maintainer approved for publishing (their name, links, contact).
set -uo pipefail

# Work on bytes: in a UTF-8 locale some greps skip a whole line over one badly encoded character.
# Private terms are searched in your own locale as well, so that capital and small accented letters still match.
mine=${LC_ALL-}; export LC_ALL=C
in_my_locale() ( { if [ -n "$mine" ]; then LC_ALL=$mine; else unset LC_ALL; fi; } 2>/dev/null; "$@" )

KIT=$(cd "$(dirname "$0")" && pwd)
cannot() { echo "scan: could not check: $1" >&2; exit 2; }
# An empty REPO would make git scan whatever repo you happen to be in.
REPO=${MP_REPO:-$(git -C "$KIT" rev-parse --show-toplevel)} && [ -n "$REPO" ] || cannot "git found no repo it can read at $KIT"
TERMS=${MP_PRIVATE_TERMS:-$HOME/.config/memory-palace/private-terms.txt}
ALLOW=${MP_SCAN_ALLOW:-$KIT/scan-allow.txt}
HISTORY=0
case "${1:-}" in
  --history) HISTORY=1 ;;
  -h|--help) echo "Usage: scan.sh [--history]"; exit 0 ;;
  "") ;;
  *) echo "unknown option: $1" >&2; exit 2 ;;
esac

# Placeholder folder names that docs may show.
GENERIC='(/Users|/home)/(you|your-name|USER|runner|linuxbrew)/'
PATTERNS='(/Users|/home)/[A-Za-z0-9._-]+/|sk-ant-[A-Za-z0-9_-]{8,}|xox[abpr]-[A-Za-z0-9-]{8,}|gh[pousr]_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY'
# The repo's own GitHub owner appears in its install URLs and, as a no-reply address, in commit authors;
# read it from the remote rather than listing it here.
OWNER=$(git -C "$REPO" remote get-url origin 2>/dev/null | sed -nE 's#.*github\.com[:/]([^/]+)/.*#\1#p')
terms="" hits="" raw="" err="" kept=""
trap 'rm -f "$terms" "$hits" "$raw" "$err" "$kept"' EXIT
{ terms=$(mktemp) && hits=$(mktemp) && raw=$(mktemp) && err=$(mktemp) && kept=$(mktemp); } || cannot "no temp space"
if [ -s "$TERMS" ]; then
  [ -r "$TERMS" ] || cannot "$TERMS is not readable"
  grep -av '^[[:space:]]*#' "$TERMS" | sed '/^[[:space:]]*$/d' > "$terms"
else
  echo "note: no private terms file at $TERMS; checking paths and tokens only" >&2
fi

own() { if [ -n "$OWNER" ]; then grep -avF -e "$OWNER/" -e "+$OWNER@users.noreply.github.com" || true; else cat; fi; }
once() { awk '!seen[$0]++' "$@"; }
# term_lines [-n] FILE: the lines that hold a private term.
term_lines() { { grep -a -i -F -f "$terms" "$@"; in_my_locale grep -a -i -F -f "$terms" "$@"; } | once; }
# Drop approved phrases from a hit, then keep it only if a private term is still left.
approved() {
  [ -s "$ALLOW" ] || { cat; return; }
  awk -v allow="$ALLOW" 'BEGIN { while ((getline l < allow) > 0) if (l !~ /^[[:space:]]*(#|$)/) a[++n] = tolower(l) }
    { low = tolower($0); out = $0
      for (i = 1; i <= n; i++) while ((p = index(low, a[i])) > 0) {
        out = substr(out, 1, p - 1) substr(out, p + length(a[i])); low = substr(low, 1, p - 1) substr(low, p + length(a[i])) }
      print out }' > "$kept"
  term_lines "$kept"
}
filter() { grep -av 'mp-scan: allow' | grep -avE "$GENERIC" | own || true; }
# git grep exits 1 both for "no match" and for a file it could not open, so any complaint counts as a failure.
git_grep() { git -C "$REPO" grep -I -n "$@"; }
search_files() {
  "$@" >> "$raw" 2> "$err"
  if [ $? -gt 1 ] || [ -s "$err" ]; then cat "$err" >&2; cannot "git could not read every file in $REPO"; fi
}
search_files git_grep -E "$PATTERNS"
filter < "$raw" >> "$hits"
if [ -s "$terms" ]; then
  : > "$raw"
  search_files git_grep -i -F -f "$terms"
  search_files in_my_locale git_grep -i -F -f "$terms"
  once "$raw" | grep -av 'mp-scan: allow' | own | approved >> "$hits"
fi

if [ "$HISTORY" = 1 ]; then
  [ "$(git -C "$REPO" rev-parse --is-shallow-repository)" = false ] ||
    cannot "this clone does not have the full history; run: git fetch --unshallow"
  git -C "$REPO" log --all -p --format='commit %H%n%an <%ae> | %cn <%ce>%n%B' > "$raw" || cannot "git could not read the full history"
  grep -anE "$PATTERNS" "$raw" | filter | sed 's/^/history:/' >> "$hits"
  [ -s "$terms" ] && term_lines -n "$raw" | grep -av 'mp-scan: allow' | own | approved | sed 's/^/history:/' >> "$hits"
fi

count=$(grep -c . "$hits")
if [ "$count" -gt 0 ]; then
  echo "scan: $count possible personal-data hits:"
  sed 's/^/  /' "$hits" | head -50
  exit 1
fi
echo "scan: clean$([ "$HISTORY" = 1 ] && echo " (files and history)")"
