# Add an ASan + UBSan(trap) build gate to the image

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Created:** 2026-06-16 (William Emerison Six <billsix@gmail.com>)

**Source:** tasks/review/2026/11/30/repo-review.md §9.2, §9.6 F9

**Part of:** `tasks/apply-cpp-coding-standard.md` (step 2)

## What was asked

Build libepix and the sample corpus under AddressSanitizer and
UndefinedBehaviorSanitizer (trap mode) as a gate of the image build, so a memory error
or undefined behaviour fails a build instead of being noticed by chance, and have it in
place before the ownership migration
(`tasks/fix-leaks-and-move-ownership-to-unique-ptr.md`). The model was the gate of
github.com/billsix/spimulator (`tasks/archive/2026/06/16/ubsan-sweep.md` there, and
`RUN_SANITIZERS` in its `Dockerfile` and `Makefile`).

## What was done

- **`entrypoint/sanitizer_gate.sh`, new.** It builds libepix twice in scratch
  directories with Meson: once with `-fsanitize=undefined -fsanitize-trap=undefined` in
  `cpp_args` and `cpp_link_args`, once with `-Db_sanitize=address`. For each build it
  compiles every `samples/*.xp`, `samples/*.flx`, `doc/*.xp` and
  `build-aux/asan_smoke.cc` against that library with the same flags and runs it
  (`nproc` at a time; a `.flx` runs frames `0 4` and `2 4`). A nonzero exit fails the
  figure and prints the start of its report; exit 132 is named as a trap. Every figure
  runs under both sanitizers, and the script exits nonzero if any failed, if a library
  did not build, or if it found no figures.
- **`Dockerfile`:** `ARG RUN_SANITIZERS=0` and a `RUN` of the script after the Meson
  install. **`Makefile`:** `RUN_SANITIZERS ?= 1`, passed to `make image`;
  `make image RUN_SANITIZERS=0` skips the gate, as does a bare `podman build`.
- **`make sanitize`, new,** runs the same script against the live tree. **`make asan`
  and `entrypoint/asan_check.sh` were removed**; `build-aux/asan_smoke.cc` stays, as one
  of the gate's programs.
- **Docs:** `CLAUDE.md` ("Sanitizer gate" replaces "Sanitizer tooling — kept pending"),
  `README.md`, the libasan comment in `entrypoint/01-install-base.sh`, the header of
  `build-aux/asan_smoke.cc`.

## Decisions

- **The corpus is the figures, not the Python bindings.** Each compiled `.xp` is an
  executable that links libepix and drives a large part of it. Sanitizing the extension
  would need the ASan runtime preloaded into an uninstrumented `python3`, would report
  CPython's own allocations, and a trap there gives no source line. The bindings call
  into the same library, so the C++ side covers the code that matters. A suspected bug
  in the binding's own C++ (trampolines, lifetimes in `python/epix/_epix.cc`) is a
  one-off investigation with `LD_PRELOAD`, not a standing gate.
- **g++, not clang.** The image has no clang compiler (only `clang-tools-extra`), and
  g++ 16 accepts `-fsanitize-trap=undefined`. Trap mode needs no runtime library, so the
  gate adds no package; `libasan` was already installed and is now a permanent
  dependency.
- **UBSan in trap mode is the pass/fail signal.** Diagnostic UBSan under-reports (the
  spimulator sweep found this). To locate a trap, build that one figure with plain
  `-fsanitize=undefined` or run it in gdb.
- **Leak detection is off** (`ASAN_OPTIONS=detect_leaks=0`, in the environment of each
  run). A figure is a short program that exits without freeing libepix's global state,
  so LeakSanitizer would report every figure. Leaks are the subject of
  `tasks/fix-leaks-and-move-ownership-to-unique-ptr.md`, which can turn detection on for
  its own runs.
- **Promote, not keep both:** one gate with two entry points (`make image`,
  `make sanitize`) replaced the dev-only `make asan`. The alternative, keeping
  `make asan` as a faster smoke test, was not worth a second script: the whole gate
  takes 87 s.
- **`samples/histogram.xp` is skipped** (it reads `samples/binom.dat`, which the
  repository does not have). `samples/std_F.xp` is compiled with `samples/std_F.cc`.
  There is no allow-list of failing figures, because none fails.
- **The gate does not use `build/` or the installed library.** It must compile libepix
  with the sanitizer flags, so it builds its own two copies from the sources it is
  given.

## Verification

- `make sanitize`: 108/108 figures clean under UBSan (trap) and 108/108 under ASan, in
  87 s on 16 cores.
- `make image` (gate on by default): the same result inside the build; the image built
  in 4 min 41 s with the package layers cached.
- **The library is instrumented:** all 78 entries of each scratch build's
  `compile_commands.json` carry the sanitizer flag.
- **Negative control:** in a copy of the tree with two added figures, one with a signed
  overflow at run time and one writing past a heap array, the gate reported
  `FAIL ubsan-trap samples/zz_bad_ub.xp` (a trap) and `FAIL asan samples/zz_bad_heap.xp`
  (an ASan abort), 109/110 clean under each, and exited 1.
- Not run: the lean image (`make image MINIMAL_IMAGE=1`). The gate needs g++, Meson and
  libasan, which are in the base install script that both images run.

## What the first run found

Nothing: no figure trapped and ASan reported no memory error. The deep review had found,
by reading, a constructor that takes a pointer from a temporary (`src/Color.cc:57`) and
several signed/unsigned and out-of-range cases (record §4.1). No sample reaches them in
a way these sanitizers detect, so they remain work for
`tasks/fix-upstream-correctness-bugs.md`; each fix there that can be reached from a
figure should add or name the figure that reaches it.
