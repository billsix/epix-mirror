# Gates: enforce warning-free C++, and add a type-check gate for the Python

**Status:** proposed — needs go-ahead
**Priority:** 6
**Difficulty:** 3
**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)
**Source:** tasks/review/2026/11/30/repo-review.md §2.3, §6.3, §4.4.11 F19

## BLUF

`CLAUDE.md` says the C++ is warning-free and should stay so, and nothing enforces it; the Python has no
type-check gate at all. Done = a C++ warning fails the build in the container, a type error in
`python/` or `notebooks/` fails a `make` target, and both run in `make test`.

## Context

- **§2.3:** `meson.build:5` sets `warning_level=3` with no `werror`; `entrypoint/build_py.sh:45` compiles
  `python/epix/_epix.cc` with no `-W` flags at all.
- **§6.3:** no `ty` or pyright in `Makefile` or `entrypoint/format.sh`. The stub `python/epix/_epix.pyi` has
  34 bare `Callable`; `check_local_annotations.py` lists 1 site in `python/` and 19 in `notebooks/`.
- `werror` in `meson.build` would also apply to a user building from source with a newer compiler;
  setting it only in the container build (`-Dwerror=true` from `entrypoint/build.sh`) avoids that.
- Do this after the C++ tasks that add code, or it will fail on their first warning; before them it
  protects them. Either order works if the tree is clean when it is turned on.

## Plan

1. Build with `-Dwerror=true` in the container; fix what appears; give `_epix.cc` the same warning flags.
2. Add pyright (pinned in `constraints.txt`) and a `make type-check` over `python/` and `notebooks/`; fix or
   narrowly suppress what it reports, with the reason at the site.
3. Wire both into `make test`.

## Open questions

None.
