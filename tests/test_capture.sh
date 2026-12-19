capture_env() {
  export MP_MANIFEST_DIR="$SANDBOX/manifest"; cp -R "$K/manifest" "$MP_MANIFEST_DIR"
  export MP_PRIVATE_TERMS="$SANDBOX/terms.txt"; printf '# private\nacme-corp\njane doe\n' > "$MP_PRIVATE_TERMS"
  export MP_REPO="$SANDBOX/repo"; mkdir -p "$MP_REPO"
  ( cd "$MP_REPO" && git init -q && echo clean > a.md && git add a.md && git -c user.name=t -c user.email=t@t.invalid -c commit.gpgsign=false commit -qm init )
  mkdir -p "$HOME/.claude/plugins" "$HOME/.agents"
  cat > "$HOME/.claude/plugins/installed_plugins.json" <<'JSON'
{"version":2,"plugins":{
 "superpowers@claude-plugins-official":[{"scope":"user","version":"7.0.2"}],
 "coderabbit@claude-plugins-official":[{"scope":"user","version":"1.4.0"}],
 "serena@claude-plugins-official":[{"scope":"project","version":"1.0.0","projectPath":"/x"}],
 "secret@acme-tools":[{"scope":"user","version":"0.1.0"}],
 "tool@public-mkt":[{"scope":"user","version":"2.0.0"}]}}
JSON
  cat > "$HOME/.claude/plugins/known_marketplaces.json" <<'JSON'
{"claude-plugins-official":{"source":{"source":"github","repo":"anthropics/claude-plugins-official"}},
 "acme-tools":{"source":{"source":"github","repo":"acme-corp/tools"}},
 "public-mkt":{"source":{"source":"github","repo":"someone/public-mkt"}}}
JSON
  echo '{"skills":{"a":{"source":"pbakaus/impeccable"},"b":{"source":"pbakaus/impeccable"},"c":{"source":"pbakaus/impeccable"},"d":{"source":"pbakaus/impeccable"},"solo":{"source":"someone/solo"}}}' > "$HOME/.agents/.skill-lock.json"
  stub gh 'case "$*" in *acme-corp*) echo true ;; *) echo false ;; esac'
}

captured() { sed -n '/^# >>> captured/,/^# <<< captured/p' "$MP_MANIFEST_DIR/full.txt"; }

test_capture_keeps_public_user_scope_only() {
  capture_env
  bash "$K/capture.sh" > "$SANDBOX/out" 2>&1 || { cat "$SANDBOX/out"; fail "capture failed"; }
  block=$(captured)
  echo "$block" | grep -q "^plugin coderabbit@claude-plugins-official 1.4.0" || fail "coderabbit missing: $block"
  echo "$block" | grep -q "^marketplace public-mkt someone/public-mkt" || fail "public marketplace missing"
  echo "$block" | grep -q "^plugin tool@public-mkt 2.0.0" || fail "public plugin missing"
  echo "$block" | grep -q "^skill pbakaus/impeccable \*" || fail "collapsed skill missing"
  echo "$block" | grep -q "^skill someone/solo solo" || fail "single skill missing"
  echo "$block" | grep -qE "serena|secret|acme" && fail "private or project-scope entry captured: $block"
  echo "$block" | grep -q "superpowers" && fail "core entry duplicated"
  cmp -s "$MP_MANIFEST_DIR/extras.txt" "$K/manifest/extras.txt" || fail "extras changed"
  cmp -s "$MP_MANIFEST_DIR/core.txt" "$K/manifest/core.txt" || fail "core changed"
}

test_capture_requires_terms_file() {
  capture_env; export MP_PRIVATE_TERMS="$SANDBOX/none.txt"
  bash "$K/capture.sh" > /dev/null 2>&1; assert_eq $? 2 "exit code"
}

test_scan_finds_home_paths_and_terms() {
  capture_env
  bash "$K/scan.sh" > /dev/null 2>&1 || fail "clean repo flagged"
  ( cd "$MP_REPO" && echo "see /Users/someone/notes" > b.md && git add b.md )  # mp-scan: allow
  bash "$K/scan.sh" > "$SANDBOX/out" 2>&1 && fail "home path not found"
  assert_contains "$SANDBOX/out" "b.md"
  ( cd "$MP_REPO" && echo "Jane Doe wrote this" > b.md && git add b.md )
  bash "$K/scan.sh" > /dev/null 2>&1 && fail "private term not found"
  return 0
}

test_scan_history_finds_removed_line() {
  capture_env
  ( cd "$MP_REPO" && echo "acme-corp secret" > c.md && git add c.md && git -c user.name=t -c user.email=t@t.invalid -c commit.gpgsign=false commit -qm c \
    && echo fine > c.md && git -c user.name=t -c user.email=t@t.invalid -c commit.gpgsign=false commit -qam fix )
  bash "$K/scan.sh" > /dev/null 2>&1 || fail "working tree is clean now"
  bash "$K/scan.sh" --history > /dev/null 2>&1 && fail "history hit missed"
  return 0
}

test_scan_allow_strips_only_listed_phrases() {
  capture_env
  printf 'ada\nbabbage\n' > "$MP_PRIVATE_TERMS"
  export MP_SCAN_ALLOW="$SANDBOX/allow.txt"; printf '# approved\nAda Lovelace\n' > "$MP_SCAN_ALLOW"
  ( cd "$MP_REPO" && echo "Made by Ada Lovelace" > d.md && git add d.md )
  bash "$K/scan.sh" > "$SANDBOX/out" 2>&1 || { cat "$SANDBOX/out"; fail "approved phrase flagged"; }
  ( cd "$MP_REPO" && echo "Ada Lovelace and Babbage" > d.md && git add d.md )
  bash "$K/scan.sh" > /dev/null 2>&1 && fail "other term next to an approved phrase missed"
  ( cd "$MP_REPO" && echo "ada@example.com" > d.md && git add d.md )
  bash "$K/scan.sh" > /dev/null 2>&1 && fail "unapproved form of a term missed"
  return 0
}
