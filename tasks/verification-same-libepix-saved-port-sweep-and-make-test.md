# Verification: one libepix for oracle and port, a saved sweep of every port, and `make test`

**Status:** proposed — needs go-ahead
**Priority:** 2
**Difficulty:** 4
**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)
**Source:** tasks/review/2026/11/30/repo-review.md §6.1, §6.2, §5.2, §5.3, §5.4, §5.5, §5.6, §2.4 F1 F2 F15

## BLUF

The byte-for-byte port check is the repository's only test, and it has three holes: the C++ oracle and
the Python port can link different builds of libepix, there is no saved way to run all 79 ports, and
several checks pass when they have checked nothing. Done = the oracle and the port always link the same
library, `make test` runs the full sweep plus the stub check and the one-process check and fails if any
fails, and each check below fails when its input is missing or empty.

## Context

- Read first: `tasks/reference/verification-and-container-method.md`, `build-aux/verify_ports.py`,
  `entrypoint/build_py.sh`, `tools/verify_image.sh`, `tools/check_stub.sh`, `tools/one_process_check.py`.
- **Different libraries (§6.1).** `entrypoint/build_py.sh:28-31` links `build/libepix.a` when it exists;
  `build-aux/verify_ports.py:60, 66` compiles the oracle with `-I/usr/local/include
  -L/usr/local/lib64/epix`, the copy baked into the image. After an edit to `src/` the two differ until
  `make image`. The reference doc (lines 25-32) says "the same compiled `libepix`". Every C++ task that
  follows this one relies on the check, so this comes first.
- **No runner (§6.2).** No `.github/`, no `tests/`, no `test` target in `Makefile` or `meson.build`.
  `tools/verify_image.sh:20` runs 8 ports. The names of the 79 ports are not written down anywhere: they
  are the notebooks that have a sample (`git ls-files notebooks samples`), less `build` and `hello`.
- **Checks that can pass on nothing:** `verify_ports.py:102` loops `range(count)` and passes with zero
  frames; `:25` hard-codes `REPO = "/epix"`; `tools/check_stub.sh:20-25` compares the stub with whatever
  `.so` exists, even one older than `python/epix/_epix.cc`; `tools/verify_image.sh:28-30` has three lines
  about the Jupyter settings without `|| status=1`, and line 17 fails on the lean image;
  `entrypoint/examples.sh:89` and `examples-anim.sh:68` exit 0 if one figure rendered;
  `tools/one_process_check.py` prints 0/0 and exits 0 on an empty glob.
- `tools/verify_image.sh` and `tools/one_process_check.py` are called by nothing (§5.5).
- `build-aux/verify_ports.py` has 12 unannotated bindings and a stale docstring (lines 8, 12), and is mode
  100644 with a shebang.
- Gate-script shape: the shell-and-gate-scripts reference doc of github.com/billsix/runClaudeInContainer
  (`tasks/reference/shell-and-gate-scripts.md`).

## Plan

1. Make `verify_ports.py` choose the library by the same rule as `build_py.sh` (prefer `build/`, else the
   installed copy), print which one it used, and find the repository from its own path.
2. Make zero frames, an empty port list and a stale `.so` failures.
3. A saved runner for the whole sweep (one process per port, as the reference doc requires), with the port
   list derived from the tree.
4. `make test`: the sweep, `tools/check_stub.sh`, `tools/one_process_check.py`; every step runs and the
   target fails if any failed. Decide whether `verify_image.sh` stays as the smoke test and fix its
   Jupyter lines and its lean-image behaviour.
5. Annotate `verify_ports.py`, fix its docstring and mode, and update the reference doc, `CLAUDE.md` and
   `README.md` (the target list).
6. Prove it: edit a line of `src/` so one sample's output changes, and show `make test` reports that port
   against an oracle built from the same edited library.

## Open questions

None.
