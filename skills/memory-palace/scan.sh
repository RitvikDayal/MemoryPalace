#!/bin/bash
# Personal-data scan for this repo before anything is pushed. Exit 1 on any hit, 2 if anything could not be read.
# Always checks home-folder paths and common token shapes; with ~/.config/memory-palace/private-terms.txt it also
# checks your own names and words. --history also scans every commit, author and message, not just current files.
# A line that must keep a match (a test fixture) ends with: mp-scan: allow
# scan-allow.txt lists exact phrases the maintainer approved for publishing (their name, links, contact).
set -uo pipefail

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
terms="" hits="" raw="" err=""
trap 'rm -f "$terms" "$hits" "$raw" "$err"' EXIT
{ terms=$(mktemp) && hits=$(mktemp) && raw=$(mktemp) && err=$(mktemp); } || cannot "no temp space"
# grep -a and LC_ALL=C, here and below: one badly encoded character must not make a tool skip the line as binary.
if [ -s "$TERMS" ]; then
  [ -r "$TERMS" ] || cannot "$TERMS is not readable"
  LC_ALL=C grep -av '^[[:space:]]*#' "$TERMS" | LC_ALL=C sed '/^[[:space:]]*$/d' > "$terms"
else
  echo "note: no private terms file at $TERMS; checking paths and tokens only" >&2
fi

own() { if [ -n "$OWNER" ]; then grep -avF -e "$OWNER/" -e "+$OWNER@users.noreply.github.com" || true; else cat; fi; }
# Drop approved phrases from a hit, then keep it only if a private term is still left.
approved() {
  [ -s "$ALLOW" ] || { cat; return; }
  LC_ALL=C awk -v allow="$ALLOW" 'BEGIN { while ((getline l < allow) > 0) if (l !~ /^[[:space:]]*(#|$)/) a[++n] = tolower(l) }
    { low = tolower($0); out = $0
      for (i = 1; i <= n; i++) while ((p = index(low, a[i])) > 0) {
        out = substr(out, 1, p - 1) substr(out, p + length(a[i])); low = substr(low, 1, p - 1) substr(low, p + length(a[i])) }
      print out }' | grep -a -i -F -f "$terms" || true
}
filter() { grep -av 'mp-scan: allow' | grep -avE "$GENERIC" | own || true; }
# git grep exits 1 both for "no match" and for a file it could not open, so any complaint counts as a failure.
search_files() {
  git -C "$REPO" grep -I -n "$@" > "$raw" 2> "$err"
  if [ $? -gt 1 ] || [ -s "$err" ]; then cat "$err" >&2; cannot "git could not read every file in $REPO"; fi
}
search_files -E "$PATTERNS"
filter < "$raw" >> "$hits"
if [ -s "$terms" ]; then
  search_files -i -F -f "$terms"
  grep -av 'mp-scan: allow' "$raw" | own | approved >> "$hits"
fi

if [ "$HISTORY" = 1 ]; then
  [ "$(git -C "$REPO" rev-parse --is-shallow-repository)" = false ] ||
    cannot "this clone does not have the full history; run: git fetch --unshallow"
  git -C "$REPO" log --all -p --format='commit %H%n%an <%ae> | %cn <%ce>%n%B' > "$raw" || cannot "git could not read the full history"
  grep -anE "$PATTERNS" "$raw" | filter | LC_ALL=C sed 's/^/history:/' >> "$hits"
  [ -s "$terms" ] && grep -a -n -i -F -f "$terms" "$raw" | grep -av 'mp-scan: allow' | own | approved | LC_ALL=C sed 's/^/history:/' >> "$hits"
fi

count=$(grep -c . "$hits")
if [ "$count" -gt 0 ]; then
  echo "scan: $count possible personal-data hits:"
  LC_ALL=C sed 's/^/  /' "$hits" | head -50
  exit 1
fi
echo "scan: clean$([ "$HISTORY" = 1 ] && echo " (files and history)")"
