# Headers: compile on their own, guard the two unguarded ones, and resolve the declared-only functions

**Status:** decided, ready to implement — needs go-ahead to start
**Priority:** 4
**Difficulty:** 4
**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)
**Source:** tasks/review/2026/11/30/repo-review.md §4.3.1, §4.3.2, §4.3.3, §4.3.6, §5.1 F10 F15

## BLUF

Eleven public headers compile only because of the order in which `epix.h` is assembled, two have no
include guard, and six declared functions have no definition, so a user who calls them gets a link
error. Done = every header in `include/epix/` passes `g++ -std=c++20 -fsyntax-only` alone, a check does
that for all of them, the six declarations are defined or removed, and `make_header` fails when a header
is missing.

## Context

- **Part of:** `tasks/apply-cpp-coding-standard.md`. Policy: `CLAUDE.md`, "Conventions for working here" (the fork policy of 2026-11-30: upstream code and the API may change when there is a good reason; a correct fix wins over byte-identity with upstream's output; style alone is not a reason); removing a declaration that never
  linked breaks no working caller.
- **Not self-contained (§4.3.1):** `axis.h`, `crop_algorithms.h`, `data_file.h`, `intersections.h`,
  `legend.h`, `legend_tile.h`, `markers.h`, `pen_arrow.h`, `pen_fill.h`, `plots.h`, `tikz.h`. Reproduce:
  `cd include/epix && g++ -std=c++20 -fsyntax-only -I. -I.. <header>`.
- **Declared, never defined (§4.3.2):** `axis::dec` (`axis.h:51`), `arrow_data::clip`
  (`arrow_data.h:57`; `clip_to` is the defined one), `path::is_closed`, `path::is_filled`
  (`path.h:101-102`), `blackplot`, `whiteplot` (`plots.h:169-177`). The review matched by name; an
  undefined overload of a defined name would have been missed, so link a program that takes the address
  of every declared function, or compare `nm` output with the headers.
- **No include guard (§4.3.3):** `facet.h`, `surface.h`.
- **`build-aux/make_header:35-40` (§5.1):** `cat $HEADERS | grep …` then `exit 0`: a missing header gives
  a truncated `epix.h` and success; line 17 embeds the date; `meson.build:136` does not list the script in
  `depend_files`. `make_header` strips every `#include`, so adding includes to the headers does not change
  the umbrella header.
- **Comments that misstate the interface (§4.3.6):** `domain.h:69`, `Color_Sep.h:71, 94, 117`,
  `format.h:33-49`, `sphere.h:39-40`, the banners of `pen_arrow.h`, `pen_fill.h`, `spline_data.h`,
  `mask_diamond.h`.

## Plan

1. Add the missing includes and the two guards.
2. A check script that compiles each header alone, wired into `make test` or `make format`'s gate.
3. For each declared-only function: define it if the manual documents it, else remove the declaration;
   list what was removed in `CLAUDE.md`.
4. `make_header`: fail on a missing header, drop the date, add the script to `depend_files`.
5. Correct the misstated comments.
6. Build, port sweep, output diff (no output should change).

## Options considered and what was decided

Decided by William Emerison Six <billsix@gmail.com>, 2026-11-30; each item lists every option that was on the table.

1. **`blackplot` and `whiteplot`, declared and never defined:**
   - (a) Remove the declarations, unless the manual documents them (check `doc/` first; if it does, define
     them). **Chosen.**
   - (b) Define them regardless. Rejected.
