# Port ePiX's build from GNU autotools to Meson

**Done:** 2026-06-09 (requested by William Emerison Six <billsix@gmail.com>)

## What was asked

Replace the autotools build (`configure.ac`, `Makefile.am`, and the generated
`configure` and support scripts committed beside them) with a Meson build that gives the
same library, the same generated `epix.h`, and the same four driver scripts installed to
the same layout. A build-system swap only: no C++ change, no change in how the tools
behave.

## What was done, in three phases

1. **The core build.** `meson.build`, `meson_options.txt` and `build-aux/gen_header.sh`
   were added, and `make_header` learned to take an output path. Meson builds
   `libepix.a` (installed to `libdir/epix`), installs the 87 public headers to
   `includedir/epix` and the generated `epix.h` to `includedir`, generates the four
   scripts and `epix.1` with `configure_file` (`@var@` substitution), and installs
   `epix-lib.sh`, the notes, the completions and `epix.el`. Its options mirror the
   autotools switches: `epix_el`, `bash_path`, `runtime_compiler`, `ps2eps`, and
   `manual`. The autoconf feature checks, which no source referred to, were dropped.
2. **Samples and docs.** `samples/` is installed as uncompressed sources;
   `doc/epix.info` is installed as committed; the printable manual is built only with
   `-Dmanual=true`. The manual needs no epix run, because its 29 `.eepic` figures are
   committed: `build-aux/build_manual.sh` runs `latex` three times, `makeindex`, `dvips`
   and `ps2pdf` in a scratch directory.
3. **Cutover.** The container build switched to Meson; the first line of each script
   template became `#!@bashpath@`; and the autotools files were removed (`configure`,
   `configure.ac`, the `Makefile.am` and `Makefile.in` files, `config.guess`,
   `config.sub`, `install-sh`, `missing`, `mkinstalldirs`, `depcomp`). `make_header` was
   kept as the source of the umbrella header's list. `README.md` and `CLAUDE.md` were
   rewritten for Meson.

Because Meson builds out of the source tree, `.gitignore` shrank to `/output/` and
`/build/`.

## Decisions

Each recommendation was taken unless noted:

1. Keep the library in `libdir/epix`, where the scripts look for it, not plain `libdir`.
2. Keep `epix.h` in `includedir` and the other headers in `includedir/epix`.
3. Templating the version into `scripts/epix-lib.sh` was recommended and **not done**:
   the version is still written there by hand, beside `VERSION` and `meson.build`.
4. Substitute the shebang (`#!@bashpath@`) instead of hard-coding `/bin/bash`.
5. Run both build systems in parallel until Meson passed the render check, then remove
   autotools. Both happened the same day.

## What to remember

**The source list is not `ls src/*.cc`.** At the time one file in the tree,
`fmt_template.cc`, was not part of the library (it included a header that does not
exist). `meson.build` holds the authoritative lists.

## Verification, at the time

In the container: `meson setup`, `compile` and `install` succeeded; `epix --version`
gave 1.2.22; the generated scripts had no unsubstituted `@token@`; the examples rendered
96 of 97, the same as under autotools (`samples/std_F.xp` needs a second source file).
With `-Dmanual=true` the manual built as a PDF of about 635 KB; without it, no manual
was installed.
