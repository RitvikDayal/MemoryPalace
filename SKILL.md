---
name: obsidian-second-brain-setup
description: Set up a new Obsidian "second brain" vault wired for Claude Code - folder structure, context modules Claude reads every session, vault skills (/daily, /wrap-up, /review and more), subagents, session hooks, Templater templates and Obsidian plugin config - in a new directory. Use when the user says "set up my second brain", "create an Obsidian vault for Claude", "scaffold the vault", or points at this kit.
---

# Obsidian Second Brain Setup

You are setting up a fresh, empty vault from the `vault-template/` folder next to this file. Work through the steps in order, and run each step's check before moving on. Stop and tell the user when a step fails.

## How the vault works (tell the user this in two lines at the end)

Claude reads `CLAUDE.md` at the vault root each session. It is a thin router that imports small context files from `_context/` (who you are, your rules, conventions) and `_state/` (current tickets and projects). Skills keep those files current: `/daily` opens the day, `/wrap-up` writes a session log and proposes new rules, and `/review` refreshes state weekly.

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

1. **Target directory** (default `~/SecondBrain`). It must not exist or must be empty. If it has files, stop and ask; never overwrite or merge.
2. **Name** the vault should know you by.
3. **Role** in one line (for example "Product manager at a fintech startup"). Optional.
4. **Timezone** (for example `Europe/Berlin`, `America/New_York`).

Set `KIT` to the absolute path of the directory holding this `SKILL.md`, and `TARGET` to the expanded absolute target path.

## Step 2: Check the prerequisites

```bash
git --version
node --version   # needs v18 or newer
```

- `git` missing: macOS `xcode-select --install`; Linux the distro package; Windows https://git-scm.com.
- `node` missing or older than 18: install the LTS from https://nodejs.org (or `brew install node`). The vault's search and health-check scripts need it; nothing else does.
- Obsidian: check it is installed (macOS: `ls /Applications/Obsidian.app`). If not, ask the user to install it from https://obsidian.md before Step 5.

Check: both commands print a version, and node's major version is 18 or more.

## Step 3: Copy the template

The template stores dot-folders under visible names so the kit survives zipping and file browsers. Copy, then rename:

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

## Step 4: Personalise

Fill the placeholders with the Edit tool (not sed: names can hold characters sed mangles):

- `CLAUDE.md`: `{{NAME}}`
- `_context/about-me.md`: `{{NAME}}`, `{{ROLE}}`, `{{TIMEZONE}}`. If the user gave no role, delete that line.

Check: `grep -rn '{{' "$TARGET" --include='*.md'` prints nothing.

## Step 5: Obsidian and its plugins

1. Open the folder as a vault: macOS `open -a Obsidian "$TARGET"`; otherwise ask the user to choose **Open folder as vault** in Obsidian and pick `$TARGET`.
2. Ask the user to install and enable these community plugins (Settings, Community plugins, Turn on community plugins, Browse). Their settings are already in `.obsidian/plugins/<id>/data.json` and survive the install:

| Plugin | Plugin id | Why the vault needs it |
|---|---|---|
| Templater (SilentVoid) | `templater-obsidian` | Fills `_templates/` on note creation; folder templates for daily, projects, people, research, meetings, session logs |
| Dataview (Michael Brenan) | `dataview` | Queries over frontmatter (`type`, `tags`, `status`) |
| Calendar (Liam Cain) | `calendar` | Sidebar calendar that opens daily notes |
| Git (Vinzent) | `obsidian-git` | Commit and history from inside Obsidian; auto-backup is off by default |

   Core plugins are pre-set in `.obsidian/core-plugins.json` (Daily notes into `01-daily/` with `_templates/daily`, Templates, Backlinks, Graph, Properties, Bookmarks, Outline, Canvas, Bases; Sync off). The settings this kit tested against: Templater 2.18.1, Dataview 0.5.68, Calendar 1.5.10, Git 2.38.0; newer versions should work.
3. Ask the user to confirm all four show as enabled. Do not click through Obsidian's UI or trust dialogs for them.

Check: `ls "$TARGET/.obsidian/plugins/"*/main.js` lists four files once the user has installed them.

## Step 6: Git

```bash
cd "$TARGET"
git init -b main
git add -A
git commit -m "vault: initial scaffold"
```

A brand-new repo is the one time `git add -A` is fine; after this, commits go through `/checkpoint` with explicit paths. Do not add a remote or push unless the user asks; a vault is private by default.

Check: `git status --porcelain` prints nothing and `git log --oneline` shows one commit.

## Step 7: Claude Code

- Skills in `.claude/skills/` and subagents in `.claude/agents/` load automatically when Claude Code runs in `$TARGET`.
- `.claude/settings.json` holds two hooks and three deny rules. SessionStart asks Claude to run `/daily`; Stop adds a "pending vault changes" line to today's note when git has uncommitted work. The deny rules block `rm`, `git rm` and `unlink`, which enforces the no-hard-delete rule instead of only asking for it. Claude Code asks the user to trust the folder the first time; the hooks run only after that.
- Keep what loads every session small. `CLAUDE.md` and the files it `@`-imports load in full each session (Anthropic suggests under about 200 lines); state, people and repos are read on demand, and `/vault-doctor` flags the budget.
- Optional plugin: Superpowers (brainstorming, planning and debugging skills). In Claude Code: `/plugin install superpowers@claude-plugins-official`.
- Optional connectors, used if present and skipped if not: an issue tracker (Jira, Linear or GitHub Issues) for `/review` and `/standup`; a calendar for `/meeting-prep`. Connect them in Claude's connector settings.

Check: from `$TARGET`, `node .claude/skills/vault-query/vault-index.mjs summary .` prints note counts, and `node .claude/skills/vault-query/vault-index.mjs unresolved .` lists no dead links from `CLAUDE.md`, `_context/` or `_state/`.

## Step 8: Optional extras (offer them, don't do them unasked)

- **Semantic search:** install Ollama (https://ollama.com), then `ollama pull nomic-embed-text` and `node .claude/skills/vault-semantic-search/vault-embed.mjs build .`. Without it, every skill falls back to the lexical search.
- **Sync across devices:** keep the vault in iCloud Drive, Dropbox or Google Drive, or push the git repo to a **private** remote. With Google Drive or iCloud, mark the folder "available offline": files the client evicts to the cloud can make git hang.
- **Other AI agents (Codex, Cursor and similar):** they read `AGENTS.md`, and Claude Code reads `AGENTS.md` only when no `CLAUDE.md` exists. To share rules, put them in `AGENTS.md` and add the line `@AGENTS.md` to `CLAUDE.md`, rather than keeping two copies.
- **Scheduled runs:** `/vault-doctor` each weekday morning and `/review` each Monday, through Claude Code's scheduled tasks (`/schedule`) or the desktop app's scheduled tasks.

## Step 9: First session and hand-off

1. In `$TARGET`, start Claude Code and run `/daily`. Check that `01-daily/<today>.md` exists with Focus, Log and EOD sections.
2. Tell the user, briefly:
   - The two-line "how it works" above.
   - First things to fill in: `_context/about-me.md`, `_context/people.md`, `_context/repos.md` (if they code), a first project via a new folder in `02-projects/`.
   - The daily loop: start a session (the hook runs `/daily`), work, end with `/wrap-up`; run `/review` weekly.
   - `_context/preferences.md` starts with a few example rules. It grows as `/wrap-up` proposes rules from their corrections; they approve each one.
3. Report what you could not do or check (for example plugins not yet installed in Obsidian).

## Rules while setting up

- Never write outside `$TARGET`, and never overwrite existing files.
- Never push the vault to a remote, and never make it public.
- If any check fails, stop, show the output, and ask before continuing.
