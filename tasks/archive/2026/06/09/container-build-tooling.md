# Containerized build tooling for ePiX (Makefile, Dockerfile, entrypoints)

**Done:** 2026-06-09 (requested by William Emerison Six <billsix@gmail.com>)

**Superseded in part:** this describes the container of the autotools era. The build is
Meson now (`tasks/archive/2026/06/09/port-to-meson.md`), `Makefile.docker` became
`Makefile` (`tasks/archive/2026/06/09/normalize-repo-structure.md`), and the image
follows the standard template
(`tasks/archive/2026/10/06/dockerfile-to-standard-template.md`). The current state is
`CLAUDE.md`, "Containerized build".

## What was asked

Give the mirror a self-contained, reproducible build environment in the maintainer's
standard container pattern (the model was the `Makefile`, `Dockerfile` and `entrypoint/`
of github.com/billsix/geometricalgebra, without its Emacs machinery): the host stays
clean, the toolchain lives in a Fedora image, and a Makefile is a thin layer over
`podman run`. From it: build the image, get a shell, build the project, and render the
examples into a host folder mounted into the container.

## What was done

`Dockerfile`, `.dockerignore`, `.gitignore`, `Makefile.docker` and
`entrypoint/{entrypoint,shell,build,examples,examples-anim}.sh` were created, and
`README.md` gained a "Containerized build" section. Targets: `image`, `shell`, `build`,
`examples`, `examples-anim`, `clean`, `all`, with a self-documenting `help` as the
default. The entrypoint scripts are bind-mounted, so they can be edited without
rebuilding the image.

## Decisions (resolved 2026-06-09)

1. **Example output: `.eepic` always, PDF on `RENDER=pdf`.** The image therefore carries
   TeX-Live and ghostscript. The `.flx` animations, which need ImageMagick, are a
   separate target, `examples-anim`.
2. **Examples cover `samples/` and `doc/`,** with outputs kept apart under
   `output/samples/` and `output/doc/`.
3. **epix is installed in the image,** so `epix`, `elaps` and `flix` are on `PATH`; the
   `build` target rebuilds from the bind-mounted source.
4. **`output/` is gitignored.**
5. **The wrapper was named `Makefile.docker`,** because autotools generated a `Makefile`
   of its own.
6. **Nested podman:** an empty-by-default `PODMAN_RUN_FLAGS` on every `podman run`, so
   the committed file is right for a host and a nested run passes `--cgroups=disabled`.
   (It is set automatically since 2026-08-29.)

## Five bugs found while testing

1. `make install-am` ran a note-files hook that still named `README`, which had become
   `README.md`. The image installed only the component targets it needed.
2. The first cut skipped the data files, so the installed `epix` could not source
   `epix-lib.sh` and did nothing, with exit status 0. The render scripts were made to
   **check for a non-empty output file** instead of trusting the exit status, which they
   still do.
3. `epix` and `flix` derive their scratch path from the input path, and an absolute
   input made them build a path that does not exist. Each source directory is rendered
   **from a scratch copy, by bare relative name**, which also keeps scratch files out of
   the host tree.
4. `texlive-pstricks` lacks the prologue files dvips needs, and PSTricks samples
   rendered as empty PDFs. The image uses `texlive-collection-pstricks`.
5. Samples that include a header beside them needed `-I.` on the `epix`, `elaps` and
   `flix` commands.

## Verification, at the time

Run nested: the image built (1.48 GB); `build` rebuilt the library and scripts;
`examples` rendered 96 of 97 as `.eepic` and as PDF; `examples-anim` rendered 11 of 11.
The one failure, `samples/std_F.xp`, needs a second source file compiled with it. The
host tree stayed clean.
