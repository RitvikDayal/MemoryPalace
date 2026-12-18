---
name: daily
description: Create or open today's daily note and show a session start summary. Use at the beginning of any work session, or when the user says "start", "good morning", "let's go", or asks what's on today.
---

# Daily Note Setup

Create or open today's daily note and prepare for a work session.

## Steps

1. **Check today's daily note**: look for `01-daily/YYYY-MM-DD.md` (today's date). If it exists, read it. If not, create it in this format (the same sections as `_templates/daily.md`; `01-daily/CLAUDE.md` owns the format):

```markdown
---
title: "YYYY-MM-DD"
date: YYYY-MM-DD
type: daily
tags: [daily]
---

# YYYY-MM-DD

## Focus
![[_state/todos#Today]]

## Log
<!-- Append-only timeline: session summaries, notes created, significant events. -->

## EOD
- Wins:
- Carry forward:
- Blockers:
```

2. **Maintain the to-do list** (`_state/todos.md`, sections `## Today`, `## Later`, `## Done`). Edit only the lines named here:
   - Leave Today and Later as they are; unfinished items roll over by staying put.
   - For each P0/P1 row on the board in `_state/active-tickets.md` whose key appears nowhere in the file, append `- [ ] KEY short summary #claude` to the end of Today.
   - If today's note has a `## Calendar` table, append `- [ ] Prep: <meeting> at HH:MM #claude` to Today for each meeting that needs prep and isn't listed yet.
   - Move `- [x] ... ✅ YYYY-MM-DD` lines older than 14 days from Done to the end of `08-archive/todos/YYYY-MM.md` (by the done month; create the file with `type: reference` frontmatter if missing).
   - Never reorder, rename or remove an item without `#claude`, except archiving old Done items. Mention in the summary what was added or archived.

3. **Read the last 2-3 session logs** from `07-session-logs/` (sorted by filename, newest first). Look at the "Next Session Context" section of the newest one.

4. **Read `development.md` for recently active projects**: check which projects the recent session logs mention, then read their `development.md` for current working context.

5. **Read `_state/active-tickets.md` and `_state/active-projects.md`** for active tickets and projects (`CLAUDE.md` does not import them).

6. **Respond with a brief session start summary**:
   - What the last session was about
   - Current active tickets and projects
   - Open items carried forward
   - Ask: "What are we working on today?"

Keep the summary to 5-8 lines.
