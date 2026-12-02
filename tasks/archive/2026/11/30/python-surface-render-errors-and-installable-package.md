# Python package: report render errors, show a failing frame's traceback, and say how it installs

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Source:** tasks/review/2026/11/30/repo-review.md §4.4.2, §4.4.8, §4.4.9 F11 F13

## What was asked

When LaTeX failed, `epix` showed nothing and discarded the reason; a failing animation
frame hid its traceback; and the package could not be installed non-editable although
`CLAUDE.md` recommended that for type checkers. Done = a figure with a bad label reports
LaTeX's error, a failing frame prints its traceback, a missing ImageMagick is reported
once and clearly, and `pip install python/` into a clean venv can `import epix` (or the
docs stop recommending it).

## What the leads turned out to be

Both leads of the review, and one of its facts, were checked in the container first:

- **`elaps` exits 0 whatever happens.** A LaTeX error in a label (`\undefinedmacro`)
  leaves an image with the label missing and a line `! Undefined control sequence.` on
  stdout; a source that does not compile leaves no `.eps` and still exits 0. So the old
  `except CalledProcessError` never saw a LaTeX failure: the exception came from
  ghostscript, one step later, failing on the missing file.
- **`epix.show("samples/std_F.xp")` failed (§4.4.9), in two layers.** The header beside
  the sample was not found, which `-I` fixes; then the link fails, because the sample
  needs `samples/std_F.cc` compiled with it, which `elaps` cannot do.
- **A non-editable install does not work (§4.4.2).** `uv pip install python/` into a
  clean venv installs `__init__.py`, `figure.py`, `render.py`, `py.typed` and
  `_epix.pyi`, with no `_epix*.so`, and `import epix` raises `ImportError`.

## What was done

- **`python/epix/render.py`:**
  - `RenderError` (exported as `epix.RenderError`): the toolchain ran and made no image;
    the message is the last lines it printed. `show()` raises it. A lazy `Figure`
    catches it: `png` is empty, `Figure.error` holds the message, and a `RuntimeWarning`
    says the figure was not rendered.
  - A LaTeX error that still leaves an image is a `RuntimeWarning` quoting LaTeX's `!`
    lines.
  - `elaps` is given `-I` with the source's directory, so a header beside a `.xp` is
    found.
  - `imagemagick()` finds `magick` or `convert`; the background flattening and the gif
    assembly both use it (the gif used to require `convert` by name).
  - The two files opened without `with` are closed properly.
- **`python/epix/figure.py`:** the child process of `animate()` prints the traceback of
  a frame that raises, and the parent's `RuntimeError` says so. `Animation.gif` warns,
  naming the missing tools, when it cannot assemble a gif.
- **Docstrings** in both modules have Google-style `Args`, `Returns`/`Yields` and
  `Raises` sections.
- **Packaging, documentation only** (the maintainer's decision, 2026-11-30: (a) make the
  non-editable install work through `tasks/meson-python-option.md`, chosen over (b)
  documenting it as editable-only for good; so this task only corrects what the docs say
  today): `python/pyproject.toml` no longer says the extension is "built via
  meson-python", and says the extension is not built from that file; `CLAUDE.md` says a
  non-editable install fails and names the task that will fix it.

## Decisions

- **A lazy figure that cannot be rasterized still does not raise.** A notebook with one
  figure too heavy for LaTeX should keep running; that was the existing design. The
  reason is now kept and warned about instead of dropped. `show()` is eager and has no
  figure to return, so it raises.
- **Warnings, not exceptions, for a LaTeX error that leaves an image:** the figure
  exists and may be what the author wants to look at while fixing the label.
- **`std_F.xp` stays unrenderable through `show()`**; `render_xp`'s docstring says so.
  Compiling a second source file is not something `elaps` offers.

## Verification

A script run in the container (kept out of the repository) showed, in order: a figure
with `\undefinedmacro` in a label rasterizes and warns "LaTeX reported: ! Undefined
control sequence."; `epix.show("samples/std_F.xp")` raises `RenderError` carrying the
linker's undefined references; `epix.show("samples/hello.xp")` renders; `animate()` of a
function that raises prints the traceback and raises `RuntimeError`; with `magick` and
`convert` hidden, `Animation.gif` is empty and warns "animation not assembled; not
installed: ImageMagick (magick or convert)"; with them, it is a gif.

`make format`, then `make test` (79/79 ports, 62 regression checks, the stub current, 86
headers, the type check, 80/80 notebooks in one process), then `make format` again,
unchanged.
