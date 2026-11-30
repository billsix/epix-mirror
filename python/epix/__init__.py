"""epix — Python front-end for ePiX (figures for LaTeX).

- Build a figure in Python via the nanobind bindings + the `figure()`/`render()`
  helpers, or render an existing `.xp` with `show()`.
- Figures display inline in Jupyter (PNG) via the render helper.

The scene API (Point, Color, picture, begin, plot, label, pen, fill, line, the
color constructors, axes, …) is re-exported straight from the compiled `_epix`
bindings, so it grows automatically as the bound surface expands.
"""

from __future__ import annotations

from ._epix import *  # noqa: F401,F403  (scene API: Point, Color, picture, ...)
from .figure import Animation as Animation
from .figure import activated as activated
from .figure import animate as animate
from .figure import figure as figure
from .figure import figure_around as figure_around
from .figure import fit_bounds as fit_bounds

# The function `render`, bound last: importing from the submodule `.render` above binds
# the name `render` to that module, and `epix.render()` is the function.
from .figure import render as render  # noqa: E402,I001
from .render import Figure as Figure
from .render import render_eepic as render_eepic
from .render import render_xp as render_xp
from .render import show as show
