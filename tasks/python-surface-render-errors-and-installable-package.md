# Python package: show render errors instead of an empty figure, and make a non-editable install work

**Status:** decided, ready to implement — needs go-ahead to start
**Priority:** 4
**Difficulty:** 3
**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)
**Source:** tasks/review/2026/11/30/repo-review.md §4.4.2, §4.4.8, §4.4.9 F11 F13

## BLUF

When LaTeX fails, `epix` shows nothing and discards the reason; a failing animation frame hides its
traceback; and the package cannot be installed non-editable although `CLAUDE.md` recommends that for
type checkers. Done = a figure with a bad label reports LaTeX's error, a failing frame prints its
traceback, a missing ImageMagick is reported once and clearly, and `pip install python/` into a clean
venv can `import epix` (or the docs stop recommending it).

## Context

- Read first: `python/epix/render.py`, `python/epix/figure.py`, `python/pyproject.toml`,
  `entrypoint/build_py.sh`, and `tasks/meson-python-option.md` (an open task that would change how the
  extension is built).
- **§4.4.8:** `python/epix/render.py:80-81`, `except CalledProcessError: self._png = b""`, stderr discarded;
  `python/epix/figure.py:261-265`, `except BaseException: os._exit(1)`; `figure.py:269` requires `convert`
  while `render.py:103` accepts `magick` or `convert`, so with only `magick` the gif is silently empty.
- **§4.4.2 (a LEAD, not built):** `python/pyproject.toml:1-3, 31-32`: setuptools with no extension build;
  package-data lists `py.typed` and `_epix.pyi` only. Reproduce in the container before rating it.
  Lines 11-13 ("built via meson-python") are false; lines 44-46 say Python 3.15 and set `py314`.
- **§4.4.9 (a LEAD):** `render.py:132-144` runs `elaps` on one copied file without `-I`, so
  `epix.show("samples/std_F.xp")` should fail on its sibling header. Reproduce.
- Python standard: the python-coding-standard reference doc of github.com/billsix/runClaudeInContainer;
  `figure.py` and `render.py` have no Google-style docstrings and `render.py:154, 156` open files without
  `with`.

## Plan

1. Keep stderr on the figure; raise or warn with LaTeX's message; print the child's traceback.
2. One function that finds ImageMagick, used by both modules.
3. Reproduce the two LEADs; fix `render_xp` (pass the sample's directory with `-I`).
4. Packaging: the working non-editable install comes from `tasks/meson-python-option.md` (decision 1);
   here, correct `CLAUDE.md` and the `pyproject.toml` comments to describe today's editable install.
5. Docstrings and the `with` blocks in the two modules; the port sweep.

## Options considered and what was decided

Decided by William Emerison Six <billsix@gmail.com>, 2026-11-30; each item lists every option that was on the table.

1. **Non-editable install:**
   - (a) Make it work, through `tasks/meson-python-option.md`, which builds and installs the extension
     properly. **Chosen.** Until that task is done, correct `CLAUDE.md` and the `pyproject.toml` comments
     to say the package is installed editable.
   - (b) Document the package as editable-only and stop there. Rejected.
