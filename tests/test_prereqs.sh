# Prereqs tests force Linux/apt or macOS/brew and hide real tools behind an empty PATH where needed.
prereq_env() {
  . "$K/lib/common.sh"; . "$K/modules/10-prereqs.sh"
}

only_stubs_path() {
  # PATH with stubs plus the minimal tools the module itself needs, and nothing it would install.
  mkdir -p "$SANDBOX/core"
  for t in bash sh cat grep sed awk uname mkdir cp mv chmod dirname basename date head tr cut env readlink id; do
    p=$(command -v "$t" 2>/dev/null) && ln -sf "$p" "$SANDBOX/core/$t"
  done
  export PATH="$SANDBOX/bin:$SANDBOX/core"
}

test_linux_apt_installs_missing_in_one_call() {
  prereq_env; only_stubs_path; MP_OS=linux MP_PKG=apt
  has_libatomic() { return 1; }
  mv "$SANDBOX/bin/claude" "$SANDBOX/claude.off"
  mod_prereqs > /dev/null 2>&1
  assert_eq "$(grep -c 'apt-get install' "$MP_STUB_LOG")" 1 "apt-get install calls"
  line=$(grep 'apt-get install' "$MP_STUB_LOG")
  for p in git jq zsh unzip libatomic1; do echo "$line" | grep -qw "$p" || fail "$p not installed: $line"; done
  assert_contains "$MP_STUB_LOG" "curl -fsSL https://claude.ai/install.sh"
}

test_nothing_installed_when_present() {
  prereq_env; MP_OS=linux MP_PKG=apt
  for t in git jq zsh unzip node claude fc-cache; do stub "$t" 'case "$1" in --version|-v) echo v20.1.0;; esac'; done
  stub curl
  DISPLAY="" WAYLAND_DISPLAY="" mod_prereqs > /dev/null 2>&1
  assert_not_contains "$MP_STUB_LOG" "apt-get install"
  assert_not_contains "$MP_STUB_LOG" "claude.ai/install.sh"
}

test_headless_linux_skips_obsidian() {
  prereq_env; MP_OS=linux MP_PKG=apt
  for t in git jq zsh unzip node claude fc-cache; do stub "$t" 'echo v20.1.0'; done
  out=$(DISPLAY="" WAYLAND_DISPLAY="" mod_prereqs 2>&1)
  echo "$out" | grep -qi "no display" || fail "no headless notice: $out"
  assert_not_contains "$MP_STUB_LOG" "obsidian-releases"
}

test_old_node_triggers_nvm() {
  prereq_env; MP_OS=linux MP_PKG=apt
  for t in git jq zsh unzip claude fc-cache; do stub "$t" 'echo v20.1.0'; done
  stub node 'echo v16.3.0'
  DISPLAY="" mod_prereqs > /dev/null 2>&1
  assert_contains "$MP_STUB_LOG" "nvm-sh/nvm"
}

test_mac_brew_installs_missing() {
  prereq_env; only_stubs_path; MP_OS=darwin MP_PKG=brew
  stub xcode-select 'echo /Library/Developer/CommandLineTools'
  MP_OBSIDIAN_APP="$SANDBOX/none.app" mod_prereqs > /dev/null 2>&1
  assert_contains "$MP_STUB_LOG" "brew install git"
  assert_contains "$MP_STUB_LOG" "brew install --cask obsidian"
}

test_dry_run_installs_nothing() {
  prereq_env; only_stubs_path; MP_OS=linux MP_PKG=apt; MP_DRY_RUN=1
  mv "$SANDBOX/bin/claude" "$SANDBOX/claude.off"
  out=$(mod_prereqs 2>&1)
  assert_not_contains "$MP_STUB_LOG" "apt-get install"
  echo "$out" | grep -q "\[dry-run\].*apt-get" || fail "dry run did not print the install: $out"
}
