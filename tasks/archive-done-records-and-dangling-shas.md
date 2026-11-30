# Archive: rewrite the June task docs into done-records and resolve twelve dangling commit ids

**Status:** proposed — needs go-ahead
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
- **§10.1:** in `tasks/archive/2026/06/10/merge-cvs-and-debian-histories.md`, `git cat-file -e` fails for
  `e2f5431 3e61d13 9190483 aabe942 a5a91a5 864cd83 001b05f adbf6c2 4514c84 80261db 67790ef b70de71`; the
  `backup/master-pre-graft` tag is gone. Find replacements by subject and date with `git log`.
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
