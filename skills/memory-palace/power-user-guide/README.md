# Claude Code power-user guide

Everything beyond the vault: the status line, every plugin and skill we run, and the workflows for building, reviewing and debugging code with Claude Code. The MemoryPalace skill walks through all of this for you (say "set up the power-user layer"); this page is the manual version.

| Read | For |
|---|---|
| [workflows.md](workflows.md) | How we go from idea to merged PR, review other people's code, debug, and write. **Start here.** |
| [plugins-and-skills.md](plugins-and-skills.md) | Every plugin, skill and connector, with install commands and what each is for. |
| [statusline/](statusline/README.md) | The three-line status line (context, usage bars, reset times): screenshot, how it works, install. |
| [skills/](skills/) | Our own `pr-cycle`, `pr-review` and `handoff` skills, ready to copy into `~/.claude/skills/`. |

## Setup order

1. **Vault:** install the MemoryPalace skill and ask Claude Code to set up your memory palace.
2. **Daily-driver plugins:** Superpowers, Ponytail and Codex, plus the `de-slop` skill. Install commands are in [plugins-and-skills.md](plugins-and-skills.md).
3. **Our skills:**
   ```bash
   cp -R skills/* ~/.claude/skills/   # run from this folder; skip any name you already have
   ```
4. **Status line:** follow [statusline/README.md](statusline/README.md).
5. **Precedence:** in `~/.claude/CLAUDE.md`, say that your own rules outrank plugin instructions, so ponytail's "shortest diff" never overrides a planned PR stack or a test you asked for.
6. **Connectors** (optional): issue tracker, Slack, calendar and Google Workspace in claude.ai's connector settings.
7. **Use it for a week, then add more.** Every installed skill's description sits in context all the time, so install what you'll use.

## The loop, in one picture

```mermaid
flowchart LR
  S["Session start: /daily"] --> B["brainstorming, then writing-plans"]
  B --> P["Plan review: ponytail lens"]
  P --> C["Build: TDD in a worktree"]
  C --> G["Gates: sweep, /ponytail-review, de-slop, Codex"]
  G --> R["PR and review loop: /pr-cycle"]
  R --> V["Verified running"]
  V --> W["/wrap-up: session log and new rules"]
  W --> S
```

Corrections you give Claude become one-line rules in `_context/preferences.md` through `/wrap-up`, so the setup gets better the more you use it.
