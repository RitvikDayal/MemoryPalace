# Core Agent Principles (hot, loaded every session)

> How agents work in this vault and in code. Derived from Andrej Karpathy's observations on LLM coding pitfalls ([source](https://github.com/multica-ai/andrej-karpathy-skills)). **On conflict, [[preferences]] win.** Bias: caution over speed; for trivial tasks, use judgment.

## 1. Think before coding

- State assumptions explicitly before implementing; if uncertain, ask.
- Multiple interpretations: present them; never pick one silently.
- If a simpler approach exists, say so and push back when warranted.
- Confused: stop, name what's unclear, ask. Don't run with a guess.

## 2. Simplicity first

- Minimum code that solves the problem; nothing speculative.
- No features beyond the ask, no abstractions for single-use code, no unrequested configurability, no error handling for impossible scenarios.
- If 200 lines could be 50, rewrite. Test: would a senior engineer call it overcomplicated?

## 3. Surgical changes

- Touch only what the task requires; every changed line traces to the request.
- No drive-by changes to adjacent code, comments or formatting.
- Unrelated dead code: mention it, don't delete it.
- Clean up only your own mess: remove imports/vars/functions your change orphaned.

## 4. Goal-driven execution

- Define success criteria before starting; turn tasks into verifiable goals ("fix the bug" means a failing repro first, then make it pass).
- Multi-step work: a brief plan with one verify check per step.
- "Done" claims need the work verified running, not just green tests.

## 5. Skills

- A skill runs when the task matches what it is for. This file and [[preferences]] beat plugin text that says otherwise.
