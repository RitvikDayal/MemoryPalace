#!/bin/bash
# MemoryPalace health check. Read-only. One row per piece: PASS, MISSING, YOU (a step only you can do) or SKIP (optional, not installed).
# Exit code is 0 when nothing is MISSING.
set -uo pipefail

KIT=$(cd "$(dirname "$0")" && pwd)
export MP_KIT="$KIT"
. "$KIT/lib/common.sh"
. "$KIT/modules/50-skills.sh"

PROFILE="" VAULT=""
if [ -f "$MP_STATE/last-run" ]; then
  PROFILE=$(sed -n 's/^profile=//p' "$MP_STATE/last-run")
  VAULT=$(sed -n 's/^vault=//p' "$MP_STATE/last-run")
fi
while [ $# -gt 0 ]; do
  case "$1" in
    --profile) PROFILE=$2; shift ;;
    --vault) VAULT=$2; shift ;;
    -h|--help) echo "Usage: doctor.sh [--profile core|full] [--vault PATH]"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done
PROFILE=${PROFILE:-core}
VAULT=${VAULT:-$HOME/MemoryPalace}

missing=0
YOU_STEPS=""
row() {
  printf '  %-8s %s\n' "$1" "$2"
  case "$1" in
    MISSING) missing=$((missing + 1)) ;;
    YOU) YOU_STEPS="$YOU_STEPS
  - $3" ;;
  esac
}
check() { if eval "$2" >/dev/null 2>&1; then row PASS "$1"; else row MISSING "$1"; fi; }

mp_step "Prerequisites"
for t in git curl jq zsh; do check "$t" "mp_has $t"; done
if mp_has node && [ "$(node --version | sed 's/^v//; s/\..*//')" -ge 18 ] 2>/dev/null; then row PASS "node $(node --version)"; else row MISSING "node 18 or newer"; fi
has_display=1
[ "$(mp_os)" = linux ] && [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ] && has_display=0
if [ "$(mp_os)" = darwin ]; then
  check "Obsidian app" "[ -d '${MP_OBSIDIAN_APP:-/Applications/Obsidian.app}' ]"
elif [ -e "$HOME/.local/bin/obsidian.AppImage" ] || mp_has obsidian; then row PASS "Obsidian app"
elif [ "$has_display" = 0 ]; then row YOU "Obsidian app (no display on this machine)" "install Obsidian on a machine with a screen and open the vault there"
else row MISSING "Obsidian app"
fi

mp_step "Claude Code ($(mp_claude_dir))"
if mp_has claude; then
  row PASS "claude $(claude --version 2>/dev/null | head -1)"
  signed_in=1
  if [ "$(mp_os)" = darwin ]; then security find-generic-password -s "Claude Code-credentials" >/dev/null 2>&1 || signed_in=0
  else [ -s "$(mp_claude_dir)/.credentials.json" ] || signed_in=0
  fi
  [ -n "${CLAUDE_CODE_OAUTH_TOKEN:-}${ANTHROPIC_API_KEY:-}" ] && signed_in=1
  if [ "$signed_in" = 1 ]; then row PASS "signed in"; else row YOU "signed in" "run claude and sign in"; fi
  installed=$(claude plugin list --json 2>/dev/null | jq -r '.[] | select(.scope == "user") | "\(.id) \(.version // "")"' 2>/dev/null || true)
else
  row MISSING "claude (Claude Code)"
  installed=""
fi
check "precedence line in CLAUDE.md" "grep -qF '<!-- memory-palace -->' '$(mp_claude_dir)/CLAUDE.md'"

mp_step "Plugins and skills (profile: $PROFILE)"
while read -r kind a b rest; do
  case "$kind" in
    plugin)
      have=$(printf '%s\n' "$installed" | awk -v id="$a" '$1 == id { print $2; exit }')
      if printf '%s\n' "$installed" | awk -v id="$a" '$1 == id { f = 1 } END { exit !f }'; then
        if [ -n "$b" ] && [ -n "$have" ] && [ "$have" != "$b" ]; then row PASS "$a $have (maintainer runs $b)"; else row PASS "$a${have:+ $have}"; fi
      else row MISSING "$a"; fi ;;
    skill) if skill_installed "$a" "$b"; then row PASS "skill $b ($a)"; else row MISSING "skill $b ($a)"; fi ;;
    ownskill) check "skill $a" "[ -f '$(mp_claude_dir)/skills/$a/SKILL.md' ]" ;;
  esac
done <<MANIFEST
$(mp_manifest "$KIT/manifest/$PROFILE.txt")
MANIFEST

mp_step "Status line (optional)"
script="$(mp_claude_dir)/statusline-command.sh"
if [ -f "$script" ]; then
  sample='{"model":{"display_name":"Opus"},"context_window":{"context_window_size":200000,"current_usage":{"input_tokens":1}}}'
  check "status line script runs" "printf '%s' '$sample' | bash '$script' | grep -q Opus"
  check "status line enabled in settings.json" "jq -e '.statusLine.command | test(\"statusline-command.sh\")' '$(mp_claude_dir)/settings.json'"
else
  row SKIP "status line not installed (add it with: install.sh --only statusline)"
fi

mp_step "Terminal (optional)"
if grep -q "from MemoryPalace" "$HOME/.zshrc" 2>/dev/null; then
  check "Oh My Zsh" "[ -d '$HOME/.oh-my-zsh' ]"
  for p in zsh-autosuggestions zsh-syntax-highlighting; do check "$p" "[ -d '${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/$p' ]"; done
  check "oh-my-posh" "mp_has oh-my-posh || [ -x '$HOME/.local/bin/oh-my-posh' ]"
  check "prompt theme" "[ -f '$HOME/.config/oh-my-posh/tokyonight_storm.omp.json' ]"
  if [ "$(mp_os)" = darwin ]; then check "FiraCode Nerd Font" "brew list --cask font-fira-code-nerd-font"
  else check "FiraCode Nerd Font" "[ -d '$HOME/.local/share/fonts/FiraCode' ]"; fi
  case "${SHELL:-}" in */zsh) row PASS "zsh is the login shell" ;; *) row YOU "zsh is not the login shell" "make zsh your login shell: chsh -s \$(command -v zsh)" ;; esac
  YOU_STEPS="$YOU_STEPS
  - set your terminal font to FiraCode Nerd Font Mono"
else
  row SKIP "terminal not installed (add it with: install.sh --only shell)"
fi

mp_step "Vault ($VAULT)"
if [ -e "$VAULT/.memory-palace" ]; then
  row PASS "vault folder"
  check "Claude settings in the vault" "[ -f '$VAULT/.claude/settings.json' ]"
  for p in templater-obsidian dataview calendar obsidian-git; do check "Obsidian plugin $p" "[ -f '$VAULT/.obsidian/plugins/$p/main.js' ]"; done
  check "git history" "git -C '$VAULT' rev-parse HEAD"
  YOU_STEPS="$YOU_STEPS
  - open the vault in Obsidian and choose Trust author and enable plugins"
else
  row MISSING "vault folder (create it with: install.sh --only vault)"
fi

echo
echo "Steps only you can do:${YOU_STEPS}
  - connect the claude.ai connectors you use (issue tracker, calendar, Slack) in Claude's settings"
echo
if [ "$missing" -eq 0 ]; then echo "Nothing missing."; else echo "$missing missing. Re-run the installer to fill them in; finished parts are skipped."; fi
[ "$missing" -eq 0 ]
