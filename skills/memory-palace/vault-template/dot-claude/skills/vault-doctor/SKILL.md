---
name: vault-doctor
description: Fast (~2 min) vault freshness + hygiene check. Catches operational rot early — stale _state, aging inbox, pending git changes, Google Drive sync-conflict duplicates, root clutter, overdue rotation — without the full /review. Use when the user says "vault doctor", "quick health check", "is the vault fresh", or at the start of a day. Complements /review (weekly, heavy) — this is the daily pulse.
---

# Vault Doctor — daily freshness check

Cheap, read-only diagnosis. Report problems; fix only with approval (except: nothing here ever deletes — removal candidates go to `.trash/<date>-<reason>/` with a line in its `DELETED-MANIFEST.md`).

Run all checks from the vault root, then emit the scorecard.

## Checks

1. **_state freshness** — `git log -1 --format=%cs -- _state/ 2>/dev/null` and mtimes of `_state/*.md`. FLAG if `active-tickets.md` older than 7 days.
2. **Git backlog** — `git status --porcelain | wc -l` and days since last commit (`git log -1 --format=%cr`). FLAG if >50 pending changes or >7 days since last commit → suggest `/checkpoint`.
3. **Drive sync conflicts** — `find . -path ./.git -prune -o \( -name "*(1)*" -o -name "* 2" -o -name "* 2.*" \) -print | grep -v .obsidian`. FLAG any hit (Google Drive forks these silently; diff against canonical before resolving).
4. **Root clutter** — `ls` the vault root. FLAG any file that isn't `CLAUDE.md` or a known folder (images → `_attachments/`, logs/debris → `08-archive/debug-artifacts/`).
5. **Inbox aging** — count `00-inbox/*.md` and their mtimes. FLAG if >10 items or anything >21 days old.
6. **Rotation due** — read `07-session-logs/_monthly/_last-run.md`; count `07-session-logs/*.md`. FLAG if any live log has a date prefix older than 21 days (weekly rotation keeps 14 days live, plus a week's slack).
7. **Review due** — newest file in `06-references/vault-health/`. FLAG if >10 days old → suggest `/review`.
8. **Index freshness** — `node .claude/skills/vault-query/vault-index.mjs check .` (exit 1 = stale; queries auto-rebuild, so this is informational).
9. **Hot-context budget** — `wc -lc` on `CLAUDE.md` plus every file it `@`-imports (imports load in full each session), plus `_state/active-tickets.md` and `_state/active-projects.md` (read by `/daily`). FLAG if `preferences.md` >8 KB (provenance belongs in [[preferences-archive]]), the imported set is over ~200 lines, or the whole set is over 45 KB.

## Output

A compact scorecard — one line per check, `OK` or `WARN` (no emojis), then a "Do next" list of at most 3 actions ranked by impact. If everything is green say so in one line. Append the scorecard's one-line summary to today's daily note under `## Log`.

Never auto-fix; propose. Exception: if today's daily note is missing, creating it is fine.
