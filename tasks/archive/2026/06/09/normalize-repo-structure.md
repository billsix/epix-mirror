# Reorganize the flat repository into a conventional source layout

**Done:** 2026-06-09 (requested by William Emerison Six <billsix@gmail.com>)

## What was asked

ePiX was a flat repository: 78 library `.cc` files, 87 public headers and the script and
man-page templates all sat at the root beside the docs. Move them into a conventional
layout and update the Meson build to match, with no change in behaviour and no change to
what is installed.

## What was done

- **Layout:** `src/` (78 `.cc`), `include/epix/` (87 headers), `scripts/` (the four
  driver templates, `epix.el.in`, `epix-lib.sh`, `bash_completions`), `man/`
  (`epix.1.in` and three stubs), `build-aux/` (`gen_header.sh`, `build_manual.sh`,
  `make_header`). Every move was a `git mv`, so history follows the files.
- **Deleted:** `fmt_template.cc`, `fmt_template.h` and `debug.h` (dead: the template
  included a header that does not exist, and nothing included `debug.h`), and `files`
  and `INSTALL` (obsolete autotools material). `TODO` was kept.
- **Build:** the one root `meson.build` prefixes its source and header lists with `src/`
  and `include/epix/`, adds `include_directories('include/epix')` to the library, and
  points `configure_file` and `install_data` at `scripts/` and `man/`. `gen_header.sh`
  changes into `include/epix` and runs `build-aux/make_header`, whose header list stays
  bare names.
- `README.md` and `CLAUDE.md` were updated.

## Why it was low-risk

- Every project include is quote-style (`#include "triples.h"`), so moving the headers
  needed one `include_directories()` and no source edit.
- The driver scripts bake install paths (`@includedir@`, `@pkglibdir@`), not source-tree
  paths, and the install layout did not change.

## Decisions

Each recommendation was taken:

1. Delete the dead files instead of relocating them.
2. Remove `files` and `INSTALL`; keep `TODO`.
3. Public headers in `include/epix/`, mirroring where they are installed, not a flat
   `include/`.
4. `scripts/` as the directory name, not `tools/`.
5. `make_header` in `build-aux/` with the other build helpers.
6. One root `meson.build` with prefixed paths, not a `meson.build` per subdirectory.

Out of scope and not done: any C++ source change, and splitting the headers into public
and detail tiers.

## Verification, at the time

A local `meson setup`, `compile` and `install` to a staging directory compiled cleanly,
regenerated `epix.h` (3,946 lines) and gave the same install layout as before the move:
the four scripts with their shebang, `lib64/epix/libepix.a`, 87 headers, `epix-lib.sh`,
70 samples, `epix.info`, 9 note files (`INSTALL` gone), 4 man pages, and no
unsubstituted `@token@`. In the container the image rebuilt from the new tree and the
examples rendered 96 of 97, as before.
