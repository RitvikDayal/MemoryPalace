# Prerequisites: git, curl, jq, zsh, Node 18+, the Obsidian app and Claude Code.

as_root() { if [ "$(id -u)" = 0 ]; then mp_run "$@"; else mp_run sudo "$@"; fi; }

node_major() { node --version 2>/dev/null | sed 's/^v//; s/\..*//'; }

pkg_install() {
  case "$(mp_pkg)" in
    brew) mp_run brew install "$@" ;;
    apt) as_root apt-get update -qq && as_root apt-get install -y "$@" ;;
    dnf) as_root dnf install -y "$@" ;;
  esac
}

# nvm's prebuilt Node links libatomic, which minimal Linux images (Docker, cloud servers) leave out.
has_libatomic() { [ -n "$(ls /usr/lib*/libatomic.so.1 /usr/lib/*/libatomic.so.1 /lib*/libatomic.so.1 /lib/*/libatomic.so.1 2>/dev/null)" ]; }

install_node_with_nvm() {
  export NVM_DIR="$HOME/.nvm"
  mp_install_nvm || return 1
  [ "$MP_DRY_RUN" = 1 ] && return 0
  [ -s "$NVM_DIR/nvm.sh" ] || return 0
  . "$NVM_DIR/nvm.sh"
  nvm install --lts >/dev/null && nvm alias default 'lts/*' >/dev/null
}

install_obsidian_linux() {
  local dest="$HOME/.local/bin/obsidian.AppImage" arch url
  if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
    mp_info "no display found: skipping the Obsidian app (the vault is still created)"
    return 0
  fi
  if [ -e "$dest" ] || mp_has obsidian; then return 0; fi
  arch=$(uname -m)
  url=$(curl -fsSL https://api.github.com/repos/obsidianmd/obsidian-releases/releases/latest \
    | jq -r --arg arm "$([ "$arch" = aarch64 ] && echo 1)" \
      '.assets[].browser_download_url | select(endswith(".AppImage")) | select((test("arm64")) == ($arm == "1"))' | head -1)
  [ -n "$url" ] || { mp_warn "could not find an Obsidian AppImage; install Obsidian from https://obsidian.md"; return 1; }
  mp_run mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications"
  mp_run curl -fsSL -o "$dest" "$url" && mp_run chmod +x "$dest" && mp_ledger created "$dest"
  # An existing menu entry is the user's; leave it alone.
  if [ "$MP_DRY_RUN" = 0 ] && [ ! -e "$HOME/.local/share/applications/obsidian.desktop" ]; then
    printf '[Desktop Entry]\nName=Obsidian\nExec=%s %%u\nType=Application\nCategories=Office;\nMimeType=x-scheme-handler/obsidian;\n' "$dest" \
      > "$HOME/.local/share/applications/obsidian.desktop"
    mp_ledger created "$HOME/.local/share/applications/obsidian.desktop"
  fi
  mp_info "Obsidian AppImage installed; it needs FUSE (libfuse2 on Ubuntu, fuse-libs on Fedora) to start"
}

mod_prereqs() {
  local missing="" t brew_bin
  if [ "$(mp_os)" = darwin ]; then
    if ! xcode-select -p >/dev/null 2>&1; then
      mp_run xcode-select --install
      mp_warn "finish the Command Line Tools install window, then re-run this installer"
      return 1
    fi
    if ! mp_has brew; then
      mp_run env NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || return 1
      for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        [ -x "$brew_bin" ] && eval "$("$brew_bin" shellenv)" && break
      done
    fi
    for t in git jq gh; do mp_has "$t" || missing="$missing $t"; done
    if ! mp_has node || [ "$(node_major)" -lt 18 ] 2>/dev/null; then missing="$missing node"; fi
    # shellcheck disable=SC2086
    [ -n "$missing" ] && { pkg_install $missing || return 1; }
    [ -d "${MP_OBSIDIAN_APP:-/Applications/Obsidian.app}" ] || mp_run brew install --cask obsidian || mp_failed "Obsidian app"
  else
    for t in git curl jq zsh unzip; do mp_has "$t" || missing="$missing $t"; done
    mp_has fc-cache || missing="$missing fontconfig"
    if { ! mp_has node || [ "$(node_major)" -lt 18 ] 2>/dev/null; } && ! has_libatomic; then
      case "$(mp_pkg)" in apt) missing="$missing libatomic1" ;; dnf) missing="$missing libatomic" ;; esac
    fi
    # shellcheck disable=SC2086
    [ -n "$missing" ] && { pkg_install $missing ca-certificates || return 1; }
    if ! mp_has node || [ "$(node_major)" -lt 18 ] 2>/dev/null; then
      install_node_with_nvm || mp_failed "Node.js 18+ (install it from https://nodejs.org)"
    fi
    install_obsidian_linux || mp_failed "Obsidian app"
  fi
  if ! mp_has claude; then
    mp_run bash -c 'curl -fsSL https://claude.ai/install.sh | bash' || { mp_failed "Claude Code"; return 1; }
    export PATH="$HOME/.local/bin:$PATH"
  fi
  mp_info "prerequisites ready"
}
