# Gates: make the C++ build fail on a warning, and type-check the Python

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Source:** tasks/review/2026/11/30/repo-review.md §2.3, §6.3, §4.4.11 F19

**Part of:** `tasks/apply-cpp-coding-standard.md` (step 7)

## What was asked

`CLAUDE.md` said the C++ is warning-free and should stay so, and nothing enforced it;
the Python had no type-check gate at all. Done = a C++ warning fails the build in the
container, a type error in `python/` or `notebooks/` fails a `make` target, and both run
in `make test`.

## What was done

- **C++ warnings are errors in the container.** `entrypoint/build.sh` runs
  `meson configure build -Dwerror=true` (so an existing `build/` picks it up) and the
  `Dockerfile`'s install build passes `-Dwerror=true`. The tree was already clean:
  nothing had to be fixed.
- **The binding is compiled with the library's warning flags.** `entrypoint/build_py.sh`
  compiles `python/epix/_epix.cc` on its own with `-Wall -Wextra -Wpedantic`, Python's
  and nanobind's headers as system headers, and links it with nanobind's runtime in a
  second step; `make py-ext` sets `EPIX_WERROR=1`, which adds `-Werror`. It had no
  warnings.
- **`make type-check`, new,** runs `ty check python notebooks tools build-aux`, and
  `tools/test.sh` runs the same as a step of `make test`. `ty` is added to
  `entrypoint/01-install-base.sh`.
- **37 diagnostics fixed**, all by making annotations say what the code does; no
  executed statement changed except where noted:
  - `epix.render` named both the function and the submodule `epix/render.py`; a type
    checker took the module. `python/epix/__init__.py` now imports the function last,
    with the reason beside it. (At run time the function already won.)
  - Notebooks `decorate`, `helicoid`, `lighting`, `log`, `newton`: dataclass fields
    typed `object` are `Point`, `epix.Color` or a `Callable`; one `int` that holds a
    float and one `float` that holds a `Color` are corrected. In `log.py` nine fields
    that defaulted to `None` default to a `Point()` instead (the one executed change in
    a notebook; every such field is assigned before it is read).
  - `tools/one_process_check.py`: the notebook's result is `Any`; the two lines that
    replace `reset_state` for the control run carry `# ty: ignore[invalid-assignment]`
    with the reason.

## Correction (2026-11-30, the same batch)

The commit of this task did not pass `make type-check`. The type check was run, and
passed, before `make format`; the formatter then sorted `from .figure import render`
back above the imports from `.render`, and the sorted file was what was committed. The
next task found it. `epix.render` is now bound by an assignment after the imports, which
the formatter leaves where it is, and the gates are run with `make format` first.

## Decisions

- **`werror` is set by the container's build, not in `meson.build`.** A user building
  from source with a newer compiler gets that compiler's new warnings as warnings.
- **`EPIX_WERROR` is an environment variable** for the same reason:
  github.com/billsix/geometricalgebra runs `entrypoint/build_py.sh` from a pinned commit
  inside its own image, with its own compiler, and must not fail on a warning this
  repository has not seen.
- **ty, not pyright** (the task named pyright). The pip `pyright` package is a launcher
  that downloads Node the first time it runs, which an offline image cannot do, and
  installing it through npm would add a second package manager to the image. `ty` is one
  Fedora package, and it is the checker the sibling repositories' gates run.
- **The check is its own target and a step of `make test`**, not part of `make format`:
  `make format` rewrites files, and a gate that reports should not be behind one that
  edits.

## Not done

- The stub `python/epix/_epix.pyi` still has 34 bare `Callable` (nanobind writes them
  for `nb::callable` parameters), and the annotation-completeness survey (1 site in
  `python/`, 19 in `notebooks/`) was not acted on: both are style under the fork policy,
  and `ty` accepts them.

## Verification

- `make image` passed with `-Dwerror=true` and the sanitizer gate (109/109 under each
  sanitizer).
- `make test` passed: 79/79 ports, 62 regression checks, the stub current, 86 headers,
  the type check, 80/80 notebooks in one process. The ports show the notebook edits
  changed no output.
- `make type-check` and `make format` passed.
- **Negative controls**, each restored afterwards: an unused variable in `src/length.cc`
  made `make lib` exit 2; one in `python/epix/_epix.cc` made `make py-ext` exit 2;
  `count: int = "three"` appended to a tool made `make type-check` exit 2.
