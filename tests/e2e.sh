#!/bin/bash
# End-to-end run on a real machine or container: install, health check, re-run, uninstall.
# Usage: bash tests/e2e.sh [extra install.sh flags]. CI runs it on Ubuntu, Fedora and macOS.
set -uo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
KIT="$REPO/skills/memory-palace"
VAULT="$HOME/MemoryPalace"
step() { printf '\n=== %s\n' "$*"; }
die() { echo "E2E FAIL: $*" >&2; exit 1; }

step "install"
bash "$REPO/install.sh" --profile core --vault "$VAULT" --name "E2E Tester" --role "Tester" --timezone UTC \
  --with shell,statusline --yes "$@" || die "install exited $?"
export PATH="$HOME/.local/bin:$PATH"
[ -s "$HOME/.nvm/nvm.sh" ] && . "$HOME/.nvm/nvm.sh"

step "doctor"
bash "$KIT/doctor.sh" || die "doctor reported missing items"

step "re-run changes nothing"
before=$(wc -l < "$HOME/.memory-palace/ledger.tsv")
bash "$REPO/install.sh" --profile core --vault "$VAULT" --name "E2E Tester" --timezone UTC --with shell,statusline --yes "$@" > "$HOME/rerun.log" 2>&1 \
  || { cat "$HOME/rerun.log"; die "re-run exited non-zero"; }
after=$(wc -l < "$HOME/.memory-palace/ledger.tsv")
if [ "$before" != "$after" ]; then
  tail -n +"$((before + 1))" "$HOME/.memory-palace/ledger.tsv"; tail -40 "$HOME/rerun.log"
  die "re-run added $((after - before)) ledger lines"
fi

step "vault"
[ -f "$VAULT/_context/about-me.md" ] && grep -q "E2E Tester" "$VAULT/_context/about-me.md" || die "vault not personalised"
for p in templater-obsidian dataview calendar obsidian-git; do
  [ -s "$VAULT/.obsidian/plugins/$p/main.js" ] || die "Obsidian plugin $p missing"
done
grep -q scaffold <<< "$(git -C "$VAULT" log --oneline)" || die "no initial vault commit"

step "shell"
grep -q shell-ok <<< "$(zsh -i -c 'echo shell-ok' 2>&1)" || die "zsh did not start with the new zshrc"

step "uninstall"
bash "$KIT/uninstall.sh" --yes || die "uninstall exited $?"
grep -q "from MemoryPalace" "$HOME/.zshrc" 2>/dev/null && die ".zshrc still ours after uninstall"
grep -q '"ponytail@ponytail"' <<< "$(claude plugin list --json 2>/dev/null)" && die "plugin still installed"
[ -d "$VAULT" ] || die "uninstall touched the vault"
echo; echo "E2E PASS"
