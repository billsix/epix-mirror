# ePiX

**ePiX** (pronounced like "epic" with a soft "k", a pun on *TeX*) is a
collection of command-line utilities for \*nix that create mathematically
accurate figures, plots, and movies using easy-to-learn syntax. The output is
expressly designed for use with LaTeX.

The user interface resembles LaTeX itself: you prepare a short *scene
description* in a text editor, then compile the input file into a picture.
LaTeX- and web-compatible output types include a LaTeX `picture`-like
environment written with **PSTricks**, **TikZ**, or **eepic** macros; vector
images (eps, ps, pdf); and bitmap images (png, mng, gif).

- **Version:** 1.2.22
- **Author:** Andrew D. ("Andy") Hwang, Dept. of Mathematics and Computer
  Science, College of the Holy Cross, Worcester, MA, USA
- **License:** GNU GPL v2 or later (see [`COPYING`](COPYING)) — no warranty.

> **Note on this checkout.** This is a *mirror* of an upstream project that is
> no longer actively maintained. The C++ sources and `ChangeLog` were updated
> sporadically through 2022 (v1.2.22); several of the plain-text notes
> (`NEWS`, `BUGS`) and the links near the bottom of this file date from 2007
> and are preserved for historical reference. When in doubt, trust the source
> and the `ChangeLog`. See [`CLAUDE.md`](CLAUDE.md) for a developer-oriented
> map of the codebase.

## A first figure

```cpp
/* hello.xp */
#include "epix.h"
using namespace ePiX;

int main() {
  picture(P(-1,-1), P(1,1), "2x1in");   // bounding box + physical size
  begin();
    font_size("Huge");
    label(P(0,0), "Hello, world!");
  end();
}
```

Render it with `epix hello.xp` (LaTeX/eepic) or `elaps hello.xp` (eps/pdf).
More worked examples live in [`samples/`](samples/) — see
[`samples/README`](samples/README) for an annotated index.

## The command-line tools

| Tool    | Purpose                                            |
|---------|----------------------------------------------------|
| `epix`  | ePiX → eepic (a LaTeX `picture` environment)       |
| `elaps` | ePiX / eepic → eps or pdf                           |
| `laps`  | (La)TeX → PostScript                                |
| `flix`  | ePiX → png or mng animation                         |

Each script prints a detailed help message when invoked with `-h`. Per-user
options may be set in `~/.epixrc`.

## Installation

ePiX builds with **Meson**:

```sh
meson setup build              # -Dmanual=true to also build the PDF manual
meson compile -C build
meson install -C build
```

Options (see `meson_options.txt`): `epix_el` (install the Emacs mode),
`bash_path`, `runtime_compiler`, `ps2eps`, and `manual`. You need a C++ compiler
(`g++`) to build the library and to compile figures at runtime; the conversion
scripts additionally expect `bash`, `latex`, and `ps2epsi` (or `ps2eps`).

### Containerized build (`Makefile`)

To avoid installing the (large) toolchain on your host, a self-contained
container build is provided via [`Makefile`](Makefile) — a thin
wrapper around `podman` that builds a Fedora image with the full toolchain
(g++, TeX-Live, ghostscript, ImageMagick) baked in. Targets:

```sh
make image                 # build the OCI image (full)
make image MINIMAL_IMAGE=1  # lean image: no TeX/ghostscript/ImageMagick, no JupyterLab (1.1 vs 2.5 GB)
make shell                  # interactive dev shell
make shell-exec CMD='...'   # same env, no TTY (or SCRIPT=<repo-relative path>)
make format                 # clang-format (C++) + ruff (Python), in place
make lib                    # build libepix.a + driver scripts (meson)
make build                  # full build: libepix.a + Python extension
make test                   # build (warnings are errors), then every check: ports, regressions, stub, headers, types
make type-check             # just the Python type check (ty)
make examples               # render samples/+doc/ -> ./output (.eepic)
make examples RENDER=pdf    # ... also render PDFs
make examples-anim          # render .flx animations -> ./output/anim
make py-ext                 # build just the Python (nanobind) extension (see below)
make jupyter                # JupyterLab on http://127.0.0.1:8888/lab, this machine only (builds the extension first)
make notebooks              # convert notebooks/*.py (jupytext) -> .ipynb
make sanitize               # every figure under UBSan (trap) and ASan; `make image` runs it too
make update-pins            # regenerate constraints.txt (network)
make image-export           # save the image to a tar; make image-import FILE=... loads one
make help                   # every target
```

Rendered figures land in `./output/` on the host (bind-mounted into the
container). The build scripts live in [`entrypoint/`](entrypoint/); the image
builds ePiX with Meson. The system packages come from two host-runnable scripts,
[`entrypoint/01-install-base.sh`](entrypoint/01-install-base.sh) (build + Python
toolchain) and [`entrypoint/02-install-render.sh`](entrypoint/02-install-render.sh)
(TeX-Live, ghostscript, ImageMagick) — run them as root on a bare Fedora host to
get the same toolchain without a container. Python packages live in a `/venv`
managed with `uv`; the `epix` package is installed editable from the live tree.
The lean image still builds the library and the Python extension; `make examples`,
`make jupyter` and `make notebooks` stop with a message naming the flag
(`BUILD_DOCS=1` / `USE_JUPYTER=1`) that brings the feature back. When running nested inside another container, `--cgroups=disabled`
is auto-applied via `PODMAN_RUN_FLAGS` (keyed on `NESTED_PODMAN=1`); the nested
image store is per-session, so the first `make image` of a session rebuilds.

## Python interface

A Python front-end lives in [`python/`](python/): real bindings (via
[nanobind](https://nanobind.readthedocs.io)) over `libepix`, so you can build
figures in Python and render them inline in Jupyter. The API is **Pythonic** —
CapWords types (`Point`, `Mesh`, `Domain`, `Screen`, …), snake_case functions,
keyword arguments throughout, and type hints. [`notebooks/`](notebooks/) holds
percent-format (jupytext) ports of the `samples/` demos — **79 of the 81**, each
verified **byte-identical** to the original figure. (`histogram` needs a data file the
repo doesn't ship, and `hello` has a display demo instead of a port.)

```python
import epix
from epix import Point

with epix.figure(
    lower_left=Point(x=-1, y=-1), upper_right=Point(x=1, y=1), size="2x1in"
) as fig:
    epix.font_size("Huge")
    epix.label(Point(x=0, y=0), "Hello, world!")
fig  # displays inline in a notebook
```

`make jupyter` gives a notebook environment (it builds the extension first via
`make py-ext`; or run `make py-ext` on its own, and `make notebooks` to convert
the `.py` notebooks to `.ipynb`). JupyterLab opens the `.py` notebooks directly
(jupytext is the default viewer) and has its announcement banners disabled.
This is purely additive — the C++ library and the `.xp`/`.flx` workflow are
unchanged. Design and status:
[`tasks/archive/2026/06/11/python-bindings-and-notebooks.md`](tasks/archive/2026/06/11/python-bindings-and-notebooks.md).

## Documentation

The full manual lives in [`doc/`](doc/) as LaTeX source (`manual.tex`) and GNU
info (`epix.texi` / `epix.info`). On a normal install it is placed under
`$(prefix)/share/doc/epix` (default `/usr/local/share/doc/epix`). Developer
header files install to `$(prefix)/include/epix`.

## Source layout

The C++ library is `src/*.cc` + public headers in `include/epix/`, all in
`namespace ePiX`, built into the static library `libepix.a`. For a guided tour
— core types (`P`, `Complex`, `Color`), drawing state, geometric objects,
plotting, and the pluggable output backends (`eepic`/`pst`/`tikz`) — see
[`CLAUDE.md`](CLAUDE.md). To add or remove a source file, edit the
`_epix_cc` / `_epix_h` lists in [`meson.build`](meson.build); the umbrella
header `epix.h` is generated by `build-aux/make_header`.

## Copyleft and distribution

ePiX and its documentation are distributed under the terms of the GNU GPL.
This program and its documentation come with **ABSOLUTELY NO WARRANTY OF ANY
KIND**, including any warranty of merchantability or fitness for a particular
purpose.

Feedback (suggestions for features, etc.) is welcome. If you find this program
useful, please consider a contribution to the Free Software Foundation,
<https://www.fsf.org>.

## Historical links (circa 2007, mostly defunct)

These appeared in the original README and are kept for the record; most are no
longer live:

- Project homepage: `http://math.holycross.edu/~ahwang/epix/ePiX.html`
- CTAN (stable releases, may still resolve): <https://www.ctan.org/pkg/epix>
- Savannah project (CVS): `http://savannah.nongnu.org/projects/epix`
- freshmeat announcements: `http://freshmeat.net/projects/epix`
- **Pyepix** — an independent Python implementation of ePiX 1.0.4 by Andrew
  Sterian, formerly at Grand Valley State University.

A [`THANKS`](THANKS) file credits the many contributors, translators, and
downstream packagers (Debian, Gentoo, FreeBSD, and others).
