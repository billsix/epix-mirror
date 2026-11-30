"""epix — Python front-end for ePiX (figures for LaTeX).

- Build a figure in Python via the nanobind bindings + the `figure()`/`render()`
  helpers, or render an existing `.xp` with `show()`.
- Figures display inline in Jupyter (PNG) via the render helper.

The scene API (Point, Color, picture, begin, plot, label, pen, fill, line, the
color constructors, axes, …) is re-exported straight from the compiled `_epix`
bindings, so it grows automatically as the bound surface expands.
"""

from __future__ import annotations

from . import figure as _figure
from ._epix import *  # noqa: F401,F403  (scene API: Point, Color, picture, ...)
from .figure import Animation as Animation
from .figure import activated as activated
from .figure import animate as animate
from .figure import figure as figure
from .figure import figure_around as figure_around
from .figure import fit_bounds as fit_bounds
from .render import Figure as Figure
from .render import RenderError as RenderError
from .render import render_eepic as render_eepic
from .render import render_xp as render_xp
from .render import show as show

# `epix.render()` is the function in figure.py. The imports from the submodule
# `.render` above also bind the name `render`, to that module; this assignment comes
# after them so that the function is what the name means, to a reader and to a type
# checker. (An import statement here would be sorted back above them by the formatter.)
render = _figure.render
