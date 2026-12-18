# Skills Index

Vault skills live in `.claude/skills/<name>/SKILL.md`; type `/<name>` in Claude Code.

| Skill | When to use |
|-------|-------------|
| `/daily` | Start of a session: open or create today's note, summarise recent context |
| `/brain-dump` | Capture raw thoughts to `00-inbox/` fast |
| `/save-note` | Save structured information to the right folder with frontmatter and links |
| `/wrap-up` | End of a session: write the session log, update the daily note, propose preference updates |
| `/standup` | Draft a standup from daily notes, session logs and (optionally) the issue tracker |
| `/meeting-prep` | Prepare a meeting note from the calendar and related vault notes |
| `/review` | Weekly: refresh `_state/`, run the health check, rotate logs, propose preference updates |
| `/vault-doctor` | Daily two-minute freshness and hygiene check |
| `/checkpoint` | Group pending vault changes into logical git commits |
| `/rotate-session-logs` | Roll session logs older than 14 days into monthly summaries |
| `/vault-query` | Orphans, dead links, tags, backlinks, ranked full-text search |
| `/vault-semantic-search` | Meaning-based search through a local Ollama embedding model |

Subagents: `vault-librarian` (find where context lives), `vault-distiller` (compress long notes).
