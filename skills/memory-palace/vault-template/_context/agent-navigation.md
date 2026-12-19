# Agent Navigation

When working on a project, follow this lookup order:

1. **Read `_index.md`** in the project folder first: what the project is and what notes exist.
2. **Read `development.md`** if it exists: tech stack, repo structure, conventions, active work.
3. **Read specific sub-notes** only when the task needs deeper context.
4. **Ranked search when the chain doesn't reach:** `node .claude/skills/vault-query/vault-index.mjs search <terms...> .` returns scored paths and snippets across all notes. Read only the top hits.
5. **Semantic search for meaning, not keywords:** `node .claude/skills/vault-semantic-search/vault-embed.mjs search <query> .` (needs a local Ollama; falls back to #4 when unreachable). Union its top 5 with #4's for best recall.
6. **Grep as a last resort**, only for exact identifiers (error strings, ticket IDs) where every occurrence matters.

Never skip straight to file searching. For "where's the context on X" questions, dispatch the **vault-librarian** subagent instead of searching in the main context; to compress long artifacts into summaries, dispatch **vault-distiller**.

## Key conventions

- `_index.md` is a lean hub: project identity and file map only.
- `development.md` is the single file an agent reads to get working context. Create it when active development begins.
- `_plans/` inside a project folder holds execution plans and design docs. Read `_plans/_summary.md` before any full plan file.
- Session logs use descriptive names (`YYYY-MM-DD-descriptive-slug.md`), not numbered ones.

## Graph-aware queries

For orphans, dead wikilinks, backlinks or tag counts, use the `vault-query` skill rather than glob and grep.

## Subagents (`.claude/agents/`; dispatch, don't inline)

| Agent | Job | Dispatch when |
|-------|-----|---------------|
| `vault-librarian` | Read-only retrieval: 3-5 ranked note paths with 2-line summaries, never file dumps | "where's the context on X", "which notes cover Y" |
| `vault-distiller` | Compression: long plan/research/log/meeting into a dense summary | rotating logs, summarising artifacts over ~400 lines, refreshing `_index` one-liners |

When pulling context from external tools, create a vault note with the source named.
