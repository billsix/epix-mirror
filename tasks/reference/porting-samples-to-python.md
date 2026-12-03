# Porting a C++ sample to a Python notebook: the rules that keep output byte-identical

**Reference document.** What a port must do so that `build-aux/verify_ports.py` finds
its output identical to the C++ sample's. Harvested 2026-11-30 (William Emerison Six
<billsix@gmail.com>) from the archived tasks that learned each rule the hard way; the
method of verification itself is `tasks/reference/verification-and-container-method.md`.

## Floating point: do the arithmetic the C++ does, in the same order

- **Do not replace a running sum with `sum()` or a loop of additions with `linspace`.**
  The C++ adds `dt` repeatedly; `i * dt` or `sum(...)` rounds differently in the last
  bit, and the printed coordinate changes. Keep the accumulation as the sample writes
  it. (`tasks/archive/2026/06/11/pythonic-cleanup.md`)
- **Write `math.pow(x, 2)`, not `x**2`**, where the C++ calls `pow`. Python's `**` on
  floats can take a different path from the C library's `pow` and differ in the last
  bit. (`tasks/archive/2026/06/11/python-bindings-and-notebooks.md`)

## Trigonometry follows ePiX's angle mode

- **`epix.sin`, `epix.cos` and the rest honour the current angle units** (degrees,
  radians, revolutions); `math.sin` does not. A sample that calls `Sin` after
  `degrees()` must be ported with `epix.sin`.
  (`tasks/archive/2026/06/11/python-bindings-and-notebooks.md`)

## Bindings

- **A bound function's defaults match the C++ declaration's.** A port that omits an
  argument must get what the C++ would have used.
- **Register a class before using it as a default argument** in another binding, or the
  module fails to import.

## Renames across the notebooks

- **A mechanical rename must skip string literals and comments**: a label that happens
  to contain the old name is figure content, and changing it changes the output.
  (`tasks/archive/2026/06/11/pythonic-cleanup.md`)

## State between figures

- A figure built with the `epix.figure(...)` context manager starts from a clean state:
  the front-end calls `epix.reset_state()`. A notebook that drives
  `picture`/`begin`/`end` by hand calls it itself.
