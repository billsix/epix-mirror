# Apply the naming and scope rules, per language (C++, C, bash)

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Created:** 2026-11-25 (William Emerison Six <billsix@gmail.com>)

**Source:** github.com/billsix/towersofhanoi
`tasks/apply-naming-and-scope-rules-per-language-across-repositories.md` (the fleet task
that wrote this one).

## What was asked

Apply the five naming and scope rules of the shared coding standards (inline a binding
used once; two uses do not automatically earn a name; declare at the point of use; nest
a one-caller helper; shadow deliberately when nesting) to the code in this repository
that the maintainer wrote: survey for leads, apply by discretion, record what was left
alone and why, and pass the gate.

## Scope

Settled 2026-11-30 by the fork policy and the deep review: **in scope** is the code
written here, `python/epix/_epix.cc`, `tests/regressions.cc`, `build-aux/asan_smoke.cc`,
`python/epix/*.py`, `notebooks/*.py`, `build-aux/verify_ports.py`, `tools/*.py`, and the
bash in `build-aux/` and `tools/`. **Out of scope** are `src/` and `include/epix/`
(upstream's; renaming locals there is style alone), `samples/` and `doc/` (upstream's
examples), and `scripts/` (upstream's driver templates). The `entrypoint/*.sh` scripts
were done on 2026-11-26 in the fleet-wide pass (github.com/billsix/runClaudeInContainer
`tasks/archive/2026/11/26/survey-entrypoint-template-scripts-naming-and-scope.md`).

## What was done

Two bindings were inlined, each with a comment that keeps the name's information:

- `build-aux/verify_ports.py`, `run_notebook`: `source`, read once by `compile`.
- `tools/one_process_check.py`: `together`, read once in the comparison on the next
  line.

## What the surveys reported and why the rest stays

- **C++** (`survey_names_and_scope.py --language c++`, 3 files, 160 scopes): 120 of its
  125 lines are the binding's `g_fn = f; ...; g_fn = nb::callable();` pairs, which are a
  global slot set and cleared around a call, not a local. Kept: `double r = ...` between
  the two (a value computed before the slot is cleared); the test inputs of
  `tests/regressions.cc` and `build-aux/asan_smoke.cc`; the one-caller functions
  `tramp_d2`, `add_c`, `color2`, `diagonal_point` and `constant_field`, which are
  callbacks passed by name. **Tried and reverted:** inlining `sig` and `params` in
  `callable_takes_two` does not compile (`nb::len` is ambiguous for the attribute
  accessor the chained call yields); the named `nb::object` is what converts it.
- **bash** (`--language bash`, `entrypoint/` excluded): three leads. `started=$SECONDS`
  in `tools/test.sh` is read after the value it copies has moved on; `srcdir="$1"` in
  `build-aux/build_manual.sh` names a positional parameter; `scripts/epix-lib.sh` is
  upstream's.
- **Python** (`nest_one_caller.py --dry-run`, and a count of locals bound once and read
  once): the tool would nest `run_notebook` and `compile_oracle` of `verify_ports.py`
  into `main`; each is called from two functions inside `main`, so each has two callers
  and stays at module level. The other single-use locals are loop and `with` targets,
  unpacked pairs, a value read after its file is closed (`data` in `render.py`), and
  names that say what a number is (`box_width`, `box_height`, `ported`, `built`).
- **The notebooks** got no change: they are ports that keep the C++ sample's names so a
  reader can line the two up, and the survey tool nests nothing in them.

## Verification

`make format`; `make test` (79/79 ports, 62 regression checks, the stub current, 86
headers, the type check, 81/81 notebooks in one process); `make sanitize` (109/109 under
each sanitizer); `make format` again, unchanged. The survey outputs were under
`tasks/adhoc/apply-naming-and-scope-rules-per-language/data/` and are removed with this
task's archive commit.
