# Fix the correctness bugs in the upstream C++, one per commit, with the changed output reviewed

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Source:** tasks/review/2026/11/30/repo-review.md §4.1 F7

**Part of:** `tasks/apply-cpp-coding-standard.md` (step 3)

## What was asked

The deep review found 22 defects in `src/` by reading, with nothing run. Fix each in its
own commit with a failing case first, review any sample output that changes, and list
each fix in `CLAUDE.md`'s "libepix bugs fixed here". Done = every item of §4.1 is fixed,
shown not to be a bug, or left with a written reason. Policy: `CLAUDE.md`, "Conventions
for working here" (a correct fix wins over byte-identity with upstream's output; style
alone is not a reason to change upstream code).

## What was done

**The test program.** `tests/regressions.cc` holds one case per fix. `tools/test.sh`
(`make test`) compiles it against the library the ports were checked with, and
`entrypoint/sanitizer_gate.sh` runs it under UBSan and ASan. It has no framework: a case
is a function that calls `check()`, a row in `kCases` names it, and a case that throws
fails. `eepic_of()` draws a small figure and returns its eepic text, for cases about
what a figure contains. The cases include the library's own headers (`include/epix/`),
because `frac` and `interval` are not in the public `epix.h`.

**The fixes**, one commit each, numbered as in the record's §4.1. "Figures" means the
108 programs of `samples/` and `doc/`, whose eepic was compared before and after every
fix.

| # | Commit subject | What was wrong | Figures changed |
| -- | -- | -- | -- |
| 1 | picture: the deprecated globals x_min ... y_size follow the bounding box | copies taken once, before any picture existed | 4, on purpose (below) |
| 2 | frac: keep the sign in division, comparison and reduce() | `m_num = -1`; `int * unsigned` comparisons; unsigned division in `reduce()` | 0 |
| 3 | affine: invert() sends the origin to -A^{-1} m_00 | two wrong signs in the translation | 0 |
| 4 | Complex: SinhC has the real part sinh(a) cos(b), not its negative | a minus sign; `TanhC`, `CothC`, `CschC` inherited it | 0 |
| 5 | curves: a log grid draws its top edge | the right edge drawn twice, the top never | 0 |
| 6 | axis: log-axis labels cope with a range holding no integer, or one | a signed difference passed as an unsigned count | 0 |
| 7 | length: a size string without units is in points instead of throwing | `substr(npos, 2)` | 0 |
| 8 | path_data: data() keeps the first point, and an empty vector is an empty path | `size() - 1` wrapped; heads only | 0 |
| 9 | spline: the natural spline is natural at its right end, and copes with few points | wrong last second derivative; 0/0 with two points; throws with fewer | 0 |
| 10 | interval: an intersection takes each endpoint from the interval that supplies it | closed flags ANDed; bracket read at index 0 | 0 |
| 11 | data_file: delimiters of any length, column 0, and an empty data set | one-character delimiter; invalidated iterators; index 0 wrapped; `at(0)` on no columns (15 sites) | 0 |
| 12 | data_bins: a range shorter than one unit is one bin, and zero width is no bins | division by a zero count; an empty list dereferenced | 0 |
| 13 | axis: no thousands separator between a minus sign and the first digit | `$-,123,456$` | 0 |
| 14 | functions: acsch is defined for negative arguments | the logarithm of a negative quotient | 0 |
| 15 | intersections: circles in parallel planes a distance apart do not meet | parallel planes taken for one plane | 0 |
| 16 | sphere: scale() takes its factor by value | `scale(double&)` rejected a literal | 0 |
| 17 | surface: scenery::draw() honours scenery::cull() | `m_cull` assigned and never read | 0 |
| 18 | screen: a default-constructed screen can be copied | `clone()` through a null pointer | 0 |
| 19 | Color: the default constructor owns its color | a pointer taken from a temporary, then freed twice | 0 |
| 21 | plots, arrow_data, curves: a count of zero draws nothing instead of dividing by it | infinite steps; `size() - 1` wrapped; `fractal` at depth 0 threw | 0 |
| 22 | eepic: a hatch fill computes its scan lines once per pass | `data()` rebuilt twice per loop iteration | 0 |

Each of 1 to 21 that was fixed is listed in `CLAUDE.md`, "libepix bugs fixed here". Item
22 is a performance fix and has no case; its proof is that no figure changed.

**The four figures that changed (item 1).** `doc/basepoint.xp`, `doc/cb.xp`,
`doc/sgn.xp` and `doc/sinx.xp` read the deprecated globals, which were 0 whatever the
picture. With the globals live, each gains what it had lost. `doc/sgn.xp` was checked
line by line against `doc/sgn.eepic`, the figure upstream committed for the manual: it
now draws the two horizontal branches (`\path(0,0)(0.75,0)` and
`\path(1.5,0.75)(0.75,0.75)`) and puts its caption at `\put(0.75,-0.055348)`, the same
coordinates as the committed figure, where before the fix the branches were missing and
the caption sat at mid-height. The other three gain one path each. Their rendered PNGs
were not looked at.

## Left as it is, with the reason

- **Item 20, `src/label_data.cc:115`** (`(m_mark == HTICK && A == t) || A == b`): the
  precedence lets a vertical tick's label align to `b`. The intent cannot be read from
  the code (the comment says "prevent unseemly alignment" and the two branches accept
  `l` and `r` for both kinds of tick), no figure exercises the difference, and
  `tasks/archive/2026/06/09/modernize-cxx-standard.md` already recorded that the
  precedence stays. Not changed.
- **Item 15, second half:** `Plane * Segment` and `Segment * Segment` warn about
  parallel arguments and then divide by zero. They return a `P`, which has no malformed
  state as a `Segment` or `Circle` has; a non-finite point after the warning is harder
  to mistake for an answer than any finite point would be.
- **Item 21, `envelope` with zero points:** it computes an infinite step and uses it
  only to advance past the one tangent line it draws at `t_min`. Harmless; not changed.
- **Item 9, `loop`:** `spline(std::vector<P>)` passes `loop = true` when the first and
  last points are equal, and the constructor then appends the first point again, giving
  an interval of zero length. A function graph cannot return to its first point, so what
  this was for is unclear. Not changed.

## Decisions

- **A plain test program, not the doctest framework** that the shared C++ standard asks
  for. doctest puts a `TEST_CASE` beside each function, inside the upstream source
  files; that is the drift from upstream the fork policy rules out. One file under
  `tests/` keeps the cases out of `src/`.
- **Item 1, references** (the maintainer's choice, 2026-11-30, over removing the globals
  and editing the four examples). A user program that declares its own
  `extern double x_min` no longer links; the header's declaration is the supported one.
- **Item 14 keeps the original expression for positive arguments**, so no value that was
  finite before changes in its last bit; `asinh(1/x)` would have been shorter.
- **Item 17 is two functions**, `draw()` and `draw(int)`, where there was
  `draw(int cull = 0)`. The Python binding calls `draw(int)` with its own default of 0
  and binds no `cull()`, so Python is unaffected; whether Python should get `cull()`
  belongs to `tasks/python-bind-missing-public-functions.md`.
- **An empty data set is accepted everywhere in `data_file`** (item 11) through one
  helper, `row_count()`, where 15 places read `m_data.at(0).size()`. `avg` of a bad
  column, or of no rows, is 0 with a warning, where it divided by the row count.
- **A zero count draws nothing** (items 9, 21) and **too few points make an empty
  curve** (items 8, 9), with no warning: the caller asked for nothing.

## What the review expected and did not happen

- **Item 5 "changes sample output":** no sample calls `log_grid`, `log1_grid` or
  `log2_grid` (`samples/log.xp` draws its own grid), so no figure changed.
- **Item 19 "reachability unknown":** `const Color unset;` reaches it. The case
  segfaulted before the fix.
- **Item 13** cannot be shown in a figure: a label at a coordinate of six digits is
  outside the default clip box. The case calls the formatter `__epix_coord_as_double`
  directly, declaring it itself.

## Verification

- Each case was run before its fix and failed (items 16, 18, 19 by not compiling or by
  crashing; the no-integer half of item 6 was not run before the fix, because it does
  not terminate), then passed.
- After each fix: the library rebuilt, the cases passed, and all 108 figures' eepic was
  compared with the previous state
  (`tasks/adhoc/fix-upstream-correctness-bugs/check.sh`, removed with this task's
  archive commit).
- At the end: `make test` passed (79/79 ports identical, 60 checks in
  `tests/regressions.cc`, the stub current, 80/80 notebooks identical in one process);
  `make sanitize` passed (109/109 programs clean under UBSan in trap mode and under
  ASan, the regression program among them); `make format` was green.

## Found along the way

- `spline(std::vector<P>)`'s `loop` argument (above).
- `axis::draw_labels` and every drawing call are clipped to a default box of about
  ±100000 units, which is why item 13 could not be tested through a figure.
