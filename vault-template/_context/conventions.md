# Vault Conventions

**All files in this vault follow these rules.**

## Frontmatter (YAML)

Every note gets frontmatter:

```yaml
---
title: "Note title"
date: YYYY-MM-DD
type: daily | project | person | meeting | research | decision | session-log | reference | inbox
tags: []
---
```

## Linking

- Use `[[wikilinks]]` for all internal references.
- When a note mentions another note, link it.
- Obsidian shows backlinks automatically; the more you link, the better the graph.

## Tags

Use these; don't invent new top-level tags:

`#project` `#research` `#decision` `#meeting` `#person` `#reference` `#session-log` `#daily` `#todo` `#idea` `#work` `#personal`

Project- or topic-specific sub-tags are allowed alongside these as discovery aids.

## File naming

| Type | Pattern | Example |
|------|---------|---------|
| Daily | `YYYY-MM-DD.md` | `2026-03-13.md` |
| Project folder | `descriptive-kebab-case/` | `website-redesign/` |
| Project index | `_index.md` inside the project folder | `website-redesign/_index.md` |
| Project dev context | `development.md` inside the project folder | `website-redesign/development.md` |
| Person | `firstname-lastname.md` | `jane-doe.md` |
| Meeting | `topic-name.md` | `sprint-review-2026-03-12.md` |
| Session log | `YYYY-MM-DD-descriptive-slug.md` | `2026-03-30-launch-checklist.md` |
| Research | `topic-name.md` | `vector-database-options.md` |
| Decision | `decision-title.md` | `use-postgres-for-search.md` |

Dates go in frontmatter, not filenames, except daily notes and session logs, where the date is the identity. For meetings, append a date only to tell recurring ones apart.
