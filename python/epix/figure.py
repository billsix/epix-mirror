"""Figure capture + the ``figure()`` context manager over the bindings (``_epix``).

ePiX is global-state: ``picture()``/``begin()`` set up, drawing functions mutate
the active picture, then we capture it via ``print_eepic`` and render inline.

    import epix
    epix.picture(epix.Point(-1, -1), epix.Point(1, 1), "2x1in")
    epix.begin()
    epix.plot(lambda t: epix.Point(t, t * t), -1, 1, 200)
    fig = epix.render()           # -> Figure (displays inline in Jupyter)

    with epix.figure(epix.Point(-1, -1), epix.Point(1, 1), "2x1in") as fig:
        epix.label(epix.Point(0, 0), "Hello, world!")
    fig                           # displays inline

The scene API (P, picture, begin, plot, label, pen, fill, line, colors, …) comes
straight from the `_epix` bindings; this module just adds capture + render.
ePiX's drawing state is global; ``figure()`` resets it before each picture (and
``animate()`` before each frame), so figures drawn one after another in a process do
not affect each other.  Code that sets a picture up by hand (``bounding_box`` /
``picture`` / ``begin`` / ``render``) calls ``epix.reset_state()`` first for the same
guarantee.
"""

from __future__ import annotations

import base64
import os
import shutil
import subprocess
import sys
import tempfile
import traceback
import warnings
from collections.abc import Callable, Generator, Sequence
from contextlib import contextmanager

from . import _epix
from .render import Figure, imagemagick, render_eepic


def render(dpi: int = 150, background: str | None = None) -> Figure:
    """Capture the current ePiX picture (via ``print_eepic``) as a :class:`Figure`.

    The eepic is captured now; the PNG is rasterized lazily on first display and
    is best-effort. A few demos produce an enormous eepic (tens of thousands of
    colored facets) that exceeds LaTeX's memory when rasterized — those display
    as nothing rather than raising, so the notebook doesn't crash. Building the
    figure needs only libepix, which is what the byte-identity harness relies on.
    ``background`` (``"#rrggbb"``) makes the PNG opaque in that colour; the default
    leaves it transparent (see :class:`~epix.render.Figure`).

    Args:
        dpi (int): resolution of the PNG.
        background (str | None): ``"#rrggbb"``, or ``None`` for transparent.

    Returns:
        Figure: the picture's eepic, not yet rasterized.

    Raises:
        ValueError: ``background`` is malformed.
    """
    fd, path = tempfile.mkstemp(suffix=".eepic")
    os.close(fd)
    try:
        _epix.print_eepic(path)
        return render_eepic(path, dpi=dpi, background=background)
    finally:
        os.unlink(path)


class _Pending:
    """Yielded by ``figure()``; becomes the rendered Figure after the block."""

    figure: Figure | None = None

    def _repr_png_(self) -> bytes | None:
        return self.figure._repr_png_() if self.figure is not None else None

    @property
    def png(self) -> bytes | None:
        return None if self.figure is None else self.figure.png

    @property
    def eepic(self) -> str | None:
        return None if self.figure is None else self.figure.eepic

    def save(self, path: str) -> None:
        if self.figure is None:
            raise RuntimeError(
                "save() called inside the figure() block, before rendering"
            )
        self.figure.save(path)


@contextmanager
def figure(
    lower_left: _epix.Point,
    upper_right: _epix.Point,
    size: str,
    dpi: int = 150,
    background: str | None = None,
) -> Generator[_Pending, None, None]:
    """Context manager: sets up the picture, captures + renders it on exit.

    Each figure starts from ePiX's startup state (``reset_state()``): no pen, fill,
    line style, label style, palette, camera or output format carries over from an
    earlier figure in the same process, so a notebook may draw any number of them.
    ``background`` (``"#rrggbb"``) makes the rendered PNG opaque in that colour; the
    default, ``None``, leaves it transparent.

    Args:
        lower_left (Point): the bounding box's lower left corner.
        upper_right (Point): its upper right corner.
        size (str): the printed size, as ePiX writes it (``"4x3in"``).
        dpi (int): resolution of the PNG.
        background (str | None): ``"#rrggbb"``, or ``None`` for transparent.

    Yields:
        _Pending: a placeholder that is the rendered figure once the block ends
        (``png``, ``eepic``, ``save()``, and inline display in Jupyter).
    """
    _epix.reset_state()
    _epix.picture(lower_left, upper_right, size)
    _epix.begin()
    pending: _Pending = _Pending()
    yield pending
    pending.figure = render(dpi=dpi, background=background)


def fit_bounds(
    points: Sequence[_epix.Point],
    width: float,
    margin: float = 0.18,
) -> tuple[_epix.Point, _epix.Point, str]:
    """The bounding box and size that fit ``points`` in a figure ``width`` inches wide.

    The box is the smallest one holding every point's ``x``/``y``, grown on each side
    by ``margin`` times the larger of its width and height. The size keeps one inch
    the same number of units on both axes, so circles stay round: the height is
    ``width`` scaled by the box's height over its width. A single point (or points
    that all coincide) gets a box one unit across. Returns
    ``(lower_left, upper_right, size)``, the first three arguments of
    :func:`figure`. 2D only: ``z`` is ignored.

    For example, the points (0, 0) and (2, 1) with no margin fit a 2-by-1 box, which
    at 4 inches wide is 2 inches tall::

        lower_left, upper_right, size = epix.fit_bounds(
            points=[epix.Point(x=0, y=0), epix.Point(x=2, y=1)], width=4, margin=0
        )
        # lower_left = (0, 0), upper_right = (2, 1), size = "4.00x2.00in"

    Args:
        points (Sequence[Point]): the points the figure must hold; at least one.
        width (float): the figure's width in inches.
        margin (float): the room left on each side, as a fraction of the larger of
            the box's width and height.

    Returns:
        tuple[Point, Point, str]: ``(lower_left, upper_right, size)``.

    Raises:
        ValueError: ``points`` is empty.
    """
    if not points:
        raise ValueError("fit_bounds: at least one point is needed")
    xs: list[float] = [p.x1() for p in points]
    ys: list[float] = [p.x2() for p in points]
    span_x: float = max(xs) - min(xs)
    span_y: float = max(ys) - min(ys)
    extent: float = max(span_x, span_y) or 1.0  # coincident points: a unit box
    grow: float = margin * extent
    # an axis the points don't spread along still gets the full extent, so the box
    # never has zero width or height
    pad_x: float = grow + (extent / 2 if span_x == 0 else 0)
    pad_y: float = grow + (extent / 2 if span_y == 0 else 0)
    lower_left: _epix.Point = _epix.Point(x=min(xs) - pad_x, y=min(ys) - pad_y)
    upper_right: _epix.Point = _epix.Point(x=max(xs) + pad_x, y=max(ys) + pad_y)
    box_width: float = upper_right.x1() - lower_left.x1()
    box_height: float = upper_right.x2() - lower_left.x2()
    # the physical size, in inches, keeps the box's aspect ratio
    return (
        lower_left,
        upper_right,
        f"{width:.2f}x{width * box_height / box_width:.2f}in",
    )


@contextmanager
def figure_around(
    points: Sequence[_epix.Point],
    width: float,
    margin: float = 0.18,
    dpi: int = 150,
    background: str | None = None,
) -> Generator[_Pending, None, None]:
    """:func:`figure`, with its box and size fitted to ``points``.

    The box and size come from :func:`fit_bounds`. Use it for figures drawn from values
    that can change, as in a notebook whose reader edits the vectors and reruns: the
    picture always holds the points, at a fixed width and with equal scales on both
    axes::

        with epix.figure_around(points=[a, b, a + b], width=3.4) as fig:
            epix.arrow(tail=origin, head=a, scale=0.7)
            ...
        fig

    Everything else is :func:`figure`'s, including the state reset before drawing
    and the optional ``background``.

    Args:
        points (Sequence[Point]): the points the figure must hold; at least one.
        width (float): the figure's width in inches.
        margin (float): as for :func:`fit_bounds`.
        dpi (int): resolution of the PNG.
        background (str | None): ``"#rrggbb"``, or ``None`` for transparent.

    Yields:
        _Pending: as :func:`figure` yields.

    Raises:
        ValueError: ``points`` is empty.
    """
    lower_left: _epix.Point
    upper_right: _epix.Point
    size: str
    lower_left, upper_right, size = fit_bounds(
        points=points,
        width=width,
        margin=margin,
    )
    pending: _Pending
    with figure(
        lower_left,
        upper_right,
        size,
        dpi=dpi,
        background=background,
    ) as pending:
        yield pending


@contextmanager
def activated(screen: _epix.Screen) -> Generator[_epix.Screen, None, None]:
    """Context manager: activate ``screen`` for the duration of a ``with`` block.

    ePiX's ``activate``/``deactivate`` bracket a run of drawing calls that should
    land on a secondary ``screen`` (an inset panel, a separate view) instead of
    the main picture.  That bracket is exactly a context manager::

        with epix.activated(panel):
            epix.surface(F, R)
            epix.inset(panel, lower_left=..., upper_right=...)

    instead of the manual ``epix.activate(panel)`` ... ``epix.deactivate(panel)``
    pair.  Equivalent to that pair -- the same two calls in the same order, with
    ``deactivate`` guaranteed even if the block raises -- so figures stay
    byte-identical.

    Args:
        screen (Screen): the screen that receives the block's drawing calls.

    Yields:
        Screen: ``screen`` itself.
    """
    _epix.activate(screen)
    try:
        yield screen
    finally:
        _epix.deactivate(screen)


class Animation:
    """An animation: its per-frame Figures, assembled into a gif on first display.

    ``gif`` is computed on demand and cached, like ``Figure.png``: each frame is
    rasterized and ImageMagick (``magick``, else ``convert``) joins them into a
    looping gif. A frame that cannot be rasterized is left out. Without the
    rendering toolchain (the lean image has none of ``elaps``, ``gs`` and
    ImageMagick) the gif is empty and a ``RuntimeWarning`` names what is missing;
    the frames' eepic is there either way.

    Args:
        frames (list[Figure]): the frames, in order.
        delay (int): the pause between frames, in hundredths of a second.
        gif (bytes | None): an already assembled gif, or ``None`` to assemble on
            first use.
    """

    def __init__(
        self,
        frames: list[Figure],
        delay: int = 8,
        gif: bytes | None = None,
    ) -> None:
        self.frames = frames
        self.delay = delay
        self._gif: bytes | None = gif  # None: not yet assembled

    @property
    def gif(self) -> bytes:
        if self._gif is None:
            self._gif = b""
            magick: str | None = imagemagick()
            missing: list[str] = [
                tool for tool in ("elaps", "gs") if shutil.which(tool) is None
            ] + ([] if magick else ["ImageMagick (magick or convert)"])
            if missing or magick is None:
                warnings.warn(
                    "animation not assembled; not installed: " + ", ".join(missing),
                    RuntimeWarning,
                    stacklevel=2,
                )
            else:
                with tempfile.TemporaryDirectory() as d:
                    paths: list[str] = []
                    for i, frame in enumerate(self.frames):
                        # A heavy frame (tens of thousands of facets) can exceed
                        # LaTeX/ghostscript limits; its png is then empty.
                        if frame.png:
                            path: str = os.path.join(d, f"f{i:04d}.png")
                            frame.save(path)
                            paths.append(path)
                    if paths:
                        gif_path: str = os.path.join(d, "anim.gif")
                        subprocess.run(
                            [
                                magick,
                                "-loop",
                                "0",
                                "-delay",
                                str(self.delay),
                                *paths,
                                gif_path,
                            ],
                            check=True,
                            capture_output=True,
                        )
                        with open(gif_path, "rb") as f:
                            self._gif = f.read()
        return self._gif

    def _repr_html_(self) -> str:
        b64 = base64.b64encode(self.gif).decode("ascii")
        return f'<img src="data:image/gif;base64,{b64}"/>'

    def save(self, path: str) -> None:
        with open(path, "wb") as f:
            f.write(self.gif)


def animate(
    build: Callable[[], None],
    count: int = 24,
    dpi: int = 100,
    delay: int = 8,
) -> Animation:
    """Render an animation by calling ``build()`` once per frame.

    Mirrors ePiX's ``.flx`` model: frame ``i`` is rendered with the ``tix()``
    counter set to ``i / count`` (a parameter in ``[0, 1)``). ``build()`` sets up
    the whole frame (``picture()``/``begin()`` + drawing, reading ``epix.tix()``).

    Each frame's scene is built in a forked child so it gets a *fresh* copy of
    ePiX's global state — ePiX accumulates per-render state (the color palette,
    etc.) with no public reset, exactly as `flix` works around by running a new
    process per frame. The parent keeps each frame's eepic as a ``Figure``; nothing is
    rasterized here. The returned ``Animation`` renders the frames and assembles the
    gif when it is first displayed or saved.

    Args:
        build (Callable[[], None]): draws one whole frame, reading ``epix.tix()``.
        count (int): the number of frames.
        dpi (int): resolution of each frame's PNG.
        delay (int): the pause between frames, in hundredths of a second.

    Returns:
        Animation: the frames' eepic; no image has been made yet.

    Raises:
        RuntimeError: ``build`` raised in some frame; its traceback is printed to
            stderr by the child process that ran it.
    """
    frames: list[Figure] = []
    with tempfile.TemporaryDirectory() as d:
        for i in range(count):
            ep: str = os.path.join(d, f"f{i:04d}.eepic")
            pid: int = os.fork()
            if pid == 0:  # child: isolated ePiX state
                try:
                    # The fork copies whatever state the parent has accumulated
                    # (an earlier figure in the same notebook); start each frame
                    # from the startup state instead.
                    _epix.reset_state()
                    _epix.set_tix(i / count)
                    build()
                    _epix.print_eepic(ep)
                    os._exit(0)
                except BaseException:
                    # The parent only sees an exit status; say why here.
                    traceback.print_exc()
                    sys.stderr.flush()
                    os._exit(1)
            _, status = os.waitpid(pid, 0)
            if status != 0 or not os.path.exists(ep):
                raise RuntimeError(
                    f"animation frame {i} failed to build (its traceback is above)"
                )
            frames.append(render_eepic(ep, dpi=dpi))
    return Animation(frames, delay=delay)
