# Task: Evaluate grouping the notebooks + source figures into a folder structure

**Status:** the proposal is written (2026-11-30, "Proposal" below); nothing has moved;
waits on the maintainer's answers to open questions 1 and 2

**Priority:** 5

**Difficulty:** 3

**Requested:** 2026-06-10 (William Emerison Six <billsix@gmail.com>); refreshed
2026-11-30

**Source:** tasks/review/2026/11/30/repo-review.md §9.3, §9.4 F17

**Owner:** the maintainer (via the agent)

## BLUF

Propose a folder grouping for the 81 notebooks and the 86 sample files, and apply it
once the maintainer agrees. Done = a written proposal, and after the go-ahead the files
moved with every path that names them updated and the port sweep passing.

## Context

- The priority rose on 2026-11-30: `tasks/notebooks-explained-examples.md` will write
  explanations into every notebook, and the grouping sets the order they are read in, so
  this should be decided first.
- The sweep's runner and port list
  (`tasks/archive/2026/11/30/verification-same-libepix-saved-port-sweep-and-make-test.md`)
  derive names from the tree; a move must keep notebook and sample names paired.
- The set is stable: 79 ports, plus `build` and `hello`; `histogram` has no port.

## Goal

Once porting is done, evaluate whether the Python notebooks (`notebooks/*.py`) and the
original figure sources (`samples/*.xp` / `*.flx`) should be **grouped into a folder
structure by topic/concept** — instead of the current flat ~80-file directories — to
make the collection easier to understand and navigate. Produce a proposed grouping; on
confirmation, apply it.

## Why deferred

Reorganizing mid-port would churn the paths the active loop depends on
(`verify_ports.py`, `make notebooks`) for no immediate benefit. The set is stable now
(79 of 81 ported), so it can be done as a single deliberate pass.

## Key tension to settle FIRST: `samples/` is an upstream mirror

`samples/*.xp` / `*.flx` are upstream-authored; `CLAUDE.md` calls this a "faithful
mirror," and `samples/README` annotates every sample as the canonical learning index.
Physically reshuffling `samples/` diverges from upstream. Three options to weigh with
the maintainer before anything moves:

- **(a) Group only `notebooks/`** (our own artifacts); leave `samples/` flat — least
  disruptive, but the two dirs stop being parallel.
- **(b) Group both in parallel subfolders** — most legible, but reorganizes upstream
  files (mirror divergence; future-sync friction).
- **(c) Keep both flat, add a categorized INDEX** (a doc/README that groups them
  logically without moving files) — zero churn, no real folders, but no on-disk
  structure.

Recommend deciding (a)/(b)/(c) up front; given the mirror constraint, (a) or (c) are the
safer defaults.

## Candidate categories (to propose, not prescribe)

From the demo set, e.g.: intro/basics (hello, plotting), calculus (parabola, calculus,
riemann, uppersum, shadeplot, extract), 2-D geometry (objects, conic, pascal, medians,
symmetries), 3-D surfaces (sphere, torus, saddle, surface_shade, butterfly,
S2_harmonics, clipping, minkowski), vector fields / ODEs (vfield, lorenz, slopefield,
dipole, oscillator, pendulum), color (densityplot, color_sep), projective (conic),
layout / multi-panel (layout, layout2, wheel), animations (cube, steiner, steiner2,
house, riemann, pendulum), data (dataplot, histogram). Cross-reference
`samples/README`'s existing per-sample annotations.

## Mechanical consequences if files actually move (must handle)

- `build-aux/verify_ports.py` hardcodes `NB=notebooks`, `SAMPLES=samples` and
  `NAME.py`/`NAME.xp` — would need to walk subdirs / map name→path, and keep the
  notebook↔sample basename pairing working.
- `entrypoint/percentToIpynb.sh` (`make notebooks`), `Makefile`/`jupyter`, `meson.build`
  sample install lists, and `samples/README` cross-references.

## Process

1. **Analyze** the full set; propose a grouping **and** which of (a)/(b)/(c).
2. **Present** to the maintainer; **stop** for confirmation.
3. **On go-ahead:** move/restructure, fix every path consumer (`verify_ports.py` first),
   re-run the full harness, `make format`.

## Relationship to other tasks

- It was deferred behind the bindings task, now archived at
  `tasks/archive/2026/06/11/python-bindings-and-notebooks.md`.
- There was a prior **`normalize-repo-structure.md`** (referenced in the bindings task —
  it set up the `include/epix/` layout; likely archived). Check it for precedent/intent
  before proposing demo-dir changes.
- Coordinate with `pythonic-cleanup.md` / `notebook-keyword-args.md` — all three touch
  `notebooks/`; sequence them so the churn doesn't overlap.

## Proposal (2026-11-30, written in the batch William Emerison Six <billsix@gmail.com> authorized that day)

### Which of the three options

**Recommended: (c), keep both directories flat and add an index**, as
`notebooks/README.md`: the groups below, in reading order, each notebook with one line
saying what it shows.

- What the explanations task needs from this one is an **order to read the notebooks
  in**, and an index gives that.
- Six tools pair a notebook with its sample by a flat path and a shared base name:
  `build-aux/verify_ports.py`, `tools/test.sh`, `tools/one_process_check.py`,
  `entrypoint/percentToIpynb.sh`, the `ty check notebooks` step, and `ruff`'s per-file
  rules for `notebooks/*.py`. Folders (option (a)) mean changing all six for a gain that
  is only visible in a file browser.
- Option (b) also moves `samples/`, which is the oracle, upstream's own index
  (`samples/README`), and what `meson.build` installs. Under the fork policy that is
  drift without a defect to justify it.

### The groups, in reading order

Twelve groups, 82 notebooks. Each notebook was placed by upstream's one-line description
in `samples/README` and by its name, not by reading its code; expect a few to move once
they are read for the explanations.

01. **First figures (7):** `hello`, `build`, `parabola`, `plotting`, `semicirc`,
    `golden_rect`, `objects`.
02. **Plotting functions (11):** `plotting3`, `polar`, `lissajous`, `trig`, `cropplot`,
    `pole`, `calculus`, `shadeplot`, `uppersum`, `legend`, `log_grid_and_splines`.
03. **Loops and recursion (6):** `newton`, `geomsum`, `denom`, `demoivre`,
    `weierstrass`, `koch`.
04. **Plane geometry and affine maps (7):** `medians`, `pascal`, `conic`, `symmetries`,
    `inverse`, `contour`, `std_F`.
05. **Page layout and insets (7):** `layout`, `layout2`, `coord_tricks`, `extract`,
    `wheel`, `oscillator`, `twisted_cubic`.
06. **Vector fields and differential equations (5):** `slopefield`, `dipole`, `vfield`,
    `lorenz`, `pendulum`.
07. **Data and color (5):** `dataplot`, `R_demo`, `densityplot`, `color_sep`, `house`.
08. **Curves and wireframes in space (9):** `sphere`, `torus`, `tori`, `sqrt`, `sqrt2`,
    `riemann`, `plotting2`, `saddle`, `minkowski`.
09. **Shaded surfaces (11):** `bowl`, `artifacts`, `surface_shade`, `S2_harmonics`,
    `spherical`, `butterfly`, `decorate`, `cubic_cutaway`, `lighting`, `helicoid`,
    `log`.
10. **Clipping and hidden parts (7):** `clipping`, `hyperboloid`, `planes`, `levelset`,
    `levelset2`, `levelset3`, `polyhedra`.
11. **Animations in space (5):** `cube`, `mirrorball`, `steiner`, `steiner2`,
    `stereo_proj`. (The other six animations, `trig`, `pendulum`, `house`, `riemann`,
    `lighting` and `helicoid`, sit with their subject.)
12. **Format tests (2):** `label_debug`, `line_debug`.

### If folders are chosen after all

The same twelve groups become directory names under `notebooks/`, and the six tools
above change to walk subdirectories, still pairing by base name (every name is unique
today). `samples/` stays flat.

## Open questions

1. **Index or folders?** (a) group `notebooks/` into the twelve folders and change the
   six tools; (b) group `notebooks/` and `samples/` both; or (c) keep both flat and add
   `notebooks/README.md` as the index. Recommended: (c).
2. **Are the twelve groups and their order right as a starting point?** Recommended:
   yes, with notebooks moved between groups as the explanations task reads them.
