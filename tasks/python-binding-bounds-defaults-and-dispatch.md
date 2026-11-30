# Python binding: bound-check `fractal`, and fix wrong defaults, an argument name and form dispatch

**Status:** decided, ready to implement — needs go-ahead to start
**Priority:** 3
**Difficulty:** 4
**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)
**Source:** tasks/review/2026/11/30/repo-review.md §4.4.1, §4.4.3, §4.4.4, §4.4.5, §4.4.6, §4.4.7 F3 F12

## BLUF

`python/epix/_epix.cc` lets Python read past a list, and five bound functions disagree with the C++ they
wrap. Done = `epix.fractal` raises `ValueError` on a short seed, each function below matches its C++
declaration, the stub matches, `tools/check_stub.sh` passes and the port sweep is unchanged.

## Context

- Read first: the binding reference doc of github.com/billsix/runClaudeInContainer
  (`tasks/reference/cpp-python-bindings.md`: arity dispatch, overload order, trampolines), and
  `CLAUDE.md`'s section on the bindings.
- **`fractal` (§4.4.1).** `python/epix/_epix.cc:422-427` passes `pre_seed.data()`; `src/curves.cc:504-509`
  reads `pre_seed[0]`, `pre_seed[1]` and `pre_seed[i + 2]` for `i < pre_seed[1]`.
  `epix.fractal(p, q, 1, [])` reads past the heap block. Check `size() >= 2` and
  `size() >= 2 + pre_seed[1]`.
- **Defaults (§4.4.3).** `_epix.cc:296-301`: `h_axis`/`v_axis` default `n = 10`;
  `include/epix/axis.h:201-204` defaults to `xsize()`/`ysize()`; `align` is not exposed. The stub
  (`_epix.pyi:249-251`) repeats it. Changing the default changes output for a caller that relied on 10:
  check the notebooks that call them without `n`.
- **Argument name (§4.4.4).** `_epix.cc:939`: `DataFile.column` names its argument `"color"`.
- **Trial-call dispatch (§4.4.5).** `_epix.cc:306-314`: `plot(f, t_min, t_max, n)` picks its form by
  calling `f(t_min)`. It also invents `n = 200` (also `envelope`, `plot_deriv`, `plot_integral`,
  `polarplot`) where `include/epix/plots.h:49-56` has no default.
- **Missing forms (§4.4.6).** `_epix.cc:779-786`: the four-argument `ode_plot` is two-variable only;
  `surface(f, domain, cull)` at `:675-682` never takes the three-variable form.
- **Callback slot (§4.4.7, a LEAD).** Each `g_fn = f; …; g_fn = nb::callable()` pair skips the reset if
  the callback raises. Reproduce first: raise inside a callback, then call another plotting function.
- `Camera.at` has unnamed arguments and `set_cyan` is unbound (§4.4.10); both are one line each and can
  ride along.

## Plan

1. `fractal`: validate and raise; add a doctest or a case in the test target.
2. Fix the defaults, the argument name and the stub; decide `n` for the plot family (match C++: required).
3. Replace the trial call with dispatch on the callable's arity, as the reference doc describes; add the
   missing three-variable forms.
4. An RAII guard for the callback slot, if the LEAD reproduces.
5. `tools/check_stub.sh`, then the port sweep.

## Options considered and what was decided

Decided by William Emerison Six <billsix@gmail.com>, 2026-11-30; each item lists every option that was on the table.

1. **`h_axis()` / `v_axis()` called with no count:**
   - (a) The Python default matches the C++ default, the picture's width or height in units. **Chosen**:
     the binding should mean what the C++ means. It changes what a bare call draws; check the notebooks
     that call them without `n`.
   - (b) Keep the binding's own default of 10. Rejected.
