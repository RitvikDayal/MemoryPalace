---
name: wrap-up
description: End the current work session by creating a session log and updating the daily note. Use when the user says "wrap up", "done", "save session", "done for now", or "that's it".
disable-model-invocation: true
---

# Session Wrap-Up

End the current session by logging everything that happened.

## Steps

1. **Generate a session log filename**: Use the format `YYYY-MM-DD-descriptive-slug.md` where the slug is a 3-5 word kebab-case summary of the session's primary activity (e.g., `2026-03-31-vault-restructure-implementation.md`). Check `07-session-logs/` for today's date to avoid filename collisions.

2. **Create a session log** at `07-session-logs/YYYY-MM-DD-descriptive-slug.md`:

```markdown
---
title: "YYYY-MM-DD Descriptive Title"
date: YYYY-MM-DD
type: session-log
tags: [session-log]
---

# YYYY-MM-DD Descriptive Title

## What We Did
- (summarize the key activities from this session)

## Decisions
- (any decisions made, link to decision notes if created)

## Notes Created/Updated
- (list all vault notes created or modified with [[wikilinks]])

## Open Items
- [ ] (anything left unfinished or to follow up on)

## Next Session Context
(What should Claude know to pick up from here? Be specific -- mention file paths, ticket numbers, or where we left off.)
```

3. **Update today's daily note** (`01-daily/YYYY-MM-DD.md`):
   - Append a one-line session summary under `## Log`, linking the session log with `[[07-session-logs/YYYY-MM-DD-descriptive-slug]]`
   - Append a link under `## Log` for each note created, with a one-line description
   - Add wins and carry-forward items under `## EOD`
   - Section rules live in `01-daily/CLAUDE.md`; never rewrite earlier sections

4. **Update project `development.md` files**: For each project touched in this session, append a link to the session log under `## Related Sessions` in that project's `development.md`. Format: `- [[07-session-logs/YYYY-MM-DD-descriptive-slug]] -- one-line summary`. If the project doesn't have a `development.md` yet, create it with frontmatter per `_context/conventions.md` and a `## Related Sessions` section.

5. **Check if context modules need updates**: `CLAUDE.md` is a thin router, so never add content to it. If during this session you learned new preferences, new people, new project context, or the user's working style, propose specific diffs to `_context/preferences.md` (one terse line per rule, 8 KB ceiling, one in one out: each new rule names the rule it merges into or replaces; provenance goes to `_context/preferences-archive.md`), `_context/people.md`, or `_state/active-projects.md`.

6. **Confirm** with a brief message: what was logged, where, which project development.md files were updated, and any proposed context-module updates.
