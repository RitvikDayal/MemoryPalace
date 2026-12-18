---
name: brain-dump
description: Quick capture of raw thoughts to the inbox. Use when the user says "brain dump", "just capture this", "quick note", or gives unstructured thoughts they want saved.
---

# Brain Dump — Quick Capture

Capture raw input to the inbox with minimal processing.

## Steps

1. **Create a note** in `00-inbox/` with a descriptive filename based on the content (kebab-case, e.g. `idea-for-dashboard-refactor.md`).

2. **Use minimal frontmatter:**

```markdown
---
title: "(brief title from content)"
date: YYYY-MM-DD
type: inbox
tags: [idea]
---

(raw content from the user, lightly cleaned up but preserving their words and intent)
```

3. **Don't over-organize**: The whole point is speed. Don't create project folders, don't create linked notes, don't ask clarifying questions. Just capture it.

4. **Link from today's daily note** under `## Log`:
   - `- [[00-inbox/filename]] — quick capture`

5. **Confirm briefly**: "Captured to `00-inbox/filename.md` and linked from today's daily note."

The user's exact words matter more than clean formatting here. Preserve their phrasing.
