#!/bin/bash
# Personal-data scan for this repo before anything is pushed. Exit 1 on any hit.
# Always checks home-folder paths and common token shapes; with ~/.config/memory-palace/private-terms.txt it also
# checks your own names and words. --history also scans every commit, author and message, not just current files.
# A line that must keep a match (a test fixture) ends with: mp-scan: allow
# scan-allow.txt lists exact phrases the maintainer approved for publishing (their name, links, contact).
set -uo pipefail

KIT=$(cd "$(dirname "$0")" && pwd)
REPO=${MP_REPO:-$(git -C "$KIT" rev-parse --show-toplevel)}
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
terms=$(mktemp)
if [ -s "$TERMS" ]; then
  grep -v '^[[:space:]]*#' "$TERMS" | sed '/^[[:space:]]*$/d' > "$terms"
else
  echo "note: no private terms file at $TERMS; checking paths and tokens only" >&2
fi

own() { if [ -n "$OWNER" ]; then grep -vF -e "$OWNER/" -e "+$OWNER@users.noreply.github.com" || true; else cat; fi; }
# Drop approved phrases from a hit, then keep it only if a private term is still left.
approved() {
  [ -s "$ALLOW" ] || { cat; return; }
  awk -v allow="$ALLOW" 'BEGIN { while ((getline l < allow) > 0) if (l !~ /^[[:space:]]*(#|$)/) a[++n] = tolower(l) }
    { low = tolower($0); out = $0
      for (i = 1; i <= n; i++) while ((p = index(low, a[i])) > 0) {
        out = substr(out, 1, p - 1) substr(out, p + length(a[i])); low = substr(low, 1, p - 1) substr(low, p + length(a[i])) }
      print out }' | grep -i -F -f "$terms" || true
}
filter() { grep -v 'mp-scan: allow' | grep -vE "$GENERIC" | own || true; }
hits=$(mktemp)
{
  git -C "$REPO" grep -I -n -E "$PATTERNS" | filter
  [ -s "$terms" ] && git -C "$REPO" grep -I -n -i -F -f "$terms" | grep -v 'mp-scan: allow' | own | approved
} >> "$hits" 2>/dev/null

if [ "$HISTORY" = 1 ]; then
  {
    git -C "$REPO" log --all -p --format='commit %H%n%an <%ae> | %cn <%ce>%n%B' | grep -nE "$PATTERNS" | filter | sed 's/^/history:/'
    [ -s "$terms" ] && git -C "$REPO" log --all -p --format='commit %H%n%an <%ae> | %cn <%ce>%n%B' | grep -n -i -F -f "$terms" | grep -v 'mp-scan: allow' | own | approved | sed 's/^/history:/'
  } >> "$hits" 2>/dev/null
fi

count=$(grep -c . "$hits")
if [ "$count" -gt 0 ]; then
  echo "scan: $count possible personal-data hits:"
  sed 's/^/  /' "$hits" | head -50
  rm -f "$terms" "$hits"
  exit 1
fi
rm -f "$terms" "$hits"
echo "scan: clean$([ "$HISTORY" = 1 ] && echo " (files and history)")"
