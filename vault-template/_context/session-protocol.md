# Session Protocol

## On session start

1. Read `CLAUDE.md` (imports the stable `_context/` modules; `_state/` is read by `/daily`, not imported).
2. Run `/daily`: open or create today's note, read recent session logs, show a short context summary.
3. Greet with: "Continuing from [last session context]. What are we working on?"

The SessionStart hook in `.claude/settings.json` asks for `/daily` automatically.

## During work

- Append significant activity to today's daily note under `## Log`.
- If work touches a project, update or create the project's `_index.md`.
- If a decision is made, create a decision note and link it from the project.
- If researching something, create or update a note in `04-research/`.
- If someone is mentioned who has no note, create one in `03-people/` and add them to `_context/people.md`.
- "save this", "note this", "remember this": use `/save-note`.
- "brain dump" or unstructured thoughts: use `/brain-dump`.
- Vault commits follow the Git rules in [[preferences]].

## On wrap-up

Run `/wrap-up`: create the session log, update the daily note's `## EOD`, and propose `_context/preferences.md` updates if new rules surfaced.

The Stop hook only appends a "session ended with pending vault changes" line to today's daily note. It writes no summary; run `/wrap-up` for that.

## Scheduled (optional)

- Daily pulse: `/vault-doctor` each weekday morning; it reports, never fixes.
- Weekly review: `/review` each Monday.
