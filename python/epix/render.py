"""Render ePiX output to images for inline notebook display.

A :class:`Figure` holds the figure's eepic text (the correctness artifact, always
present) and rasterizes it to PNG **lazily**, the first time it is displayed or
saved. Building a figure therefore needs only libepix; displaying one needs the
TeX-Live + ghostscript stack (pipeline: elaps -> eps -> ghostscript png), which
the full container image ships and the lean image (``MINIMAL_IMAGE=1``) omits.

`elaps` accepts either a `.xp` source or an existing `.eepic`, so one backend
serves both `render_xp` (a source file; eager, since the eepic itself comes out
of elaps) and `render_eepic` (what the nanobind scene API emits via
``print_eepic``; lazy).
"""

from __future__ import annotations

import os
import re
import shutil
import subprocess
import tempfile
import warnings

# Heavy eepic figures (e.g. surface_shade's ~129K-line `picture`) overflow TeX's
# default main_memory when rasterized, leaving an empty PNG (the
# "Pending"-instead-of-figure symptom). extra_mem_top/bot extend the pool at
# *runtime* and kpathsea reads them straight from the environment -- so we pass
# them to the `elaps` subprocess and need no texmf.cnf edit or format rebuild.
# (The C++ originals sidestep the issue by emitting PSTricks instead of eepic.)
_TEX_MEM_ENV = {
    "extra_mem_top": "40000000",
    "extra_mem_bot": "40000000",
    "save_size": "1000000",
    "pool_size": "12500000",
}


class RenderError(RuntimeError):
    """The toolchain ran and produced no image; the message is what it printed."""


def imagemagick() -> str | None:
    """Find ImageMagick's command.

    Returns:
        str | None: the path of ``magick`` (ImageMagick 7), else of ``convert``
        (ImageMagick 6), else ``None`` when neither is installed.
    """
    return shutil.which("magick") or shutil.which("convert")


# A background colour as "#RRGGBB", e.g. "#1e1e2e" (six hex digits, either case; used
# with fullmatch, so nothing else may follow).
_BACKGROUND = re.compile(r"#[0-9a-fA-F]{6}")


def _require_background(background: str | None) -> None:
    """Raise ``ValueError`` unless ``background`` is ``None`` or ``"#rrggbb"``."""
    if background is not None and not _BACKGROUND.fullmatch(background):
        raise ValueError(f"background must be '#rrggbb' or None; got {background!r}")


class Figure:
    """An ePiX figure: its eepic text, rasterized to PNG on first display.

    ``png`` is computed on demand and cached. When the toolchain runs and produces
    no image (a figure too large for LaTeX or ghostscript, or a source that does not
    compile), ``png`` is empty, ``error`` holds what the toolchain printed, and a
    ``RuntimeWarning`` says so once; the figure displays as nothing and a notebook
    keeps running. A *missing* toolchain (``elaps``/``gs`` not installed, i.e. the
    lean image) raises ``FileNotFoundError`` at display time. A LaTeX error that
    still leaves an image (an undefined macro in a label) is a ``RuntimeWarning``
    naming the error.

    ``background`` (``"#rrggbb"``) makes the PNG opaque in that colour: the
    transparent PNG ghostscript writes is flattened onto it with ImageMagick. The
    default, ``None``, leaves it transparent. The eepic is the same either way.

    Args:
        eepic (str): the figure's eepic text.
        dpi (int): resolution of the PNG.
        png (bytes | None): an already rasterized PNG, or ``None`` to rasterize on
            first use.
        background (str | None): ``"#rrggbb"``, or ``None`` for transparent.

    Raises:
        ValueError: ``background`` is neither ``None`` nor ``"#rrggbb"``.
    """

    def __init__(
        self,
        eepic: str,
        dpi: int = 150,
        png: bytes | None = None,
        background: str | None = None,
    ) -> None:
        _require_background(background)
        self.eepic = eepic
        self.dpi = dpi
        self.background = background
        self.error: str | None = None  # what the toolchain printed, if it failed
        self._png: bytes | None = png  # None: not yet rasterized; b"": failed

    @property
    def png(self) -> bytes:
        """The figure as PNG bytes, rasterized on first use; empty if that failed."""
        if self._png is None:
            try:
                self._png, _ = _rasterize_eepic_text(
                    self.eepic,
                    self.dpi,
                    self.background,
                )
            except RenderError as e:
                self._png = b""
                self.error = str(e)
                warnings.warn(f"figure not rendered: {e}", RuntimeWarning, stacklevel=2)
        return self._png

    def _repr_png_(self) -> bytes | None:  # IPython/Jupyter inline display hook
        return self.png or None  # None when the figure could not be rasterized

    def save(self, path: str) -> None:
        """Write the PNG to ``path``.

        Args:
            path (str): the file to write.
        """
        with open(path, "wb") as f:
            f.write(self.png)


def _render_via_elaps(
    src_path: str,
    dpi: int,
    background: str | None = None,
) -> tuple[bytes, str | None]:
    """Rasterize a `.xp` or `.eepic` file in a scratch dir.

    With a ``background`` colour the PNG is flattened onto it, else it stays
    transparent.

    Args:
        src_path (str): the `.xp` or `.eepic` file.
        dpi (int): resolution of the PNG.
        background (str | None): ``"#rrggbb"``, or ``None`` for transparent.

    Returns:
        tuple[bytes, str | None]: the PNG, and the eepic text when there is one.

    Raises:
        RenderError: ``elaps`` or ghostscript ran and produced no image.
        FileNotFoundError: a tool is not installed.
    """

    def _flatten(png: str, background: str) -> None:
        """Flatten ``png`` in place onto opaque ``background`` (ImageMagick)."""
        magick: str | None = imagemagick()
        if magick is None:
            raise FileNotFoundError(
                "ImageMagick (magick/convert) is needed for a background"
            )
        subprocess.run(
            [magick, png, "-background", background, "-flatten", png],
            check=True,
            capture_output=True,
        )

    def _eps_to_png(eps: str, png: str, dpi: int) -> None:
        try:
            subprocess.run(
                [
                    "gs",
                    "-q",
                    "-dSAFER",
                    "-dNOPAUSE",
                    "-dBATCH",
                    "-dEPSCrop",
                    "-sDEVICE=pngalpha",
                    f"-r{dpi}",
                    f"-sOutputFile={png}",
                    eps,
                ],
                check=True,
                capture_output=True,
                text=True,
            )
        except subprocess.CalledProcessError as e:
            raise RenderError(f"ghostscript: {(e.stderr or e.stdout).strip()}") from e

    src_path = os.path.abspath(src_path)
    name: str = os.path.basename(src_path)
    with tempfile.TemporaryDirectory() as d:
        shutil.copy(src_path, os.path.join(d, name))
        eps: str = os.path.join(d, "fig.eps")
        # -I: a .xp that includes a header beside it finds it from the scratch copy.
        elaps: subprocess.CompletedProcess[str] = subprocess.run(
            ["elaps", f"-I{os.path.dirname(src_path)}", "-o", eps, name],
            cwd=d,
            check=False,
            capture_output=True,
            text=True,
            env={**os.environ, **_TEX_MEM_ENV},
        )
        transcript: str = elaps.stdout + elaps.stderr
        # elaps exits 0 even when it wrote nothing, so the file is the test.
        if not (os.path.exists(eps) and os.path.getsize(eps)):
            raise RenderError("elaps: " + "\n".join(transcript.splitlines()[-12:]))
        # LaTeX can report an error and still write a page (an undefined macro in a
        # label leaves the label out); its error lines start with "!".
        latex_errors: list[str] = [
            line for line in transcript.splitlines() if line.startswith("!")
        ]
        if latex_errors:
            warnings.warn(
                "LaTeX reported: " + " ".join(latex_errors),
                RuntimeWarning,
                stacklevel=2,
            )
        png: str = os.path.join(d, "fig.png")
        _eps_to_png(eps, png, dpi)
        if background is not None:
            _flatten(png, background)
        with open(png, "rb") as f:
            data: bytes = f.read()
        # for a .xp, elaps leaves the eepic intermediate; for eepic input use the source
        eepic: str | None = None
        for candidate in (os.path.join(d, "fig.eepic"), os.path.join(d, name)):
            if candidate.endswith(".eepic") and os.path.exists(candidate):
                with open(candidate) as f:
                    eepic = f.read()
                break
        return data, eepic


def _rasterize_eepic_text(
    eepic: str,
    dpi: int,
    background: str | None = None,
) -> tuple[bytes, str | None]:
    """Write eepic text to a scratch file and rasterize it."""
    with tempfile.TemporaryDirectory() as d:
        path: str = os.path.join(d, "fig.eepic")
        with open(path, "w") as f:
            f.write(eepic)
        return _render_via_elaps(path, dpi, background)


def render_xp(xp_path: str, dpi: int = 150, background: str | None = None) -> Figure:
    """Render an ePiX ``.xp`` source file to a :class:`Figure`.

    Eager: the eepic itself comes out of ``elaps``, so this needs the full
    toolchain. A header the source includes from its own directory is found; a
    source that needs a second file compiled with it (``samples/std_F.xp``) cannot
    be rendered this way.

    Args:
        xp_path (str): the ``.xp`` file.
        dpi (int): resolution of the PNG.
        background (str | None): as for :class:`Figure`.

    Returns:
        Figure: the rendered figure, with its PNG already computed.

    Raises:
        RenderError: the source did not compile, or LaTeX or ghostscript produced no
            image; the message carries the toolchain's output.
        FileNotFoundError: the toolchain is not installed.
        ValueError: ``background`` is malformed.
    """
    _require_background(background)
    png, eepic = _render_via_elaps(xp_path, dpi, background)
    return Figure(eepic or "", dpi, png, background)


def render_eepic(
    eepic_path: str,
    dpi: int = 150,
    background: str | None = None,
) -> Figure:
    """Wrap an existing ``.eepic`` file (e.g. from ``print_eepic``) as a Figure.

    The PNG is rasterized lazily on first display.

    Args:
        eepic_path (str): the ``.eepic`` file.
        dpi (int): resolution of the PNG.
        background (str | None): as for :class:`Figure`.

    Returns:
        Figure: the figure, not yet rasterized.
    """
    with open(eepic_path) as f:
        return Figure(f.read(), dpi, background=background)


# convenience alias for rendering an existing .xp: epix.show("foo.xp")
show = render_xp
