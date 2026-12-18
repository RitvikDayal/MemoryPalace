# Session logs — agent rules

Loaded lazily when Claude reads any file inside `07-session-logs/`.

## Read policy

- **Default:** newest 3 files only. They hold the most relevant recent context.
- **Sorted by filename descending** (filename IS the date prefix).
- Older logs get rolled up by `/rotate-session-logs` into `_monthly/YYYY-MM.md` one-line summaries. Read the monthly rollup instead of scanning individual old logs.
- Hit a specific session log directly only if you have its exact name (e.g. from a daily-note link).

## Rotation

Any file in this folder with a date prefix older than 14 days is a candidate for rotation. The weekly `/review` runs `/rotate-session-logs` whenever there is one; `_monthly/_last-run.md` records each run.

After rotation:
- Rolled-up entries: one line per session — date + slug + 1-sentence takeaway
- Original files are moved to `_monthly/_archive/YYYY-MM/` (not deleted — still grep-able if needed)

## Writing new session logs

- Filename: `YYYY-MM-DD-descriptive-slug.md` (today's date + kebab-case slug; no numeric suffix)
- Frontmatter: `type: session-log`, `tags: [session-log]`
- Sections: `## What We Did`, `## Decisions`, `## Notes Created/Updated`, `## Open Items`, `## Next Session Context`
- Link FROM today's `01-daily/` note under `## Log`
- Link TO any project `_index.md` or `development.md` that was touched
