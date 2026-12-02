# A lean image on `MINIMAL_IMAGE=1`

**Done:** 2026-10-06 (created 2026-09-10 at the request of William Emerison Six
<billsix@gmail.com>: "go through all of my projects with CLAUDE.md … research what a
minimal nested podman container would be for them")

## What was asked

One of the per-project children of a fleet-wide convention
(github.com/billsix/runClaudeInContainer `tasks/reference/minimal-nested-images.md`):
`make image MINIMAL_IMAGE=1` builds an image without the optional features and still
runs the project's gates; a plain `make image`, on a host or nested, stays the full
image.

## What was done

- **Two flags,** each defaulting to on unless `MINIMAL_IMAGE=1`
  (`FLAG ?= $(if $(filter 1,$(MINIMAL_IMAGE)),0,1)`): `BUILD_DOCS` (TeX-Live,
  ghostscript, ImageMagick: the figure renderers) and `USE_JUPYTER` (JupyterLab,
  jupytext, ipython, ipykernel). nanobind and ruff stay in every image.
- **Guards:** `make examples`, `examples-anim`, `jupyter` and `notebooks` exit 2 on the
  lean image with a message naming the flag that brings the feature back.
- **Measured: 2.49 GB full (1,392 rpms), 1.13 GB lean (194 rpms).**
- **One code change came with it.** The lean harness failed on a missing `gs`:
  `epix.render()` rasterized its PNG at once, although the harness compares eepic text.
  `Figure` now rasterizes on first display.

## Decisions

- **Opt-in, not automatic.** As first filed (2026-09-10) a nested build was lean by
  default, keyed on `NESTED_PODMAN`. On 2026-09-27 the nested image store moved to disk,
  a full image fits nested, and the flag became the explicit `MINIMAL_IMAGE`; the lean
  image is a convenience for export, not a need.
- **A project's gates and build dependencies are never trimmed,** only docs toolchains,
  notebooks and the like (the fleet's rule, the maintainer's on 2026-09-10).

## Two mistakes worth remembering

- `make shell-exec` against the lean image must also be given `MINIMAL_IMAGE=1`: its
  prerequisite on `image` otherwise rebuilt the **full** image first, and the "lean"
  checks passed on a full image. (That prerequisite was removed on 2026-11-30.)
- make expands `$n` inside `CMD='...'`; the harness loop ran with no argument.

## Verification, at the time (nested)

- Full image: the same package set as before the change; `make build` and the smoke
  script passed.
- Lean image: none of TeX-Live, ghostscript, ImageMagick, JupyterLab, jupytext,
  ipykernel; `make build` and the ASan smoke passed; 8 sampled ports passed after the
  lazy-PNG change (before it, 8 failures on `gs`); a figure's display raises
  `FileNotFoundError`, as documented; an animation keeps its 24 frames of eepic with an
  empty gif; the guarded targets exit 2.
- Full image again after the lazy-PNG change: 8 of 8 ports, a PNG and a gif rendered.
