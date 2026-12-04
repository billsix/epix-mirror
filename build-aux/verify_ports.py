#!/usr/bin/env python3
"""Verify that a ported notebook reproduces its C++ sample's figure, byte for byte.

For NAME, execute notebooks/NAME.py (a jupytext percent notebook is valid Python:
markdown is comments, code cells run), take its result object (`fig` for a figure,
`anim` for an animation), and compare its eepic with the oracle's:

  - samples/NAME.xp  -> compiled with eepic output forced, run once; its stdout is
    the oracle eepic.
  - samples/NAME.flx -> compiled once, then run as `./bin i count` per frame (tix =
    i/count, exactly as flix does); each frame is compared with anim.frames[i].

The oracle links the same libepix the Python extension was built from, chosen by the
rule entrypoint/build_py.sh uses: build/libepix.a with build/epix.h when both exist,
else the copy installed in the image. The extension must be newer than its source
and than that library; otherwise the two sides would run different code, and the
port is reported as a failure. The library used is printed with the result.

One name per process, so one failing port cannot affect the next; tools/test.sh
loops over every port. Run in the container, where `epix` is installed editable
from the repository's python/ directory.

Usage:  verify_ports.py NAME   ->  prints "NAME: PASS ..." or "NAME: FAIL ..."
Exit 0 on PASS, 1 on FAIL or error, 2 on a usage error.
"""

from __future__ import annotations

import dataclasses
import gc
import importlib.machinery
import importlib.util
import os
import pathlib
import subprocess
import sys
import tempfile
from typing import Any

REPO: pathlib.Path = pathlib.Path(__file__).resolve().parents[1]
NOTEBOOKS: pathlib.Path = REPO / "notebooks"
SAMPLES: pathlib.Path = REPO / "samples"
INSTALLED_PREFIX: pathlib.Path = pathlib.Path("/usr/local")


@dataclasses.dataclass(frozen=True, slots=True, kw_only=True)
class Library:
    """One build of libepix: where its header is, and the archive itself."""

    include: pathlib.Path
    archive: pathlib.Path


def strip(eepic: str) -> str:
    """Drop the lines with run-specific text (timestamps, generator name).

    Args:
        eepic (str): a figure's eepic text.

    Returns:
        str: the text without its "Generated" and "Automatically" lines.
    """
    return "\n".join(
        line
        for line in eepic.splitlines()
        if "Generated" not in line and "Automatically" not in line
    )


def run_notebook(name: str) -> Any:
    """Execute notebooks/NAME.py and return the figure or animation it built.

    Args:
        name (str): the notebook's name, without `.py`.

    Returns:
        Any: the notebook's `fig` (an `epix.Figure`) or `anim` (an `epix.Animation`).

    Raises:
        RuntimeError: the notebook bound neither `fig` nor `anim`.
    """
    namespace: dict[str, Any] = {}
    # the notebook's source, compiled under its own file name for tracebacks
    exec(  # noqa: S102
        compile((NOTEBOOKS / f"{name}.py").read_text(), f"{name}.py", "exec"),
        namespace,
    )
    result: Any = namespace.get("fig") or namespace.get("anim")
    if result is None:
        raise RuntimeError("notebook defined neither `fig` nor `anim`")
    return result


def compile_oracle(
    source: pathlib.Path,
    binary: pathlib.Path,
    library: Library,
) -> None:
    """Compile a sample against `library`, with eepic output forced.

    `-DEPIX_FMT_EEPIC` overrides any `pst_format()`/`tikz_format()` in the sample, so
    the oracle is eepic whatever the sample asks for, like the notebook's capture.

    Args:
        source (pathlib.Path): the sample, `.xp` or `.flx`.
        binary (pathlib.Path): where to write the executable.
        library (Library): the libepix to compile and link against.

    Raises:
        subprocess.CalledProcessError: the compiler failed.
    """
    # A few samples ship an implementation file beside them (std_F.xp + std_F.cc,
    # normally built into a small external library); it is compiled in.
    sibling: pathlib.Path = source.with_suffix(".cc")
    subprocess.run(
        [
            "g++",
            "-std=c++20",
            "-DEPIX_FMT_EEPIC",
            f"-I{library.include}",
            f"-I{SAMPLES}",
            "-x",
            "c++",
            str(source),
            *([str(sibling)] if sibling.exists() else []),
            f"-L{library.archive.parent}",
            "-lepix",
            "-lm",
            "-o",
            str(binary),
        ],
        check=True,
        capture_output=True,
        text=True,
    )


def main() -> int:

    def library_under_test() -> Library:
        """The libepix that entrypoint/build_py.sh links the extension against."""
        build: pathlib.Path = REPO / "build"
        if (build / "libepix.a").is_file() and (build / "epix.h").is_file():
            return Library(include=build, archive=build / "libepix.a")
        else:
            return Library(
                include=INSTALLED_PREFIX / "include",
                archive=INSTALLED_PREFIX / "lib64" / "epix" / "libepix.a",
            )

    def stale_extension(library: Library) -> str | None:
        """Why the built extension cannot stand for `library`, or None when it can."""
        spec: importlib.machinery.ModuleSpec | None = importlib.util.find_spec(
            "epix._epix"
        )
        if spec is None or spec.origin is None:
            return "the extension epix._epix is not built (make build)"
        extension: pathlib.Path = pathlib.Path(spec.origin)
        built: float = extension.stat().st_mtime
        older_than: list[str] = [
            str(path)
            for path in (extension.parent / "_epix.cc", library.archive)
            if path.is_file() and path.stat().st_mtime >= built
        ]
        if older_than:
            return (
                f"{extension.name} is older than {' and '.join(older_than)} "
                "(make build)"
            )
        else:
            return None

    def figure_mismatch(name: str, library: Library) -> str | None:
        """Compare notebooks/NAME.py's figure with samples/NAME.xp; None if equal."""
        ported: str = strip(run_notebook(name).eepic)
        with tempfile.TemporaryDirectory() as scratch:
            binary: pathlib.Path = pathlib.Path(scratch) / "bin"
            compile_oracle(SAMPLES / f"{name}.xp", binary, library)
            oracle: str = strip(
                subprocess.run(
                    [str(binary)],
                    cwd=scratch,
                    check=True,
                    capture_output=True,
                    text=True,
                ).stdout
            )
        if not oracle.strip():
            return "the oracle printed no eepic"
        elif ported != oracle:
            return "eepic mismatch"
        else:
            return None

    def animation_mismatch(name: str, library: Library) -> str | None:
        """Compare notebooks/NAME.py's frames with samples/NAME.flx; None if equal."""
        frames: list[Any] = list(run_notebook(name).frames)
        if not frames:
            return "the notebook's animation has no frames"
        with tempfile.TemporaryDirectory() as scratch:
            binary: pathlib.Path = pathlib.Path(scratch) / "bin"
            compile_oracle(SAMPLES / f"{name}.flx", binary, library)
            for index, frame in enumerate(frames):
                oracle: str = strip(
                    subprocess.run(
                        [str(binary), str(index), str(len(frames))],
                        cwd=scratch,
                        check=True,
                        capture_output=True,
                        text=True,
                    ).stdout
                )
                if not oracle.strip():
                    return f"the oracle printed no eepic for frame {index}"
                elif strip(frame.eepic) != oracle:
                    return f"frame {index} mismatch"
        return None

    def failure(name: str, library: Library) -> str | None:
        """Why NAME's port does not match its sample, or None when it does."""
        stale: str | None = stale_extension(library)
        if stale is not None:
            return stale
        elif (SAMPLES / f"{name}.flx").exists():
            return animation_mismatch(name, library)
        elif (SAMPLES / f"{name}.xp").exists():
            return figure_mismatch(name, library)
        else:
            return f"no samples/{name}.xp or samples/{name}.flx to compare with"

    match sys.argv[1:]:
        case [name]:
            library: Library = library_under_test()
            why: str | None
            try:
                why = failure(name, library)
            except subprocess.CalledProcessError as e:
                why = f"{e.cmd[0]} exited {e.returncode}: {(e.stderr or '').strip()}"
            except Exception as e:  # noqa: BLE001
                why = f"{type(e).__name__}: {e}"
            used: str = f"libepix: {library.archive}"
            print(
                f"{name}: PASS ({used})"
                if why is None
                else f"{name}: FAIL ({why}; {used})"
            )
            # Collect the notebook namespace's reference cycles (a scenery holding a
            # callable whose __globals__ points back) and skip interpreter shutdown,
            # so nanobind's leak report stays quiet.
            gc.collect()
            sys.stdout.flush()
            os._exit(0 if why is None else 1)
        case _:
            print(__doc__)
            return 2


if __name__ == "__main__":
    sys.exit(main())
