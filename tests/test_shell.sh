shell_env() {
  . "$K/lib/common.sh"; . "$K/modules/20-shell.sh"
  MP_OS=darwin MP_PKG=brew SHELL=/bin/bash
  stub git 'mkdir -p "${@: -1}"'
  mkdir -p "$HOME/.nvm"; echo x > "$HOME/.nvm/nvm.sh"
  touch "$HOME/.fzf.zsh"
}

test_shell_backs_up_existing_zshrc_once() {
  shell_env
  echo "# my old zshrc" > "$HOME/.zshrc"
  mod_shell > /dev/null 2>&1
  mod_shell > /dev/null 2>&1
  assert_contains "$HOME/.zshrc" "from MemoryPalace"
  backups=$(find "$MP_STATE/backups" -type f -name .zshrc | wc -l | tr -d ' ')
  assert_eq "$backups" 1 "zshrc backups"
  assert_eq "$(cat "$(find "$MP_STATE/backups" -name .zshrc)")" "# my old zshrc"
}

test_shell_local_file_private_and_kept() {
  shell_env
  mod_shell > /dev/null 2>&1
  assert_eq "$(ls -l "$HOME/.zshrc.local" | cut -c1-10)" "-rw-------"
  echo "export MINE=1" >> "$HOME/.zshrc.local"
  mod_shell > /dev/null 2>&1
  assert_contains "$HOME/.zshrc.local" "export MINE=1"
}

test_shell_never_chsh_under_yes() {
  shell_env; MP_YES=1
  out=$(mod_shell 2>&1)
  assert_not_contains "$MP_STUB_LOG" "chsh"
  echo "$out" | grep -q "chsh -s" || fail "no hint about chsh"
}

test_shell_installs_theme_and_plugins() {
  shell_env
  mod_shell > /dev/null 2>&1
  assert_file "$HOME/.config/oh-my-posh/tokyonight_storm.omp.json"
  assert_file "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions"
  assert_contains "$MP_STUB_LOG" "git clone -q --depth 1 https://github.com/zsh-users/zsh-syntax-highlighting"
}

test_shell_linux_uses_user_dirs() {
  shell_env; MP_OS=linux MP_PKG=apt
  stub fzf; stub unzip
  export PATH="$SANDBOX/bin:/usr/bin:/bin"
  mod_shell > /dev/null 2>&1 || true
  assert_contains "$MP_STUB_LOG" "ohmyposh.dev/install.sh"
  assert_contains "$MP_STUB_LOG" "nerd-fonts/releases/latest/download/FiraCode.zip"
  assert_not_contains "$MP_STUB_LOG" "brew "
}

test_zshrc_has_no_platform_paths() {
  assert_not_contains "$K/shell-setup/zshrc" "/opt/homebrew"
  zsh -n "$K/shell-setup/zshrc" || fail "zshrc syntax"
}
