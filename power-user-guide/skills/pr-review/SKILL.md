---
name: pr-review
description: Review a PR, a stack of PRs or a local branch for breaking bugs, anti-patterns and guideline violations - gates at head vs merge-base, one reviewer agent per PR, Codex, a ponytail pass and mutation checks - then verify every finding in source. Someone else's PR becomes an unsubmitted (pending) GitHub review for you to check and submit; your own PR or branch becomes a local fix list. Use when asked to "review PR #N", "review this stack", "re-review after the push", or "review my branch".
---

# PR review

Never mention Claude, Codex or any review tool in anything posted to GitHub. Never invent ticket IDs or PR numbers; every number in a comment comes from a command you ran.

Keep a corrections log (for example `docs/pr-review-corrections.md`, or a note in your vault). Read it before every review, and append a dated line whenever the user corrects a review. If the log and this file disagree, the log wins.

## Modes

| Mode | When | Deliverable |
|---|---|---|
| **Others** | Someone else's PR or stack | One PENDING GitHub review per PR (inline comments and a short summary). Never submitted. |
| **Own** | The user's PR or local branch | A ranked fix list in the terminal. Nothing posted. `/pr-cycle` handles the push and the PR. |
| **Re-review** | Author pushed after a review | Diff old head to new head; status of every earlier finding (FIXED / STILL / CHANGED), then new findings in a new pending review. Never edit a submitted review. |

## 1. Pin and set up

1. For each PR, record head SHA, base, size, CI state and existing reviews:
   ```bash
   gh pr view N --json headRefOid,baseRefName,additions,deletions,changedFiles,mergeStateStatus,reviewDecision
   gh pr checks N
   ```
   For a stack, note the order, and whether bots skipped PRs whose base isn't `main`.
2. `git fetch origin` and `git fetch origin pull/N/head:pr-N-review`, then `git merge-base origin/main pr-N-review`.
3. Add scratch worktrees (outside the repo) at the head and at the merge-base with `git worktree add --detach`. Never `git stash` in a shared checkout.
4. Read the PR body, and any linked discussion.
5. Find related PRs that touch the same contract (the other half of a frontend/backend change, anything claiming the same route or version) and read them where this PR depends on them.

## 2. Rules, from `origin/main`, never the PR branch's copy

The repo's guidelines file, its root `CLAUDE.md`, the `CLAUDE.md` of each touched area, and any review checklist the repo keeps. Cite guideline sections with a permalink at the `main` SHA.

## 3. Gates: head vs merge-base

Run the area's tests, type check and lint in both worktrees, in the background. Only new failures belong to the PR. Report counts for both and name the environment. If the PR body's numbers differ from yours, that's a body fix.

## 4. Review passes, in parallel

- **One Claude reviewer agent per PR**, background, briefed with:
  - read-only (no edits, commits, pushes, posting or stash);
  - the worktree paths, the PR body and the rules files;
  - for a re-review, the earlier findings to re-check;
  - what to hunt: breaking bugs, contract changes, anti-patterns, guideline breaks;
  - every finding needs a concrete case (input or state, then the wrong result), verified in source;
  - mutation checks: break a guard in the worktree, run its test, restore, confirm the tree is clean;
  - output: ranked findings, each with `file:line` at the head and whether that line is inside the diff.
- **Codex** on each diff, from the head worktree, in the background with stdin closed:
  ```bash
  git branch -f cx-base-N <merge-base>
  codex exec review --base cx-base-N < /dev/null > codex-N.out 2>&1
  ```
  If Codex can't run, the review is Claude-only: say so. Delete the `cx-base-*` branches afterwards.
- **`/ponytail-review`** on every PR: code to delete, reuse from an existing owner, merge, or not write at all.
- **Existing threads:** read the unresolved ones, mark each confirmed or refuted against the code, and don't re-raise a confirmed one as new.

## 5. Verify before anything goes out

- Re-read the cited lines for every finding you keep; agents miscount and mis-cite. Re-run at least the key mutation yourself.
- Check each remedy, not only the diagnosis. Note rejected remedies and why.
- Contract sweep: what does a consumer outside this PR read (routes, statuses, config, events, per-environment specs)? A contract change inside a feature PR deserves its own PR and the consumers' agreement.
- Every kept finding says whether it's a breaking bug, an anti-pattern, or a guideline violation (with the section).
- Anchor every inline comment on a changed line: `python3 scripts/anchor_check.py <base> <head> path:line ...` from the repo root. A line outside the diff can't take a comment; anchor on the nearest changed line and name the real one in the text.

## 6. Deliver

**Others mode:** one pending review per PR.
1. Build `{"commit_id": "<full head sha>", "body": "...", "comments": [{"path", "line", "start_line"?, "side": "RIGHT", "body"}]}`. Leave out `event`; that keeps it pending.
2. Each comment: a bold one-line claim, the concrete case, the smallest fix. Use a `suggestion` block only when the fix is exact and compiles. No nits on other people's PRs; keep those for your own follow-ups.
3. Summary: the verdict and why in 1-4 points; what was checked and holds, with gate counts; what no test covers; bot items still open.
4. Re-check the head SHA, then post: `gh api -X POST repos/<owner>/<repo>/pulls/N/reviews --input review-N.json`.
5. Confirm with `gh api repos/<owner>/<repo>/pulls/N/reviews/<id>/comments` (pending comments show `line: null`; that's normal).
6. To edit a pending draft, use GraphQL `updatePullRequestReviewComment` on its `node_id`, starting from the current body, since the user may have edited it in the browser.
7. Once a review is no longer PENDING, the user submitted it: never touch it again.

**Own mode:** ranked findings with `file:line`, the case and the fix; then gates, what was verified and what wasn't. Offer to fix.

**Terminal report (both modes):** verdict per PR in plain words (approve / small fix / request changes), main findings, gates, what wasn't checked (UI in a browser, performance, auth), which review actually ran, and decisions for the user.

## 7. The user decides, never you

The review state (approve, comment, request changes) and submitting it; what gets posted in their name; merging. Never merge, approve or enable auto-merge.

## 8. Afterwards

Remove the scratch worktrees (keep the `pr-N-review` refs). Record the review (heads, gates, findings, draft review links, who owes what) wherever you keep session notes, so a re-review can pick it up.
