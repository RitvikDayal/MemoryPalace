# Shell setup (zsh)

The terminal setup we use with Claude Code on macOS and Linux: zsh with Oh My Zsh, an oh-my-posh prompt, and lazy-loaded language tools, so a new shell opens in about 0.15 seconds.

| Piece | What | Why |
|---|---|---|
| **zsh + [Oh My Zsh](https://ohmyz.sh)** | Framework with three plugins: `git` (aliases like `gst`, `gco`, `gp`), [`zsh-autosuggestions`](https://github.com/zsh-users/zsh-autosuggestions) (grey suggestions from history, accept with right-arrow) and [`zsh-syntax-highlighting`](https://github.com/zsh-users/zsh-syntax-highlighting) (commands turn red before you run a typo) | Few plugins, so startup stays fast |
| **[oh-my-posh](https://ohmyposh.dev)** | Prompt theme `tokyonight_storm`: path, git branch and status, command duration. [Theme previews](https://ohmyposh.dev/docs/themes) | Matches the status line colours |
| **FiraCode Nerd Font Mono**, 16 pt | Terminal font | The prompt's icons need a Nerd Font |
| **[fzf](https://github.com/junegunn/fzf)** | Ctrl-R fuzzy history search, Ctrl-T file picker | Find old commands fast |
| **pyenv, nvm** | Python and Node version managers, loaded on first use | Each adds 0.5 s or more to every shell otherwise |
| **iTerm2** | Terminal | Any terminal works; set the font there |

## Install

It's the `shell` part of the MemoryPalace installer, so either of these works:

```bash
bash ../install.sh --with shell     # full install, terminal included
bash install.sh                     # terminal only, from this folder
```

- **macOS:** Homebrew installs `oh-my-posh fzf pyenv pyenv-virtualenv` and the font.
- **Linux:** `fzf` comes from apt or dnf; oh-my-posh goes into `~/.local/bin`, pyenv into `~/.pyenv` and the font into `~/.local/share/fonts`, so nothing else needs root.
- **Both:** nvm goes into `~/.nvm`, Oh My Zsh and its two plugins are installed, and the prompt theme goes to `~/.config/oh-my-posh/`. `zshrc` is copied to `~/.zshrc`.

An existing `~/.zshrc` is backed up under `~/.memory-palace/backups/` first, and `uninstall.sh` puts it back. It is safe to re-run: anything already installed is skipped. Changing your login shell to zsh is offered, never done without asking. Then:

1. Set the terminal font to **FiraCode Nerd Font Mono** (iTerm2: Settings, Profiles, Text).
2. Open a new tab.
3. Move your own aliases and any secrets from the backup into `~/.zshrc.local`.

## What's in the zshrc, and why

- **Faster startup:**
  - `ZSH_DISABLE_COMPFIX` skips a permissions scan, and the completion cache lives in `~/.cache/zsh`.
  - The oh-my-posh theme path is fixed (`~/.config/oh-my-posh/`), because `$(brew --prefix ...)` costs a subshell on every new tab. The theme ships in [`oh-my-posh/`](oh-my-posh/) under its MIT licence.
  - pyenv and nvm are stub functions that load the real tool the first time you call `pyenv`, `nvm`, `node`, `npm` or `npx`. Measure your own startup with `time zsh -i -c exit`.
- **Two Claude Code accounts (optional):** commented aliases in `zshrc.local.example` point Claude Code at separate config folders (`~/.claude` and `~/.claude-personal`), each with its own login, settings, plugins and skills. The installer targets whichever folder `CLAUDE_CONFIG_DIR` names.
- **Secrets stay out of the zshrc.** The last line sources `~/.zshrc.local`, which the installer creates with mode 600 from [`zshrc.local.example`](zshrc.local.example). Put API keys there, or better, in the macOS Keychain; the example shows how. Don't export `ANTHROPIC_API_KEY` globally: Claude Code prefers it over your claude.ai login, and a stale key breaks sign-in.
- **Small helpers:** `encode_base64` and `decode_base64`.

## Files

```
zshrc                 copy to ~/.zshrc
zshrc.local.example   template for ~/.zshrc.local (secrets, machine-specific settings)
install.sh            runs the installer's shell part only
oh-my-posh/           the tokyonight_storm prompt theme and its MIT licence
```
