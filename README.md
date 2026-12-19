# MemoryPalace

A Claude Code skill that sets up a memory palace: an Obsidian vault Claude Code works in every day. It reads who you are and what you're working on at the start of each session, logs what happened at the end, and keeps its own context files current. Optionally it also sets up the power-user layer we use around it (status line, plugins, PR and code review workflows) and a fast zsh terminal.

You get an empty vault with:

- **Structure:** numbered folders for inbox, daily notes, projects, people, research, meetings, references, session logs and archive, plus `_context/`, `_state/`, `_templates/` and `_attachments/`.
- **Context Claude reads every session:** a thin `CLAUDE.md` router importing small, stable modules: about you, learned preferences, working principles, folder map and navigation rules. Conventions, the session protocol, people and current work are read on demand.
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

## Install

Pick one.

**Claude Code plugin.** In Claude Code, type:

```
/plugin marketplace add RitvikDayal/MemoryPalace
/plugin install memory-palace@memory-palace
```

**Skills CLI** (Claude Code and other agents):

```bash
npx skills add RitvikDayal/MemoryPalace
```

**By hand:**

```bash
git clone https://github.com/RitvikDayal/MemoryPalace.git
cp -R MemoryPalace/skills/memory-palace ~/.claude/skills/
```

## Use it

Start Claude Code anywhere and say:

> set up my memory palace in ~/MemoryPalace

or run `/memory-palace` (`/memory-palace:memory-palace` when installed as a plugin). Claude asks for your name, role, timezone and which optional parts you want, then:

| Part | What you get |
|---|---|
| **A. Vault** | The folders, context files, skills, subagents, hooks and templates above, with git initialised |
| **B. Obsidian plugins** | Step-by-step install of Templater, Dataview, Calendar and Git, with their settings already in place and a quick test for each |
| **C. Power-user layer** (optional) | Our Claude Code plugins and skills, the `pr-cycle`, `pr-review` and `handoff` skills, and the status line |
| **D. Terminal** (optional, macOS) | zsh with Oh My Zsh, an oh-my-posh prompt and lazy-loaded tools, about 0.1 s startup |

Every step has a check, and Claude stops on the first failure. It never overwrites an existing folder, and it asks before writing anything outside the vault.

## After setup

1. Fill in `_context/about-me.md` and `_context/people.md`.
2. Start each session with Claude Code in the vault folder; end it with `/wrap-up`.
3. Run `/review` once a week.

`_context/preferences.md` starts with a few example rules. It grows as `/wrap-up` proposes rules from your corrections, and you approve each one.

## Layout

```
.claude-plugin/                      plugin and marketplace manifests
skills/memory-palace/
  SKILL.md                           the setup instructions Claude follows
  vault-template/                    the empty vault; dot-claude, dot-obsidian, dot-gitignore
                                     and dot-trash become .claude, .obsidian, .gitignore and .trash
  power-user-guide/                  status line, plugin and skill inventory, workflows, our PR skills
  shell-setup/                       zshrc, oh-my-posh prompt, installer
```

The guides read fine on their own: [power-user guide](skills/memory-palace/power-user-guide/README.md), [shell setup](skills/memory-palace/shell-setup/README.md).

Credits: the working principles in `_context/core-principles.md` follow Andrej Karpathy's notes on LLM coding pitfalls, via [multica-ai/andrej-karpathy-skills](https://github.com/multica-ai/andrej-karpathy-skills).
