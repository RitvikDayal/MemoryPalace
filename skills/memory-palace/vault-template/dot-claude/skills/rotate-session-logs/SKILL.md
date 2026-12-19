---
name: rotate-session-logs
description: Weekly rotation of session logs older than 14 days into monthly rollups. Use when the user says "rotate session logs", "archive old sessions", or when the weekly /review finds live logs older than 14 days.
disable-model-invocation: false
---

# Rotate Session Logs

Bound the cost of scanning `07-session-logs/` by rolling up older entries into one-line-per-session monthly summaries.

## Policy

- **Active window:** 14 days. Anything older is a rotation candidate.
- **Rollup granularity:** one markdown file per calendar month at `07-session-logs/_monthly/YYYY-MM.md`
- **Original files:** moved to `07-session-logs/_monthly/_archive/YYYY-MM/<original-filename>` (not deleted — still grep-able for deep dives)

## Steps

1. **Detect candidates**
   - `find 07-session-logs -maxdepth 1 -type f -name "*.md" -mtime +14`
   - OR: filename date-prefix comparison against today − 14 days
   - Exclude `CLAUDE.md`, `README.md`, anything without a `YYYY-MM-DD-` prefix

2. **Check last rotation date**
   - Read the last dated entry in `07-session-logs/_monthly/_last-run.md` (not folder mtimes; rollups get edited between runs)
   - If it already ran today, SKIP unless the user explicitly ran `/rotate-session-logs`. There is no 30-day gate; the weekly `/review` drives the cadence.
   - Record date of this rotation run at the bottom of `_monthly/_last-run.md`

3. **Group candidates by month**
   - Key: `YYYY-MM` from filename prefix
   - Collate files into month-buckets

4. **Write rollup per month**
   - For each month bucket, create or append to `07-session-logs/_monthly/YYYY-MM.md`
   - Format:
     ```markdown
     ---
     title: "Session Log Rollup — YYYY-MM"
     date: YYYY-MM-DD
     type: reference
     tags: [reference, session-log, rollup]
     ---

     # YYYY-MM — Session Log Rollup

     One-line-per-session summaries. Original full logs archived at `_archive/YYYY-MM/`.

     | Date | Slug | Takeaway |
     |------|------|----------|
     | 2026-MM-DD | slug | 1-sentence takeaway extracted from the session's "Next Session Context" or "What We Did" section |
     ```
   - Extract takeaway: read each session log's `## Next Session Context` first; fallback to first line of `## What We Did`

5. **Move originals**
   - First, flag any candidate whose basename also exists elsewhere in the vault (the link resolver's archive fallback skips shared basenames). After moving it, repoint its `[[07-session-logs/<slug>]]` links to the full `07-session-logs/_monthly/_archive/YYYY-MM/<slug>` path.
   - `mkdir -p 07-session-logs/_monthly/_archive/YYYY-MM/`
   - `git mv` each rotated file into the archive folder (preserves git history)

6. **Update daily note**
   - Append to today's `01-daily/YYYY-MM-DD.md` under `## Log`:
     "Rotated N session logs spanning `2026-MM` through `2026-MM`. See [[07-session-logs/_monthly/YYYY-MM|rollup]]."

7. **Report**
   - How many files rotated per month
   - Any files skipped and why (e.g. already in `_monthly/`, no date prefix)
   - Next rotation trigger: the next weekly `/review`

## Safety

- NEVER delete a session log. Only move. Archive folder is the final resting place.
- Commit through `/checkpoint`, not ad hoc: interactive runs commit (explicit paths, never `git add -A`); unattended runs print the plan only.
- If `git mv` fails (file not tracked), fall back to `mv` + flag that the file wasn't in git before.
