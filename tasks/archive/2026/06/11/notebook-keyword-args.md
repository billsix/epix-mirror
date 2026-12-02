# Use keyword arguments in the ported notebooks

**Done:** 2026-06-11, in one pass with `tasks/archive/2026/06/11/pythonic-cleanup.md`
(requested 2026-06-10 by William Emerison Six <billsix@gmail.com>)

## What was asked

Make the ported notebooks read as teaching material by passing the non-obvious
parameters by keyword. The bindings already named their arguments, so it was mostly a
notebook edit.

## What was done

Keywords on the arguments that are unclear when bare: `n=` (sample counts), `size=`
(figure size strings), `cull=`, `offset=`/`text=`/`align=` on the label family, `width=`
on pens and borders, `nx=`/`ny=`/`nz=` on grids and meshes, `scale=`, `thickness=`,
`radius=`, and the `coarse=`/`fine=` of level sets. The binding's `n1`/`n2`/`n3` were
renamed `nx`/`ny`/`nz` in the same pass.

## The rule at this stage

Keyword what is unclear; keep the obvious positional. A bare point or color explained
itself; a trailing integer, a flag, an alignment enum, an offset or a size string wanted
a name. Naming every argument was judged noise.

Points were given keywords afterwards, in
`tasks/archive/2026/06/11/expanded-keyword-arguments.md`.

## Verification, at the time

All 79 ports passed the byte-identity harness.
