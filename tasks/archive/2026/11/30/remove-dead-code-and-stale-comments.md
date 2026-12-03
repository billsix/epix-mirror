# Remove dead code and stale comments

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Source:** tasks/review/2026/11/30/repo-review.md §4.6, §8.4, §3.4, §4.1.17 F20

**Part of:** `tasks/apply-cpp-coding-standard.md` (step 6)

## What was asked

Delete the code the review showed to be unreachable and correct the comments that
describe files, phases or behaviour that no longer exist. Done = each item is removed or
corrected, the build is warning-free, and every sample's output is unchanged. Under the
fork policy dead code is a good reason to change upstream code; duplication and style
are not, so the duplicated constructors and polyhedra the review listed stay.

## What was done

Each name was searched for again across `src/`, `include/`, `python/`, `build-aux/`,
`tests/`, `samples/` and `doc/*.xp` before it was deleted; each had only its own
definition.

- **Unused iterator aliases:** `ep2` (`src/pen_fill.cc`, `src/pen_line.cc`), `dolci`
  (`src/domain.cc`, `src/plots.cc`, `src/surface.cc`, and a fourth copy in
  `include/epix/plot_algorithms.h` that the review did not list), `CLI`
  (`src/screen_crop.cc`), `Hp` (`src/clipping.cc`). `Tp` went with the ownership task.
- **Unused functions:** `sphere_posn` (`src/geometry.cc`; declared in no header),
  `d_bin::loc` (`src/data_bins.cc`). `paint_state::clone` went with the ownership task.
- **`src/cropping.cc` and `include/epix/cropping.h` are deleted:** the class
  `crop_state` and the global `the_crop_box()`, which nothing outside those two files
  named. The library is 77 sources and 86 headers.
- **Commented-out code:** nine `// sort(...)` lines in `src/surface.cc`, the old body of
  `tikz::set_unitlength`, the three `sp` (scaled point) fragments of `src/length.cc`,
  and a block in `src/Color_CMYK.cc`.
- **Comments corrected:** `meson.build` ("Phase 1", "Phase 2", and files that do not
  exist), `meson_options.txt`, `.dockerignore` (and four patterns for build outputs an
  out-of-tree build never leaves), `entrypoint/build.sh`, `python/pyproject.toml`, and
  four comments in `python/epix/_epix.cc` (the phase names, and two that described the
  arity test as a trial call, which it has not been since `callable_takes_two`).
  `build-aux/asan_smoke.cc` and the `animate()` docstring of `python/epix/figure.py`
  were corrected by the sanitizer and verification tasks.

## Left as it is, with the reason

- **`eepic::set_fill_state`** is marked "unused" in `src/eepic.cc` and is not dead:
  `format` declares it pure virtual, so every format must define it, and the PSTricks
  and TikZ formats call theirs.
- **`frac::reduce()`** has no caller here and stays, by the maintainer's decision of
  2026-11-30 (option (a) keep and fix it, over (b) remove it); the bug task fixed it.
- **`scenery::cull()`** was listed here as doing nothing; the bug task made it work.
- **The duplicated code of the record's §4.6** (six `scenery` constructors, the front
  and back polyhedra, the three masks, two `gcd`s, four `*_Layer` classes): not dead,
  and duplication alone is not a reason under the fork policy.

## Verification

`make test` passed (79/79 ports, 62 regression checks, the stub current, 86 headers,
80/80 notebooks in one process), which also shows no ported sample's output changed;
`make sanitize` passed (109/109 programs under each sanitizer, so every figure of
`samples/` and `doc/` still builds and runs); `make format` was green. The library
builds without warnings at `warning_level=3`.
