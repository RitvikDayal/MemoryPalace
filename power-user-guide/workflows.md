# Workflows

How we actually work with Claude Code, from idea to merged PR, plus reviewing other people's code, debugging, and writing. The skills named here come from the plugins and skills in [plugins-and-skills.md](plugins-and-skills.md).

The one idea underneath all of it: **Claude's confidence is not evidence.** Every workflow ends in a check that something ran, failed on purpose, or was read in source, never "looks right".

## 1. Building a feature

```mermaid
flowchart TD
  A[Idea or ticket] --> B["brainstorming: questions, options, a written design"]
  B --> C["writing-plans: small steps, each with a check"]
  C --> D["Plan review: ponytail lens, ideally a fresh agent"]
  D --> E["Build: TDD, in a git worktree"]
  E --> F["Pre-PR gates: sweep, ponytail-review, de-slop"]
  F --> G["Independent review: Codex, loop until clean"]
  G --> H[Open PR]
  H --> I["Review loop: fix, reply, resolve"]
  I --> J["Verified running: it works end to end"]
  J --> K[Hand over; a human merges]
```

1. **Brainstorm first** (`superpowers:brainstorming`). Even when the task seems obvious, let Claude ask its questions and propose two or three approaches. It writes a design doc you agree on before any code. This is where most wasted work gets prevented.
2. **Plan** (`superpowers:writing-plans`): bite-sized steps, each with its own check. Plan a large feature as several small stacked PRs from the start, never one big PR.
3. **Review the plan before building.** For every table, file, step or abstraction the plan adds, ask: does it need to exist in this PR? What already in the codebase does it? Would a senior engineer call it overcomplicated? A fresh agent given only the plan and the code catches more than the agent that wrote the plan.
4. **Build in isolation** (`superpowers:using-git-worktrees`), test first (`superpowers:test-driven-development`). For plans with independent tasks, `superpowers:subagent-driven-development` gives each task a fresh subagent and reviews between tasks.
5. **Run the pre-PR gates** in this order. The order matters: each step changes what the next one reads.
   - **Contract sweep.** Grep every file that declares what you changed (a route, a config key, a schema field, an enum value), including per-environment copies, and account for each hit. Tests stay green when a production-only config file is missed.
   - **`/ponytail-review`** on the branch: a cheap pass for bugs, out-of-diff breakage and code that shouldn't exist. Verify each finding in source. It is a pre-pass, not the gate.
   - **`de-slop`** over every word the change ships: commit messages, the PR description, comments, docstrings, error messages. Delete comments that narrate history or restate the code. Keep real hedges; never pad.
6. **Independent review gate: Codex.** A different model reviews the de-slopped branch:

   ```bash
   codex exec review --base main < /dev/null > codex.out 2>&1
   ```

   Run it in the background (a pass can take over 10 minutes) with stdin closed. Give longer prompts as a file, because a huge argument list kills the process. Treat "not safe to open" as blocking: fix and re-run until clean. Verify every finding against the source before acting; reviewers are confidently wrong sometimes, and the most valuable findings are often in code that reads as correct.
7. **Open the PR** only after that. The description has two sections, `# Summary of changes:` and `# Testing Strategy`. It says why and how it was tested, it's brief, and it has a mermaid diagram only where one replaces a paragraph. Leave out file lists and how the review was done.
8. **Review loop.** For every bot or human finding: push the fix, reply inline with the commit SHA, resolve the thread. Every push starts a fresh bot pass, so re-check that all threads are resolved on the latest head. A rate-limited bot that reports "pass" did not review anything.
9. **Verified-running gate.** Green CI is necessary, not sufficient. A UI change must render in a real browser (Playwright or Chrome DevTools), and a config change must show its runtime effect. If you can't run it, say so plainly.
10. **Hand over and stop.** Confirm the PR's head SHA equals your local head, and that checks ran on that SHA. Claude never merges; a human does.

The [`pr-cycle`](skills/pr-cycle/SKILL.md) skill encodes steps 3 and 5 to 10 as a checklist so none get skipped.

## 2. Reviewing someone else's PR

[`pr-review`](skills/pr-review/SKILL.md) does this end to end:

1. Pin the PR's head SHA and its merge-base; check out both as scratch worktrees.
2. Read the repo's guidelines and `CLAUDE.md` files from `main`, not from the PR branch.
3. Run the test, type and lint gates at the head and at the merge-base. Only new failures belong to the PR.
4. Run three reviewers in parallel: one Claude agent per PR (read-only, every finding needs a concrete failing case), Codex on the diff, and a ponytail pass hunting code that shouldn't exist.
5. Verify every finding yourself: re-read the cited lines, re-run the key mutation, check that the remedy is right and not only the diagnosis.
6. Post it as a **pending** GitHub review (never submitted) with inline comments: a one-line claim, the concrete case, the smallest fix. You read and edit the drafts, then submit them yourself.

**Mutation checks** are the trick that makes reviews trustworthy. To prove a test protects a guard, delete the guard in a scratch worktree, run the test, and confirm it fails. A fix whose removal breaks no test is unverified.

## 3. Debugging

`superpowers:systematic-debugging`: reproduce first, then find root cause before any fix. Rules we added on top:

- Trace to the first action that introduced the fault, not the symptom. An explanation that implies the system never worked is wrong; explain why the failure is rare.
- Try to disprove your own diagnosis before acting on it. Label each claim as proven (ran it, read it) or judgement.
- Verify the remedy too: the fix makes the repro pass, and removing the fix makes it fail again.
- For a production incident: root cause, then production remediation, then the code fix, in that order.

## 4. Writing anything other people read

- Lead with the plain-language answer; detail after.
- Replace project jargon with plain words in the main text; put identifiers in a short appendix.
- Mermaid for diagrams, never ASCII art.
- Run `de-slop` or `humanizer` before posting, and never let Claude post to Slack, email or a PR without your explicit "yes, send".
- For an outbound technical document, every claim cites its source (file and commit, a diff, or a run) or says it's unverified, and a fresh agent checks the claims before it goes out.

## 5. Long or parallel work

- **Subagents** keep the main context clean: send searches, fan-out reading and independent reviews to agents, and keep only their conclusions. Brief them like a colleague with no context: goal, files, what's ruled out, what done looks like.
- **`handoff`** compacts a session into a document when you move work to a fresh session.
- **The vault loop** (`/daily`, then work, then `/wrap-up`; `/review` weekly) is what makes Claude remember across sessions: decisions, corrections and open items land in notes it reads next time.

## Rules that make it work

These live in the vault's `_context/preferences.md` as one-line rules, and Claude reads them every session. Start with these and add your own as you correct Claude. When you correct the same thing twice, it becomes a rule.

Git and PRs:
- Never commit or push to `main`; always a feature branch and a PR.
- Never merge a PR, however green. The human merges.
- Before any force-push, inspect the remote head.
- After any rebase, re-run every gate.
- Every PR gets its own ticket, with the key in the title.

Code:
- A working sibling is the spec: read it, then call or extract it. A second copy needs a reason.
- Touch only what the task needs; mention unrelated dead code, don't delete it.
- Comments say why in one or two lines, never the change history.
- Before changing anything another team, tool or pipeline relies on (an API shape, a status, a pipeline step), write a proposal and get the owners' agreement first.

Verification:
- "Done" means it ran end to end.
- Make a new test fail once on purpose before trusting it.
- "All checks completed" is not "all checks ran": assert the count.
- Say which review actually ran; never call one model's pass another's.

Precedence, so plugins don't override you: put a line in `~/.claude/CLAUDE.md` saying your own `CLAUDE.md` rules and preferences outrank plugin instructions such as ponytail's.
