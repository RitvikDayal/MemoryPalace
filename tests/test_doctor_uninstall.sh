du_install() {
  . "$K/lib/common.sh"
  for m in 20-shell 30-claude 60-statusline; do . "$K/modules/$m.sh"; done
  MP_OS=darwin MP_PKG=brew SHELL=/bin/zsh
  stub git 'mkdir -p "${@: -1}"'
  mkdir -p "$HOME/.nvm" "$HOME/.claude"; echo x > "$HOME/.nvm/nvm.sh"; touch "$HOME/.fzf.zsh"
  printf '# my zshrc\nalias ll="ls -l"\n' > "$HOME/.zshrc"
  cp "$HOME/.zshrc" "$SANDBOX/zshrc.orig"
  echo '{"theme":"dark"}' > "$HOME/.claude/settings.json"
  echo "# mine" > "$HOME/.claude/CLAUDE.md"
  { mod_shell; mod_claude; mod_statusline; } > /dev/null 2>&1
}

test_uninstall_restores_and_moves_aside() {
  du_install
  assert_contains "$HOME/.zshrc" "from MemoryPalace"
  bash "$K/uninstall.sh" --yes > "$SANDBOX/out" 2>&1 || { cat "$SANDBOX/out"; fail "uninstall failed"; }
  cmp -s "$HOME/.zshrc" "$SANDBOX/zshrc.orig" || fail ".zshrc not restored"
  assert_no_file "$HOME/.config/oh-my-posh/tokyonight_storm.omp.json"
  [ -n "$(find "$MP_STATE" -path '*removed-*' -name tokyonight_storm.omp.json)" ] || fail "theme not moved aside"
  assert_eq "$(jq -r 'has("statusLine")' "$HOME/.claude/settings.json")" false
  assert_eq "$(jq -r .theme "$HOME/.claude/settings.json")" dark
  assert_not_contains "$HOME/.claude/CLAUDE.md" "memory-palace"
  assert_contains "$HOME/.claude/CLAUDE.md" "# mine"
  assert_no_file "$MP_STATE/ledger.tsv"
}

test_uninstall_keeps_user_changed_statusline() {
  du_install
  jq '.statusLine.command = "mine.sh"' "$HOME/.claude/settings.json" > "$SANDBOX/s" && cat "$SANDBOX/s" > "$HOME/.claude/settings.json"
  bash "$K/uninstall.sh" --yes > /dev/null 2>&1
  assert_eq "$(jq -r .statusLine.command "$HOME/.claude/settings.json")" mine.sh
}

test_uninstall_dry_run_changes_nothing() {
  du_install
  bash "$K/uninstall.sh" --dry-run --yes > /dev/null 2>&1
  assert_contains "$HOME/.zshrc" "from MemoryPalace"
  assert_file "$MP_STATE/ledger.tsv"
}

doctor_ready() {
  . "$K/lib/common.sh"; . "$K/modules/30-claude.sh"; . "$K/modules/70-vault.sh"
  stub claude 'case "$*" in
    "plugin list --json") echo "[{\"id\":\"superpowers@claude-plugins-official\",\"scope\":\"user\",\"version\":\"7.0.2\"},{\"id\":\"ponytail@ponytail\",\"scope\":\"user\",\"version\":\"5.3.3\"},{\"id\":\"codex@openai-codex\",\"scope\":\"user\",\"version\":\"1.0.3\"}]" ;;
    --version) echo "2.1.0 (Claude Code)" ;;
  esac'
  stub curl 'out=""; while [ $# -gt 0 ]; do case "$1" in -o) out=$2; shift ;; esac; shift; done; [ -n "$out" ] && echo x > "$out"; exit 0'
  stub zsh
  for s in de-slop humanizer pr-cycle pr-review handoff; do mkdir -p "$HOME/.claude/skills/$s"; echo x > "$HOME/.claude/skills/$s/SKILL.md"; done
  MP_VAULT="$HOME/MemoryPalace" MP_NAME=T MP_ROLE="" MP_TZ=UTC
  { mod_claude; mod_vault; } > /dev/null 2>&1
  printf 'profile=core\nvault=%s\n' "$MP_VAULT" > "$MP_STATE/last-run"
}

test_doctor_passes_when_everything_present() {
  doctor_ready
  MP_OBSIDIAN_APP="$SANDBOX" bash "$K/doctor.sh" > "$SANDBOX/out" 2>&1 || { cat "$SANDBOX/out"; fail "doctor reported missing items"; }
  assert_contains "$SANDBOX/out" "PASS"
  assert_contains "$SANDBOX/out" "superpowers@claude-plugins-official"
}

test_doctor_fails_on_missing_plugin() {
  doctor_ready
  stub claude 'case "$*" in "plugin list --json") echo "[]" ;; --version) echo 2.1.0 ;; esac'
  MP_OBSIDIAN_APP="$SANDBOX" bash "$K/doctor.sh" > "$SANDBOX/out" 2>&1 && fail "doctor should fail"
  grep "MISSING" "$SANDBOX/out" | grep -q "ponytail@ponytail" || fail "missing plugin not named"
}

test_uninstall_keeps_failed_entries_for_retry() {
  du_install
  stub claude 'case "$*" in "plugin list --json") echo "[{\"id\":\"foo@bar\",\"scope\":\"user\"}]" ;; *uninstall*) exit 1 ;; esac'
  printf 'plugin\tfoo@bar\t\n' >> "$MP_STATE/ledger.tsv"
  bash "$K/uninstall.sh" --yes > "$SANDBOX/out" 2>&1 && fail "should report the failure"
  cmp -s "$HOME/.zshrc" "$SANDBOX/zshrc.orig" || fail "other entries not undone"
  assert_eq "$(cat "$MP_STATE/ledger.tsv")" "$(printf 'plugin\tfoo@bar\t')" "only the failed entry stays"
}

test_uninstall_plugin_already_gone_counts_as_done() {
  du_install
  stub claude 'case "$*" in "plugin list --json") echo "[]" ;; *uninstall*) exit 1 ;; esac'
  printf 'plugin\tfoo@bar\t\n' >> "$MP_STATE/ledger.tsv"
  bash "$K/uninstall.sh" --yes > /dev/null 2>&1 || fail "a plugin that is already gone is not a failure"
  assert_no_file "$MP_STATE/ledger.tsv"
}

test_bootstrap_dry_run_keeps_existing_source() {
  local MP_STATE="$HOME/.memory-palace"
  mkdir -p "$SANDBOX/fake/MemoryPalace-main/skills/memory-palace" "$SANDBOX/boot" "$MP_STATE/src"
  printf '#!/bin/bash\necho "fake installer: $*"\n' > "$SANDBOX/fake/MemoryPalace-main/skills/memory-palace/install.sh"
  cp "$K/../../install.sh" "$SANDBOX/boot/install.sh"
  echo mine > "$MP_STATE/src/marker"
  stub curl "tar -cz -C '$SANDBOX/fake' ."
  bash "$SANDBOX/boot/install.sh" --dry-run > "$SANDBOX/out" 2>&1 || { cat "$SANDBOX/out"; fail "bootstrap failed"; }
  assert_contains "$SANDBOX/out" "fake installer: --dry-run"
  assert_file "$MP_STATE/src/marker"
  bash "$SANDBOX/boot/install.sh" --yes > "$SANDBOX/out" 2>&1
  assert_contains "$SANDBOX/out" "fake installer: --yes"
  assert_no_file "$MP_STATE/src/marker"
  assert_file "$MP_STATE/src/skills/memory-palace/install.sh"
}

test_uninstall_keeps_plugin_when_list_fails() {
  du_install
  stub claude 'case "$*" in "plugin list --json") exit 1 ;; *uninstall*) exit 1 ;; esac'
  printf 'plugin\tfoo@bar\t\n' >> "$MP_STATE/ledger.tsv"
  bash "$K/uninstall.sh" --yes > /dev/null 2>&1 && fail "should report the failure"
  assert_contains "$MP_STATE/ledger.tsv" "foo@bar"
}
