---
name: save-note
description: Save structured information to the correct vault location. Use when the user says "save this", "note this", "remember this", "log this", or when context from a conversation should be persisted as a vault note.
---

# Save Note — Structured Capture

Determine the right note type from context and save it properly.

## Steps

1. **Determine note type** from the content:
   - Researching a topic → `04-research/topic-name.md` (type: research)
   - Made a decision → `04-research/decision-title.md` or inside a project folder (type: decision)
   - Person mentioned → `03-people/firstname-lastname.md` (type: person)
   - Meeting related → `05-meetings/topic-name.md` (type: meeting)
   - Reference material → `06-references/topic.md` (type: reference)
   - Project related → `02-projects/descriptive-name/` (type: project)
   - Unclear → `00-inbox/` (type: inbox)

   **Naming rule:** Always use meaningful, descriptive kebab-case names. Dates belong in frontmatter, not filenames. The only exceptions are daily notes (`YYYY-MM-DD.md`) and session logs (`YYYY-MM-DD-descriptive-slug.md`) where the date IS the identity. For meetings with recurring topics, append the date only to disambiguate (e.g., `sprint-review-2026-03-12.md`).

2. **Create the note** with proper frontmatter:
   - Include `title`, `date`, `type`, `tags`
   - Add `project:` field linking to the parent project if applicable
   - Add `people:` field linking to any people involved

3. **Use [[wikilinks]]** for all internal references. If a linked note doesn't exist yet, that's fine — Obsidian will create a dead link that can be filled later.

4. **Link from today's daily note** under `## Log`, with a one-line description.

5. **Link from any related project** `_index.md` if the note relates to an active project. For a new note in `03-people/`, `04-research/` or `06-references/`, add a row to that folder's `_index.md`; for a new person, also add a row to `_context/people.md`.

6. **Confirm**: "Saved to [path] and linked from today's daily note."
