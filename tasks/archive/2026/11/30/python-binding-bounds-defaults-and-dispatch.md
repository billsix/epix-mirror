# Python binding: bounds, defaults that differ from C++, and dispatch

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Source:** tasks/review/2026/11/30/repo-review.md §4.4.1, §4.4.3, §4.4.4, §4.4.5,
§4.4.6, §4.4.7 F3 F12

## What was asked

`python/epix/_epix.cc` let Python read past a list, and five bound functions disagreed
with the C++ they wrap. Done = `epix.fractal` raises `ValueError` on a short seed, each
function matches its C++ declaration, the stub matches, `tools/check_stub.sh` passes and
the port sweep is unchanged.

## What was done

- **`fractal`** raises `ValueError` unless the seed list holds its two header entries
  and the number of steps the second one promises. Before, `epix.fractal(p, q, 1, [])`
  read past the list's storage.
- **`h_axis` / `v_axis`** take `align` (default `c`), and called without a count use the
  bounding box's width or height in units, as C++ does (the maintainer's choice,
  2026-11-30, over keeping the binding's own default of 10). No notebook called either
  without a count, so no output changed.
- **The plot family has no default `n`:** `plot(f, t_min, t_max, n)`, `envelope`,
  `plot_deriv`, `plot_integral` and `polarplot` invented `n = 200`; C++ has no default.
  Two calls in `notebooks/build.py` (a demo, not a port) and one in a docstring now pass
  200\.
- **`DataFile.column`**'s argument is `n`; it was named `color`.
- **Three-variable forms:** `ode_plot(F, start, t_max, n)` and
  `surface(f, domain, cull)` choose the two- or three-variable C++ function by the
  callable's parameter count, as their siblings do.
- **Rode along:** `Camera.at(x, y, z)` names its arguments; `set_cyan` is bound.
- `build-aux/asan_smoke.cc` calls the three newly reachable C++ functions; the stub
  `python/epix/_epix.pyi` is regenerated.

## Left as it is, with the reason

- **The trial call in `plot(f, t_min, t_max, n)`.** The review listed it with the arity
  probes that the binding reference doc forbids. It is a different question: the two
  forms take the same arguments and differ in what `f` returns (`Point` or `float`), and
  Python has no way to know that without calling. The call is `f(t_min)`, the first
  point either form evaluates, so an `f` that raises there raises the same exception the
  plot would.
- **The callback slots (§4.4.7, a lead).** A callback that raises leaves its callable in
  the slot, since the line that empties the slot is skipped. Reproduced:
  `plot(lambda t: 1 / 0, …)` raises `ZeroDivisionError`, and the next `plot` works,
  because every binding sets its slot before use. The stale reference is dropped at that
  next use. No guard was added.

## Verification

- A script exercised each change from Python: the three short seeds raise `ValueError`
  and a full one draws; `h_axis()` and `v_axis()` on a 4 by 2 box draw 5 and 3 tick
  marks; `plot` without `n` is a `TypeError`; the signatures of `DataFile.column` and
  `Camera.at` show the new names.
- In order: `make format`; `make test` (79/79 ports, 62 regression checks, the stub
  current, 86 headers, the type check, 80/80 notebooks in one process); `make sanitize`
  (109/109 under each sanitizer, the smoke program with its three new calls among them);
  `make format` again, unchanged; `make type-check`.
