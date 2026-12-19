load_common() { . "$K/lib/common.sh"; }

test_run_dry_run_changes_nothing() {
  load_common; MP_DRY_RUN=1
  out=$(mp_run touch "$HOME/x")
  assert_no_file "$HOME/x"
  assert_eq "$out" "[dry-run] touch $HOME/x"
}

test_install_file_twice_is_one_change() {
  load_common
  echo hello > "$SANDBOX/src"
  mp_install_file "$SANDBOX/src" "$HOME/dir/file"
  mp_install_file "$SANDBOX/src" "$HOME/dir/file"
  assert_eq "$(cat "$HOME/dir/file")" hello
  assert_eq "$(count_lines "$MP_STATE/ledger.tsv")" 1 "ledger lines"
  assert_no_file "$MP_STATE/backups"
}

test_install_file_backs_up_existing() {
  load_common
  echo original > "$HOME/f"; echo new > "$SANDBOX/src"
  mp_install_file "$SANDBOX/src" "$HOME/f"
  assert_eq "$(cat "$HOME/f")" new
  backup=$(find "$MP_STATE/backups" -type f)
  assert_eq "$(echo "$backup" | wc -l | tr -d ' ')" 1 "backup count"
  assert_eq "$(cat "$backup")" original
  assert_contains "$MP_STATE/ledger.tsv" "replaced	$HOME/f"
}

test_install_file_mode() {
  load_common
  echo s > "$SANDBOX/src"
  mp_install_file "$SANDBOX/src" "$HOME/secret" 600
  assert_eq "$(ls -l "$HOME/secret" | cut -c1-10)" "-rw-------"
}

test_confirm_without_tty_returns_default_fast() {
  load_common; MP_YES=0
  start=$(date +%s)
  mp_confirm "Install?" n < /dev/null && fail "default n returned yes"
  mp_confirm "Install?" y < /dev/null || fail "default y returned no"
  [ $(( $(date +%s) - start )) -le 1 ] || fail "confirm blocked"
}

test_confirm_yes_flag_uses_default() {
  load_common; MP_YES=1
  mp_confirm "Change shell?" n && fail "--yes must not turn on a default-no"
  mp_confirm "Install?" y || fail "--yes should accept default-yes"
}

test_manifest_expands_includes_and_drops_comments() {
  load_common
  mkdir -p "$SANDBOX/m"
  printf '# core\nplugin a@m\n\n  skill o/r *   # trailing\n' > "$SANDBOX/m/core.txt"
  printf 'include core.txt\nplugin b@m\n' > "$SANDBOX/m/full.txt"
  out=$(mp_manifest "$SANDBOX/m/full.txt")
  assert_eq "$out" "plugin a@m
skill o/r *
plugin b@m"
}

test_claude_dir_honours_env() {
  load_common
  assert_eq "$(mp_claude_dir)" "$HOME/.claude"
  CLAUDE_CONFIG_DIR="$HOME/other"
  assert_eq "$(mp_claude_dir)" "$HOME/other"
}

test_failures_are_collected() {
  load_common
  mp_failed "plugin x"; mp_failed "skill y"
  assert_eq "$(mp_failures)" "plugin x
skill y"
}

test_install_file_twice_without_cmp() {
  load_common
  stub cmp 'exit 127'   # minimal images (Fedora containers) have no diffutils
  echo hello > "$SANDBOX/src"
  mp_install_file "$SANDBOX/src" "$HOME/dir/file"
  mp_install_file "$SANDBOX/src" "$HOME/dir/file"
  assert_eq "$(count_lines "$MP_STATE/ledger.tsv")" 1 "ledger lines"
}

test_settings_key_already_ours_is_quiet() {
  load_common
  mp_settings_set_if_absent statusLine '{"type":"command","command":"x"}' > /dev/null 2>&1
  out=$(mp_settings_set_if_absent statusLine '{"type":"command","command":"x"}' 2>&1); rc=$?
  assert_eq "$rc" 0 "same value is not a conflict"
  echo "$out" | grep -q "warning" && fail "warned about our own value: $out"
  return 0
}

test_settings_invalid_json_fails_without_ledger() {
  load_common
  mkdir -p "$HOME/.claude"; echo '{ not json' > "$HOME/.claude/settings.json"
  mp_settings_set_if_absent statusLine '{"type":"command"}' > /dev/null 2>&1 && fail "should fail on invalid JSON"
  assert_eq "$(cat "$HOME/.claude/settings.json")" '{ not json' "file untouched"
  [ -f "$MP_STATE/ledger.tsv" ] && assert_not_contains "$MP_STATE/ledger.tsv" setkey
  return 0
}
