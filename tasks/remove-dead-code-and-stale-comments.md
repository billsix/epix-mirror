# Remove dead code and correct stale comments

**Status:** decided, ready to implement — needs go-ahead to start
**Priority:** 6
**Difficulty:** 3
**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)
**Source:** tasks/review/2026/11/30/repo-review.md §4.6, §8.4, §3.4, §4.1.17 F20

## BLUF

Delete the code the review showed to be unreachable and correct the comments that describe files, phases
or behaviour that no longer exist. Done = each item below is removed or corrected, the build is
warning-free, and every sample's output is unchanged.

## Context

- **Part of:** `tasks/apply-cpp-coding-standard.md`. Policy: `CLAUDE.md`, "Conventions for working here" (the fork policy of 2026-11-30: upstream code and the API may change when there is a good reason; a correct fix wins over byte-identity with upstream's output; style alone is not a reason); dead code is a good reason,
  duplication and style are not, so the duplicated constructors and polyhedra of §4.6 stay.
- **Dead (§4.6), each with the grep in the record:** aliases `ep2` (`src/pen_fill.cc:57`,
  `src/pen_line.cc:55`), `dolci` (`src/plots.cc:59`, `src/surface.cc:58`, `src/domain.cc:47`), `CLI`
  (`src/screen_crop.cc:41`), `Tp` (`src/screen_data.cc:65`), `Hp` (`src/clipping.cc:43`); `sphere_posn`
  (`src/geometry.cc:64`); `d_bin::loc`; `the_crop_box()` with `include/epix/cropping.h` and `crop_state`;
  `eepic::set_fill_state`; `paint_state::clone`; commented-out code at
  `src/surface.cc:123` (9 blocks), `src/tikz.cc:162-168`, `src/length.cc:84-157`,
  `src/Color_CMYK.cc:53-57`.
- Re-run each grep before deleting: "no caller in this repository" is not "no caller"; a public function
  a user's `.xp` could call (`frac::reduce`) needs the fork policy's good reason, and "unused here" alone
  is not one. `scenery::cull()` (§4.1.17) does nothing and belongs to the bug task.
- **Stale comments (§8.4):** `meson.build:7-9, 60-61, 98-99, 196`; `meson_options.txt:2, 17`;
  `build-aux/asan_smoke.cc:6`; `.dockerignore:13-15`; `entrypoint/build.sh:5`;
  `python/pyproject.toml:44-46`; `python/epix/_epix.cc:1-12, 323-324, 788-789`;
  `python/epix/figure.py:237-240`.

## Plan

1. Internal dead code first (aliases, `sphere_posn`, commented-out blocks); build; output diff.
2. The unreachable public pieces, one commit each, with the grep in the commit message.
3. The comments.

## Options considered and what was decided

Decided by William Emerison Six <billsix@gmail.com>, 2026-11-30; each item lists every option that was on the table.

1. **`frac::reduce()`** (public, no caller here):
   - (a) Keep it, and fix it with the other `frac` bugs in `tasks/fix-upstream-correctness-bugs.md`.
     **Chosen.** It is not removed by this task.
   - (b) Remove it. Rejected.
