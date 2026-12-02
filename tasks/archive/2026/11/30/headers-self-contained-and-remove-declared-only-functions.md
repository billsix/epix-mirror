# Headers: make each one compile alone, and define or remove the functions that are only declared

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Source:** tasks/review/2026/11/30/repo-review.md §4.3.1, §4.3.2, §4.3.3, §4.3.6, §5.1
F10 F15

**Part of:** `tasks/apply-cpp-coding-standard.md` (step 5)

## What was asked

Eleven public headers compiled only because of the order in which `epix.h` is assembled,
two had no include guard, and six declared functions had no definition, so a user who
called them got a link error. Done = every header in `include/epix/` passes
`g++ -std=c++20 -fsyntax-only` alone, a check does that for all of them, the
declarations are defined or removed, and `make_header` fails when a header is missing.

## What was done

- **`tools/check_headers.sh`, new, and part of `make test`.** It compiles each of the 87
  headers alone and requires an include guard in each. Its first run failed on the
  eleven headers the review named and on the two without guards.
- **Includes added** (three rounds, each showing the next missing name): `axis.h` ←
  `picture.h`; `crop_algorithms.h` ← `edge_data.h`; `data_file.h` ← `<string>`,
  `triples.h`, `functions.h`; `intersections.h`, `markers.h` ← `triples.h`; `legend.h` ←
  `<list>`, `triples.h`; `legend_tile.h` ← `<list>`; `pen_arrow.h` ← `arrow_style.h`;
  `pen_fill.h` ← `pen_data.h`; `plots.h` ← `domain.h`; `tikz.h` ← `format.h`, `Color.h`,
  `length.h`. **Guards added** to `facet.h` and `surface.h`.
- **Declared and never defined.** `axis::dec()` is defined: the manual documents it
  (`doc/manual.tex`, "`Ax.dec(); // decimals (default)`"), and `tests/regressions.cc`
  has a case for it. Removed, being in no manual, sample or notebook: `blackplot` and
  `whiteplot` (two overloads each), `path::is_closed`, `path::is_filled`,
  `arrow_data::clip`, and **`rect(const P&, const P&, bool)`, a seventh that the
  review's search by name could not see** because the two-argument `rect` is defined.
- **`build-aux/make_header`** exits 1 naming the header when one of its list is absent
  (it used to write a shorter `epix.h` and exit 0), and its banner has no date and no
  path, so two runs give the same file. Meson already regenerates `epix.h` when the
  script changes (done in the ownership task).
- **Comments corrected:** `domain.h` (members are private), `Color_Sep.h` (each layer's
  `to_rgb`), `format.h` (the `fmt_template` files are not in the repository; no count of
  virtual functions), `sphere.h` (`shift` and `scale`, not operators), and the banners
  of `pen_arrow.h`, `pen_fill.h`, `spline_data.h`, `mask_diamond.h`.

## Decisions

- **Define what the manual documents, remove the rest** (the maintainer's rule for
  `blackplot` and `whiteplot`, 2026-11-30, applied to all seven). Removing a declaration
  that never linked breaks no program that built. `path::is_closed` and `is_filled`
  would have been one line each to define; they were removed under the same rule, and
  can be added when something needs them.
- **The check lives in `make test`**, not `make format`: it compiles, and `make test` is
  the gate that already needs the compiler.
- **Includes are added to the headers although `make_header` strips them** from
  `epix.h`: the headers are also installed one by one and included directly by the
  library and the tests.

## The wider search for declared-only functions

The review matched declarations to definitions by name. To catch an undefined overload
of a defined name,
`tasks/adhoc/headers-self-contained-and-remove-declared-only-functions/declared_not_defined.py`
(removed with this task's archive commit) scanned every header for declarations without
a body and compared each one's qualified name and parameter count with
`nm -C --defined-only build/libepix.a`. It printed 56 lines; 55 were not functions
(constants and vectors written with constructor syntax, and members that are pointers to
functions) and one was `rect(const P&, const P&, bool)`. Its limit: two overloads with
the same number of parameters and different types look the same to it.

## Verification

- `tools/check_headers.sh`: 87 of 87 headers compile alone and have a guard.
- `make_header` with `Sline.h` moved away exits 1 and names it; run twice it writes
  identical files.
- `make test` passed (79/79 ports, 62 regression checks, the stub current, 87 headers,
  80/80 notebooks in one process); `make sanitize` passed (109/109 under each
  sanitizer); `make format` was green and the header check passed again after it.
- No figure output changed: the port sweep compares every ported sample, and nothing in
  this task changes generated code.
