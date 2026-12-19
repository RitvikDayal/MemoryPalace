---
name: pr-cycle
description: The full PR protocol - plan review before code, branch discipline, the pre-PR gates (contract sweep, ponytail pre-pass, de-slop, independent Codex review) in a fixed order, the two-section PR description, the review reply-and-resolve loop, and the verified-running gate before any "done" claim. Use when opening a PR, pushing review fixes, responding to review findings, or preparing a PR for handover.
---

# PR cycle

The order of operations for every PR. If the user's own rules (`CLAUDE.md`, preferences) disagree with this file, theirs win.

## Phase 0: before writing code

- **Confirm the exact target** the user named (file, module, job). If the request maps onto a different file, stop and ask.
- **Contract check.** If the change alters something another person, team, tool or pipeline relies on (a pipeline step, a status or its transitions, a validation rule, an API route or payload shape, a data invariant), stop. Write a proposal (what, why, who is affected, rollout) and get the owners' agreement before any code. Unsure means treat it as a contract and ask.
- **Review the implementation plan before any code.** For every table, column, step and file the plan adds, ask:
  - does it need to exist in this PR, or does a later phase add it when it's used?
  - what existing code, schema or helper already does it? Read it on `origin/main`.
  - would a senior engineer call it overcomplicated?

  Prefer an independent agent given the plan and the code, not your conclusion. Verify each finding in source, write the accepted cuts into the plan, and build from the cut plan.
- **Plan the PR ladder up front:** several small stacked PRs, never one large one.
- **Branch** off the latest `main` as `feature/...` or `hotfix/...`. Never commit or push to `main`.
- Re-read the target and contract files at `origin/main` before implementing any spec, your own included.

## Phase 1: pre-PR gates (before the PR exists)

**The order is the rule.** Build, then contract sweep, then `/ponytail-review`, then de-slop, then Codex, then fix and loop until clean, and only then open the PR, so bot reviewers see already-clean code.

### 1a. Contract-surface sweep

Enumerate every file that declares what you changed (a route, a query parameter, a config key, a schema field, an enum value) and account for each hit as updated or deliberately not:

```bash
grep -rln "<route or key>" --include='*.yaml' --include='*.yml' --include='*.json' \
  --include='*.ts' --include='*.tsx' --include='*.py' . | grep -v node_modules
```

Two traps it exists for:
- **Per-environment copies where only one is generated.** If CI regenerates the staging config but production's copy is hand-maintained, a missing field there silently disables the feature in production while every test stays green.
- **A bot commit on your branch is not coverage.** Read the scope a bot claims ("staging"), not the fact that it ran.

Never fix a generated file in place; the generator reverts it. Fix the generator or the hand-maintained sibling.

### 1b. `/ponytail-review` pre-pass

Run `/ponytail-review` against the base branch (for a stacked PR, the explicit parent branch). Verify each finding in source. Apply "lean" findings only inside the change's scope. Its verdict is not the gate; Codex decides.

### 1c. De-slop, the last edit before Codex

Run the `de-slop` skill over every word the change ships: the PR description, commit messages, then the prose inside the diff (docstrings, comments, log strings, error messages).
- First delete comments that narrate history or restate the code.
- Preserve meaning exactly. A load-bearing hedge stays. Never invent to fill a hollow span; delete it.
- The flagger's score is not a quality gate and is never reported as one.

### 1d. Independent review (Codex)

```bash
codex exec review --base <base-branch> < /dev/null > codex.out 2>&1   # run in the background
```

- If Codex can't run (out of credits, not installed), dispatch an independent read-only Claude review agent and say plainly that's what ran. A "needs a newer version" error means upgrade (`npm i -g @openai/codex@latest`), not substitute.
- For a custom prompt: give the branch, the base, the files to read, numbered questions answered with `file:line` evidence; tell it not to trust comments or commit messages. Always also ask: what existing API or helper makes this change unnecessary, and does the diff follow the repo's guidelines file?
- End on a one-line verdict. "Not safe to open" is blocking: fix, re-run, loop.
- Verify every finding before acting on it; don't dismiss one because it's inconvenient.
- After any rebase, re-run the whole gate set.
- Check subagent-written text for invented ticket IDs before pushing.

## Phase 2: ticket, then PR

1. Every PR gets its own ticket in the tracker, key in the PR title. Merged means Done; open means In Progress.
2. Commits: terse, no emojis, no tool attribution lines (unless the user wants them).
3. Description: exactly two H1s, in this order, nothing else top-level:

   ```
   # Summary of changes:

   # Testing Strategy
   ```

   - Brief: a reviewer gets the point in under a minute.
   - Lead with plain-language intent and why; then how it was tested (which tests, results, pre-existing failures).
   - A mermaid diagram only where it replaces a paragraph. Never ASCII art.
   - No file lists or code walkthrough, and no narration of how the review was done.
   - Run `humanizer` or `de-slop` over it before posting.
4. Flag an oversized PR and suggest a split, whenever you notice one.

## Phase 3: review loop (until clean)

For every inline finding, all three steps:

1. Push the fix, or decide and justify a won't-fix.
2. Reply inline with the fix SHA:
   `gh api repos/<owner>/<repo>/pulls/<n>/comments/<comment_id>/replies -f body="Fixed in <sha>: <one line>"`
3. Resolve the thread (GraphQL `resolveReviewThread(input: {threadId: "<id>"})`).

Every push triggers a fresh bot pass, so re-fetch `reviewThreads { isResolved }` and declare clean only when all are resolved on the latest head. A bot check that passes with a "rate limited" body is not a review; re-trigger it. On stacked PRs whose base isn't `main`, some bots skip the review unless asked (for CodeRabbit, comment `@coderabbitai review`).

## Phase 4: verified running (before any "done")

Green CI plus a clean review is necessary, not sufficient:
- A UI change renders in a real browser.
- A config or environment change shows its runtime effect, not just the config read back.
- If you can't run it yourself, say so plainly and hand over the exact steps.

## Phase 5: handover, then stop

- Push the last commit, resolve the last thread, then stop. Never merge, in any form; the human merges.
- Before reporting, `gh pr view <n> --json headRefOid` must equal `git rev-parse HEAD`, and checks count only for the SHA they ran on. Assert the expected check count; "all checks completed" is not "all ran".
- Report: head SHA, CI state, threads resolved, which review actually ran (Codex, or a Claude pass and why; the ponytail pre-pass listed separately), the verified-running evidence, anything still owed.
