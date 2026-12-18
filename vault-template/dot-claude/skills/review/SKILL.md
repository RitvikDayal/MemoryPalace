---
name: review
description: Weekly vault review. Refreshes _state/ files (from the issue tracker if one is connected), runs the vault-query health check, rotates session logs older than 14 days, and proposes preferences updates. Use when the user says "review", "weekly review", "update brain", or "refresh context".
disable-model-invocation: true
---

# Weekly Review

Keeps the vault honest. Run weekly.

## Steps

### 1. Scan recent notes

- `find . -type f -name "*.md" -mtime -7` across the vault.
- Count new notes per folder (`00-inbox/`, `01-daily/`, `04-research/`, `07-session-logs/`, ...).

### 2. Refresh `_state/active-tickets.md`

- If an issue-tracker connector (Jira, Linear, GitHub Issues) is connected, list the owner's open tickets (for Jira: `assignee = currentUser() AND status NOT IN (Done, Closed) ORDER BY updated DESC`).
- Rewrite `_state/active-tickets.md` as the hot board, keeping its shape: `## Headline`, `## Not in the tracker (vault only)`, `## The board`. The board keeps only P0/P1 and In Progress rows.
- Write P2/P3 and epic rows to `_state/ticket-backlog.md`. Track only the owner's own tickets.
- Preserve every `## Not in the tracker (vault only)` entry and every entry in `_state/vault-only-followups.md`; drop one only when its note says it is resolved. Only P1-or-higher items stay in active-tickets; the rest live in `vault-only-followups.md`.
- No tracker connected: refresh the board from the past week's session logs and daily notes instead, and say so in the report.

### 3. Refresh `_state/active-projects.md`

- List every `02-projects/<name>/_index.md` with `status: active` in frontmatter.
- One bullet per project: `[[02-projects/<name>/_index|Name]]: Active: <current work, one line>`.

### 4. Move recently completed work into `_state/recently-completed.md`

- Anything closed in the last 7 days that was on the board: append to the top with its completion date.
- Entries older than 60 days roll into a yearly summary at the bottom.

### 5. Run the vault-query health check

Invoke the `vault-query` skill (it refreshes `.vault-index.json` first):

- `orphans`: flag any orphan that isn't an expected top-level index
- `unresolved`: flag dead wikilinks, especially any in `CLAUDE.md`, `_context/`, `_state/`
- `tags`: flag drift from the canonical list in `_context/conventions.md`
- `stale-logs 14`: candidates for rotation
- `stranded`: `02-projects`/`04-research`/`06-references` notes unreachable from the index chain. **Report only**: propose linking each from its parent `_index.md`; never auto-edit notes.

Save the full report to `06-references/vault-health/vault-health-YYYY-MM-DD.md` (keep the 4 newest there; older reports move to `08-archive/`) and append a 3-line summary to today's daily note under `## Log`.

### 5b. Refresh the embedding index (if Ollama is reachable)

- `node .claude/skills/vault-semantic-search/vault-embed.mjs status .`: if reachable and anything is stale or new, run `build` (incremental). If unreachable, skip and note it in the report.

### 6. Rotate session logs

- If any live log in `07-session-logs/` has a date prefix older than 14 days, run `/rotate-session-logs`. Otherwise say so in the report.

### 7. Propose preferences updates and enforce the hot-file budget

- Read the last 7 days of session logs for durable rules the owner stated or implied.
- Propose additions to `_context/preferences.md` as a diff; never write without approval.
- **Budget:** `wc -c _context/preferences.md`. Over 8 KB: propose moving the stories behind the largest rules to `_context/preferences-archive.md`, keeping one terse line per rule hot.

### 8. Suggest archiving

- `00-inbox/` items older than 7 days: propose moving to the right folder or `08-archive/`.
- `02-projects/<name>/` with `status: stale` for 30+ days: propose archiving.

### 9. Report

One concise summary:

- Notes created this week (count by folder)
- Tickets refreshed (hot board / backlog / completed), or "no tracker connected"
- `_state/` files rewritten
- Vault health: N orphans, M unresolved, K tag drift, L stale session logs
- Preference diffs proposed
- Archive candidates

### 10. Commit via /checkpoint

Run `/checkpoint` to group the pending changes into logical commits with explicit paths. Interactive runs commit; scheduled runs only print the plan.
