---
name: vault-query
description: Graph-aware vault queries via a local machine-queryable index (.vault-index.json), plus ranked full-text search. Use when the user asks about orphan notes, dead wikilinks, tag counts or drift, backlinks for a note, stale session logs — or to FIND notes on a topic ("search the vault for X") where the index chain doesn't reach. Also use during /review as a weekly health-check. Builds/refreshes the index on demand; falls back to the Obsidian CLI or grep.
disable-model-invocation: false
---

# Vault Query

Graph-aware queries against the Obsidian vault. The engine is **`vault-index.mjs`**
(in this skill dir) — a **zero-dependency Node CLI**. It builds a local
`.vault-index.json` holding per-note `{title, type, tags, outlinks, inlinks, mtime,
tokens}` plus precomputed graph stats, then answers queries against it.

**Why Node, not Python/jq:** it uses only Node built-ins (Node 18+): no Python,
no `jq`, no `npm install`, no compile step, and it handles Windows paths. Querying
the index beats grepping all the markdown, and the resolver fixes links correctly
(full-path first, then same-folder for ambiguous basenames; ambiguous cross-folder
names are reported, never mis-attributed).

All commands take the vault root as the last arg (or default to cwd). Run from the
vault root:

```bash
SKILL=.claude/skills/vault-query/vault-index.mjs
```

## Step 0 — refresh the index (queries auto-rebuild if stale, but you can force it)

```bash
node "$SKILL" check .          # exit 0 = fresh, 1 = stale
node "$SKILL" build .          # force rebuild (also runs automatically when stale)
```

Every query subcommand below auto-rebuilds the index first if any `.md` is newer
than it. `.vault-index.json` is gitignored (derived).

## Queries

```bash
node "$SKILL" orphans .          # notes with 0 inbound links (sane exemptions applied)
node "$SKILL" unresolved .       # dead / ambiguous-cross-folder [[links]]  (source -> [[target]])
node "$SKILL" tags .             # tag -> count, descending
node "$SKILL" hubs 12 .          # 12 most-linked-to notes (best entry points)
node "$SKILL" backlinks <path> . # who links to <path>
node "$SKILL" stale-logs 14 .    # session logs past the 14-day live window
node "$SKILL" stranded .         # 02-projects/04-research/06-references notes unreachable from the index chain
node "$SKILL" no-frontmatter .   # notes missing YAML frontmatter
node "$SKILL" ambiguous .        # basenames shared by >1 note (link-resolution hazards)
node "$SKILL" summary .          # one-line counts
```

## Ranked search (the long-tail retriever)

```bash
node "$SKILL" search launch checklist .            # top 10, BM25-lite
node "$SKILL" search oauth token -n=15 .                   # more results
node "$SKILL" search pricing --tag=meeting .          # filter by tag
node "$SKILL" search caching --type=research .         # filter by frontmatter type
```

Scoring: term frequency (length-normalized) × IDF, boosted by title/path (+5),
tags (+3), headings (+2), light freshness bump (<60 days), scaled by query-term
coverage. Returns `score  path` + the best-matching line as a snippet. **Prefer
this over raw grep when looking for topical context** — it ranks every note and
returns pointers, so you read only the top hits. Use grep only for exact
identifiers (error strings, ticket IDs) where you need every occurrence.

Reporting notes:
- **orphans** already excludes `_index.md`, `CLAUDE.md`/`MEMORY.md`, and the
  date-addressed folders (`01-daily` `07-session-logs`
  `_templates`). Flag only the unexpected ones; group by folder.
- **unresolved**: flag especially any with source in `CLAUDE.md`/`_context/*`/
  `_state/*`. A same-folder `[[development]]`/`[[_index]]` is already resolved and
  won't appear; cross-folder ambiguous names will (by design).
- **tags**: canonical set is `#project #research #decision #meeting #person
  #reference #session-log #daily #todo #idea #work #personal` (+ project or topic
  sub-tags, all allowed). Report only near-duplicates of
  canonical tags (e.g. `projects`→`project`); the project/topic long tail
  is intentional.
- **stranded** is report-only — propose linking each note from its parent
  `_index.md`; never auto-edit notes.

## Fallbacks (only if Node is somehow unavailable)

1. **Obsidian CLI** (if the real `obsidian` query CLI is installed AND the app is
   running — the binary on PATH may be the GUI app, which does NOT support these
   subcommands): `obsidian files/unresolved/tags/backlinks --format=json`.
2. **grep/glob**: `rg -l "\[\[.+\]\]"`; `find 07-session-logs -mtime +30`; `rg
   "^tags:"`. Warn that results are imprecise (no alias/block-ref resolution).

## Output format

- Group findings by severity; each = path + one-line explanation + suggested action.
- End with a count summary (`node "$SKILL" summary .` gives it).

## When invoked by /review

Run Step 0, then all queries (incl. `stranded`), save the full report to
`06-references/vault-health/vault-health-YYYY-MM-DD.md` (keep the 4 newest
reports there; move older ones to `08-archive/`), and append a 3-line summary
to today's daily note under `## Log`.
