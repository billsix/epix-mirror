# Pythonic cleanup of the ported Python code

**Done:** 2026-06-11 (requested 2026-06-10 by William Emerison Six <billsix@gmail.com>)

## What was asked

With the port finished, make the Python read as Python (clearer names, better idioms,
one style) without changing any output. During the port the names had been kept equal to
the C++ source's on purpose, which kept the comparison with the oracle easy; afterwards
that fidelity could go. The request was extended to the binding's public names.

## Why renaming cannot change a figure

Byte-identity is a property of the eepic text, which libepix writes. That text holds
coordinates, colours and label strings, and no Python identifier. Renaming `P` to
`Point`, a function, or an `nb::arg` changes what is typed, not which C++ function runs.
So the whole public API was as safe to rename as a local variable, provided the rename
was consistent.

What is not safe is regrouping arithmetic; see "What may not be touched".

## Decisions (William Emerison Six <billsix@gmail.com>, 2026-06-11)

1. **Rename the public API to Pythonic names** (`P` to `Point`, and so on), in
   preference to keeping the ePiX names for side-by-side reading with the `.xp` samples.
2. **Rename the grid and mesh counts `n1`/`n2`/`n3` to `nx`/`ny`/`nz`** at the binding,
   and keyword them.
3. **Turn the carrier classes into `@dataclass`** and drop their `m_` prefixes.
4. **One pass over everything,** verified at the end, in preference to
   notebook-by-notebook steps.

## What was done

- **The API rename, by script,** across `python/epix/_epix.cc`, the package and all 81
  notebooks: types to CapWords; functions to snake_case; colour factories to lower case
  and pen setters to `set_*`; the trigonometric functions to lower case; `Line` to
  `infinite_line`, `J` to `quarter_turn`, `rootC` to `root_complex`.
- **Keyword arguments** for the unclear trailing parameters
  (`tasks/archive/2026/06/11/notebook-keyword-args.md`).
- **Local renames:** screens to `panel` or `screen_*`, `DF` to `data`, `db` to `bins`,
  `N1`/`N2` to `n_lat`/`n_long`/`n_merid`, and many like them. Mathematical names were
  kept (`f`, `g`, `F`, coordinates, Greek letters, `R`, `du`/`dv`/`dt`, `P_n`, `k`).
- **Seven carrier classes** (`MeshQuad`, `Element`, `Chip`, `Spot`, `Fog`, `MeshElt`,
  `StdF`) became dataclasses, with `__post_init__` for derived values.

The names as they are now: `CLAUDE.md`, "Pythonic API".

## What may not be touched

- A float-accumulation loop must not become `sum(...)` or a comprehension
  (`weierstrass`, the Taylor loops of `legend` and `plotting3`, `geomsum`): `sum()` adds
  in a different order.
- No `numpy.linspace` or other resampling.
- No numeric expression, colour computation or constant regrouped or folded
  (`5 * (pi / 4)` is not `5 * pi / 4`).

These are kept in `tasks/reference/porting-samples-to-python.md`.

## Three bugs of the scripted rename, kept as lessons

1. The colour factories were registered in a loop over a table of names, not by
   `m.def("Black", …)`, so a rename aimed at `m.def("name"` missed them.
2. A `m.def(` whose name is on the next line was missed by a one-line pattern.
3. `P(` also occurs inside LaTeX label strings (`$P(|Z|>1.96)$`, the Legendre `$P(z)$`);
   replacing it there changed the eepic. A rename of a bare identifier must leave string
   contents alone.

## Verification, at the time

All 79 ports passed the byte-identity harness after the rename and again after the
judgment edits.
