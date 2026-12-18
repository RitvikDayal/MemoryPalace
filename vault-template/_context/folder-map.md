# Folder Map

| Folder | What goes here |
|--------|----------------|
| `_context/` | Stable brain modules: identity, preferences, conventions, people, tools. `CLAUDE.md` imports a small core every session; the rest is read on demand. |
| `_state/` | Volatile state: active tickets, active projects, recently completed, to-dos. Rewritten by `/review`. |
| `_state/todos.md` | Workday to-do list with `## Today`, `## Later`, `## Done`. Items Claude adds carry `#claude`; Claude never edits items without it. |
| `00-inbox/` | Brain dumps, quick captures, unsorted stuff. |
| `01-daily/` | One note per day. |
| `02-projects/` | One subfolder per project with `_index.md` (lean hub) and `development.md` (working context, created on demand). Long plans/designs live in `_plans/`. |
| `03-people/` | One note per person. `_index.md` is the roster. |
| `04-research/` | Standalone research on a topic. `_index.md` is the topic map. |
| `05-meetings/` | Meeting notes. Never commit recordings. |
| `06-references/` | Long-lived reference material (tools, processes, guides). `_index.md` lists them. |
| `07-session-logs/` | Claude session summaries. Newest 14 days live here; older ones roll into `_monthly/`. |
| `08-archive/` | Completed or stale items. |
| `_templates/` | Templater templates for Obsidian. |
| `_attachments/` | Images and binary embeds. **Nothing but `CLAUDE.md` and folders lives at the vault root.** |
| `.trash/` | Deletion staging; see `CLAUDE.md` hard rules. |
| `.claude/skills/` | Slash-command skills for this vault. |
| `.claude/agents/` | Subagents: `vault-librarian` (retrieval), `vault-distiller` (compression). |

`06-references/vault-health/` holds the 4 newest weekly health reports (older ones move to `08-archive/`).
