# Expand keyword arguments to the structural and point arguments

**Done:** 2026-06-11 (requested by William Emerison Six <billsix@gmail.com>)

## What was asked

The first keyword pass (`tasks/archive/2026/06/11/notebook-keyword-args.md`) named only
trailing scalars, flags and enums, and kept points and colors positional. For a teaching
audience the role of each argument is what a reader needs, and the order of two bare
points is not obvious, so the structural arguments were to be named too.

## The convention chosen: "A"

- **(A) Name the arguments whose role or order is not self-evident. Chosen.** Paired and
  ordered points, the vertices of a triangle or quadrilateral, and the scalars and enums
  already named.
- (B) Name essentially every argument that has a binding name. Not chosen: more verbose
  for no more information.

Kept positional under A: the lone anchor point of `label(at, …)`, `dot` and `marker`;
the function in `plot` and `surface`; the domain; colors; and the coordinates of
`viewpoint` and `camera.at`.

## What was done

- **The binding's cryptic argument names were renamed first,** so that the keywords
  teach (the maintainer: "I have no idea what sw and ne mean"): `sw`/`ne` became
  `lower_left`/`upper_right`; `ctr`/`rad` became `center`/`radius`; `perp` became
  `normal`. These are `nb::arg` names in `python/epix/_epix.cc` and parameters of
  `figure()`.
- **The notebooks** then keyword: `lower_left=`/`upper_right=` (with
  `coarse=`/`fine=`/`child=`) on `figure`, `picture`, `Domain`, `grid`, `rect`, `inset`,
  `clip_box`, `Screen`; `tail=`/`head=` on `arrow`, `line`, `Segment`, `dart`;
  `center=`/`radius=`/`normal=` on `circle`, `Sphere`, `ellipse`; `loc=` on
  `legend.draw`; `a=`/`b=`/`c=`/`d=` on `triangle` and `quad`; `loc=`/`normal=` on
  `clip_face` and `clip_slice`; `center=`/`r=`/`start=`/`finish=` on `arc` and
  `arc_arrow`.

A keyword argument does not change the call, so output could not change. The convention
as it stands today is in `CLAUDE.md`, "Pythonic API".

## Verification, at the time

All 79 ports passed the byte-identity harness.
