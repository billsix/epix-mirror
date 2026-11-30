# Repository review — 2026-11-30

**What this is:** a deep, read-only audit of the whole repository (`/audit-repo deep`), requested by
William Emerison Six <billsix@gmail.com> on 2026-11-30 through `tasks/full-repo-audit.md`. Nothing was
changed except this record and the pointer to it in `CLAUDE.md`.

**Snapshot warning:** this describes the tree at commit `16033e4` on 2026-11-30.
Re-check a finding against the tree before acting on it.

**Baseline:** none — first review.

**How to read the labels.** VERIFIED means the reviewer (or the reader, with the reviewer re-checking every
item listed under "Highest priority") read the code or ran the command shown. LEAD means plausible and not
confirmed. Nothing was built or executed: every C++ bug below is verified by reading and hand-tracing, not
by a failing run.

**Cost:** six readers, about 1.36M subagent tokens (273K, 264K, 245K, 226K, 194K, 158K), one wave.

## Coverage

| # | Dimension | What was read | By |
|---|---|---|---|
| 1 | Docs ↔ docs | `CLAUDE.md`, `README.md`, `tasks/reference/verification-and-container-method.md`, in full | reader (build/docs) |
| 2 | Docs ↔ code | every claim in those three docs, checked against the tree | reader (build/docs) |
| 3 | Product content | `README.md` in full and the notebooks' structure (main thread); 26 of 81 notebooks in full, 5 compared line by line with their sample, 55 by grep (reader). **Not covered:** the upstream manual in `doc/` (62 files, 23K lines) and `samples/` beyond those 5 | main thread + reader (python) |
| 4 | Code quality | all 78 `src/*.cc` (16.9K lines) and all 87 headers (9.2K lines) in full; `python/epix/` in full (`_epix.pyi` by name-set diff). The C checkers `c_dispatch_check.py` and `c_designated_init_check.py` do not apply (no C sources; they need a compile database). `check_local_annotations.py` was run | 3 readers (src A–I, src L–Z, headers) + reader (python) |
| 5 | Generators and tools | `tools/`, `build-aux/` (except the body of `asan_smoke.cc`), `entrypoint/` in full | reader (build/docs) |
| 6 | Tests | there is no test suite; the gates that stand in for one were read (§6) | reader (build/docs) |
| 7 | Proofs | N/A | |
| 8 | Build, container, CI, packaging | `Makefile`, `Dockerfile`, `meson.build`, `doc/meson.build`, `meson_options.txt`, `.dockerignore`, `.clang-format`, `.clang-tidy`, `python/pyproject.toml` in full; `constraints.txt`, `ChangeLog`, `NEWS`, `scripts/*.in` skimmed | reader (build/docs) |
| 9 | Open-task backlog | all 9 open tasks in full | reader (tasks) |
| 10 | Archive hygiene | all 26 archived docs in full; every cited SHA checked | reader (tasks) |

## Highest priority

These change what to do next. Each was re-checked by the reviewer against the source.

1. **The byte-for-byte oracle can compare against a stale library** (§6.1).
2. **There is no test target and no CI; the 79-port check has no saved runner** (§6.2).
3. **`tasks/apply-cpp-coding-standard.md` contradicts the repo's mirror rule** and needs a decision before
   it starts (§9.1).
4. **Real bugs in upstream code**, several of which would change output if fixed (§4.1), and **memory
   leaks on every figure** (§4.2). The C++ sweep's "output must stay byte-identical" rule has to say what
   happens when the correct fix changes output.
5. **A heap over-read reachable from Python** (`epix.fractal` with a short list, §4.4).
6. **Two documented things that do not work as written** in `CLAUDE.md` (§2.1, §2.2).

## 1. Docs ↔ docs

1.1 **Port count disagrees.** `README.md:118-120` says 80 of the 81 samples are ported, the exception being
`histogram`; `CLAUDE.md:156-160` says 79/81. The tree has 81 notebooks: 79 ports, `build` (no sample) and
`hello` (a display demo that only calls `epix.show`). 79 is right. VERIFIED (`git ls-files notebooks
samples`, set difference: `histogram` only in samples, `build` only in notebooks).

1.2 **`CLAUDE.md` contradicts itself on how the scripts are generated**: lines 37-39 say `configure`/`make`
and sed; lines 143-145 say Meson `configure_file`. See §2.2. VERIFIED.

## 2. Docs ↔ code

2.1 **`CLAUDE.md:287` — the documented harness loop cannot work.**
`make shell-exec CMD='for n in NAME …; do python3 build-aux/verify_ports.py $n; done'`: make expands `$n`
to nothing, so the loop runs the harness with no name. `CLAUDE.md:84-85` itself says to write `$$var`.
VERIFIED (the line, and a scratch Makefile with the repo's `SHELL_EXEC_ARGS` printed the command with `$n`
gone).

2.2 **`CLAUDE.md:37-39` presents the retired autotools build as current** ("generated from the `*.in`
templates by `configure`/`make`"), and `CLAUDE.md:411` cites `configure.ac`. Neither exists:
`git ls-files | grep -Ei 'configure|Makefile\.am'` is empty; the templates are `scripts/*.in`, substituted
by `meson.build:157-169`. VERIFIED.

2.3 **"Warning-free … keep it that way" (`CLAUDE.md:68-69`) is not enforced.** `meson.build:5` sets
`warning_level=3` and no `werror`; `entrypoint/build_py.sh:45` compiles `_epix.cc` with no `-W` flags.
VERIFIED.

2.4 Smaller false or stale claims, all VERIFIED:
- `CLAUDE.md:147` names the editable lists `epix_sources`/`epix_headers`; they are `_epix_cc`/`_epix_h`
  (`README.md:156` has it right).
- `CLAUDE.md:355` says libasan comes from the `Dockerfile`; it is `entrypoint/01-install-base.sh:37`.
- `CLAUDE.md:104-105` and `Dockerfile:35` say every entry script activates the venv; `build.sh`,
  `examples.sh` and `examples-anim.sh` do not.
- `CLAUDE.md:58` cites `tasks/archive/.../port-to-meson.md`; the path is
  `tasks/archive/2026/06/09/port-to-meson.md`.
- `CLAUDE.md:424` says clang-format runs tree-wide; `entrypoint/format.sh` does not cover the C++ in
  `samples/` and `doc/`.
- `CLAUDE.md:118` cites `tasks/archive/2026/06/09/container-build-tooling.md` "for the design + gotchas";
  that doc describes autotools, a `Makefile.docker` and a manual `PODMAN_RUN_FLAGS` (§10.3).
- `README.md`'s target list omits `all`, `help`, `image-export`, `image-import`, `update-pins`, `asan`.
- `Makefile:73` cites a task of github.com/billsix/runClaudeInContainer at `tasks/add-shell-exec-target.md`;
  it is archived there under `tasks/archive/2026/08/29/`.
- `tasks/reference/verification-and-container-method.md` lines 25-32 say the oracle and the port use "the
  same compiled `libepix`"; see §6.1.

## 3. Product content

3.1 **The notebooks are ports, not explanations.** 79 of 81 have exactly one Markdown cell (a title and
one to four sentences) followed by code; only 6 say that the output is byte-identical to the sample. The
five compared line by line (`koch`, `cropplot`, `dataplot`, `plotting3`, `sphere`) are faithful; the
sample's explanatory comments are dropped. Whether that is the intended product is open question 3.
VERIFIED (cell counts by grep).

3.2 **Annotations that are false**, in notebooks a reader copies from. VERIFIED:
`notebooks/newton.py:38` (`x0: int = 2`, then divided), `notebooks/weierstrass.py:28` (`y: int`
accumulating floats), `notebooks/lighting.py:94` (`spot_refl: float` holds a `Color`),
`notebooks/legend.py:28` (`n: int` receives a float), and 21 fields annotated `: object` in `lighting`,
`decorate`, `helicoid`, `log` that are used as `Color` or `Point`.

3.3 **Four manual-form notebooks never call `epix.reset_state()`** (`contour`, `golden_rect`, `log`,
`minkowski`), though `CLAUDE.md` and the docstring at `python/epix/figure.py:20-22` say that form calls
it. Re-running the cell in one kernel carries state over. An archived task says four notebooks keep plain
`activate()` on purpose (§10.2); the docs should say which behaviour is intended. VERIFIED (grep).

3.4 **Stale "phase" prose in reader-facing text.** `notebooks/hello.py:17` ("Phase 2 will let you…"; also
the only notebook without `from __future__ import annotations`), `notebooks/build.py:17`,
`python/epix/__init__.py:3-12` ("Provisional package name … still open"). VERIFIED.

3.5 **Convention drift between notebooks:** positional `Point(...)` (`lighting.py:110`, `riemann.py:35`,
`helicoid.py:96`), positional `Mesh` (`levelset*.py`), `h_axis(8)` against `h_axis(n=8)`. VERIFIED.

3.6 **The manual (`doc/`) was not reviewed.** Four of its examples read the deprecated globals of §4.1.1:
`doc/basepoint.xp`, `doc/cb.xp`, `doc/sgn.xp`, `doc/sinx.xp`.

## 4. Code quality

All of `src/` and `include/epix/` is upstream code, lightly modified here. Whether it is in scope for the
maintainer's coding standard is open question 1; the findings are recorded either way.

### 4.1 Correctness bugs (VERIFIED by reading unless marked)

1. **`src/picture.cc:66-99, 334-335` — the deprecated globals `x_min, x_max, x_size, y_min, y_max, y_size`
   are copied once at static initialisation from `new double` (uninitialised) and never updated.** No other
   reference in `src/` or `include/` assigns them. Four manual examples read them (§3.6).
2. **`src/frac.cc:129`** — `operator/=` sets `m_num = -1` for a negative divisor instead of negating:
   `frac(1,2)/frac(-1,3)` gives -1/2. **`src/frac.cc:136, 171-185`** — `int` mixed with `unsigned`:
   `frac(-1,2) < frac(1,2)` is false.
3. **`src/affine.cc:238-239`** — `invert()` has two wrong signs in the translation. No sample, notebook or
   binding calls it.
4. **`src/Complex.cc:188`** — `SinhC` real part is negated; `TanhC`, `CothC`, `CschC` inherit it.
5. **`src/curves.cc:421`** — `grid_lines2_log` ends by drawing the right edge (copied from
   `grid_lines1_log:404`): the top edge of every log grid is never drawn and the right edge is drawn
   twice. Fixing it changes sample output.
6. **`src/axis.cc:517, 532, 563, 578`** — `k_hi - k_lo` (int) passed as `unsigned int n`: an axis with no
   integer in range gives 4294967295 labels; exactly one gives a division by zero.
7. **`src/length.cc:225-226`** — `get_lengths` calls `substr(npos, 2)` when the size string has no unit
   after the height: `picture(P(0,0), P(1,1), "4x6")` throws `std::out_of_range`.
8. **`src/path_data.cc:70`** — `pv.size() - 1` wraps for an empty vector. **`:227-235`** — `data()` drops the
   first point of a path built from a vector.
9. **`src/spline.cc:43, 64, 89`** — two points give 0/0 and NaN coefficients; zero or one point throws.
   LEAD: line 89 makes the right end not "natural" as its comment says.
10. **`src/interval.cc:162-163`** — intersection ANDs the closed flags: `[0,2] * (-5,3)` gives `(0,2)`.
    `:104` tests `arg.at(0)` instead of `arg.at(i)`.
11. **`src/data_file.cc`** — `:122` assumes a one-character delimiter; `:334` reuses an invalidated
    iterator; `:357` wraps `col1 - 1`; `:417` reads `m_data.at(0)` before the empty-file branch at `:424`,
    so a missing file throws from `avg`, `var`, `write`, `plot`, `transform`.
12. **`src/data_bins.cc:148, 313`** — a zero count gives a NaN cut; an empty bin list is dereferenced.
13. **`src/axis.cc:685-690`** — thousands separators: -123456 prints `$-,123,456$`.
14. **`src/functions.cc:87`** — `acsch` of a negative number is NaN.
15. **`src/intersections.cc:64, 175, 215`** — circles in parallel offset planes return a bogus chord; two
    sites warn and then divide by zero.
16. **`src/sphere.cc:73` / `include/epix/sphere.h:69`** — `Sphere::scale(double&)` takes an in-parameter by
    non-const reference, so `S.scale(2)` does not compile.
17. **`src/surface.cc:658-670`** — `scenery::cull()` has no effect: `m_cull` is assigned and never read.
18. **`src/screen.cc:63, 67`** — copying a default-constructed `screen` dereferences null.
19. **`src/Color.cc:57`** — `Color::Color() : m_color(Neutral().m_color)` takes a pointer from a temporary
    whose destructor (`:78`) deletes it. The constructor is VERIFIED; whether any path reaches it is a
    LEAD (the constructors checked initialise their `Color` members explicitly, and the samples run).
20. **`src/label_data.cc:115`** — operator precedence makes the alignment guard reject one case only.
    LEAD on intent; an archived task says this precedence "stays as-is" (§10.2).
21. Division by zero with a zero count at `src/plots.cc:163, 172, 183, 193, 203, 264-265` and
    `src/spline.cc:118`; `src/arrow_data.cc:69` wraps on an empty vector; `src/curves.cc:522`
    `fractal(…, depth 0, …)` throws.
22. `src/eepic.cc:96-103` calls `bd.data()` (which recomputes every scan line, by value) twice per loop
    iteration: quadratic work for every eepic fill.

### 4.2 Ownership and leaks (VERIFIED)

1. **Tiles leak on every figure.** `src/screen_data.cc:203` `clear()` empties `m_tiles` without deleting;
   `:307-319` `add_tile` leaks the clone when it is empty; `:219-225` `crop_to` drops emptied tiles
   undeleted; `:146-159, 178-192` `paste` clones twice and leaks one (6 sites);
   `src/screen.cc:129-147` overwrites the constructor's allocation (3 sites).
2. **`src/picture_data.cc:109`** — `set_format` assigns `fmt.clone()` without deleting the old format, so
   every `eepic_format()`/`tikz_format()`/`pst_format()` call leaks one.
3. **`src/screen_data.cc:88-117`** — `operator=` copies the source's tiles into its own list, deletes them
   all and swaps in an empty list. No caller was found
   (`grep -rnE "\*m_screen\s*=|screen_data [a-z_]+\s*=" src include python/epix/_epix.cc` is empty).
4. `src/legend.cc:99` and `src/legend_tile.cc:104` — `operator=` leaks the old items.
5. **Size of a `unique_ptr` migration:** 119 `new`, 49 `delete`, 33 `clone()` returning raw owning
   pointers, in six polymorphic hierarchies (`Color_Base`, `format`, `legend_item`, `Lens`, `screen_mask`,
   `tile`); owning containers `screen_data::m_tiles`, `legend::m_items`, `legend_tile::m_items`,
   `scenery::m_data`, `data_bins`' `std::list<d_bin*>`; 24 leaky `static auto* x(new T)` singletons.
6. **Rule of five:** 11 classes own raw pointers and declare copy constructor, copy assignment and
   destructor only (`Color`, `Camera`, `crop_state`, `data_bins`, `legend`, `legend_tile`, `path`,
   `picture_data`, `screen`, `screen_data`, `scenery`). `grep '&&)' include/epix/*.h` and
   `grep unique_ptr` both return nothing.

### 4.3 Headers (VERIFIED)

1. **11 headers do not compile on their own** (`g++ -std=c++20 -fsyntax-only -I. <header>`): `axis.h`,
   `crop_algorithms.h`, `data_file.h`, `intersections.h`, `legend.h`, `legend_tile.h`, `markers.h`,
   `pen_arrow.h`, `pen_fill.h`, `plots.h`, `tikz.h`. They work only through the order in which
   `build-aux/make_header` concatenates them.
2. **Declared and never defined:** `axis::dec` (`axis.h:51`), `arrow_data::clip` (`arrow_data.h:57`; only
   `clip_to` is defined), `path::is_closed` and `path::is_filled` (`path.h:101-102`), `blackplot` and
   `whiteplot` (`plots.h:169-177`). `path.h` and `plots.h` are in the umbrella header, so a user call
   fails at link time.
3. No include guard in `facet.h` and `surface.h`.
4. About 47 constructors callable with one argument are not `explicit` (5 are); the riskiest are
   `Circle(bool)` (`circle.h:62`) and `Segment(bool)` (`segment.h:57`).
5. `constants.h:46-102` defines 38 `const` objects (three of them `length` values parsed from strings at
   start-up in every translation unit) where the standard wants `inline constexpr`;
   `plot_algorithms.h:72` has a `static` function used inside templates.
6. Comments that misstate the interface: `domain.h:69` ("Data members are public"; they are private),
   `Color_Sep.h:71, 94, 117` (wrong return values for three layers), `format.h:33-49` (files not in git;
   "seven" virtual functions where there are nine), `sphere.h:39-40` (operators that do not exist), wrong
   file names in the banners of `pen_arrow.h`, `pen_fill.h`, `spline_data.h`, `mask_diamond.h`.

### 4.4 Python binding and package (VERIFIED unless marked)

1. **`python/epix/_epix.cc:422-427`** — `fractal` passes `pre_seed.data()` to `src/curves.cc:504-509`,
   which reads `pre_seed[0]`, `pre_seed[1]` and `pre_seed[i + 2]` unchecked. `epix.fractal(p, q, 1, [])`
   reads past the heap block.
2. **`python/pyproject.toml:1-3, 31-32`** — the backend is setuptools with no extension build and
   package-data lists only `py.typed` and `_epix.pyi`, so a non-editable install ships no `_epix*.so`.
   `CLAUDE.md` recommends a non-editable install for type checkers. LEAD (not built). The comment at
   lines 11-13 ("built via meson-python") is false.
3. `_epix.cc:296-301` — `h_axis`/`v_axis` default `n = 10`; `include/epix/axis.h:201-204` defaults to
   `xsize()`/`ysize()`; `align` is not exposed.
4. `_epix.cc:939` — `DataFile.column` names its argument `"color"` (a casualty of a `col` → `color`
   rename).
5. `_epix.cc:306-314` — `plot(f, t_min, t_max, n)` picks its form by calling `f(t_min)`, the pattern the
   binding reference doc forbids; it also invents `n = 200` where the C++ has no default.
6. `_epix.cc:779-786` — the four-argument `ode_plot` and `surface(f, domain, cull)` never take the
   three-variable form the headers declare.
7. Callback trampolines do not reset `g_fn` if the callback raises. LEAD.
8. **Errors are swallowed.** `python/epix/render.py:80-81` turns any LaTeX failure into an empty image with
   stderr discarded; `python/epix/figure.py:261-265` exits the child without printing its traceback;
   `figure.py:269` needs `convert` while `render.py:103` accepts `magick` or `convert`.
9. `render.py:132-144` — `render_xp` copies one file and runs `elaps` without `-I`, so samples that include
   a sibling header (`std_F.xp`, `lighting.flx`) should fail through `epix.show`. LEAD.
10. Binding gaps: `set_cyan` is missing; `Camera.at` has unnamed arguments; 34 bare `Callable` in the
    stub; roughly 200 public C++ names have no binding (log axes and grids, `spline`, `polygon`,
    `polyline`, `histogram`, the `front_`/`back_` solids, `crop_*`, `clip_to`, `print_pst`, `print_tikz`).
11. `check_local_annotations.py`: 1 finding in `python/` (`figure.py:220`), 19 in `notebooks/`.
    Docstrings in `figure.py` and `render.py` are not Google style.

### 4.5 Standard deviations in `src/` (counts by grep, VERIFIED)

C-style casts 48 (`axis.cc` 19, `domain.cc` 12); one unscoped enum (`geometry.cc:61`); 22 reserved
`__epix_*` names with external linkage; helpers commented "static" or "local" that have external linkage
(`format.cc:272`, `geometry.cc:64-201`, `plots.cc:214-298`, `curves.cc:390-494`); `std::endl` 57 times;
14 loop variables named `m_*`; three unrelated file-scope `EPS` values; `std::string` by value at about 25
sites; zero uses of `[[nodiscard]]`, `noexcept` or `constexpr` in `include/`. No `using namespace` and no
`#define` in `src/`. `enum class` is already in use (`include/epix/enums.h:40`).

### 4.6 Dead and duplicated code (VERIFIED by the greps the readers showed)

- Dead: aliases `ep2`, `dolci`, `CLI`, `Tp`, `Hp`; `sphere_posn` (`geometry.cc:64`); `d_bin::loc`;
  `the_crop_box()` and with it `cropping.h`/`crop_state`; `eepic::set_fill_state`; `paint_state::clone`;
  `frac::reduce()` has no caller; commented-out code at `surface.cc:123` (9 blocks), `tikz.cc:162-168`,
  `length.cc:84-157`, `Color_CMYK.cc:53-57`.
- Duplicated: six ~60-line `scenery` constructors and three `facet` constructor pairs; the front/back
  polyhedra in `geometry.cc:332-651` (~300 lines differing by one bool); three `mask_*.cc` files; two
  `gcd` implementations; four `*_Layer` classes.

## 5. Generators and tools (VERIFIED by reading)

5.1 **`build-aux/make_header:35-40`** pipes `cat $HEADERS` through `grep` and ends with `exit 0`: a missing
header yields a truncated `epix.h` and success. Line 17 embeds `$(date)`. `meson.build:136` does not list
`build-aux/make_header` in `depend_files`, so editing the header list (what `CLAUDE.md:140` says to do)
may not regenerate (the ninja behaviour is a LEAD).

5.2 **`build-aux/verify_ports.py`**: `:102` loops `range(count)` and passes with zero frames; `:25`
hard-codes `REPO = "/epix"`; the docstring (lines 8, 12) is stale; 12 unannotated bindings; mode 100644
with a shebang.

5.3 **`tools/check_stub.sh:20-25`** compares the stub with whatever `.so` exists; one older than
`_epix.cc` passes.

5.4 **`tools/verify_image.sh:28-30`** does not fail on the Jupyter settings it claims to check (three
lines without `|| status=1`), and line 17 makes it fail on the lean image (LEAD), which `CLAUDE.md:128-130`
implies passes.

5.5 **Invocation:** `verify_ports.py` and `check_stub.sh` are called only from `tools/verify_image.sh`;
`verify_image.sh` and `tools/one_process_check.py` are called by nothing; `asan_check.sh` only by
`Makefile:144`.

5.6 `entrypoint/examples.sh:89` and `examples-anim.sh:68` exit 0 if at least one figure rendered.

## 6. Tests

6.1 **The oracle and the candidate can link different builds of libepix.** `entrypoint/build_py.sh:28-31`
links `build/libepix.a` when it exists; `build-aux/verify_ports.py:60, 66` compiles the C++ oracle with
`-I/usr/local/include -L/usr/local/lib64/epix`, the copy baked into the image. After an edit to `src/`,
the Python side uses the edited library and the oracle the old one until `make image`. A change that
alters output then shows up as a port mismatch, and a wrong change to a function the port does not call
goes unseen. VERIFIED by reading both files; not run.

6.2 **No test target and no CI.** There is no `.github/`, no `tests/`, and
`grep -n "^test\|test(" Makefile meson.build` is empty. The 79-port sweep has no saved runner or name list
(`tools/verify_image.sh:20` runs 8). VERIFIED.

6.3 No type-check gate: no `ty` or pyright in the `Makefile` or `entrypoint/format.sh`. VERIFIED.

## 7. Proofs

N/A.

## 8. Build, container, CI, packaging

8.1 **`Makefile:101` `shell-exec: image` and `:168` `update-pins: image`:** every documented gate goes
through `shell-exec`, so each can re-run `podman build` when nested. VERIFIED (declaration); cost LEAD.

8.2 **JupyterLab listens on all interfaces with no token, as root:** `Makefile:150` `-p 8888:8888`,
`entrypoint/jupyter.sh:27-31` (`--ip=0.0.0.0`, empty token, XSRF off). Binding the published port to
`127.0.0.1` keeps it on the machine. VERIFIED.

8.3 `Dockerfile:28` copies the two build-only install scripts into the image (the open task
`tasks/install-scripts-bind-mount-at-build.md` covers it). The base image and every dnf package,
including ruff and clang-format, are unpinned, so the formatter's version floats. VERIFIED.

8.4 Stale comments: `meson.build:7-9` ("Phase 1 … Phase 2"), `:60-61, 98-99` (files that do not exist),
`:196`; `meson_options.txt:2, 17`; `build-aux/asan_smoke.cc:6` ("REMOVE…", against `CLAUDE.md:355`);
`.dockerignore:13-15`; `entrypoint/build.sh:5`. `python/pyproject.toml:44-46` says Python 3.15 and sets
`py314`. VERIFIED.

8.5 What conforms: `entrypoint/format.sh` has the run-everything-fail-if-any shape and runs on the host;
`-it` is only on `shell` and `jupyter`; `PODMAN_RUN_FLAGS` is on every run and no build; all directly-run
scripts are executable; versions agree (1.2.22 in `VERSION`, `meson.build`, `pyproject.toml`, `README.md`);
the `.git-blame-ignore-revs` SHA resolves; `scripts/*.in` and `man/` are live in the Meson build.

8.6 **`make format` is green.** `ruff check --config python/pyproject.toml tools/one_process_check.py`
prints "All checks passed!"; commit `ab3fd11` (2026-11-18) added the ignore. The "six ruff findings" that
`tasks/full-repo-audit.md:26` and `tasks/apply-cpp-coding-standard.md:38` start from are gone. VERIFIED.

## 9. Open-task backlog

9.1 **`tasks/apply-cpp-coding-standard.md` conflicts with `CLAUDE.md:421`.** The mirror rule's only
recorded exception is formatting; this task sweeps upstream `src/` and `include/`.
`tasks/apply-naming-and-scope-rules-per-language.md:27` says the opposite (leave another author's code
alone). Its step 4 lists `enum class`, which is done. Its oracle rule (output byte-identical after every
step) has no provision for §4.1, where the right fix changes output. VERIFIED.

9.2 **`tasks/add-sanitizer-gate.md` rests on stale premises:** it excludes "three broken `.flx`" (four,
all fixed; `verify_ports.py` has no exclusion list); says there is no public reset (`reset_state()`
exists); says the ASan tooling is marked for removal (`CLAUDE.md:355` keeps it pending this task); cites
two `CLAUDE.md` headings that changed; its loop does not handle `std_F.xp`'s sibling `.cc`. No `## BLUF`,
no `## Context`, no name on its stamp. VERIFIED.

9.3 **"DEFERRED until the port is complete" is stale** in `tasks/distro-packaging.md:3` and
`tasks/source-notebook-grouping.md:3`: `CLAUDE.md:156` says the port is done. `distro-packaging.md` also
says Fedora 44 (the base is 45). `tasks/slice-study-notebook.md:89` says `dataplot.py` is not ported (it
is) and `:80` uses the API from before the rename. `tasks/meson-python-option.md:67` omits `py.typed` and
`_epix.pyi`. VERIFIED.

9.4 **Shape:** five open tasks have no `## BLUF` or `## Context` (`add-sanitizer-gate`,
`distro-packaging`, `meson-python-option`, `slice-study-notebook`, `source-notebook-grouping`);
`tasks/install-scripts-bind-mount-at-build.md:71-74` has empty sections;
`tasks/apply-naming-and-scope-rules-per-language.md` counts the 87 C++ headers as C, its bash remainder is
5 files, and its Difficulty 7 reads high; its `**Source:**` cites a fleet task that has since been
archived in its own repository. VERIFIED.

9.5 **Sandbox paths in committed text:** `tasks/add-sanitizer-gate.md:24, 250`,
`tasks/apply-naming-and-scope-rules-per-language.md:6, 31`. VERIFIED.

9.6 **Order for the four tasks that touch the same code:** this audit; then `add-sanitizer-gate` (so
ASan and UBSan guard the ownership migration, and would have caught §4.2); then
`apply-cpp-coding-standard`; then the naming task, whose C++ part is the same "Locals and helpers" section
the sweep's last step covers and could be folded into it.

9.7 **Backlog as the docs rank it** (Priority / Difficulty): `full-repo-audit` 4/5, `add-sanitizer-gate`
5/4, `apply-cpp-coding-standard` 5/8, `install-scripts-bind-mount-at-build` 6/2, `slice-study-notebook`
6/4, `meson-python-option` 7/5, `apply-naming-and-scope-rules-per-language` 7/7,
`source-notebook-grouping` 8/3, `distro-packaging` 8/6.

## 10. Archive hygiene

10.1 **Twelve dangling commit SHAs** in `tasks/archive/2026/06/10/merge-cvs-and-debian-histories.md`
(`e2f5431 3e61d13 9190483 aabe942 a5a91a5 864cd83 001b05f adbf6c2 4514c84 80261db 67790ef b70de71`;
`git cat-file -e` fails for each). History was rewritten again after that doc, with no note; the
`backup/master-pre-graft` tag it cites is gone; it still has an unchecked checklist. Every other cited SHA
resolves. VERIFIED.

10.2 **Decisions still in force that live only in the archive** (none of their key terms appear in
`CLAUDE.md` or the reference doc). VERIFIED absent:
- github.com/billsix/geometricalgebra pins this repository by commit (`EPIX_COMMIT`) and runs
  `entrypoint/build_py.sh` (`tasks/archive/2026/11/16/figure-fit-to-points.md:30`). A history rewrite here
  breaks that image build. The reviewer confirmed the pin in that repository's
  `entrypoint/install-epix.sh`.
- Arrow output deliberately differs from upstream (the miter setback,
  `tasks/archive/2026/11/17/arrowheads-end-on-their-points.md:20`), and is missing from `CLAUDE.md`'s
  "libepix bugs fixed here".
- Runtime `-std=c++20` is baked into `scripts/epix.in`, and the `enum class` change breaks users' `.xp`
  files (`tasks/archive/2026/06/09/modernize-cxx-standard.md:16`).
- `_TEX_MEM_ENV`, and never edit `texmf.cnf` (`tasks/archive/2026/06/11/heavy-figure-rendering.md:19`).
- Port rules: no `sum()` or `linspace` on float accumulations; `math.pow(x, 2)`, not `x**2`; `epix.sin`
  honours degrees mode; match the C++ default arguments; register a class before using it as a default
  (`tasks/archive/2026/06/11/pythonic-cleanup.md:232`,
  `tasks/archive/2026/06/11/python-bindings-and-notebooks.md:386, 437, 540, 557`).
- Four notebooks keep plain `activate()` on purpose
  (`tasks/archive/2026/06/11/notebook-structure-and-types.md:186`; compare §3.3).
- The reset is deliberately not inside C++ `picture()`
  (`tasks/archive/2026/11/04/reset-global-state-between-figures.md:69`).
- The `label_data.cc` precedence stays as it is
  (`tasks/archive/2026/10/06/raise-meson-warning-level.md:109`; compare §4.1.20).

10.3 **Not rewritten into done-records:** all five docs under `tasks/archive/2026/06/09/`, all seven under
`2026/06/11/`, `2026/06/10/merge-cvs-and-debian-histories.md`,
`2026/06/16/image-export-import-targets.md`; the three under `2026/10/06/` are partly rewritten. From
`2026/11/04` on they are clean. **Superseded with no note:**
`tasks/archive/2026/06/11/python-bindings-and-notebooks.md` (80/81; ASan tooling "must be removed"; "no
public reset") and `tasks/archive/2026/06/09/container-build-tooling.md`. VERIFIED.

10.4 Bare first-name stamps: 81 hits in the 13 June docs. Sandbox paths in
`tasks/archive/2026/06/09/container-build-tooling.md:51`; three docs cite codemods that lived in `/tmp`
and were never saved. `.keep` is missing from `tasks/archive/`, `tasks/reference/` and `tools/`. Every
one-shot script was removed with its archive commit. VERIFIED.

## Suggested follow-ups

Required (something is wrong or unsafe as it stands):

- [F1] Make the oracle and the port link the same libepix, and say in the reference doc which one (§6.1, §2.4).
- [F2] Add a saved runner for the full port sweep and a `make test` target that runs it, the stub check and the one-process check (§6.2, §5.5).
- [F3] Bound-check `fractal`'s seed in the binding (§4.4.1).
- [F4] Fix the two `CLAUDE.md` passages that do not work as written, and the port count in `README.md` (§2.1, §2.2, §1.1).
- [F5] Decide the mirror-rule exception for the C++ sweep and write it into `CLAUDE.md` and the task; say what the sweep does when a correct fix changes output (§9.1, §4.1).
- [F6] Harvest the archive-only decisions into `CLAUDE.md` or a reference doc, first of all that another repository pins this one by commit (§10.2).

Recommended:

- [F7] Fix the upstream correctness bugs, each with its own output-diff review (§4.1).
- [F8] Fix the leaks and the broken `screen_data::operator=`, as the first step of the ownership migration, under the sanitizer gate (§4.2).
- [F9] Rewrite `tasks/add-sanitizer-gate.md` against the current tree and run it before the C++ sweep (§9.2, §9.6).
- [F10] Make the 11 headers self-contained, add the two missing include guards, and delete or define the six declared-only functions (§4.3).
- [F11] Stop swallowing render errors in `render.py` and `figure.py` (§4.4.8).
- [F12] Fix the binding's wrong defaults, argument name and dispatch, and add an RAII guard for the callback slot (§4.4.3–4.4.7).
- [F13] Make the package installable non-editable, or stop recommending it (§4.4.2).
- [F14] Bind JupyterLab's published port to 127.0.0.1 (§8.2).
- [F15] Harden the gates that can pass vacuously: `make_header`, `verify_ports.py` with zero frames, `check_stub.sh`, `verify_image.sh` (§5.1–5.4).
- [F16] Drop `: image` from `shell-exec` and `update-pins`, or probe for the image (§8.1).
- [F17] Refresh the stale open tasks and give them `## BLUF` and `## Context` (§9.2–9.5).
- [F18] Correct the false annotations in the notebooks and settle the `reset_state()` question for the four manual-form notebooks (§3.2, §3.3).

Optional:

- [F19] Enforce "warning-free" with `werror` once the tree is clean, and add a type-check gate for `python/` and `notebooks/` (§2.3, §6.3).
- [F20] Remove the dead code and the stale comments (§4.6, §8.4, §4.3.6, §3.4, §2.4).
- [F21] Rewrite the June archive docs into done-records, repoint or drop the twelve dangling SHAs, and replace the bare first-name stamps (§10.1, §10.3, §10.4).
- [F22] Reduce the duplication in `surface.cc`, `facet.cc`, `geometry.cc` and the mask files (§4.6).
- [F23] Bind the missing public functions that ports would use, starting with `set_cyan` and the log axes (§4.4.10).
- [F24] Review the manual in `doc/`, which this review did not read (§3.6).

## Open questions for the maintainer

1. Is upstream `src/` and `include/` in scope for the maintainer's C++ standard, as a dated exception to
   the mirror rule? Recommended: yes for correctness, ownership and header hygiene; decide style
   separately, since a restyle makes upstream diffs unreadable.
2. When a correct fix changes a sample's output (§4.1.5 is the clearest), which wins: the fix, with the
   new output reviewed and recorded like the arrowhead change, or byte-identity with upstream?
   Recommended: the fix, one bug per commit, each listed in `CLAUDE.md`'s "libepix bugs fixed here".
3. Are the notebooks meant to stay bare ports, or to become explained examples? Recommended: decide before
   `tasks/source-notebook-grouping.md` and `tasks/slice-study-notebook.md`.
4. Should the four manual-form notebooks call `epix.reset_state()`, or should the docs say they do not?
   Recommended: call it; a re-run cell should give the same figure.
5. Should the manual in `doc/` get its own review? Recommended: only if the manual is going to be built
   and shipped; it is upstream text.

### Answers (William Emerison Six <billsix@gmail.com>, 2026-11-30; a dated note, the record above is unchanged)

1. Upstream code is in scope. The checkout is in effect a fork: compatibility with upstream is no longer
   a goal, hard drift is not wanted, and the code and the API may change only where there is a good
   reason. The reviewer reads that as: correctness, ownership and header hygiene yes; style-only rewrites
   of upstream code no. Written into `CLAUDE.md`, "Conventions for working here".
2. The fix wins over byte-identity with upstream (answered by 1).
3. The notebooks should become explained examples, written by the agent.
4. The four manual-form notebooks call `epix.reset_state()` (the reviewer's recommendation, accepted).
5. No review of the manual in `doc/`. Follow-up F24 is dropped.
