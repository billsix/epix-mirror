# Archive hygiene: rewrite plan-shaped archives as done-records, and fix dangling commit ids

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Source:** tasks/review/2026/11/30/repo-review.md §10.1, §10.3, §10.4 F21

## What was asked

Seventeen archived task docs from June and October were still shaped like plans, one
cited twelve commits that no longer exist, and the June docs stamped decisions with a
bare first name. Done = each is a lean past-tense record, every cited commit resolves or
is dropped, stamps are a full name and email, and the conventions' `.keep` files exist.

## What was done

- **Seventeen docs rewritten as done-records** (3,163 lines became 834): the five of
  `tasks/archive/2026/06/09/`, `2026/06/10/merge-cvs-and-debian-histories.md`, the seven
  of `2026/06/11/`, `2026/06/16/image-export-import-targets.md`, and the three of
  `2026/10/06/`. Each says what was asked, what was done, the decisions with the options
  that lost, and what was verified at the time. Plans, checklists, effort estimates,
  status lines and open-question sections are gone.
- **Commit ids.** The twelve ids of the history-merge doc named commits that the rewrite
  it describes removed by design (the old tip, the old branch tips, three Debian
  imports), so most have no replacement. The record cites what exists: the graft commit
  `fdf2165`, the first and last topic merges `9ed4373` and `c70fa80`, and the two ends
  of the CVS history, `8f8c19e` and `c4bc237`. No 7 to 40 digit hex token under
  `tasks/`, the frozen review record excepted, fails `git cat-file -e`.
- **Stamps.** 71 bare first names: a dated stamp carries the full name and email; prose
  says "the maintainer".
- **Superseded notes** on `container-build-tooling.md` (the autotools-era container) and
  `python-bindings-and-notebooks.md` (the port count, the ASan tooling,
  `reset_state()`), each naming what replaced it. Other records gained a "Later" or "not
  done here" line where 2026-11-30's work changed what they describe.
- **Sandbox paths** replaced by the repository's name
  (github.com/billsix/geometricalgebra) or dropped.
- **`.keep`** in `tasks/archive/`, `tasks/reference/` and `tools/`.

## How the long ones were read

The decisions these docs held that are still in force had been harvested into
`CLAUDE.md` and `tasks/reference/porting-samples-to-python.md` earlier the same day
(`tasks/archive/2026/11/30/docs-fix-claude-md-and-readme-and-harvest-archive-decisions.md`).
For the four longest (`python-bindings-and-notebooks.md` at 618 lines,
`pythonic-cleanup.md`, `port-to-meson.md`, `notebook-structure-and-types.md`), the
record was written from the result, decision and execution sections, and the plan and
inventory sections were skimmed by heading, not read line by line. Their full text is in
git history before this task's commits.

## Verification

- No hex id under `tasks/` (outside `tasks/review/`) fails to resolve.
- `git grep -w Bill -- tasks/archive` is empty.
- None of the seventeen has a `**Status:**` line, an unchecked box, a `## Plan` or a
  `## Open questions` section, and every `tasks/` path they cite exists.
