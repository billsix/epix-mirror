# Annotate local variables across the Python code

**Done:** 2026-06-11 (requested by William Emerison Six <billsix@gmail.com>)

## What was asked

Add type annotations to the local variables of `notebooks/*.py` and `python/epix/*.py`:
the scalars and intermediate values an earlier pass had left bare. The notebooks are
lecture material, and "every value has a visible type" is part of what they teach.

This reversed, on purpose, a decision of
`tasks/archive/2026/06/11/notebook-structure-and-types.md`, which annotated signatures
and object-typed locals and left "obvious scalars (`t`, `i`, `x`) bare".

## What was done

- **Notebooks:** 206 annotations in 56 notebooks, inserted by a throwaway script that
  inferred each type from the existing signatures and the shape of the right-hand side,
  and edited the text directly (not through `ast.unparse`, which would have lost the
  jupytext layout). It annotated the first binding of a name only, and only when sure;
  the doubtful ones were left bare instead of guessed.
- **Package:** `python/epix/figure.py` and `render.py` by hand.
- **Not annotated,** because Python has no inline form for them: `for` targets, unpacked
  tuples, augmented assignments.

## Why output could not change

An annotation on a local variable is never evaluated (PEP 526), so
`d: float = 1 - t * t` runs as `d = 1 - t * t`.

## Verification, at the time

All 79 ports passed the byte-identity harness; ruff reported nothing new; the package
imported.
