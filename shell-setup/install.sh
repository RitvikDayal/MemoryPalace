#!/bin/bash
# Installs the shell setup in this folder: Homebrew tools, a Nerd Font, Oh My Zsh,
# two Oh My Zsh plugins and the zshrc. Safe to re-run: installed pieces are skipped,
# and an existing ~/.zshrc is backed up, never overwritten in place. macOS only.
set -euo pipefail
cd "$(dirname "$0")"

command -v brew >/dev/null || { echo "Install Homebrew first: https://brew.sh"; exit 1; }

for pkg in oh-my-posh fzf pyenv pyenv-virtualenv nvm jq; do
  brew list --versions "$pkg" >/dev/null 2>&1 || brew install "$pkg"
done
brew list --cask font-fira-code-nerd-font >/dev/null 2>&1 || brew install --cask font-fira-code-nerd-font

# fzf key bindings and completion (writes ~/.fzf.zsh; leaves rc files alone)
[ -f "$HOME/.fzf.zsh" ] || "$(brew --prefix)/opt/fzf/install" --key-bindings --completion --no-update-rc --no-bash --no-fish

ZSH_DIR="$HOME/.oh-my-zsh"
if [ ! -d "$ZSH_DIR" ]; then
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

CUSTOM="${ZSH_CUSTOM:-$ZSH_DIR/custom}/plugins"
mkdir -p "$CUSTOM" "$HOME/.cache/zsh"
[ -d "$CUSTOM/zsh-autosuggestions" ] || git clone --depth 1 https://github.com/zsh-users/zsh-autosuggestions "$CUSTOM/zsh-autosuggestions"
[ -d "$CUSTOM/zsh-syntax-highlighting" ] || git clone --depth 1 https://github.com/zsh-users/zsh-syntax-highlighting "$CUSTOM/zsh-syntax-highlighting"

if [ -f "$HOME/.zshrc" ] && ! cmp -s zshrc "$HOME/.zshrc"; then
  backup="$HOME/.zshrc.bak-$(date +%Y%m%d-%H%M%S)"
  cp "$HOME/.zshrc" "$backup"
  echo "Backed up your old ~/.zshrc to $backup (move your own aliases and secrets into ~/.zshrc.local)"
fi
cp zshrc "$HOME/.zshrc"
if [ ! -f "$HOME/.zshrc.local" ]; then
  cp zshrc.local.example "$HOME/.zshrc.local"
  chmod 600 "$HOME/.zshrc.local"
fi

echo "Done. Set the terminal font to 'FiraCode Nerd Font Mono' (iTerm2: Settings > Profiles > Text), then open a new tab."
