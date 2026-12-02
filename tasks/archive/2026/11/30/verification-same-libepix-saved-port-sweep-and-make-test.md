# Verification: one libepix for oracle and port, a saved sweep of every port, and `make test`

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Source:** tasks/review/2026/11/30/repo-review.md §6.1, §6.2, §5.2, §5.3, §5.4, §5.5,
§5.6, §2.4 F1 F2 F15

**Part of:** `tasks/apply-cpp-coding-standard.md` (step 1)

## What was asked

The byte-for-byte port check was the repository's only test, and it had three holes: the
C++ oracle and the Python port could link different builds of libepix, there was no
saved way to run all 79 ports, and several checks passed when they had checked nothing.
Done = the oracle and the port always link the same library, `make test` runs the full
sweep plus the stub check and the one-process check and fails if any fails, and each
check fails when its input is missing or empty.

## Background (as the task was written)

- **Different libraries (§6.1).** `entrypoint/build_py.sh` linked `build/libepix.a` when
  it existed; `build-aux/verify_ports.py` compiled the oracle with
  `-I/usr/local/include -L/usr/local/lib64/epix`, the copy baked into the image. After
  an edit to `src/` the two differed until `make image`.
- **No runner (§6.2).** No `test` target; `tools/verify_image.sh` ran 8 ports; the list
  of 79 was written nowhere.
- **Checks that could pass on nothing:** `verify_ports.py` passed an animation with zero
  frames and hard-coded `REPO = "/epix"`; `tools/check_stub.sh` compared the stub with
  an extension older than `python/epix/_epix.cc`; three lines of `tools/verify_image.sh`
  about the Jupyter settings had no `|| status=1`, and its `jupyter lab --version`
  failed on the lean image; `entrypoint/examples.sh` and `examples-anim.sh` exited 0 if
  one figure rendered; `tools/one_process_check.py` printed 0/0 and exited 0 on an empty
  glob.

## What was done

- **`build-aux/verify_ports.py`, rewritten.** It picks the oracle's library by the rule
  `entrypoint/build_py.sh` uses (`build/libepix.a` with `build/epix.h`, else the
  installed copy) and prints it in the result line. It fails a port when the extension
  is missing, or older than `python/epix/_epix.cc` or than that library; when an
  animation has no frames; when the oracle prints nothing; and when the name has no
  sample. It finds the repository from its own path, every binding is annotated, and it
  is mode 755. A compile error's message is now part of the FAIL line.
- **`tools/test.sh`, new: the saved runner.** The port list is derived from the tree:
  each notebook with a `samples/NAME.xp` or `.flx`, less `hello` (a display demo). It
  runs one `verify_ports.py` process per port, `nproc` at a time, then
  `tools/check_stub.sh`, then `tools/one_process_check.py all`. Every step runs; the
  exit is nonzero if any failed or if the list is empty.
- **`make test`, new.** It depends on `build` (so `build/libepix.a` and the extension
  come from the sources as they are) and runs `tools/test.sh` through `shell.sh`. It
  does not depend on `image`.
- **`tools/check_stub.sh`:** exits 2 when the extension is missing or older than
  `_epix.cc`.
- **`tools/one_process_check.py`:** an empty notebook list exits 1; the fresh-process
  runs are done in parallel before the one-process run.
- **`tools/verify_image.sh`** stays, as the short smoke test of a new image. Its
  JupyterLab steps now fail when the setting is absent, and are skipped, with a line
  saying so, on an image without JupyterLab.
- **`entrypoint/examples.sh` and `examples-anim.sh`:** each removes a figure's old
  output before rendering it (a file left by an earlier run used to count as success).
  `examples.sh` fails on any failure outside its `EXPECTED_FAILURES` list, which holds
  `samples/std_F.xp` (it needs `samples/std_F.cc` compiled with it); `examples-anim.sh`
  fails on any failure. Measured before the change: 96 of 97 stills rendered, 11 of 11
  animations.
- **`python/epix/figure.py`: `Animation.gif` is lazy.** `animate()` used to rasterize
  every frame and assemble the gif on return, so each animation notebook ran LaTeX and
  ghostscript per frame inside the port check. The gif is now assembled on first display
  or `save()`, as `Figure.png` already was. The constructor is
  `Animation(frames, delay=8, gif=None)` (it was `Animation(gif, frames)`; only
  `animate()` calls it).
- **`python/pyproject.toml`:** ruff lints `build-aux/*.py` as Python 3.14, as it does
  `tools/*.py`.
- **Docs:** `tasks/reference/verification-and-container-method.md` (the same-library
  rule, `make test`), `CLAUDE.md`, `README.md`.

## Decisions

- **The oracle follows the extension's rule; it does not always use `build/`.** A fresh
  image has no `build/`, and there the installed copy is what the extension links, so
  the check still compares like with like. The alternative, always building `build/`
  first inside the harness, would make one port check cost a library build.
- **Stale is decided by modification time**, the test `build_py.sh` uses to decide
  whether to relink. It cannot tell what a given `.so` was linked against: an extension
  built from `build/libepix.a`, followed by deleting `build/`, would pass against the
  installed copy. `make test` cannot reach that state, because it runs `make build`
  first.
- **`verify_image.sh` was kept** as the smoke test instead of being folded into
  `make test`: it also checks the image's environment and JupyterLab settings, which the
  gate does not need.
- **The render scripts use an expected-failure list** instead of failing on any failure,
  because `std_F.xp` cannot render through `epix` (one source file per figure).
- **Parallel runs.** A port's cost is compiling its oracle (about 10 s), so the sweep
  runs one process per port, 16 at a time on this machine. Each port still has its own
  process.

## Verification

- `make test`: 79/79 ports identical, the stub current, 80/80 notebooks identical in one
  process. Timings on a 16-core machine: 21 min 21 s as first written (sequential, eager
  gifs); 9 min 57 s with the ports and the fresh runs in parallel; 5 min 29 s with the
  lazy gif.
- `tasks/adhoc/verification-same-libepix-saved-port-sweep-and-make-test/prove.sh`
  (removed with this task's archive commit; see that commit's parent for the file)
  edited `src/eepic.cc` so every figure's last line changed, and showed, in order: the
  old harness fails `koch` (edited port, installed oracle); the new harness passes it
  and names `build/libepix.a`; `make test` passes 79/79 under the edit; a touched
  `_epix.cc` makes both `verify_ports.py` and `check_stub.sh` fail as stale; an altered
  `notebooks/koch.py` makes `make test` fail with 78/79 and names the port; and the
  restored tree passes.
- `make format` is green.
- **Not exercised by a run:** the zero-frame, empty-oracle, no-ports and no-notebooks
  failures, which need a tree without its samples or notebooks. They were checked by
  reading.

## Found along the way

- **`make shell-exec` rebuilds the image from the working tree** (it depends on `image`,
  and the `Dockerfile` copies the tree and installs from it). The first run of the proof
  used it and so copied the deliberately edited library into the image's installed copy.
  The proof now passes `-o image`, and the image was rebuilt from the clean tree.
  Removing that dependency is
  `tasks/container-jupyter-on-localhost-and-shell-exec-without-rebuild.md`.
