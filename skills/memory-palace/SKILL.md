---
name: memory-palace
description: MemoryPalace - set up an Obsidian "second brain" vault wired for Claude Code (folder structure, context files Claude reads every session, vault skills like /daily, /wrap-up and /review, subagents, hooks, templates, Obsidian plugins), and optionally the power-user layer (status line, plugins, PR and code review skills) and a fast zsh terminal. Use when the user says "set up my memory palace", "set up my second brain", "create an Obsidian vault for Claude", "set up the power-user layer", "set up my terminal like yours", or invokes /memory-palace.
---

# MemoryPalace

You are setting up a memory palace: an Obsidian vault that Claude Code reads at the start of each session and keeps current at the end, plus optional layers around it. Everything you need sits in the folder holding this `SKILL.md`. Work through the steps in order and run each step's check before moving on. If a check fails, stop, show the output, and ask.

| Part | What it sets up | Writes to |
|---|---|---|
| **A. Vault** (always) | Folders, context files, 12 vault skills, 2 subagents, hooks, templates, git | the new vault folder only |
| **B. Obsidian plugins** (always) | Templater, Dataview, Calendar, Git | the vault's `.obsidian/` (the user clicks install) |
| **C. Power-user layer** (optional) | Claude Code plugins, our `pr-cycle`, `pr-review` and `handoff` skills, the status line | `~/.claude/` |
| **D. Terminal** (optional, macOS) | zsh with Oh My Zsh, an oh-my-posh prompt, fast startup | `~/.zshrc`, Homebrew |

## How the vault works (tell the user this in two lines at the end)

Claude reads `CLAUDE.md` at the vault root each session. It is a thin router that imports small, stable context files from `_context/` (who you are, your rules, how to navigate); current work in `_state/` is read on demand. Skills keep those files current: `/daily` opens the day, `/wrap-up` writes a session log and proposes new rules, and `/review` refreshes state weekly.

```mermaid
flowchart LR
  A[Session starts] -->|hook| B["/daily: today's note + recent logs"]
  B --> C[Work: /save-note, /brain-dump, /meeting-prep]
  C --> D["/wrap-up: session log, EOD, rule proposals"]
  D --> E[_context and _state stay current]
  E -->|weekly| F["/review: refresh state, health check, rotate logs"]
  F --> A
```

## Step 1: Ask for the inputs

Ask in one message, with defaults:

1. **Target directory** (default `~/MemoryPalace`). It must not exist or must be empty. If it has files, stop and ask; never overwrite or merge.
2. **Name** the vault should know you by.
3. **Role** in one line (for example "Product manager at a fintech startup"). Optional.
4. **Timezone** (for example `Europe/Berlin`, `America/New_York`).
5. **Optional parts:** C (power-user layer) and D (terminal, macOS only). Default: neither.

Set `KIT` to the absolute path of the folder holding this `SKILL.md` (Claude Code shows it as the skill's base directory), and `TARGET` to the expanded absolute target path. If the user only asked for part C or D, skip straight to it.

## Part A: the vault

### Step 2: Check the prerequisites

```bash
git --version
node --version   # needs v18 or newer
```

- `git` missing: macOS `xcode-select --install`; Linux the distro package; Windows https://git-scm.com.
- `node` missing or older than 18: install the LTS from https://nodejs.org (or `brew install node`). The vault's search and health-check scripts need it; nothing else does.
- Obsidian: check it is installed (macOS: `ls /Applications/Obsidian.app`). If not, ask the user to install it from https://obsidian.md before Part B.

Check: both commands print a version, and node's major version is 18 or more.

### Step 3: Copy the template

The template stores dot-folders under visible names so the kit survives zipping, file browsers and skill installers. Copy, then rename:

```bash
mkdir -p "$TARGET"
[ -z "$(ls -A "$TARGET")" ] || { echo "TARGET is not empty, stopping"; exit 1; }
cp -R "$KIT/vault-template/." "$TARGET/"
cd "$TARGET"
mv dot-claude .claude
mv dot-obsidian .obsidian
mv dot-gitignore .gitignore
mv dot-trash .trash
```

Check: `ls -A "$TARGET"` shows `.claude .obsidian .gitignore .trash CLAUDE.md` plus the folders `00-inbox` through `08-archive`, `_attachments`, `_context`, `_state`, `_templates`, and no `dot-*` names.

### Step 4: Personalise

Fill the placeholders with the Edit tool (not sed: names can hold characters sed mangles):

- `CLAUDE.md`: `{{NAME}}`
- `_context/about-me.md`: `{{NAME}}`, `{{ROLE}}`, `{{TIMEZONE}}`. If the user gave no role, delete that line.

Check: `grep -rn '{{' "$TARGET" --include='*.md'` prints nothing.

### Step 5: Git

```bash
cd "$TARGET"
git init -b main
git add -A
git commit -m "vault: initial scaffold"
```

A brand-new repo is the one time `git add -A` is fine; after this, commits go through `/checkpoint` with explicit paths. Do not add a remote or push unless the user asks; a vault is private by default.

If the commit fails because the user's git signs commits and no signing key is unlocked, tell them and ask whether to unlock it or commit this one unsigned with `git -c commit.gpgsign=false commit ...`; never change their git config.

Check: `git status --porcelain` prints nothing and `git log --oneline` shows one commit.

### Step 6: Claude Code in the vault

- Skills in `.claude/skills/` and subagents in `.claude/agents/` load automatically when Claude Code runs in `$TARGET`.
- `.claude/settings.json` holds two hooks and three deny rules. SessionStart asks Claude to run `/daily`; Stop adds a "pending vault changes" line to today's note when git has uncommitted work. The deny rules block `rm`, `git rm` and `unlink`, which enforces the no-hard-delete rule instead of only asking for it. Claude Code asks the user to trust the folder the first time; the hooks run only after that.
- Keep what loads every session small. `CLAUDE.md` and the files it `@`-imports load in full each session (Anthropic suggests under about 200 lines); state, people and repos are read on demand, and `/vault-doctor` flags the budget.
- Optional connectors, used if present and skipped if not: an issue tracker (Jira, Linear or GitHub Issues) for `/review` and `/standup`; a calendar for `/meeting-prep`. Connect them in Claude's connector settings.

Check: from `$TARGET`, `node .claude/skills/vault-query/vault-index.mjs summary .` prints note counts, and `node .claude/skills/vault-query/vault-index.mjs unresolved .` lists no dead links from `CLAUDE.md`, `_context/` or `_state/`.

## Part B: Obsidian plugins

The plugin settings are already in `$TARGET/.obsidian/plugins/<id>/data.json`, so the user only installs and enables. Do not click through Obsidian's UI or its trust dialogs for them; give the user these steps:

1. Open the vault: macOS `open -a Obsidian "$TARGET"`; otherwise **Open folder as vault** in Obsidian and pick `$TARGET`. If Obsidian asks whether to trust the vault's author, choose **Trust author and enable plugins**.
2. **Settings** (gear at the bottom left, or `Cmd + ,`), **Community plugins**. If restricted mode is on, click **Turn on community plugins**.
3. For each plugin: **Browse**, search the name, check the author, **Install**, **Enable**. Install before touching a plugin's settings, or the shipped settings can be overwritten.

| Search for | Author | Plugin id | Why the vault needs it |
|---|---|---|---|
| Templater | SilentVoid | `templater-obsidian` | Fills new notes from `_templates/` by folder (daily, projects, people, research, meetings, session logs) |
| Dataview | Michael Brenan | `dataview` | Queries over frontmatter (`type`, `tags`, `status`) |
| Calendar | Liam Cain | `calendar` | Sidebar calendar that opens daily notes |
| Git | Vinzent | `obsidian-git` | Commit and history from inside Obsidian |

4. Confirm the shipped settings: Templater's template folder is `_templates` with "Trigger Templater on new file creation" on; Daily notes (core plugin) writes to `01-daily` with template `_templates/daily`; Git's auto commit, pull and push intervals are all `0`. Keep Git's automation off: `/checkpoint` makes grouped commits, and auto-backup would mix unrelated changes.
5. Quick tests the user runs:
   - **Templater:** a new note in `03-people` opens pre-filled with `type: person` frontmatter.
   - **Calendar:** clicking today in the right sidebar creates today's note in `01-daily`.
   - **Dataview:** a ```` ```dataview ```` block with `LIST FROM "01-daily"` lists notes in Reading view (`Cmd + E`).
   - **Git:** command palette (`Cmd + P`), **Git: Open source control view** shows the vault's changes.
6. Optional: Obsidian 1.12.4+ has **Settings, General, Command line interface**; with the app on `PATH`, `/vault-query` can use Obsidian's own index. Without it the skill uses its own.

Core plugins are pre-set in `.obsidian/core-plugins.json` (Daily notes, Templates, Backlinks, Graph, Properties, Bookmarks, Outline, Canvas, Bases; Sync off). Tested against Templater 2.18.1, Dataview 0.5.68, Calendar 1.5.10 and Git 2.38.0; newer versions should work.

Check: `ls "$TARGET/.obsidian/plugins/"*/main.js` lists four files once the user has installed them. If a new note isn't filled in, Templater's trigger is off; if Git commands fail, Obsidian can't find git on its `PATH` (`brew install git`, then restart Obsidian).

## Part C: power-user layer (only if the user chose it)

The full write-up is in `$KIT/power-user-guide/` (start with `workflows.md`). Set up in this order, asking before each write outside the vault:

1. **Plugins.** Slash commands are typed by the user, so list these for them to run in Claude Code, and explain each in one line from `power-user-guide/plugins-and-skills.md`. Start with the daily drivers (Superpowers, Ponytail, Codex, the `de-slop` skill); the rest are by need. Never run `npx skills add` or other installers yourself.
2. **Our skills.** For each folder in `$KIT/power-user-guide/skills/` (`pr-cycle`, `pr-review`, `handoff`): if `~/.claude/skills/<name>` exists, skip it and say so; otherwise copy it there.
   Check: each copied `~/.claude/skills/<name>/SKILL.md` exists.
3. **Status line.** Show the screenshot `power-user-guide/statusline/screenshot.png` and tell the user the two caveats from its README: it reads the Claude login token to call a usage endpoint Anthropic hasn't documented, and it uses macOS `date`. On a yes:
   - copy `statusline-command.sh` to `~/.claude/statusline-command.sh` (if one exists, stop and ask);
   - back up `~/.claude/settings.json` to `~/.claude/settings.json.bak-<timestamp>`, then add `"statusLine": {"type": "command", "command": "bash ~/.claude/statusline-command.sh"}` with the Edit tool, keeping every other key.
   Check: `jq . ~/.claude/settings.json` parses, and the line appears after restarting Claude Code.
4. **Precedence line.** Offer to add one line to `~/.claude/CLAUDE.md`: the user's own rules outrank plugin instructions.

## Part D: terminal (only if the user chose it; macOS)

1. Show the user what `$KIT/shell-setup/install.sh` does, from `shell-setup/README.md`: Homebrew installs (`oh-my-posh fzf pyenv pyenv-virtualenv nvm jq` and FiraCode Nerd Font), Oh My Zsh with `zsh-autosuggestions` and `zsh-syntax-highlighting`, and the shipped `zshrc`. It backs up an existing `~/.zshrc` to `~/.zshrc.bak-<timestamp>` and creates `~/.zshrc.local` (mode 600) for secrets.
2. On a yes, run `bash "$KIT/shell-setup/install.sh"`. It needs Homebrew; if it's missing, point the user to https://brew.sh and stop.
3. Tell the user to set the terminal font to **FiraCode Nerd Font Mono** and open a new tab, then move their own aliases and secrets from the backup into `~/.zshrc.local`. On an Intel Mac, `/opt/homebrew` becomes `/usr/local` in the oh-my-posh line.

Check: `zsh -i -c 'echo $plugins'` prints `git zsh-syntax-highlighting zsh-autosuggestions`.

## Optional extras (offer them, don't do them unasked)

- **Semantic search:** install Ollama (https://ollama.com), then `ollama pull nomic-embed-text` and `node .claude/skills/vault-semantic-search/vault-embed.mjs build .`. Without it, every skill falls back to the lexical search.
- **Sync across devices:** keep the vault in iCloud Drive, Dropbox or Google Drive, or push the git repo to a **private** remote. With Google Drive or iCloud, mark the folder "available offline": files the client evicts to the cloud can make git hang.
- **Other AI agents (Codex, Cursor and similar):** they read `AGENTS.md`, and Claude Code reads `AGENTS.md` only when no `CLAUDE.md` exists. To share rules, put them in `AGENTS.md` and add the line `@AGENTS.md` to `CLAUDE.md`, rather than keeping two copies.
- **Scheduled runs:** `/vault-doctor` each weekday morning and `/review` each Monday, through Claude Code's scheduled tasks (`/schedule`) or the desktop app's scheduled tasks.

## First session and hand-off

1. In `$TARGET`, start Claude Code and run `/daily`. Check that `01-daily/<today>.md` exists with Focus, Log and EOD sections.
2. Tell the user, briefly:
   - The two-line "how it works" above.
   - First things to fill in: `_context/about-me.md`, `_context/people.md`, `_context/repos.md` (if they code), a first project via a new folder in `02-projects/`.
   - The daily loop: start a session (the hook runs `/daily`), work, end with `/wrap-up`; run `/review` weekly.
   - `_context/preferences.md` starts with a few example rules. It grows as `/wrap-up` proposes rules from their corrections; they approve each one.
3. Report what you could not do or check (for example plugins not yet installed in Obsidian, or parts the user skipped).

## Rules while setting up

- Part A writes only inside `$TARGET` and never overwrites existing files.
- Parts C and D write to `~/.claude` and the home folder only after the user says yes, and back up any file they change.
- Never push the vault to a remote, and never make it public.
- If any check fails, stop, show the output, and ask before continuing.
