# Projects — agent rules

Loaded lazily when Claude reads any file inside `02-projects/`.

## Lookup order (never skip steps)

1. `<project>/_index.md` — lean hub, tells you what notes exist
2. `<project>/development.md` — tech stack, repo structure, conventions, active work
3. `<project>/_plans/_summary.md` — ejected plans + designs, read before any full plan
4. Specific sub-notes only when the task requires that level of detail
5. Grep/glob only as last resort

## Writing new notes into a project

- Keep `_index.md` lean — identity + file map only, no tech-stack details
- Put tech-stack / repo-structure content in `development.md`
- Any plan or design doc longer than ~400 lines goes into `_plans/` with a 3-5 line entry in `_plans/_summary.md`
- Link every mentioned person to their note in `03-people/`; create the file in `03-people/` if it doesn't exist and append to `_context/people.md`
