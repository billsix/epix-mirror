# Study ePiX and write orientation docs

**Done:** 2026-06-09 (requested by William Emerison Six <billsix@gmail.com>)

## What was asked

This checkout mirrors an upstream project that is no longer actively maintained. Study
it enough to describe it accurately, write a `CLAUDE.md` that summarizes it, and convert
the plain-text `README` to `README.md`, corrected to what was true.

## What was done

- The prose docs, the build files, `make_header`, the driver templates, a sample of the
  core headers and `samples/README` were read.
- `CLAUDE.md` was written.
- `README` was moved to `README.md` with `git mv` and rewritten as Markdown. The build's
  list of note files was pointed at the new name.
- `NEWS`, `BUGS`, `THANKS`, `AUTHORS` and `ChangeLog` were left as upstream's plain
  text.

## What the study established

Kept here as the state on 2026-06-09; `CLAUDE.md` holds the current description.

- **Version 1.2.22.** The prose docs (`README`, `NEWS`, `BUGS`) were stamped September
  2007, while `ChangeLog` ran to 2022-05-08 and source headers were dated 2017: the code
  had been maintained sporadically long after the narrative docs froze. Correcting that
  drift was the point of the new docs.
- **The build was GNU autotools** at the time (about 79 `.cc` and 89 `.h` at the
  repository root, some 30,000 lines), producing a static `libepix.a`. It was ported to
  Meson the same day (`tasks/archive/2026/06/09/port-to-meson.md`).
- **Generated files:** `epix.h` (by `make_header`, from a curated list of headers) and
  the four driver scripts `epix`, `elaps`, `flix`, `laps` (from `*.in` templates).
- **The dead links** of the old README (the author's homepage, freshmeat, the Savannah
  CVS browser) are marked as historical in `README.md`.
