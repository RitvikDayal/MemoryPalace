fake_modules() {
  export MP_MODULES_DIR="$SANDBOX/modules"; mkdir -p "$MP_MODULES_DIR"
  local n i=10
  for n in prereqs shell claude plugins skills statusline vault; do
    printf 'mod_%s() { echo "ran %s $MP_PROFILE $MP_VAULT" >> "$MP_STUB_LOG"; }\n' "$n" "$n" > "$MP_MODULES_DIR/$i-$n.sh"
    i=$((i + 10))
  done
}

test_only_runs_named_module() {
  fake_modules
  bash "$K/install.sh" --only vault --dry-run > /dev/null
  assert_eq "$(grep -c '^ran ' "$MP_STUB_LOG")" 1 "modules run"
  assert_contains "$MP_STUB_LOG" "ran vault core $HOME/MemoryPalace"
}

test_optional_modules_skipped_by_default_under_yes() {
  fake_modules
  bash "$K/install.sh" --yes > /dev/null
  assert_not_contains "$MP_STUB_LOG" "ran shell"
  assert_not_contains "$MP_STUB_LOG" "ran statusline"
  for m in prereqs claude plugins skills vault; do assert_contains "$MP_STUB_LOG" "ran $m"; done
}

test_with_turns_on_optional_modules() {
  fake_modules
  bash "$K/install.sh" --yes --with shell,statusline --profile full --vault "$HOME/v" > /dev/null
  assert_contains "$MP_STUB_LOG" "ran shell full $HOME/v"
  assert_contains "$MP_STUB_LOG" "ran statusline"
}

test_skip_and_equals_form() {
  fake_modules
  bash "$K/install.sh" --yes --skip=plugins,skills --profile=full > /dev/null
  assert_not_contains "$MP_STUB_LOG" "ran plugins"
  assert_not_contains "$MP_STUB_LOG" "ran skills"
  assert_contains "$MP_STUB_LOG" "ran claude full"
}

test_bad_flags_exit_2() {
  fake_modules
  bash "$K/install.sh" --bogus > /dev/null 2>&1; assert_eq $? 2 "unknown flag"
  bash "$K/install.sh" --profile huge > /dev/null 2>&1; assert_eq $? 2 "bad profile"
  bash "$K/install.sh" --vault > /dev/null 2>&1; assert_eq $? 2 "missing value"
}

test_failed_module_reported_and_exit_1() {
  fake_modules
  echo 'mod_claude() { return 1; }' > "$MP_MODULES_DIR/30-claude.sh"
  out=$(bash "$K/install.sh" --yes 2>&1); rc=$?
  assert_eq "$rc" 1 "exit code"
  assert_contains "$MP_STUB_LOG" "ran vault"
  echo "$out" | grep -q "module claude" || fail "summary does not name the failed module"
}

test_root_installer_delegates_inside_repo() {
  fake_modules
  bash "$REPO/install.sh" --only claude > /dev/null
  assert_contains "$MP_STUB_LOG" "ran claude"
}
