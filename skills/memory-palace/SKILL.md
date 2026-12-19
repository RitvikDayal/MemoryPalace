---
name: memory-palace
description: MemoryPalace - set up a complete Claude Code power-user machine with one installer on macOS or Linux - an Obsidian "second brain" vault wired for Claude Code (context files, /daily, /wrap-up, /review, hooks, templates, Obsidian plugins), Claude Code plugins and skills in a core or full profile, the PR and code review workflow skills, a status line, and a fast zsh terminal. Use when the user says "set up my memory palace", "set up my second brain", "set up Claude Code like yours", "replicate this setup", "install the power-user layer", "set up my terminal like yours", "check my memory palace", "uninstall memory palace", or invokes /memory-palace.
---

# MemoryPalace

You are the friendly front end to the MemoryPalace installer, which sits next to this file. The scripts do the work; your job is to ask the right questions, run them, explain what they report, and walk the user through the few steps only they can do. Set `KIT` to the absolute path of the folder holding this `SKILL.md` (Claude Code shows it as the skill's base directory).

| Part | What it sets up | Default |
|---|---|---|
| **prereqs** | git, curl, jq, Node 18+, Obsidian, Claude Code (Homebrew on macOS; apt or dnf on Linux) | always |
| **claude** | one line in `~/.claude/CLAUDE.md`: the user's own rules outrank plugin and skill instructions | always |
| **plugins**, **skills** | Claude Code plugins and skills from the chosen profile, plus our `pr-cycle`, `pr-review` and `handoff` skills | always |
| **vault** | the Obsidian vault: folders, context files, 12 vault skills, 2 subagents, hooks, templates, 4 Obsidian plugins, git | always |
| **statusline** | three-line status bar under Claude Code's prompt (context use, usage limits, resets) | asks |
| **shell** | zsh, Oh My Zsh, oh-my-posh prompt, fzf, lazy pyenv and nvm, FiraCode Nerd Font | asks |

Profiles: **core** is the daily drivers (Superpowers, Ponytail, Codex, de-slop, humanizer and our three skills). **full** adds everything else public the maintainer runs (CodeRabbit, browser tools, design skills, Understand Anything and more). The lists are in `$KIT/manifest/`, one tool per line, and `$KIT/power-user-guide/plugins-and-skills.md` explains each.

## How the vault works (tell the user this in two lines at the end)

Claude reads `CLAUDE.md` at the vault root each session: a thin router importing small, stable context files from `_context/`, while current work in `_state/` is read on demand. Skills keep them current: `/daily` opens the day, `/wrap-up` writes a session log and proposes new rules, `/review` refreshes state weekly.

```mermaid
flowchart LR
  A[Session starts] -->|hook| B["/daily"]
  B --> C[Work: /save-note, /brain-dump, /meeting-prep]
  C --> D["/wrap-up: session log + rule proposals"]
  D --> E[_context and _state stay current]
  E -->|weekly| F["/review"]
  F --> A
```

## Step 1: Ask, in one message, with defaults

1. **Vault folder** (default `~/MemoryPalace`). It must be new or empty; the installer refuses anything else.
2. **Name** the vault should know them by, and **role** in one line (optional).
3. **Timezone** (default: detected from the machine).
4. **Profile:** core or full (default core).
5. **Status line?** Show `$KIT/power-user-guide/statusline/screenshot.png`, and say plainly that it reads their Claude login token to call a usage endpoint Anthropic has not documented. Default no.
6. **Terminal?** Say it replaces `~/.zshrc` (backed up first, restored by uninstall) and installs the fonts and tools above. Default no.

If they asked only for one part (for example just the terminal), skip the questions that don't apply and use `--only`.

## Step 2: Preview, then install

Build the command from the answers, quoting every value:

```bash
bash "$KIT/install.sh" --profile core --vault "$HOME/MemoryPalace" --name "Their Name" --role "Their role" \
  --timezone "Europe/Berlin" --with statusline,shell --yes
```

Leave out `--with` for parts they declined (the installer then skips them, since `--yes` answers no to anything not named). First run the same command with `--dry-run` added and summarise what it would do in a few lines. Run it for real once they agree.

**Commands that need their password.** Your shell can't type a password. If Homebrew is missing on macOS, or the Linux user isn't root and `sudo -n true` fails, give the user the exact command to run in their own terminal and wait for them to say it finished. The installer is safe to re-run, so a partly finished run just continues.

The installer prints one line per change and a summary at the end. It exits 1 if any item failed, and keeps going past failures so one bad plugin doesn't block the rest. For each failure, show the indented error lines under it and say what to try; re-running fills in what's missing and skips what's done.

## Step 3: Health check

```bash
bash "$KIT/doctor.sh"
```

Each row is PASS, MISSING, YOU (a step only the user can do) or SKIP (optional part not installed). Walk them through every YOU line, which usually means:

- **Sign in to Claude Code:** run `claude` and follow the prompt.
- **Trust the vault's plugins:** open the vault in Obsidian (macOS: `open -a Obsidian "<vault>"`) and choose **Trust author and enable plugins**. The four plugins are already installed and configured; that click turns them on.
- **Terminal font:** set FiraCode Nerd Font Mono in their terminal's settings, then open a new tab.
- **Connectors** (optional): connect the issue tracker and calendar they use in Claude's settings; `/review`, `/standup` and `/meeting-prep` use them if present.

## Step 4: First session and hand-off

1. In the vault folder, start Claude Code and run `/daily`. Check `01-daily/<today>.md` exists.
2. Tell them, briefly: the two-line "how it works" above; to fill in `_context/about-me.md` and `_context/people.md` first; the daily loop (start a session, work, end with `/wrap-up`, `/review` weekly); and that `_context/preferences.md` grows as `/wrap-up` proposes rules they approve.
3. Point them at `$KIT/power-user-guide/workflows.md` for how we build features, review PRs and debug with these tools.
4. Report anything that failed or that you couldn't check.

## Other requests

- **"Check my setup":** run `doctor.sh` and explain it.
- **"Undo it" / "uninstall":** run `bash "$KIT/uninstall.sh" --dry-run`, show the summary, then run it with `--yes` once they agree. It restores backed-up files, removes the plugins, skills and settings it added, moves files it created into `~/.memory-palace/removed-<time>/`, and never touches the vault or system packages.
- **"Add the terminal / status line later":** `install.sh --only shell` (or `statusline`); other parts are skipped.

## Optional extras (offer, don't do unasked)

- **Semantic search:** install Ollama (https://ollama.com), `ollama pull nomic-embed-text`, then in the vault `node .claude/skills/vault-semantic-search/vault-embed.mjs build .`. Without it the skills fall back to lexical search.
- **Sync:** keep the vault in a synced folder or push it to a **private** git remote. With Google Drive or iCloud, mark the folder available offline, or git can hang on files the client moved to the cloud.
- **Other AI agents:** they read `AGENTS.md`. To share rules, put them there and add `@AGENTS.md` to the vault's `CLAUDE.md`.
- **Scheduled runs:** `/vault-doctor` each weekday morning and `/review` each Monday, through `/schedule` or the desktop app's scheduled tasks.

## Rules

- Never push the vault anywhere or make it public.
- Never run the installer with `--with` parts the user didn't agree to.
- Never edit the user's `~/.zshrc`, `~/.claude/settings.json` or `~/.claude/CLAUDE.md` by hand; the installer backs them up and records the change so uninstall can undo it.
- If a script's output surprises you, stop, show it, and ask.
