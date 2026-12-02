# Python bindings and percent-format notebooks for ePiX

**Done:** 2026-06-11 (requested 2026-06-09 by William Emerison Six <billsix@gmail.com>)

**Superseded in part:** the count is 79 of 81 ports, not the 80 this task closed at
(`hello.py` is a display demonstration, not a port; recounted 2026-11-04). The
AddressSanitizer tooling this task called dev-only and to be removed became the
sanitizer gate (`tasks/archive/2026/11/30/add-sanitizer-gate.md`). And libepix has a
public reset, `reset_state()`
(`tasks/archive/2026/11/04/reset-global-state-between-figures.md`), so figures no longer
need a process each. The current state is `CLAUDE.md`, "Python bindings + notebooks",
which also holds the lessons this task produced.

## What was asked

First a feasibility question: can ePiX have Python bindings, so that a figure is written
in Python the way the `.xp` samples are written in C++, and can jupytext percent-format
notebooks render those figures inline, as the maintainer's geometric-algebra project
does? Then the work itself: port every sample to a notebook whose figure is
**byte-identical** to the C++ original's. The C++ samples stay, as the oracle; the
Python is additive.

## The verdict of the feasibility read

- The notebook and inline-render layer was straightforward: the rendering pipeline
  (`elaps`) already existed.
- Bindings had no fundamental obstacle and a real size: some 28 public classes and
  hundreds of free functions, over a drawing model that mutates global state between
  `begin()` and `end()`.
- Capturing output is clean: ePiX can write a picture to a named file, so nothing has to
  intercept stdout.

## Decisions (William Emerison Six <billsix@gmail.com>, 2026-06-09)

1. **Real bindings over libepix (approach A), chosen.** One implementation, so identical
   output.
   - B, a pure-Python API that emits eepic or a `.xp` itself: rejected, it duplicates
     the C++ logic.
   - C, a reimplementation in Python (as the old, stale Pyepix was): rejected, the most
     work and it drifts from the library.
2. **nanobind,** in preference to pybind11: leaner and quicker to build for a large API.
   It needs C++17 or later, and the library had just been pinned at C++20.
3. **Scope: bind on demand.** The alternative was binding the whole API before porting
   anything.
4. **Inline images are PNG.**
5. **The container gained a `jupyter` target** and the jupytext flow.

## How it was done

- **An audit first.** Each sample was compiled to an object file and its undefined
  `ePiX::` symbols read with `nm -uC`: exactly what the samples link. 331 symbols, about
  156 free functions and 242 methods over 22 classes. That list, not a guess, was what
  to bind.
- **`python/epix/`:** `_epix.cc` (the binding), `render.py` (rasterizing), `figure.py`
  (`figure()`, `render()`, `animate()`), with a `pyproject.toml`.
- **`build-aux/verify_ports.py`:** runs a notebook, compiles the sample with eepic
  output forced, and compares the two texts.
- **The loop, repeated for every sample:** port it; it fails on a missing name; check
  with `nm` that libepix defines that name; bind that one thing; verify again.

## Result

79 notebooks reproduce their sample's eepic byte for byte. Two notebooks are not ports:
`build.py`, a tutorial with no sample, and `hello.py`, which displays an existing `.xp`.
One sample has no port: `histogram.xp` reads `samples/binom.dat`, which the repository
does not have, so the C++ original cannot run either.

## What it left for other tasks

The renaming and keyword passes (`tasks/archive/2026/06/11/pythonic-cleanup.md`,
`notebook-keyword-args.md`), the notebook grouping (`tasks/source-notebook-grouping.md`)
and distribution packaging (`tasks/distro-packaging.md`).
