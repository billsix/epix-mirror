# Archive: rewrite the June task docs into done-records and resolve twelve dangling commit ids

**Status:** in progress: the commit ids, the stamps, the `.keep` files and the superseded notes are done (2026-11-30, see "Done so far"); the rewrites of 16 plan-shaped docs remain
**Priority:** 7
**Difficulty:** 4
**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)
**Source:** tasks/review/2026/11/30/repo-review.md §10.1, §10.3, §10.4 F21

## BLUF

Seventeen archived task docs from June and October are still shaped like plans, one cites twelve commits
that no longer exist, and the June docs stamp decisions with a bare first name. Done = each is a lean
past-tense record, every cited commit resolves or is dropped, stamps are a full name and email, and the
conventions' `.keep` files exist.

## Context

- Read first: the task-doc conventions reference doc of github.com/billsix/runClaudeInContainer
  (`tasks/reference/task-doc-conventions.md`, the done-record rewrite).
- **§10.3, plan-shaped:** all five under `tasks/archive/2026/06/09/`, all seven under `2026/06/11/`,
  `2026/06/10/merge-cvs-and-debian-histories.md`, `2026/06/16/image-export-import-targets.md`; the three
  under `2026/10/06/` are partly rewritten. **Superseded with no note:**
  `tasks/archive/2026/06/11/python-bindings-and-notebooks.md` (80/81; ASan tooling "must be removed"; "no
  public reset") and `tasks/archive/2026/06/09/container-build-tooling.md` (autotools, `Makefile.docker`).
- **§10.1:** `tasks/archive/2026/06/10/merge-cvs-and-debian-histories.md` cited twelve commits that no
  longer exist (listed in the record's §10.1) and a tag that is gone. Find replacements by subject and
  date with `git log`.
- **§10.4:** 81 bare "Bill" stamps in the June docs; sandbox paths in
  `tasks/archive/2026/06/09/container-build-tooling.md:51`; `.keep` missing from `tasks/archive/`,
  `tasks/reference/` and `tools/`.
- Harvest before rewriting: the decisions these docs hold that are still in force move to `CLAUDE.md` in
  `tasks/docs-fix-claude-md-and-readme-and-harvest-archive-decisions.md`; do that task first so a rewrite
  does not delete the only copy.

## Plan

1. After the harvest task: rewrite each doc into one past-tense voice, dropping plans, checklists, open
   questions and stale status lines; add a "superseded by" line where a later decision replaced one.
2. Repoint or drop the twelve commit ids; replace the stamps; add the `.keep` files.
3. Check: every commit id in `tasks/` resolves; no bare first-name stamp remains.

## Open questions

None.

## Done so far (2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized that day)

- **Commit ids.** `tasks/archive/2026/06/10/merge-cvs-and-debian-histories.md` is rewritten as a
  done-record. The twelve ids named commits that the history rewrite it describes removed by design
  (the old tip, the old branch tips, the three Debian imports), so most have no replacement; the record
  now cites the commits that exist: the graft commit `fdf2165`, the first and last topic merges
  `9ed4373` and `c70fa80`, and the two ends of the CVS history. A scan of every 7 to 40 digit hex token
  under `tasks/` (the frozen review record excepted) finds none that fails `git cat-file -e`.
- **Stamps.** 71 bare first names in the June docs: a dated stamp or a `Requested:` line carries the
  full name and email; prose says "the maintainer". `git grep -w Bill -- tasks/archive` is empty.
- **Sandbox paths.** `/gacalc/Makefile` is the `Makefile` of github.com/billsix/geometricalgebra, and
  two "this `/epix` mirror" phrases lose the path. Paths that are part of a command the doc records
  (`-v /epix:/epix`, `cd /epix`) stay.
- **Superseded notes** at the top of `tasks/archive/2026/06/09/container-build-tooling.md` and
  `tasks/archive/2026/06/11/python-bindings-and-notebooks.md`, each naming what replaced it.
- **`.keep`** in `tasks/archive/`, `tasks/reference/` and `tools/`.

## Remaining

The done-record rewrite of the plan-shaped docs (3,033 lines in 16 files): the five under
`tasks/archive/2026/06/09/`, the seven under `2026/06/11/`, `2026/06/16/image-export-import-targets.md`,
and the three under `2026/10/06/`. The decisions they hold that are still in force were harvested into
`CLAUDE.md` and `tasks/reference/porting-samples-to-python.md` on 2026-11-30
(`tasks/archive/2026/11/30/docs-fix-claude-md-and-readme-and-harvest-archive-decisions.md`), so a
rewrite can drop plans, checklists and open questions without losing the only copy. It was put after
the tasks that change code: it is the largest piece of reading in the backlog and changes nothing a
build or a reader of `CLAUDE.md` sees.
