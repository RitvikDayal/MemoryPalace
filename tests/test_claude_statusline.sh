cs_env() { . "$K/lib/common.sh"; . "$K/modules/30-claude.sh"; . "$K/modules/60-statusline.sh"; }

test_claude_md_block_added_once() {
  cs_env
  mkdir -p "$HOME/.claude"; echo "# my rules" > "$HOME/.claude/CLAUDE.md"
  mod_claude > /dev/null; mod_claude > /dev/null
  assert_eq "$(grep -c '<!-- memory-palace -->' "$HOME/.claude/CLAUDE.md")" 1 "marker count"
  assert_contains "$HOME/.claude/CLAUDE.md" "# my rules"
  assert_contains "$HOME/.claude/CLAUDE.md" "outrank any plugin"
}

test_statusline_added_and_other_keys_kept() {
  cs_env
  mkdir -p "$HOME/.claude"; echo '{"theme":"dark","model":"opus"}' > "$HOME/.claude/settings.json"
  mod_statusline > /dev/null 2>&1
  assert_eq "$(jq -r .theme "$HOME/.claude/settings.json")" dark
  assert_eq "$(jq -r .statusLine.type "$HOME/.claude/settings.json")" command
  assert_file "$HOME/.claude/statusline-command.sh"
  assert_contains "$MP_STATE/ledger.tsv" "setkey"
}

test_existing_statusline_untouched() {
  cs_env
  mkdir -p "$HOME/.claude"; echo '{"statusLine":{"type":"command","command":"mine.sh"}}' > "$HOME/.claude/settings.json"
  out=$(mod_statusline 2>&1); rc=$?
  assert_eq "$rc" 0 "skipping is not a failure"
  assert_eq "$(jq -r .statusLine.command "$HOME/.claude/settings.json")" mine.sh
  echo "$out" | grep -q "already set" || fail "no notice: $out"
}

test_config_dir_env_honoured() {
  cs_env; export CLAUDE_CONFIG_DIR="$HOME/.claude-personal"
  mod_claude > /dev/null; mod_statusline > /dev/null 2>&1
  assert_file "$HOME/.claude-personal/CLAUDE.md"
  assert_file "$HOME/.claude-personal/statusline-command.sh"
  jq -r .statusLine.command "$HOME/.claude-personal/settings.json" | grep -q ".claude-personal/statusline-command.sh" || fail "command path"
  assert_no_file "$HOME/.claude/settings.json"
}

test_settings_created_when_missing_and_dry_run_noop() {
  cs_env; MP_DRY_RUN=1
  mod_statusline > /dev/null 2>&1
  assert_no_file "$HOME/.claude/settings.json"
  MP_DRY_RUN=0; mod_statusline > /dev/null 2>&1
  assert_eq "$(jq -r 'keys|join(",")' "$HOME/.claude/settings.json")" statusLine
}

test_statusline_script_renders() {
  printf '%s' '{"model":{"display_name":"Opus"},"context_window":{"context_window_size":200000,"current_usage":{"input_tokens":1000,"cache_creation_input_tokens":0,"cache_read_input_tokens":50000}}}' \
    | bash "$K/power-user-guide/statusline/statusline-command.sh" > "$SANDBOX/out" 2>&1
  assert_contains "$SANDBOX/out" "Opus"
  assert_not_contains "$K/power-user-guide/statusline/statusline-command.sh" 'HOME/.claude/'
}
