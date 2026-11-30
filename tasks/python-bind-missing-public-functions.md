# Python binding: bind the public functions the ports and users are missing

**Status:** proposed — needs go-ahead
**Priority:** 7
**Difficulty:** 5
**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)
**Source:** tasks/review/2026/11/30/repo-review.md §4.4.10 F23

## BLUF

Roughly 200 public C++ names have no Python binding. Bind the ones a figure author needs, starting with
the smallest gaps. Done = an agreed list is bound, each with a stub entry and a small rendered example,
and the reasons for leaving the rest unbound are written in `CLAUDE.md`.

## Context

- Read first: the binding reference doc of github.com/billsix/runClaudeInContainer
  (`tasks/reference/cpp-python-bindings.md`), and the archived binding task
  `tasks/archive/2026/06/11/python-bindings-and-notebooks.md` for the tiers already bound.
- **The gaps (§4.4.10), from a crude name comparison that also catches methods, so re-derive the list:**
  `set_cyan`; the log axes and grids (`h_log_axis`, `v_log_axis`, `log_grid`); `spline`, `polygon`,
  `polyline`; `histogram` (the one sample without a port needs it and a data file); the `front_`/`back_`
  solids and latitudes; `frontplot_S`/`_R`, `backplot_S`/`_R`; `crop_*`, `clip_to`, `h_error_bar`;
  `print_pst`, `print_tikz`, `eepic_format`; `Sec`, `Csc`, `Cot`; the `CMY`/`CMYK`/`Gray` factories.
- `blackplot` and `whiteplot` are declared and never defined in C++
  (`tasks/headers-self-contained-and-remove-declared-only-functions.md`); do not bind them.
- The log grid has a drawing bug (`tasks/fix-upstream-correctness-bugs.md`, item 5); bind it after the
  fix.

## Plan

1. Derive the exact list: the functions declared in the headers `build-aux/make_header` lists, less those
   named in `python/epix/_epix.cc`.
2. Agree the subset with the maintainer.
3. Bind in groups, each with its stub entry, `tools/check_stub.sh`, and a notebook cell that renders it.

## Open questions

1. Which groups? Recommended first: `set_cyan`, the log axes and grid, `polygon`/`polyline`/`spline`, the
   TikZ and PSTricks output formats.
