# Shell setup (zsh)

The terminal setup we use with Claude Code on macOS: zsh with Oh My Zsh, an oh-my-posh prompt, and lazy-loaded language tools, so a new shell opens in about 0.15 seconds.

| Piece | What | Why |
|---|---|---|
| **zsh + [Oh My Zsh](https://ohmyz.sh)** | Framework with three plugins: `git` (aliases like `gst`, `gco`, `gp`), [`zsh-autosuggestions`](https://github.com/zsh-users/zsh-autosuggestions) (grey suggestions from history, accept with right-arrow) and [`zsh-syntax-highlighting`](https://github.com/zsh-users/zsh-syntax-highlighting) (commands turn red before you run a typo) | Few plugins, so startup stays fast |
| **[oh-my-posh](https://ohmyposh.dev)** | Prompt theme `tokyonight_storm`: path, git branch and status, command duration. [Theme previews](https://ohmyposh.dev/docs/themes) | Matches the status line colours |
| **FiraCode Nerd Font Mono**, 16 pt | Terminal font | The prompt's icons need a Nerd Font |
| **[fzf](https://github.com/junegunn/fzf)** | Ctrl-R fuzzy history search, Ctrl-T file picker | Find old commands fast |
| **pyenv, nvm** | Python and Node version managers, loaded on first use | Each adds 0.5 s or more to every shell otherwise |
| **iTerm2** | Terminal | Any terminal works; set the font there |

## Install

```bash
bash install.sh   # run from this folder
```

It installs with Homebrew (`oh-my-posh fzf pyenv pyenv-virtualenv nvm jq` and the font), installs Oh My Zsh and the two plugins, and copies `zshrc` to `~/.zshrc`. It is safe to re-run: anything already installed is skipped. An existing `~/.zshrc` is copied to `~/.zshrc.bak-<timestamp>` first. Then:

1. Set the terminal font to **FiraCode Nerd Font Mono** (iTerm2: Settings, Profiles, Text).
2. Open a new tab.
3. Move your own aliases and any secrets from the backup into `~/.zshrc.local`.

On an Intel Mac, change `/opt/homebrew` to `/usr/local` in the oh-my-posh line of `~/.zshrc`.

Or by hand: install the tools above, then copy `zshrc` from this folder to `~/.zshrc`.

## What's in the zshrc, and why

- **Faster startup:**
  - `ZSH_DISABLE_COMPFIX` skips a permissions scan, and the completion cache lives in `~/.cache/zsh`.
  - The oh-my-posh theme path is fixed, because `$(brew --prefix ...)` costs a subshell on every new tab.
  - pyenv and nvm are stub functions that load the real tool the first time you call `pyenv`, `nvm`, `node`, `npm` or `npx`. Measure your own startup with `time zsh -i -c exit`.
- **Two Claude Code accounts:**
  - `claude-work` and `claude-personal` point Claude Code at separate config folders (`~/.claude` and `~/.claude-personal`). Each keeps its own login, settings, plugins and skills.
  - Run `claude-personal` once and sign in with the second account.
- **Secrets stay out of the zshrc.** The last line sources `~/.zshrc.local`, which the installer creates with mode 600 from [`zshrc.local.example`](zshrc.local.example). Put API keys there, or better, in the macOS Keychain; the example shows how. Don't export `ANTHROPIC_API_KEY` globally: Claude Code prefers it over your claude.ai login, and a stale key breaks sign-in.
- **Small helpers:** `encode_base64` and `decode_base64`.

## Files

```
zshrc                 copy to ~/.zshrc
zshrc.local.example   template for ~/.zshrc.local (secrets, machine-specific settings)
install.sh            installs everything above; re-runnable, backs up your old ~/.zshrc
```
