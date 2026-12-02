# Explainer: how port "byte compatibility" is verified, and how nested containers were used

**Status:** reference / retrospective (not deferred work) — explains the method used
while porting demos in `tasks/archive/2026/06/11/python-bindings-and-notebooks.md`.
Moved from `tasks/` to `tasks/reference/` 2026-10-06 (it states what is true, not work
to do).

**Written:** 2026-06-10 (William Emerison Six <billsix@gmail.com> asked for this
writeup)

______________________________________________________________________

## 1. First, a terminology clarification

The goal isn't *binary* (ABI) compatibility — it's **byte-for-byte identical output**. A
ported notebook "passes" when the figure it builds in Python produces **exactly the same
eepic text** as the original C++ sample. "eepic" is one of ePiX's output backends: the
LaTeX `\picture`-style macros (line segments, color commands, boxed labels) that *are*
the figure, as plain text.

We compare that **text**, not the rendered PNG. Text is deterministic; pixel
rasterization (LaTeX → dvips → ghostscript) has fuzz that would make pixel comparison
brittle. Comparing the eepic text is what makes "identical" a hard, checkable claim.

## 2. The one insight that makes byte-identity *possible*

The Python bindings are **not a reimplementation of ePiX**. They are
[nanobind](https://nanobind.readthedocs.io) bindings that call straight into the **same
compiled `libepix`** the C++ samples link against. So when a notebook calls
`epix.plot(...)`, the eepic that comes out is produced by the *exact same C++ code path*
as the original sample — there is no second implementation that could drift.

Consequence: a port can be byte-identical because **the same code is generating the
bytes on both sides.** The only ways to diverge are therefore *porting bugs*, not
fundamental incompatibilities:

- wrong **call sequence** (ePiX is global-state — order of `pen`/`fill`/draw calls
  matters),
- wrong **arguments**,
- **floating-point expression-structure** differences in the *Python-side* arithmetic
  that feeds the calls — e.g. `5*M_PI_4` must be `5*(math.pi/4)`, not `5*math.pi/4`
  (different last bit), and `a + b + c + d` must keep the C++ associativity. (See the
  "byte-identity" gotcha in `CLAUDE.md`.)

That's why a mismatch is almost always a one-line porting fix, and why the whole effort
is tractable.

**The harness enforces "the same `libepix`".** There are two copies in the container:
the one installed in the image at `/usr/local`, and `build/libepix.a`, which `make lib`
builds from the sources as they are now. `entrypoint/build_py.sh` links the extension
against `build/libepix.a` (with `build/epix.h`) when both exist, else the installed
copy. `build-aux/verify_ports.py` picks the oracle's library by that same rule and
prints it with each result (`cube: PASS (libepix: /epix/build/libepix.a)`). It reports a
port as failed when the extension is older than `python/epix/_epix.cc` or than that
library, because the two sides would then run different code. `make test` depends on
`make build`, so both are fresh when it runs.

## 3. How the original and the Python version are actually run and compared

This is the part that was unclear. It's all in **`build-aux/verify_ports.py`**, run as
`verify_ports.py NAME`. For a static figure `NAME` it does three things:

**(a) Run the Python candidate.** It `exec`s `notebooks/NAME.py` as ordinary Python (a
jupytext percent notebook *is* a valid `.py` — the markdown is comments, the code cells
just run). It grabs the resulting object from the notebook's namespace (`fig` for a
figure, `anim` for an animation) and reads its captured eepic — which the binding
produced via libepix's `print_eepic()` into a temp file.

**(b) Build + run the C++ oracle.** The original `samples/NAME.xp` is a complete C++
`main()`. The harness:

1. compiles it with `g++ -std=c++20 -DEPIX_FMT_EEPIC -I<include> -L<lib dir> -lepix` to
   a temp binary (the library chosen as in §2), then
2. runs that binary and captures its **stdout** — which is the figure's eepic.

The `-DEPIX_FMT_EEPIC` forces the eepic backend even for samples that call
`pst_format()`/`tikz_format()` in-file, so the oracle is uniformly eepic and matches
what the notebook captures.

**(c) Diff.** Strip the few volatile header lines (the "Generated …" / "Automatically …"
timestamp comments) from both, then do an exact string `==`. `PASS` iff identical, else
`FAIL (eepic mismatch)`.

```
 samples/NAME.xp ──g++ -DEPIX_FMT_EEPIC + run──▶ eepic_oracle ┐
                                                              ├─ strip headers, == ?
 notebooks/NAME.py ──exec → fig.eepic (print_eepic)──▶ eepic_py┘
```

**Animations (`.flx`)** are the same idea per frame: compile the `.flx` once, then run
`./bin i count` for each frame `i` (which sets the `tix()` counter to `i/count`, exactly
as the `flix` tool does), and diff each frame's eepic against the Python
`anim.frames[i].eepic`. The Python side mirrors `flix`, which runs a new process per
frame: `animate()` `fork()`s a child per frame, and the child calls `reset_state()`
first, because the fork copies whatever state the parent holds.

**Global state, and one demo per process.** libepix keeps its drawing state (pen,
styles, palette, output format, camera) in process-global singletons. `epix.figure()`
calls `reset_state()` before each picture, so a notebook can draw any number of figures
in one process, each byte-identical to drawing it alone; the proof was running all 80
figure-building notebooks back to back in one process (80/80 identical, and 48 differing
with the reset stubbed out). That check is kept as `tools/one_process_check.py` (`all`,
or `all --no-reset` for the control). The harness still runs each `verify_ports.py NAME`
in its **own fresh Python process** and `os._exit`s at the end, so one failing port
can't affect the next. You verify one name per process; `tools/test.sh` loops over all
of them.

**The whole gate: `make test`.** It runs `make build`, then `tools/test.sh` in one
container: every port (each notebook that has a sample of the same name, less `hello`, a
display demo); `tests/regressions.cc`, one case per bug fixed in libepix;
`tools/check_stub.sh`; `tools/check_headers.sh`, each header compiled alone; `ty check`
over the Python; and `tools/one_process_check.py all`. Every step runs, and the target
fails if any failed. The build itself fails on a compiler warning. `make sanitize` is
the other gate: every figure under UBSan (trap), ASan and LeakSanitizer. A check with
nothing to check fails: no ports, an animation with no frames, an oracle that printed
nothing, no notebooks, a missing or stale extension. `tools/verify_image.sh` remains the
short smoke test of a freshly built image (8 ports, the stub, and the JupyterLab
settings where JupyterLab is installed).

## 4. Why containers at all

None of the toolchain the harness needs lives on the bare host / Claude sandbox:

- `g++` + `libepix` installed at `/usr/local` (to compile and link the oracle),
- the nanobind extension `.so` built against the container's Python,
- (only for the *inline PNG render*, not for verification) the heavy TeX-Live +
  ghostscript + ImageMagick stack.

The project's `Makefile` bakes all of that into a Fedora 45 OCI image (`make image`).
The agent ran that image **nested** (podman-in-podman) inside the Claude sandbox. Two
nested-specific things (from the global `CLAUDE.md`): inner runs carry
`--cgroups=disabled` (auto-applied via `PODMAN_RUN_FLAGS` since 2026-08-29; originally
hand-added because the sandbox's `/sys/fs/cgroup` was read-only), and the inner image
store was, at the time, an **ephemeral tmpfs** (moved to a per-session on-disk directory
2026-09-27; still ephemeral) — the image doesn't survive the session, so it's a
`make image` rebuild (~minutes, the TeX-Live layer) at the start of each session.

## 5. Were the nested containers helpful — or inefficient? (the batching question)

**Helpful: yes, and effectively mandatory.** The entire toolchain is containerized; the
image bakes `epix` installed at `/usr/local`, so the oracle's `g++ … -lepix` compile
"just works" with no host setup. There was no realistic non-container path.

**But the first runs *were* inefficient, and batching fixed it — which is exactly what
the maintainer asked about.** The cost breakdown of a single verify is:

- container **startup** (overlay mount + process init): the dominant cost,
- the **g++ compile** of the oracle (~a second),
- the actual run + diff: sub-second.

The very first verifications spun up a **separate `podman run` per demo** — including
running `butterfly` three times as three separate `podman run`s for a stability check.
That pays the container-startup cost *every single time*, which dwarfs the sub-second
verify.

The fix was **one `podman run` with a shell loop** over the demos:

```sh
# June 2026 form (PYTHONPATH; no shell-exec yet). Since 2026-10-06 a saved script run through
#   make shell-exec SCRIPT=tools/verify_image.sh
# does the same loop -- the venv has `epix` installed editable, so no PYTHONPATH.
podman run --rm --cgroups=disabled -v /epix:/epix:Z -e PYTHONPATH=/epix/python \
  epix -c 'for n in butterfly shadeplot clipping legend …; do
             python3 /epix/build-aux/verify_ports.py $n; done'
```

Each demo still gets a **fresh Python process** (required for libepix state isolation —
`verify_ports.py` `os._exit`s), but they all **share one container**. That collapsed the
overhead from *N container starts* to *1* per batch, and it's how every batch after the
first couple was run. So: the containers were helpful, the initial usage was
inefficient, and the fix was to batch the verifies inside a single container.

**Other efficiency facts worth recording:**

- **Verification doesn't need TeX.** It only needs `g++` + `libepix` (it diffs eepic
  *text*). The TeX/ghostscript/ImageMagick stack is only for the inline PNG render
  (`_repr_png_`). So a verify-only loop is fast; the heavy stack is a one-time
  *image-build* cost, not a per-verify cost.
- **The `.so` rebuild is separate and cheap-ish.** After each `_epix.cc` change the
  agent ran `make py-ext PODMAN_RUN_FLAGS=--cgroups=disabled` (one container, a single
  `g++` of the binding) — independent of the verify loop.
- **The one unavoidable big cost** is `make image` once per session (ephemeral store). A
  persistent image cache, if the sandbox allowed it, would remove the per-session
  TeX-Live rebuild. (Since 2026-09-27 the sandbox reuses the host's images read-only,
  which removes the base-image pull but not this project's own TeX-Live layer.)

**What could still be done better:** after each new binding the agent rebuilt the `.so`
and re-ran the *entire* regression set (all ported-this-session demos), not just the new
one. That's some redundant re-verification on big batches. A tighter loop would verify
the **new** demo first, and run the full regression sweep **once at the end** of a batch
— trading a little early-regression-detection for fewer total runs. The agent leaned
toward the safer "re-verify everything each time" because the runs were cheap once
batched and it caught any cross-binding regression immediately.

## 6. TL;DR

- "Byte compatibility" = the notebook's **eepic text** is identical to the C++ sample's,
  because **both run the same `libepix`** — the bindings aren't a reimplementation, so
  there's no second implementation to drift.
- `verify_ports.py NAME`: `exec` the notebook → eepic; `g++ -DEPIX_FMT_EEPIC` + run the
  `.xp` → oracle eepic; strip timestamp lines; exact string compare. One demo per
  process (failure isolation; `figure()` resets libepix's global state anyway); `.flx`
  compared per frame.
- Nested containers were necessary and helpful (they hold the whole toolchain). The
  inefficiency was one `podman run` *per demo*; the fix was **batching all verifies into
  a single container's shell loop** (fresh Python process each, shared container).
  Verification needs only `g++` + `libepix`, not the TeX render path; the only big
  one-time cost is the per-session image rebuild.
