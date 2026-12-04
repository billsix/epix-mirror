# ---
# jupyter:
#   jupytext:
#     text_representation:
#       extension: .py
#       format_name: percent
#       format_version: '1.3'
#   kernelspec:
#     display_name: Python 3 (ipykernel)
#     language: python
#     name: python3
# ---

# %% [markdown]
# # Log axes, log grids and splines
#
# A demonstration, not a port of a C++ sample: the bindings below have no
# sample that uses them.
#
# - `epix.log_grid(nx, ny)` fills the bounding box with a grid whose lines are
#   spaced logarithmically, `nx` decades across and `ny` up.
#   `epix.log1_grid` is logarithmic across only, `epix.log2_grid` up only.
# - `epix.h_log_axis` and `epix.v_log_axis` draw an axis with a tick at each
#   grid line.
# - `epix.spline` draws a quadratic curve from three control points, a cubic
#   from four, or the natural spline through a list of points.

# %%
from __future__ import annotations

import epix
from epix import Point

# %%
with epix.figure(
    lower_left=Point(x=0, y=0),
    upper_right=Point(x=3, y=2),
    size="4.5x3in",
) as fig:
    epix.pen(epix.black(0.3), 0.15)
    epix.log_grid(nx=3, ny=2)

    epix.pen(epix.black(), 0.8)
    epix.h_log_axis(tail=Point(x=0, y=0), head=Point(x=3, y=0), segs=3)
    epix.v_log_axis(tail=Point(x=0, y=0), head=Point(x=0, y=2), segs=2)

    # three control points: a quadratic through the first and last
    epix.pen(epix.blue(), 1.2)
    epix.spline(p1=Point(x=0.2, y=0.2), p2=Point(x=1.5, y=2.4), p3=Point(x=2.8, y=0.2))

    # the natural spline through every point of a list
    epix.pen(epix.red(), 1.2)
    knots: list[Point] = [
        Point(x=0.2, y=1.6),
        Point(x=1.0, y=0.6),
        Point(x=2.0, y=1.4),
        Point(x=2.8, y=0.8),
    ]
    epix.spline(points=knots, n=12)
    for knot in knots:
        epix.dot(knot)
fig
