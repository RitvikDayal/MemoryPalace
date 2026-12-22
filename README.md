<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/logo-dark.svg">
    <img src="docs/assets/logo-light.svg" alt="MemoryPalace" width="360">
  </picture>
</p>

<h3 align="center">Infinite memory for your Claude Code.</h3>

<p align="center">Your notes never fill up. Claude reads the ones it needs and picks up where you stopped.<br>Skills, a review workflow, a status line and an Obsidian vault, in one command.</p>

<p align="center">
  <a href="https://github.com/RitvikDayal/MemoryPalace/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/RitvikDayal/MemoryPalace/ci.yml?branch=main&style=flat-square&label=CI&labelColor=0d0d0d&color=555555"></a>
  <a href="https://github.com/RitvikDayal/MemoryPalace/releases"><img alt="Latest release" src="https://img.shields.io/github/v/release/RitvikDayal/MemoryPalace?style=flat-square&labelColor=0d0d0d&color=555555"></a>
  <a href="LICENSE"><img alt="MIT licence" src="https://img.shields.io/github/license/RitvikDayal/MemoryPalace?style=flat-square&labelColor=0d0d0d&color=555555"></a>
  <img alt="macOS and Linux" src="https://img.shields.io/badge/platform-macOS%20%7C%20Linux-555555?style=flat-square&labelColor=0d0d0d">
</p>

```bash
curl -fsSL https://raw.githubusercontent.com/RitvikDayal/MemoryPalace/main/install.sh | bash
```

<p align="center"><a href="https://ritvikdayal.github.io/MemoryPalace/">Website</a> &middot; <a href="#install">Install options</a> &middot; <a href="#uninstall">Uninstall</a></p>

<p align="center"><img src="docs/assets/graph.svg" alt="A graph with you at the centre, linked to skills, reviews, notes and rules" width="420"></p>

One installer turns a fresh macOS or Linux machine into a Claude Code power-user setup: an Obsidian vault Claude Code works in every day, the plugins and skills used for coding and code review, a status line, and a fast zsh terminal. It is also a Claude Code skill, so you can ask Claude to run it for you. It asks before changing your terminal or status line, backs up every file it replaces, can be re-run safely, and ships an uninstaller.

The memory is a folder of plain Markdown notes you can open, edit and keep. It has no size limit: Claude reads a few core files every session and opens the rest when it needs them.

> **Looking for MemPalace?** [MemPalace](https://github.com/MemPalace/mempalace) is a separate project that stores your conversation history and searches it. MemoryPalace sets up your whole Claude Code machine and remembers through notes you can read. The two are not affiliated.

<p align="center"><img src="docs/assets/demo.gif" alt="Terminal recording of the one-line install on a fresh Ubuntu machine, followed by the health check" width="760"></p>

<p align="center">Made by <a href="https://github.com/RitvikDayal">Ritvik Dayal</a></p>

## What you get

| Part | What it sets up |
|---|---|
| **Prerequisites** | git, curl, jq, Node.js 18+, the Obsidian app and Claude Code. Homebrew on macOS; apt or dnf on Linux. |
| **Claude Code plugins and skills** | A **core** or **full** profile (below), plus our `pr-cycle`, `pr-review` and `handoff` workflow skills. |
| **The vault** | An Obsidian "second brain" wired for Claude Code: context files Claude reads every session, 12 vault skills (`/daily`, `/wrap-up`, `/review`, `/save-note`, `/brain-dump`, `/standup`, `/meeting-prep`, `/vault-doctor`, `/checkpoint` and more), 2 subagents, hooks, templates, and the Templater, Dataview, Calendar and Git plugins already installed and configured. |
| **Status line** (asks) | Three lines under Claude Code's prompt: context use, 5-hour and weekly usage limits, reset times. |
| **Terminal** (asks) | zsh with Oh My Zsh, autosuggestions and syntax highlighting, the oh-my-posh `tokyonight_storm` prompt, fzf, lazy-loaded pyenv and nvm, FiraCode Nerd Font. Starts in about 0.1 s. |

**Profiles**

| | Plugins | Skills |
|---|---|---|
| **core** (default) | Superpowers, Ponytail, Codex | de-slop, humanizer, pr-cycle, pr-review, handoff |
| **full** | core, plus Understand Anything, CodeRabbit, Frontend Design, Playwright, Chrome DevTools, Browser Use, GitHub, Postman | core, plus the Impeccable design skills, find-skills, Vercel React best practices |

The exact lists live in [`skills/memory-palace/manifest/`](skills/memory-palace/manifest/), and the [power-user guide](skills/memory-palace/power-user-guide/plugins-and-skills.md) explains what each one is for.

```mermaid
flowchart LR
  A[Session starts] -->|hook| B["/daily"]
  B --> C[Work: /save-note, /brain-dump, /meeting-prep]
  C --> D["/wrap-up: session log + rule proposals"]
  D --> E[_context and _state stay current]
  E -->|weekly| F["/review"]
  F --> A
```

## Install

**One line** (asks a few questions):

```bash
curl -fsSL https://raw.githubusercontent.com/RitvikDayal/MemoryPalace/main/install.sh | bash
```

**With options**, no questions:

```bash
curl -fsSL https://raw.githubusercontent.com/RitvikDayal/MemoryPalace/main/install.sh | bash -s -- \
  --profile full --vault ~/MemoryPalace --name "Your Name" --with shell,statusline --yes
```

| Option | Meaning |
|---|---|
| `--profile core\|full` | Which plugins and skills (default `core`) |
| `--vault PATH` | Where the vault goes (default `~/MemoryPalace`; must be new or empty) |
| `--name`, `--role`, `--timezone` | What the vault knows about you (timezone is detected if left out) |
| `--with shell,statusline` | Include the optional parts without asking |
| `--only a,b` / `--skip a,b` | Run only, or skip, some parts: `prereqs`, `shell`, `claude`, `plugins`, `skills`, `statusline`, `vault` |
| `--dry-run` | Print what would change, change nothing |
| `--yes` | Take the defaults without prompting; optional parts stay off unless named in `--with` |

**As a Claude Code skill**, so Claude asks the questions and runs it:

```
/plugin marketplace add RitvikDayal/MemoryPalace
/plugin install memory-palace@memory-palace
```

or `npx skills add RitvikDayal/MemoryPalace`. Then say "set up my memory palace".

**From a clone:** `git clone https://github.com/RitvikDayal/MemoryPalace.git && bash MemoryPalace/install.sh`.

## After installing

```bash
bash ~/.memory-palace/src/skills/memory-palace/doctor.sh
```

(Run `doctor.sh` from your clone if you installed from one.) It checks every part and lists the steps only you can do:

1. Sign in to Claude Code: run `claude`.
2. Open the vault in Obsidian and choose **Trust author and enable plugins**.
3. If you took the terminal: set your terminal font to **FiraCode Nerd Font Mono** and open a new tab.
4. Start Claude Code in the vault folder. The first session runs `/daily`; end sessions with `/wrap-up`, and run `/review` weekly.

Then fill in `_context/about-me.md` and `_context/people.md`. `_context/preferences.md` grows as `/wrap-up` proposes rules from your corrections, and you approve each one. [workflows.md](skills/memory-palace/power-user-guide/workflows.md) shows how we build features, review pull requests and debug with these tools.

## Uninstall

```bash
bash ~/.memory-palace/src/skills/memory-palace/uninstall.sh --dry-run   # see what it would undo
bash ~/.memory-palace/src/skills/memory-palace/uninstall.sh --yes
```

It undoes what the installer recorded, newest first: restores the files it backed up, removes the plugins, skills, status line setting and the `CLAUDE.md` line it added, and moves files it created into `~/.memory-palace/removed-<time>/` instead of deleting them. Your vault and system packages (Homebrew, apt or dnf packages, Claude Code, Obsidian) stay.

## Good to know

- **Status line and your login.** The status line reads your Claude Code login token to call a usage endpoint Anthropic hasn't documented. It may stop working without notice. Leave it out if that's a concern.
- **Your settings win.** If you already have a status line, it is kept. The installer adds `statusLine` only when none is set, and adds one marked line to `~/.claude/CLAUDE.md`.
- **Two Claude accounts?** Everything installs into `$CLAUDE_CONFIG_DIR` when it is set, and `~/.claude` otherwise.
- **Linux without a screen** gets everything except the Obsidian app; open the vault from a machine with one.
- **Latest versions.** Plugins and skills install at their latest release. The manifest notes the versions the maintainer runs, and `doctor.sh` shows where yours differ. Obsidian plugins are pinned to the releases their settings were tested with.

## Layout

```
install.sh                         the one-line entry point
skills/memory-palace/
  SKILL.md                         what Claude follows when you ask it to set things up
  install.sh, doctor.sh, uninstall.sh
  modules/                         one script per part
  manifest/                        the core and full profiles, Obsidian plugin pins
  vault-template/                  the empty vault
  power-user-guide/                status line, plugin and skill guide, workflows, our PR skills
  shell-setup/                     zshrc, prompt theme
tests/                             unit tests and the end-to-end run CI does on Ubuntu, Fedora and macOS
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). MIT licensed; see [LICENSE](LICENSE). The bundled oh-my-posh theme keeps its own MIT licence.

Credits: the working principles in the vault's `_context/core-principles.md` follow Andrej Karpathy's notes on LLM coding pitfalls, via [multica-ai/andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills).
