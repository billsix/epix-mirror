# Heavy notebooks showed "Pending" instead of a figure

**Done:** 2026-06-11 (requested by William Emerison Six <billsix@gmail.com>)

## What was asked

Some notebooks displayed the text `<epix.figure._Pending object at 0x…>` where an image
belonged.

## The cause

`figure()` renders when its block ends, so the figure was not late: it had failed. A few
figures are very heavy (the eepic of `surface_shade` is about 129,000 lines), and
rasterizing them overflowed TeX's fixed `main_memory` pool ("TeX capacity exceeded").
`render()` returned a figure with the right eepic and an empty PNG, and Jupyter fell
back to printing the placeholder object.

The C++ samples do not meet this: the heavy ones call `pst_format()` and go through
PostScript. The notebooks force eepic, for byte-identity with the oracle, and so hand
LaTeX the whole pile of `picture` macros.

A survey on the image of the day found five: `bowl`, `levelset3`, `spherical`,
`surface_shade`, and 2 of the 9 frames of `stereo_proj`. Three others that had been
guessed heavy rendered fine.

## What was done

`python/epix/render.py` passes `extra_mem_top`, `extra_mem_bot` and two related settings
to the `elaps` subprocess through its environment (`_TEX_MEM_ENV`). They extend TeX's
memory at run time, and kpathsea reads them from the environment, so no configuration
file changes and no format is rebuilt. Because it is in the package, it works wherever
the package runs.

## Decision

- **The environment, chosen.**
- Editing `texmf.cnf` in the `Dockerfile` and rebuilding the formats was implemented
  first and **removed**: the maintainer did not want a distribution's configuration file
  modified, and the image alone would have carried the fix.

Still in force: `CLAUDE.md`, "Decisions still in force".

## Verification, at the time

All five rendered with only the `render.py` change. Byte-identity was untouched, since
capturing the eepic does not go through the render subprocess.

## Later

A figure that cannot be rasterized now keeps the reason in `Figure.error` and warns
(`tasks/archive/2026/11/30/python-surface-render-errors-and-installable-package.md`).
