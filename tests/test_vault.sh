vault_env() {
  . "$K/lib/common.sh"; . "$K/modules/70-vault.sh"
  MP_VAULT="$HOME/My Palace" MP_NAME="Test User" MP_ROLE="Tester" MP_TZ="Europe/Berlin"
  stub curl 'out=""; url=""
    while [ $# -gt 0 ]; do case "$1" in -o) out=$2; shift ;; http*) url=$1 ;; esac; shift; done
    case "$url" in *calendar*styles.css) exit 22 ;; esac
    [ -n "$out" ] && echo "fixture $url" > "$out"; exit 0'
}

test_vault_created_with_plugins_and_commit() {
  vault_env; mod_vault > /dev/null 2>&1
  assert_file "$MP_VAULT/.claude/settings.json"
  assert_file "$MP_VAULT/.obsidian/plugins/dataview/data.json"
  for p in templater-obsidian dataview calendar obsidian-git; do assert_file "$MP_VAULT/.obsidian/plugins/$p/main.js"; done
  assert_no_file "$MP_VAULT/.obsidian/plugins/calendar/styles.css"
  assert_no_file "$MP_VAULT/dot-claude"
  assert_contains "$MP_VAULT/_context/about-me.md" "Europe/Berlin"
  grep -rq '{{' "$MP_VAULT" --include='*.md' && fail "placeholders left"
  assert_eq "$(git -C "$MP_VAULT" status --porcelain | wc -l | tr -d ' ')" 0 "clean tree"
  assert_eq "$(git -C "$MP_VAULT" log --oneline | wc -l | tr -d ' ')" 1 "one commit"
}

test_vault_name_with_special_characters() {
  vault_env; MP_NAME='A/B & "C" Zoë \1'
  mod_vault > /dev/null 2>&1
  assert_contains "$MP_VAULT/_context/about-me.md" 'A/B & "C" Zoë \1'
  assert_contains "$MP_VAULT/CLAUDE.md" 'A/B & "C" Zoë \1'
}

test_vault_empty_role_line_removed() {
  vault_env; MP_ROLE=""
  mod_vault > /dev/null 2>&1
  assert_not_contains "$MP_VAULT/_context/about-me.md" "Role"
}

test_vault_refuses_non_empty_folder() {
  vault_env; mkdir -p "$MP_VAULT"; echo keep > "$MP_VAULT/notes.md"
  mod_vault > /dev/null 2>&1 && fail "should refuse"
  assert_no_file "$MP_VAULT/CLAUDE.md"
  assert_eq "$(cat "$MP_VAULT/notes.md")" keep
}

test_vault_rerun_skips_and_fills_missing_plugins() {
  vault_env; mod_vault > /dev/null 2>&1
  mv "$MP_VAULT/.obsidian/plugins/dataview/main.js" "$SANDBOX/main.js.off"
  echo "edited" >> "$MP_VAULT/CLAUDE.md"
  out=$(mod_vault 2>&1) || fail "re-run failed: $out"
  assert_contains "$MP_VAULT/CLAUDE.md" "edited"
  assert_file "$MP_VAULT/.obsidian/plugins/dataview/main.js"
  echo "$out" | grep -q "already exists" || fail "no skip notice"
}

test_vault_commit_failure_is_a_warning() {
  vault_env
  real=$(PATH="$ORIG_PATH" command -v git)
  stub git "case \"\$*\" in *commit*) exit 1 ;; *) exec \"$real\" \"\$@\" ;; esac"
  out=$(mod_vault 2>&1) || fail "commit failure should not fail the module"
  echo "$out" | grep -qi "commit" || fail "no warning about the commit"
  assert_file "$MP_VAULT/CLAUDE.md"
}

test_vault_rerun_repairs_missing_manifest() {
  vault_env; mod_vault > /dev/null 2>&1
  mv "$MP_VAULT/.obsidian/plugins/calendar/manifest.json" "$SANDBOX/manifest.off"
  mod_vault > /dev/null 2>&1
  assert_file "$MP_VAULT/.obsidian/plugins/calendar/manifest.json"
}
