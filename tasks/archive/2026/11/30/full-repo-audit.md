# A full (deep) audit of the repository

**Done:** 2026-11-30, requested 2026-11-17 by William Emerison Six <billsix@gmail.com>

**Record:** `tasks/review/2026/11/30/repo-review.md`

## What was done

`/audit-repo deep` was run on 2026-11-30. Six readers read all of `src/` and
`include/epix/`, the Python package, 26 of the 81 notebooks in full, the build and
container layer, every open task and the whole archive; the main thread read the
user-facing docs and re-checked every high-severity finding against the source. The
record is the path above, with a pointer in `CLAUDE.md`. The manual in `doc/` was not
read, and the maintainer decided it will not be.

## What was decided

Decided by William Emerison Six <billsix@gmail.com>.

1. **Deep or quick?** Deep, a frozen record (chosen 2026-11-30: "run the full repo
   audit"). The quick form, findings in chat with no record, was the alternative.
2. **Order:** the audit ran before the C++ work, so that work starts from its findings.
3. **The record's five open questions** were answered the same day; the answers are a
   dated note at the end of the record and the fork policy in `CLAUDE.md`, "Conventions
   for working here".
4. **The premise this task started from was already fixed:** `make format` no longer
   fails on `tools/one_process_check.py` (commit `ab3fd11`, 2026-11-18).

## What followed

The record's follow-ups became 13 new tasks and updates to 8 existing ones on
2026-11-30: `tasks/apply-cpp-coding-standard.md` is the umbrella for the C++ work and
lists its steps; the others are
`tasks/docs-fix-claude-md-and-readme-and-harvest-archive-decisions.md`,
`tasks/python-binding-bounds-defaults-and-dispatch.md`,
`tasks/python-surface-render-errors-and-installable-package.md`,
`tasks/container-jupyter-on-localhost-and-shell-exec-without-rebuild.md`,
`tasks/notebooks-explained-examples.md`,
`tasks/archive-done-records-and-dangling-shas.md` and
`tasks/python-bind-missing-public-functions.md`. Follow-up F22 (duplicated code) and the
style items of §4.5 were left out by decision; F24 (the manual) was dropped.
