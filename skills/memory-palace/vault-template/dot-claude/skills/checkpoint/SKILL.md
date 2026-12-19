---
name: checkpoint
description: Groups pending vault git changes into logical commits and runs them in an interactive session (explicit paths, unsigned, default branch only); in a scheduled/unattended run it only prints the plan. Use when the user says "checkpoint", "commit the vault", "prepare commits", or when /vault-doctor flags a git backlog (>50 pending changes or >7 days since last commit).
disable-model-invocation: false
---

# Checkpoint — group and commit vault changes

Hard rules (from [[preferences]] "May commit vault notes without asking", non-negotiable):

- **Interactive session: run the commits.** Unsigned (`--no-gpg-sign`), on the vault's default branch, each staged with explicit `git add <paths>`. Interactive `/checkpoint`, `/review` and `/rotate-session-logs` commit.
- **Scheduled or unattended run: print the plan only**, never `git commit`. The scheduled task's own constraints say so too.
- **Never `git push`.** Never a bare `git add .`, `git add -A` or bare `git commit`; prior sessions leave stale staged files, so every command uses explicit paths.
- Commit messages: no Co-Authored-By trailer, no "Generated with Claude Code", no emojis.
- Vault work is always on the vault's default branch; never create branches/worktrees here.
- If `.git/index.lock` exists, stop and report it with its mtime. Don't remove it yourself; hand the owner `rm .git/index.lock` after confirming no git process is running (`pgrep -fl git`).

## Steps

1. **Snapshot:** `git status --porcelain` (and `git stash list` — flag if non-empty).
2. **Un-stage leftovers:** if anything is already staged from an old session, start the plan with `git reset HEAD`.
3. **Group** changes into logical commits (typical buckets):
   - `_state/` + `_context/` refresh → `vault state <date>`
   - `07-session-logs/` + `01-daily/` → `vault: session logs through <date>`
   - Per-project clusters (`02-projects/<name>/…`) → `<name>: <one-line>`
   - Structural/meta (`.claude/`, `.gitignore`, `_templates/`, `CLAUDE.md`) → `vault meta: <one-line>`
   - Deletions of moved files (`git add -u` scoped to the moved paths).
4. **Exclude** noise: `.obsidian/graph.json`, `workspace.json`, `.DS_Store`, `.playwright-mcp/`, anything gitignored. If tracked noise shows up repeatedly, propose a `.gitignore` addition instead.
5. **Show the plan**, one commit at a time:

   ```bash
   git reset HEAD
   git add "<path1>" "<path2>"
   git commit --no-gpg-sign -m "<message>"
   ```

6. **Run it** (interactive only), one commit at a time, in plan order. Before each commit, check `git diff --cached --stat` shows only that commit's paths. Stop at the first failure and report; don't retry with broader staging.
7. **Verify** with `git show --stat HEAD` for each commit (the committed content, not the working tree), then `git status --porcelain` for what's left. In unattended runs, end after step 5.

Keep messages in the vault's existing style: lowercase prefix, colon, terse summary (see `git log --oneline -15`).
