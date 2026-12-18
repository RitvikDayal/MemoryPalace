# {{NAME}}'s Second Brain

> This is a thin router. Content lives in `_context/` (stable) and `_state/` (volatile). Update the source modules; never inline content here.

---

## Hard rules (never violate)

- **Never hard-delete vault files.** Removal candidates go to `.trash/<date>-<reason>/` plus a line in `.trash/DELETED-MANIFEST.md`. The owner empties `.trash/` after review.
- **Never post, send or publish anything on the owner's behalf** (Slack, email, comments, issues) without an explicit "yes, send" in chat.
<!-- Add your own non-negotiable rules here. Keep each to one bullet. -->

## Identity & preferences (stable, read every session)
@_context/about-me.md
@_context/preferences.md

## Core agent principles (how to work, read every session)
@_context/core-principles.md

## Conventions
@_context/conventions.md
@_context/folder-map.md

## Navigation
@_context/agent-navigation.md

## Session protocol
@_context/session-protocol.md

---

## Current state (volatile, refreshed weekly by /review)
@_state/active-tickets.md
@_state/active-projects.md

## People and repos (refreshed monthly)
@_context/people.md
@_context/repos.md

---

## Load on demand (do NOT inline; read when the task needs it)

- **Domain-specific preferences and the stories behind rules:** `_context/preferences-archive.md`
- **Per-project context:** `02-projects/<name>/_index.md`, then `development.md`, then specific sub-notes
- **Historical plans/designs:** `02-projects/<name>/_plans/_summary.md` before any full plan file
- **Research:** `04-research/_index.md`, then the topic note
- **People beyond the roster:** `03-people/_index.md`
- **References and setup guides:** `06-references/_index.md`
- **Recent work:** newest 3 files in `07-session-logs/`, plus any linked from today's daily note
- **Ticket backlog (P2/P3, epics):** `_state/ticket-backlog.md` during /review and planning
- **Completed work history:** `_state/recently-completed.md`, only when asked "what did I finish?"
- **Older session logs:** `07-session-logs/_monthly/YYYY-MM.md`
- **Skill catalogue:** `_context/skills-index.md`
- **Tech stack and tools:** `_context/tech-stack.md`
