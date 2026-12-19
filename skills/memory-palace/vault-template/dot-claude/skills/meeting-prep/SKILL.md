---
name: meeting-prep
description: Prepare for an upcoming meeting by pulling calendar details, related vault notes, and issue-tracker context. Use when the user says "prep for meeting", "meeting prep", "prepare for my call", or "what's my next meeting".
disable-model-invocation: true
argument-hint: "[meeting name or time, e.g. 'sprint review' or '2pm']"
---

# Meeting Prep

Prepare context for an upcoming meeting.

## Steps

1. **Find the meeting**: Use the Calendar MCP connector to list today's events. If `$ARGUMENTS` is provided, match it to a specific meeting by name or time. If no argument, use the next upcoming meeting.

2. **Extract meeting details**:
   - Title, time, duration
   - Attendees (list names and emails)
   - Description/agenda if available
   - Meeting link (Google Meet, Zoom, etc.)

3. **Pull related vault context**:
   - Dispatch the `vault-librarian` subagent with the meeting title and attendee names (per `_context/agent-navigation.md`, no direct file scanning). Point it at `03-people/_index.md`, the related project `_index.md` files, `05-meetings/` and recent session logs. Read only its top hits.

4. **Pull issue-tracker context** if the meeting seems work-related:
   - Tickets assigned to the user that match the meeting topic
   - Recently updated tickets in relevant projects

5. **Create a meeting note** at `05-meetings/meeting-topic.md` (use descriptive name, not date-prefixed; add date suffix only for recurring meetings like `sprint-review-2026-03-12.md`):

```markdown
---
title: "Meeting Topic"
date: YYYY-MM-DD
type: meeting
project: (link if applicable)
people:
  - [[03-people/attendee-name]]
tags: [meeting]
---

# Meeting Topic

## Details
- **Time:** HH:MM - HH:MM (local time)
- **Attendees:** names
- **Link:** meeting URL

## Context
(relevant vault notes, tracker tickets, previous meetings summarized here)

## Agenda
(from calendar description, or leave blank)

## Notes
-

## Action Items
- [ ]
```

6. **Link from today's daily note**.

7. **Present a brief prep summary**: meeting details, key context points, and a link to the meeting note.
