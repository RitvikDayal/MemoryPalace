# Daily notes: agent rules

Loaded lazily when Claude reads any file inside `01-daily/`.

## Format

Every daily note has these core sections:

- `## Focus`: embeds `_state/todos#Today`
- `## Log`: append-only timeline of session summaries, notes created, significant events
- `## EOD`: end of day: wins, carry-forward, blockers

An optional scheduled morning digest may add `## Brief` under the title and, between Focus and Log, `## Calendar` or other digest sections. Interactive `/standup` and `/meeting-prep` print their output and don't store it here.

## When appending to today's daily note

- New session work: a one-line summary under `## Log`, with a `[[07-session-logs/YYYY-MM-DD-slug]]` link if a full log was written.
- Note creation: a link under `## Log` with a one-line description.
- Never rewrite earlier sections; a daily note is a timeline.

## Reading daily notes for context

- `/daily` reads today's note (or creates it from `_templates/daily.md`).
- Historical questions: read the newest 3-5 notes; older ones are snapshots, not the source of truth.
- For "what did I finish this week", prefer `_state/recently-completed.md` over scanning daily notes.
