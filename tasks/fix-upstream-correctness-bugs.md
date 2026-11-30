# Fix the correctness bugs in the upstream C++, one per commit, with the changed output reviewed

**Status:** decided, ready to implement — needs go-ahead to start
**Priority:** 3
**Difficulty:** 6
**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)
**Source:** tasks/review/2026/11/30/repo-review.md §4.1 F7

## BLUF

The review found about twenty bugs in `src/` by reading. Fix each in its own commit with a failing case
first, review any sample output that changes, and list each fix in `CLAUDE.md`'s "libepix bugs fixed
here". Done = every item of §4.1 is fixed, shown not to be a bug, or left with a written reason.

## Context

- **Part of:** `tasks/apply-cpp-coding-standard.md` (the umbrella). **Depends on:**
  `tasks/verification-same-libepix-saved-port-sweep-and-make-test.md` (without it the oracle is the old
  library) and, preferably, `tasks/add-sanitizer-gate.md`.
- Policy: `CLAUDE.md`, "Conventions for working here" (the fork policy of 2026-11-30: upstream code and the API may change when there is a good reason; a correct fix wins over byte-identity with upstream's output; style alone is not a reason).
- Nothing was run in the review: each bug is confirmed by reading. Start each with a small program that
  shows it.
- **The list** (full evidence in the record, §4.1, items numbered as there):
  1. `src/picture.cc:66-99, 334-335`: the deprecated globals `x_min … y_size` are copied once from
     uninitialised `new double` and never updated; `doc/basepoint.xp`, `doc/cb.xp`, `doc/sgn.xp`,
     `doc/sinx.xp` read them.
  2. `src/frac.cc:129` (`m_num = -1`), `:136, 171-185` (signed/unsigned).
  3. `src/affine.cc:238-239`: two wrong signs in `invert()`.
  4. `src/Complex.cc:188`: `SinhC` real part negated.
  5. `src/curves.cc:421`: log grids draw the right edge twice and never the top. Changes sample output.
  6. `src/axis.cc:517, 532, 563, 578`: `int` difference passed as `unsigned`.
  7. `src/length.cc:225-226`: a size string with no unit throws.
  8. `src/path_data.cc:70, 227-235`.
  9. `src/spline.cc:43, 64, 89`.
  10. `src/interval.cc:104, 162-163`.
  11. `src/data_file.cc:122, 334, 357, 417`.
  12. `src/data_bins.cc:148, 313`.
  13. `src/axis.cc:685-690`: thousands separators.
  14. `src/functions.cc:87`: `acsch` of a negative.
  15. `src/intersections.cc:64, 175, 215`.
  16. `include/epix/sphere.h:69`: `Sphere::scale(double&)`.
  17. `src/surface.cc:658-670`: `scenery::cull()` does nothing.
  18. `src/screen.cc:63, 67`: copying a default `screen` dereferences null.
  19. `src/Color.cc:57`: the default constructor takes a pointer from a temporary (reachability unknown).
  20. `src/label_data.cc:115`: precedence (intent unknown; an archived task left it alone).
  21. Divisions by a zero count in `src/plots.cc` and `src/spline.cc`; `src/arrow_data.cc:69`;
      `src/curves.cc:522`.
  22. `src/eepic.cc:96-103`: `bd.data()` recomputed twice per iteration (performance).
- The Python binding wraps some of these (`frac`, `Complex` functions, log grids): re-run the port sweep
  after each, and update the affected port's expected output with the C++ one.

## Plan

1. For each item: a minimal failing program, the fix, the port sweep and a diff of every sample's output
   before and after; where output changes, look at the rendered figure and say in the commit why the new
   one is right.
2. One commit per bug; add each to "libepix bugs fixed here" in `CLAUDE.md`.
3. Items 19 and 20: establish reachability or intent first; if it cannot be shown to matter, record that
   and leave the code.
4. Item 1: make the globals references to the live values (decision 1).

## Options considered and what was decided

Decided by William Emerison Six <billsix@gmail.com>, 2026-11-30; each item lists every option that was on the table.

1. **The deprecated globals `x_min … y_size`:**
   - (a) Make them references to the live values, so old figures keep working. **Chosen.**
   - (b) Remove them and edit the four manual examples that read them. Rejected.
2. **`frac::reduce()`** (public, no caller in this repository; asked in
   `tasks/remove-dead-code-and-stale-comments.md`): (a) keep it and fix it here with the other `frac` bugs,
   **chosen**; (b) remove it, rejected.
