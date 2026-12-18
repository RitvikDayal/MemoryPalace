# Plugins, skills and connectors

Everything installed in this Claude Code setup, grouped by what it's for, with install commands. **Daily drivers** are marked; the rest are situational. Install the daily drivers first, use them for a week, then add more. Every skill's name and description sits in context all the time, so unused ones cost you.

Plugins are installed from inside Claude Code with `/plugin`. A plugin from the official marketplace needs only the install line; others need their marketplace added once first.

## Claude Code plugins

### Thinking and process

| Plugin | Install | What we use it for |
|---|---|---|
| **Superpowers** (daily driver) | `/plugin install superpowers@claude-plugins-official` | The backbone of the coding workflow: `brainstorming` before any new feature, `writing-plans`, `executing-plans` / `subagent-driven-development`, `test-driven-development`, `systematic-debugging`, `verification-before-completion`, `requesting-code-review` / `receiving-code-review`, `using-git-worktrees`, `finishing-a-development-branch`, `dispatching-parallel-agents`, `writing-skills`. |
| **Ponytail** (daily driver) | `/plugin marketplace add DietrichGebert/ponytail` then `/plugin install ponytail@ponytail` | "The best code is the code never written." Always-on mode that pushes for the smallest complete change, plus `/ponytail-review` (a pre-review pass that hunts bugs and code that shouldn't exist) and `/ponytail-audit` (whole-repo audit). Set its precedence below your own rules; see [workflows](workflows.md#rules-that-make-it-work). |

### Code review

| Plugin | Install | What we use it for |
|---|---|---|
| **Codex** (daily driver) | `/plugin marketplace add openai/codex-plugin-cc` then `/plugin install codex@openai-codex` | A second model as the independent review gate (`codex exec review --base <branch>`), plus `/codex:rescue` when Claude is stuck. Needs the Codex CLI (`npm i -g @openai/codex`) and an OpenAI login. |
| **CodeRabbit** | `/plugin install coderabbit@claude-plugins-official` | Run CodeRabbit locally before pushing, and `coderabbit:autofix` to turn its PR threads into a fix plan. Needs the CodeRabbit CLI and an account. |
| **GitHub** | `/plugin install github@claude-plugins-official` | GitHub MCP. We mostly use the `gh` CLI instead; it's more reliable. |

### Browser and front end

| Plugin | Install | What we use it for |
|---|---|---|
| **Playwright** | `/plugin install playwright@claude-plugins-official` | Drive a real browser to check that UI changes actually render. |
| **Chrome DevTools MCP** | `/plugin install chrome-devtools-mcp@claude-plugins-official` | Console, network, performance traces and Lighthouse on a page. |
| **Browser Use** | `/plugin install browser-use@claude-plugins-official` | Scripted browsing in your own Chrome or a cloud browser. |
| **Frontend Design** | `/plugin install frontend-design@claude-plugins-official` | Better-looking UI output. |

### Understanding code and APIs

| Plugin | Install | What we use it for |
|---|---|---|
| **Understand Anything** | `/plugin marketplace add Lum1104/Understand-Anything` then `/plugin install understand-anything@understand-anything` | Builds a knowledge graph of an unfamiliar codebase, with a dashboard, guided tours and diff explanations. |
| **Postman** | `/plugin install postman@claude-plugins-official` | API design, mocking and testing, with collections kept beside the code. |
| **Swift LSP** | `/plugin install swift-lsp@claude-plugins-official` | Language-server support for Swift. Add the LSP plugin for your own language instead (for example `pyright-lsp`). |

### Installed per project only

These are enabled in individual projects rather than everywhere: `context7` (current library docs), `code-review`, `code-simplifier`, `feature-dev`, `commit-commands`, `claude-md-management`, `skill-creator`, `hookify` (writes hooks from a description), `serena` (semantic code navigation), `pyright-lsp`, `slack`, `pagerduty`, `data`, and `claude-mem` (`/plugin marketplace add thedotmack/claude-mem`; persistent memory across sessions). Install one in a project with `/plugin install <name>@claude-plugins-official`, then choose project scope.

## Standalone skills

Skills that aren't part of a plugin, installed into `~/.claude/skills/`. The `npx skills` CLI (from vercel-labs/skills) installs them from GitHub.

| Skill(s) | Source | Install | What we use it for |
|---|---|---|---|
| **de-slop** (daily driver) | isatimur/de-slop | `npx skills add isatimur/de-slop` | Edits AI-sounding prose (PR descriptions, docs, comments) into plain writing without changing the meaning. Runs before every review and before posting anything. |
| **humanizer** | blader/humanizer | `npx skills add blader/humanizer` | Second pass on writing other people read. |
| **impeccable** design set: `frontend-design`, `polish`, `critique`, `audit`, `harden`, `clarify`, `distill`, `normalize`, `adapt`, `animate`, `bolder`, `quieter`, `colorize`, `delight`, `extract`, `onboard`, `optimize`, `teach-impeccable` | pbakaus/impeccable | `npx skills add pbakaus/impeccable` | UI design reviews and fixes. Start with `teach-impeccable` once per project, then `critique` / `polish`. |
| **find-skills** | vercel-labs/skills | `npx skills add vercel-labs/skills` | "Is there a skill for X?" |
| `react-best-practices`, three.js skills | public skill repos | `npx skills find <topic>` | Domain guidance, only where you work in that stack. |

## Our own skills (shipped in this folder)

| Skill | What it does | Install |
|---|---|---|
| [`pr-cycle`](skills/pr-cycle/SKILL.md) | Our full PR protocol: plan review, build, pre-PR gates, independent review, de-slop, open, review loop, verified-running gate, handover. | `cp -R skills/pr-cycle ~/.claude/skills/` |
| [`pr-review`](skills/pr-review/SKILL.md) | Reviews someone else's PR (as an unsubmitted draft you check first) or your own branch (as a local fix list), with gates, parallel reviewers and verified findings. | `cp -R skills/pr-review ~/.claude/skills/` |
| [`handoff`](skills/handoff/SKILL.md) | Compacts the session into a handoff document so a fresh session can pick up the work. | `cp -R skills/handoff ~/.claude/skills/` |

The vault skills (`/daily`, `/wrap-up`, `/review` and the rest) come with the vault from this repo's main `SKILL.md`.

## Connectors (MCP servers)

Connected through claude.ai's connector settings, so they work in Claude Code, the desktop app and the web alike. Skills use them when present and skip them when not.

| Connector | Used by |
|---|---|
| Issue tracker (we use Jira and Confluence through the Atlassian connector) | `/review`, `/standup`, filing tickets for PRs |
| Slack | Reading threads for context; drafting messages (never sent without an explicit "yes, send") |
| Gmail, Google Calendar, Drive, Docs, Sheets | `/meeting-prep`, morning digests, reading shared docs |
| Context7 | Current library documentation before writing code against a library |
| PagerDuty | On-call context |

## Settings worth copying

In `~/.claude/settings.json`:

| Setting | Our value | Why |
|---|---|---|
| `model` | `opus` | Strongest model for planning and review. |
| `effortLevel` | `xhigh` | More thinking by default; drop it for quick sessions. |
| `theme` | `dark-ansi` | Uses your terminal's own colours. |
| `statusLine` | see [statusline](statusline/README.md) | Context and usage at a glance. |

Hooks we run:
- **Session start and stop** in the vault (shipped with the vault).
- **A pre-publish jargon check:** a PreToolUse hook on the Slack-send and publish tools. It lists internal project terms in the outgoing text and asks before sending, so messages read clearly to people outside the code.
- **A pre-edit guard for one codebase:** blocks edits that add change-history comments or copy a helper that already exists. The pattern is generic: a PreToolUse hook on `Edit|Write` that exits with code 2 and a reason blocks the edit and tells Claude why.
- **Terminal tab status:** a small binary that colours the iTerm tab by session state (working, waiting, done). Personal tooling, not shipped.
