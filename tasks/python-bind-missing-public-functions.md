# Python binding: bind the public functions the ports and users are missing

**Status:** first pass done 2026-11-30 (see "First pass"); the second pass waits on the
maintainer's choice of groups (open question 1)

**Priority:** 7

**Difficulty:** 5

**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)

**Source:** tasks/review/2026/11/30/repo-review.md §4.4.10 F23

## BLUF

Roughly 200 public C++ names have no Python binding. Bind the ones a figure author
needs, starting with the smallest gaps. Done = an agreed list is bound, each with a stub
entry and a small rendered example, and the reasons for leaving the rest unbound are
written in `CLAUDE.md`.

## Context

- Read first: the binding reference doc of github.com/billsix/runClaudeInContainer
  (`tasks/reference/cpp-python-bindings.md`), and the archived binding task
  `tasks/archive/2026/06/11/python-bindings-and-notebooks.md` for the tiers already
  bound.
- **The gaps (§4.4.10), from a crude name comparison that also catches methods, so
  re-derive the list:** `set_cyan`; the log axes and grids (`h_log_axis`, `v_log_axis`,
  `log_grid`); `spline`, `polygon`, `polyline`; `histogram` (the one sample without a
  port needs it and a data file); the `front_`/`back_` solids and latitudes;
  `frontplot_S`/`_R`, `backplot_S`/`_R`; `crop_*`, `clip_to`, `h_error_bar`;
  `print_pst`, `print_tikz`, `eepic_format`; `Sec`, `Csc`, `Cot`; the
  `CMY`/`CMYK`/`Gray` factories.
- `blackplot` and `whiteplot` are declared and never defined in C++
  (`tasks/archive/2026/11/30/headers-self-contained-and-remove-declared-only-functions.md`);
  do not bind them.
- The log grid has a drawing bug
  (`tasks/archive/2026/11/30/fix-upstream-correctness-bugs.md`, item 5); bind it after
  the fix.

## Plan

1. Derive the exact list: the functions declared in the headers `build-aux/make_header`
   lists, less those named in `python/epix/_epix.cc`.
2. Bind the first groups of decision 1; bring the rest of the list back to the
   maintainer.
3. Bind in groups, each with its stub entry, `tools/check_stub.sh`, and a notebook cell
   that renders it.

## Options considered and what was decided

Decided by William Emerison Six <billsix@gmail.com>, 2026-11-30; each item lists every
option that was on the table.

1. **Which groups first?** `set_cyan`; the log axes and grid; `polygon`, `polyline`,
   `spline`; the TikZ and PSTricks output formats. **Chosen** (the recommendation). The
   rest of the list (the `front_`/`back_` solids, `crop_*`, `clip_to`, error bars, the
   trigonometric extras, `histogram`) was not chosen for the first pass and is decided
   after it.

## First pass (done 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized that day)

Bound, each mirrored in `build-aux/asan_smoke.cc` and present in the regenerated stub:

- `set_cyan` (with the binding-defaults task).
- **Log axes and grids:** `h_log_axis`, `v_log_axis`; `log_grid`, `log1_grid`,
  `log2_grid`, each between two corners or filling the bounding box.
- **Splines:** `spline` with three control points, with four, each with or without a
  point count, and through a list of points (the natural spline, whose end condition the
  bug task fixed).
- **Output formats:** `print_tikz`, `print_pst`, `eepic_format` (`tikz_format` and
  `pst_format` were bound already).
- **The rendered example** is `notebooks/log_grid_and_splines.py`, a demonstration
  notebook with no C++ sample. Its image was looked at: the grid has all four edges, the
  axes carry ticks at the grid lines, the quadratic runs between its end points, and the
  natural spline passes through its four knots.

**`polygon` and `polyline` do not exist.** The decision named them; in
`include/epix/path.h` they were two lines inside a comment headed "Slated for removal",
with no definition. The comment is deleted. Python already has the equivalent:
`epix.Path(data=[...], closed=True, filled=False)`.

Verified: `make format`; `make test` (79/79 ports, 62 regression checks, the stub
current, 86 headers, the type check, 81/81 notebooks in one process); `make sanitize`
(109/109 under each sanitizer); `make format` again, unchanged.

## What is still unbound

Re-derived 2026-11-30 as the plan asked: the free functions declared at namespace scope
in the headers `build-aux/make_header` lists, less every name that appears in
`python/epix/_epix.cc`. 114 names (methods are not counted):

- **Complex functions (17):** `Arg`, `expC`, `logC`, `powC`, `sqrtC`, `SinC`, `CosC`,
  `TanC`, `CotC`, `SecC`, `CscC`, `SinhC`, `CoshC`, `TanhC`, `CothC`, `SechC`, `CschC`.
- **Real functions (23):** `Sec`, `Csc`, `Cot`, `sech`, `csch`, `coth`, `asech`,
  `acsch`, `acoth`, `sinx`, `cylindrical`, `spherical`, `lin_log`, `log_lin`, `log_log`,
  `gcd`, `min`, `max`, `inf`, `sup`, `zero`, `newton`, `snip_to`.
- **Color factories (11):** `CMY`, `CMYK`, `Gray`, `CyanK`, `MagentaK`, `YellowK`,
  `CMY_Black`, `CMY_White`, `CMYK_Black`, `CMYK_White`, `Gray_Neutral`.
- **Drawing state (11):** `cmyk`, `clip_to`, `crop_box`, `crop_rectangle`,
  `crop_ellipse`, `crop_diamond`, `arrow_ratio`, `dash_size`, `dot_sep`, `tick_size`,
  `no_label_border`.
- **Markers and axis labels (10):** `h_error_bar`, `arc_measure`, `bbox`, `h_axis_tick`,
  `v_axis_tick`, `v_axis_masklabels`, `h_axis_log_labels`, `v_axis_log_labels`,
  `h_axis_log_masklabels`, `v_axis_log_masklabels`.
- **Curves (5):** `ellipse_arc`, `ellipse_top`, `ellipse_bottom`, `ellipse_left`,
  `ellipse_right`.
- **Solids and curves on a sphere (22):** `front_`/`back_` each of `arc`, `arc2`,
  `line`, `triangle`, `tetra`, `cube`, `octa`; `back_latitude`, `back_longitude`;
  `frontplot_S`, `frontplot_R`, `backplot_S`, `backplot_R`; `disk_line`,
  `hyperbolic_line`.
- **Picture plumbing (12):** `write` (two), `pre_write`, `post_write`, `import`,
  `inlay`, `inlay_horizontal`, `inlay_vertical`, `the_picture`, `pic_units_per_pt`,
  `units_per_pic_unit`, `pt_to_screen`, and `get_lengths`.
- **Data (2):** `histogram`, `plot_int`.

## Open questions

1. **Which of these groups does the second pass bind?** Recommended: (a) the color
   factories, the drawing-state setters, the markers and axis labels, the curves, and
   the solids and sphere curves (59 names: what a figure author calls), leaving out the
   complex and real functions (Python's `cmath` and `math` already provide them, and
   none draws), the picture plumbing (internal, or replaced by `figure()`), and
   `histogram` until its data file exists. The alternative is (b) everything that links,
   114 names.
