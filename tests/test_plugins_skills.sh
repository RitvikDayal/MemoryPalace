ps_env() {
  . "$K/lib/common.sh"; . "$K/modules/40-plugins.sh"; . "$K/modules/50-skills.sh"
  MP_PROFILE=core
  stub claude 'case "$*" in
    "plugin list --json") echo "[{\"id\":\"superpowers@claude-plugins-official\",\"scope\":\"user\"}]" ;;
    "plugin marketplace list --json") echo "[{\"name\":\"claude-plugins-official\"}]" ;;
    *codex@openai-codex*) exit 1 ;;
  esac'
}

test_installed_plugin_not_reinstalled() {
  ps_env; mod_plugins > /dev/null 2>&1
  assert_not_contains "$MP_STUB_LOG" "plugin install superpowers"
  assert_not_contains "$MP_STUB_LOG" "marketplace add anthropics/claude-plugins-official"
  assert_contains "$MP_STUB_LOG" "claude plugin install ponytail@ponytail --scope user"
  assert_contains "$MP_STUB_LOG" "claude plugin marketplace add DietrichGebert/ponytail"
}

test_one_failing_plugin_does_not_stop_others() {
  ps_env
  bash "$K/install.sh" --only plugins --yes > "$SANDBOX/out" 2>&1; rc=$?
  assert_eq "$rc" 1 "exit code"
  assert_contains "$SANDBOX/out" "plugin codex@openai-codex"
  assert_contains "$MP_STUB_LOG" "plugin install ponytail@ponytail"
  assert_not_contains "$MP_STATE/ledger.tsv" "plugin	codex"
}

test_full_profile_includes_core_and_extras() {
  . "$K/lib/common.sh"
  out=$(mp_manifest "$K/manifest/full.txt")
  echo "$out" | grep -q "^plugin superpowers@" || fail "core missing"
  echo "$out" | grep -q "^marketplace understand-anything Lum1104/" || fail "extras missing"
  echo "$out" | grep -q "^skill pbakaus/impeccable \*" || fail "captured missing"
  [ "$(echo "$out" | grep -n '^marketplace understand' | cut -d: -f1)" -lt "$(echo "$out" | grep -n '^plugin understand' | cut -d: -f1)" ] || fail "marketplace after plugin"
}

test_skills_installed_once_and_own_skill_kept() {
  ps_env
  mkdir -p "$HOME/.claude/skills/pr-cycle"; echo mine > "$HOME/.claude/skills/pr-cycle/SKILL.md"
  mod_skills > /dev/null 2>&1
  assert_contains "$MP_STUB_LOG" "npx -y skills add isatimur/de-slop --skill de-slop -g -a claude-code -y"
  assert_eq "$(cat "$HOME/.claude/skills/pr-cycle/SKILL.md")" mine
  assert_file "$HOME/.claude/skills/handoff/SKILL.md"
  mkdir -p "$HOME/.agents" "$HOME/.claude/skills/de-slop" "$HOME/.claude/skills/humanizer"
  echo '{"skills":{"de-slop":{"source":"isatimur/de-slop"},"humanizer":{"source":"blader/humanizer"}}}' > "$HOME/.agents/.skill-lock.json"
  : > "$MP_STUB_LOG"; mod_skills > /dev/null 2>&1
  assert_not_contains "$MP_STUB_LOG" "skills add"
}

test_star_skill_checks_lock_by_source() {
  ps_env; MP_PROFILE=full
  mkdir -p "$HOME/.agents" "$HOME/.claude/skills/polish"; echo '{"skills":{"polish":{"source":"pbakaus/impeccable"}}}' > "$HOME/.agents/.skill-lock.json"
  mod_skills > /dev/null 2>&1
  assert_not_contains "$MP_STUB_LOG" "skills add pbakaus/impeccable"
  assert_contains "$MP_STUB_LOG" "skills add vercel-labs/skills --skill find-skills"
}

test_installer_commands_cannot_eat_the_manifest() {
  ps_env
  stub npx 'cat > /dev/null'
  stub claude 'case "$*" in *"list --json"*) echo "[]" ;; *) cat > /dev/null ;; esac'
  mod_plugins > /dev/null 2>&1; mod_skills > /dev/null 2>&1
  assert_contains "$MP_STUB_LOG" "plugin install codex@openai-codex"
  assert_contains "$MP_STUB_LOG" "skills add blader/humanizer"
  assert_file "$HOME/.claude/skills/handoff/SKILL.md"
}

test_skill_in_lock_but_not_in_target_dir_is_installed() {
  ps_env; export CLAUDE_CONFIG_DIR="$HOME/.claude-second"
  mkdir -p "$HOME/.agents" "$HOME/.claude/skills/de-slop"
  echo '{"skills":{"de-slop":{"source":"isatimur/de-slop"}}}' > "$HOME/.agents/.skill-lock.json"
  mod_skills > /dev/null 2>&1
  assert_contains "$MP_STUB_LOG" "skills add isatimur/de-slop"
}

test_rerun_does_not_warn_about_our_own_skills() {
  ps_env
  mod_skills > /dev/null 2>&1
  out=$(mod_skills 2>&1)
  echo "$out" | grep -q "kept yours" && fail "warned about skills we installed: $out"
  return 0
}
