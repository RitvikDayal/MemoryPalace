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

# A scan that could not read everything must exit 2 and never print "clean".
assert_not_checked() {
  bash "$K/scan.sh" ${2:-} > "$SANDBOX/out" 2>&1; assert_eq $? 2 "$1: exit code"
  grep -q "scan: clean" "$SANDBOX/out" && fail "$1: reported clean"
  assert_contains "$SANDBOX/out" "could not check"
}

test_scan_fails_when_git_cannot_read_the_repo() {
  capture_env
  good=$MP_REPO; mkdir "$SANDBOX/plain"
  export MP_REPO="$SANDBOX/plain"; assert_not_checked "not a git repo"; assert_not_checked "not a git repo, history" --history
  export MP_REPO=$good; stub git 'exit 127'; assert_not_checked "git not working"
}

test_scan_never_falls_back_to_the_current_repo() {
  capture_env
  mkdir "$SANDBOX/kit"; cp "$K/scan.sh" "$K/scan-allow.txt" "$SANDBOX/kit/"; cd "$MP_REPO" || fail "no repo"; unset MP_REPO
  K="$SANDBOX/kit"; assert_not_checked "kit outside any repo"
}

test_scan_fails_on_incomplete_history() {
  capture_env
  ( cd "$MP_REPO" && echo two > a.md && git -c user.name=t -c user.email=t@t.invalid -c commit.gpgsign=false commit -qam two ) || fail "setup"
  full=$MP_REPO; git clone -q --depth 1 "file://$full" "$SANDBOX/shallow" || fail "clone"
  export MP_REPO="$SANDBOX/shallow"; assert_not_checked "shallow clone" --history
  bash "$K/scan.sh" > /dev/null 2>&1 || fail "files of a shallow clone can still be scanned"
  export MP_REPO=$full; blob=$(git -C "$full" rev-parse HEAD~1:a.md)
  rm -f "$full/.git/objects/$(echo "$blob" | cut -c1-2)/$(echo "$blob" | cut -c3-)"
  assert_not_checked "damaged history" --history
}

test_scan_fails_when_a_file_cannot_be_opened() {
  capture_env
  real=$(command -v git)
  # What git does for an unreadable file: complain, then exit 1 as if nothing matched.
  stub git "case \"\$*\" in *' grep '*) echo \"error: failed to stat 'a.md': Permission denied\" >&2; exit 1 ;; esac; exec '$real' \"\$@\""
  assert_not_checked "unreadable file"
}

test_scan_fails_without_temp_space() {
  capture_env
  stub mktemp 'exit 1'; assert_not_checked "no temp space"
}

test_scan_finds_terms_on_lines_that_are_not_utf8() {
  capture_env
  export LC_ALL; LC_ALL=$(locale -a 2>/dev/null | grep -iE '^(C|en_US)\.utf-?8$' | head -1)
  ( cd "$MP_REPO" && printf 'caf\351 acme-corp\n' > e.md && git add e.md )
  bash "$K/scan.sh" > /dev/null 2>&1 && fail "term missed in files"
  ( cd "$MP_REPO" && git -c user.name=t -c user.email=t@t.invalid -c commit.gpgsign=false commit -qm e && git rm -q e.md && git -c user.name=t -c user.email=t@t.invalid -c commit.gpgsign=false commit -qm f )
  bash "$K/scan.sh" --history > /dev/null 2>&1 && fail "term missed in history"
  printf 'caf\351 /home/someone/x\n' > "$MP_REPO/h.md"; git -C "$MP_REPO" add h.md  # mp-scan: allow
  bash "$K/scan.sh" > /dev/null 2>&1 && fail "home path missed on a line that is not UTF-8"
  git -C "$MP_REPO" rm -qf h.md
  # A badly encoded term may be matched or refused, never skipped.
  printf 'jos\351\n' > "$MP_PRIVATE_TERMS"; ( cd "$MP_REPO" && printf 'by jos\351\n' > g.md && git add g.md )
  bash "$K/scan.sh" > /dev/null 2>&1 && fail "badly encoded term skipped"
  return 0
}

test_scan_ignores_case_in_accented_terms() {
  capture_env
  export LC_ALL; LC_ALL=$(locale -a 2>/dev/null | grep -iE '^(C|en_US)\.utf-?8$' | head -1)
  printf 'jos\303\251\n' > "$MP_PRIVATE_TERMS"; ( cd "$MP_REPO" && printf 'JOS\303\211\n' > e.md && git add e.md )
  bash "$K/scan.sh" > /dev/null 2>&1 && fail "other case of an accented term missed"
  return 0
}

test_scan_works_when_your_locale_is_not_installed() {
  capture_env
  LC_ALL=xx_XX.UTF-8 bash "$K/scan.sh" > "$SANDBOX/out" 2>&1 || { cat "$SANDBOX/out"; fail "clean repo not reported clean"; }
}
