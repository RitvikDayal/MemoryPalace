# Terminal: zsh with Oh My Zsh and two plugins, the oh-my-posh prompt, FiraCode Nerd Font, fzf, pyenv, nvm, and the zshrc.

shell_packages_mac() {
  local missing="" t
  mp_has brew || { mp_warn "Homebrew is needed for the terminal part: run the full installer once, or install it from https://brew.sh"; return 1; }
  for t in oh-my-posh fzf pyenv; do mp_has "$t" || missing="$missing $t"; done
  brew list --versions pyenv-virtualenv >/dev/null 2>&1 || missing="$missing pyenv-virtualenv"
  # shellcheck disable=SC2086
  [ -n "$missing" ] && { mp_run brew install $missing || return 1; }
  brew list --cask font-fira-code-nerd-font >/dev/null 2>&1 || mp_run brew install --cask font-fira-code-nerd-font || return 1
  [ -f "$HOME/.fzf.zsh" ] || mp_run "$(brew --prefix)/opt/fzf/install" --key-bindings --completion --no-update-rc --no-bash --no-fish
}

shell_packages_linux() {
  local fonts="$HOME/.local/share/fonts/FiraCode"
  if ! mp_has fzf; then
    case "$(mp_pkg)" in
      apt) as_root apt-get install -y fzf ;;
      dnf) as_root dnf install -y fzf ;;
    esac || return 1
  fi
  if ! mp_has oh-my-posh && [ ! -x "$HOME/.local/bin/oh-my-posh" ]; then
    mp_run mkdir -p "$HOME/.local/bin"
    mp_run bash -c 'curl -fsSL https://ohmyposh.dev/install.sh | bash -s -- -d "$HOME/.local/bin"' || return 1
    mp_ledger created "$HOME/.local/bin/oh-my-posh"
  fi
  if [ ! -d "$HOME/.pyenv" ]; then
    mp_run bash -c 'curl -fsSL https://pyenv.run | bash' || return 1
    mp_ledger created "$HOME/.pyenv"
  fi
  if [ ! -d "$fonts" ]; then
    mp_run mkdir -p "$fonts"
    mp_run bash -c "curl -fsSL -o /tmp/FiraCode.zip https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FiraCode.zip && unzip -oq /tmp/FiraCode.zip -d '$fonts'" || return 1
    mp_ledger created "$fonts"
    mp_run fc-cache -f >/dev/null
  fi
}

as_root() { if [ "$(id -u)" = 0 ]; then mp_run "$@"; else mp_run sudo "$@"; fi; }

mod_shell() {
  local src="$MP_KIT/shell-setup" custom p zsh_path
  if [ "$(mp_os)" = darwin ]; then shell_packages_mac || return 1; else shell_packages_linux || return 1; fi
  mp_install_nvm || return 1

  # The zshrc goes in before Oh My Zsh so its installer keeps ours instead of writing its template.
  mp_install_file "$src/zshrc" "$HOME/.zshrc"
  [ -e "$HOME/.zshrc.local" ] || mp_install_file "$src/zshrc.local.example" "$HOME/.zshrc.local" 600
  mp_install_file "$src/oh-my-posh/tokyonight_storm.omp.json" "$HOME/.config/oh-my-posh/tokyonight_storm.omp.json"
  mp_run mkdir -p "$HOME/.cache/zsh"

  if [ ! -d "$HOME/.oh-my-zsh" ]; then
    mp_run env RUNZSH=no CHSH=no KEEP_ZSHRC=yes bash -c 'sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"' || return 1
    mp_ledger created "$HOME/.oh-my-zsh"
  fi
  custom="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins"
  for p in zsh-autosuggestions zsh-syntax-highlighting; do
    [ -d "$custom/$p" ] && continue
    mp_run git clone -q --depth 1 "https://github.com/zsh-users/$p" "$custom/$p" || return 1
    mp_ledger created "$custom/$p"
  done

  zsh_path=$(command -v zsh || true)
  case "${SHELL:-}" in
    */zsh) ;;
    *)
      if [ "$MP_YES" = 0 ] && [ -n "$zsh_path" ] && mp_confirm "Make zsh your login shell (chsh -s $zsh_path)?" n; then
        # chsh asks for the user's password, so it gets the terminal instead of going through mp_run.
        if [ "$MP_DRY_RUN" = 1 ]; then mp_run chsh -s "$zsh_path"; else chsh -s "$zsh_path" < /dev/tty; fi
      else
        mp_info "to make zsh your login shell later: chsh -s ${zsh_path:-\$(command -v zsh)}"
      fi ;;
  esac
  mp_info "terminal ready: set your terminal font to 'FiraCode Nerd Font Mono' and open a new tab"
}
