---
name: vault-semantic-search
description: Semantic (embedding) search over the vault via a local Ollama — finds notes by MEANING, not keywords. Use when lexical search (vault-query `search`) misses — vague recollections ("that note about the flaky deploy"), synonym-heavy queries, or "what do I have related to X" exploration. Requires Ollama reachable on localhost (or OLLAMA_URL) with nomic-embed-text pulled; degrades gracefully to lexical search when not.
disable-model-invocation: false
---

# Vault Semantic Search

Engine: **`vault-embed.mjs`** (this dir) — zero-npm-dep Node, talks to Ollama's
embedding API. Companion to `vault-query/vault-index.mjs` (lexical + graph);
this layer answers "surface what I didn't know to grep for."

```bash
EMBED=.claude/skills/vault-semantic-search/vault-embed.mjs   # run from vault root
```

## Config

- `OLLAMA_URL` — default `http://localhost:11434`
- `EMBED_MODEL` — default `nomic-embed-text` (768-dim; pull once: `ollama pull nomic-embed-text`)

## Commands

```bash
node "$EMBED" status .                       # endpoint reachable? model pulled? store stale?
node "$EMBED" build .                        # (re)embed — INCREMENTAL, only changed notes
node "$EMBED" search flaky deploy -n=8 --full .
```

- Store: `.vault-embeddings.json` (~6 MB, gitignored, derived). Chunks are
  heading-scoped, ≤~1400 chars, prefixed with `title § heading` context.
- Scoring: cosine on the best chunk per note + 0.1× the second-best (multi-chunk
  hits rank higher). `--full` prints a snippet line per hit.
- First build embeds ~10K chunks (a few minutes); subsequent
  builds only touch changed notes (seconds).

## Protocol for agents

1. `status` first if unsure the box is up.
2. If **unreachable** → fall back to lexical: `node .claude/skills/vault-query/vault-index.mjs search <terms> .` — never block on Ollama.
3. If `stale/new` in `status` is large (>50), run `build` before trusting results (or accept slightly stale recall and say so).
4. Results are pointers — Read only the top hits, per [[agent-navigation]].
5. Good pattern: run semantic + lexical in parallel and union the top-5 of each; they miss different things.

## Maintenance

- `/review` (weekly) may run `build` after its state refresh so the index tracks the week's notes. Cheap: incremental.
- Never commit `.vault-embeddings.json` (gitignored).
