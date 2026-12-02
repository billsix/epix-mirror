# Notebooks: turn the bare ports into explained examples

**Status:** decided, ready to implement — needs go-ahead to start

**Priority:** 4

**Difficulty:** 6

**Depends on:** `tasks/source-notebook-grouping.md` (decision 1)

**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)

**Source:** tasks/review/2026/11/30/repo-review.md §3.1, §3.2, §3.3, §3.4, §3.5 F18

## BLUF

79 of the 81 notebooks are a title, a sentence or two, and code. The maintainer wants
them explained, written by the agent (William Emerison Six <billsix@gmail.com>,
2026-11-30: "explanations would be great! please add them yourself"). Done = each ported
notebook says what the figure shows, walks through its code in prose between the cells
and carries over what the C++ sample's comments explained; the false annotations are
corrected; the four manual-form notebooks call `epix.reset_state()`; and every port
still matches its sample byte for byte.

## Context

- Read first: `CLAUDE.md`'s notebook conventions; `samples/README` (an annotated index
  of the samples); the C++ sample beside each notebook, whose comments the ports
  dropped; and the two richer notebooks (the ones with 3 and 4 Markdown cells) as a
  starting pattern.
- **The byte-for-byte check constrains the code, not the prose.** Splitting a code cell
  to put prose between its parts must not change what is drawn or the order of calls;
  run the port's check after each notebook.
- **§3.2, false annotations:** `notebooks/newton.py:38` (`x0: int`), `weierstrass.py:28`
  (`y: int`), `lighting.py:94` (`spot_refl: float` holds a `Color`), `legend.py:28`
  (`n: int`), and 21 fields annotated `: object` in `lighting`, `decorate`, `helicoid`,
  `log`.
- **§3.3:** `contour`, `golden_rect`, `log`, `minkowski` use the manual form and never
  call `epix.reset_state()`. Decided 2026-11-30: they call it. An archived task
  (`tasks/archive/2026/06/11/notebook-structure-and-types.md:186`) kept plain
  `activate()` in four notebooks on purpose; read why before changing them.
- **§3.4:** `notebooks/hello.py:17` and `notebooks/build.py:17` talk about "Phase 2";
  `python/epix/__init__.py:3-12` says the package name is provisional; `hello.py` lacks
  `from __future__ import annotations`.
- **§3.5:** positional `Point(...)`, positional `Mesh`, `h_axis(8)` against
  `h_axis(n=8)`.
- `check_local_annotations.py` (github.com/billsix/runClaudeInContainer,
  `tasks/reference/`) lists 19 unannotated bindings in `notebooks/`.
- Related open tasks: `tasks/source-notebook-grouping.md` (folders for the notebooks)
  and `tasks/slice-study-notebook.md` (a new notebook). Grouping first would give the
  explanations a reading order; see the open question.

## Plan

1. Write the pattern once on three notebooks of different kinds (a plane plot, a 3D
   scene, an animation) and show them to the maintainer before doing the rest.
2. Then by group, about ten notebooks a pass: what the figure shows; the idea behind it
   (the mathematics or the ePiX feature it demonstrates); prose before each step of the
   code; what to change to see something different.
3. Fix the annotations, the keyword arguments, the stale "Phase" prose and the four
   `reset_state()` calls as each notebook is touched.
4. After each pass: `make format`, the port sweep, and a look at the rendered notebook.

## Options considered and what was decided

Decided by William Emerison Six <billsix@gmail.com>, 2026-11-30; each item lists every
option that was on the table.

1. **Folder grouping first?**
   - (a) Yes: decide the grouping of `tasks/source-notebook-grouping.md` before writing,
     so the explanations can refer to their neighbours and build on each other.
     **Chosen.**
   - (b) Write the explanations in the current flat layout and group later. Rejected.
2. **How much mathematics per notebook?**
   - (a) A short paragraph naming the idea and the ePiX feature the figure demonstrates.
     **Chosen.**
   - (b) A fuller derivation where the figure illustrates a theorem. Rejected.
3. **Who writes them:** the agent, as the maintainer asked ("explanations would be
   great! please add them yourself"). Leaving the notebooks as bare ports was the
   alternative, rejected.
4. **The four manual-form notebooks** call `epix.reset_state()` (the review's
   recommendation, accepted); leaving them as they are and documenting it was the
   alternative.
