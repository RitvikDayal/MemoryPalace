# Obsidian second brain for Claude Code

A setup kit for an Obsidian vault that Claude Code works in every day. It reads who you are and what you're working on at the start of each session, logs what happened at the end, and keeps its own context files current.

You get an empty vault with:

- **Structure:** numbered folders for inbox, daily notes, projects, people, research, meetings, references, session logs and archive, plus `_context/`, `_state/`, `_templates/` and `_attachments/`.
- **Context Claude reads every session:** a thin `CLAUDE.md` router importing small modules: about you, learned preferences, working principles, conventions, folder map, navigation rules, session protocol, current tickets and projects.
- **12 vault skills:** `/daily`, `/wrap-up`, `/save-note`, `/brain-dump`, `/standup`, `/meeting-prep`, `/review`, `/vault-doctor`, `/checkpoint`, `/rotate-session-logs`, `/vault-query`, `/vault-semantic-search`.
- **2 subagents:** `vault-librarian` (finds where context lives) and `vault-distiller` (compresses long notes).
- **Hooks and guards:** session start runs `/daily`; session stop flags uncommitted vault changes in today's note; deny rules block `rm`, `git rm` and `unlink` so nothing is hard-deleted.
- **A small always-loaded core:** only stable context is imported each session; state, people and repos are read on demand, following Anthropic's context-engineering guidance.
- **Obsidian config:** Templater with folder templates, Dataview, Calendar and Git settings, core plugins and daily notes pre-set.
- **Search tools:** a zero-dependency Node index for backlinks, orphans, dead links, tags and ranked full-text search; optional semantic search through a local Ollama model.

```mermaid
flowchart LR
  A[Session starts] -->|hook| B["/daily"]
  B --> C[Work: /save-note, /brain-dump, /meeting-prep]
  C --> D["/wrap-up: session log + rule proposals"]
  D --> E[_context and _state stay current]
  E -->|weekly| F["/review"]
  F --> A
```

## Requirements

- [Claude Code](https://claude.com/claude-code)
- [Obsidian](https://obsidian.md)
- git, and Node.js 18 or newer

## Use it

**As a skill (recommended).** Copy this folder into your personal skills directory, then ask Claude Code:

```bash
git clone https://github.com/RitvikDayal/obsidian-second-brain-setup.git ~/.claude/skills/obsidian-second-brain-setup
```

> set up my second brain in ~/SecondBrain

**As a one-off prompt.** Clone the repo anywhere, open Claude Code in it, and say:

> Follow SKILL.md to set up a vault at ~/SecondBrain

Claude asks for your name, role and timezone, copies `vault-template/` into the new folder, fills in your details, initialises git, and walks you through installing the four Obsidian plugins. Every step has a check, and it stops on the first failure. It never overwrites an existing folder.

## After setup

1. Fill in `_context/about-me.md` and `_context/people.md`.
2. Start each session with Claude Code in the vault folder; end it with `/wrap-up`.
3. Run `/review` once a week.

`_context/preferences.md` starts with a few example rules. It grows as `/wrap-up` proposes rules from your corrections, and you approve each one.

## Beyond the vault

[power-user-guide/](power-user-guide/README.md) covers the rest of the setup: the status line (with a screenshot), every plugin and skill we use with install commands, and the coding, code review, brainstorming and debugging workflows, including our `pr-cycle` and `pr-review` skills.

## Terminal

[shell-setup/](shell-setup/README.md) is the zsh setup we run Claude Code in: Oh My Zsh with autosuggestions and syntax highlighting, an oh-my-posh prompt, lazy-loaded pyenv and nvm, and aliases for two Claude Code accounts. One script installs it.

## Layout of this kit

```
SKILL.md          the setup instructions Claude follows
vault-template/   the empty vault; dot-claude, dot-obsidian, dot-gitignore
                  and dot-trash become .claude, .obsidian, .gitignore and .trash
power-user-guide/ status line, plugin and skill inventory, workflows, our PR skills
shell-setup/      zsh: Oh My Zsh, oh-my-posh prompt, fast-startup zshrc, installer
```

Credits: the working principles in `_context/core-principles.md` follow Andrej Karpathy's notes on LLM coding pitfalls, via [multica-ai/andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills).
