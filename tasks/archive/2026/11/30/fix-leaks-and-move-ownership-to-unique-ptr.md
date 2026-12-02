# Fix the leaks in the tile and screen code and move raw owning pointers to `unique_ptr`

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Source:** tasks/review/2026/11/30/repo-review.md §4.2 F8

**Part of:** `tasks/apply-cpp-coding-standard.md` (step 4)

## What was asked

libepix leaked tiles on every figure and a format object on every format switch, and one
assignment operator destroyed its own data. Fix those first, then replace raw owning
pointers with `unique_ptr` so the class of bug cannot return. Done = a figure and an
animation run clean under LeakSanitizer for libepix's own allocations, no class in
`include/epix/` owns through a raw pointer, and every sample's output is unchanged.

## What was done

**Measured first.** Under AddressSanitizer with leak detection on, every one of the 109
programs the sanitizer gate runs (the figures of `samples/` and `doc/`,
`tests/regressions.cc`, `build-aux/asan_smoke.cc`) leaked: 53,606,044 bytes in all.

**The leaks, four commits** (subjects as committed):

- *screen_data: free tiles that are cleared, cropped away, empty or pasted.* `clear()`,
  `crop_to()`, `add_tile()` on an empty clone, and six sites in the two `paste()`
  functions. `operator=` is deleted: it added the source's tiles to its own list,
  deleted them all and swapped in an empty list, and nothing calls it.
- *screen: extract() does not allocate the data it then replaces* (three functions).
- *picture_data: set_format() frees the format it replaces.*
- *legend, legend_tile: operator= frees the items it replaces.*

After these four: 109 of 109 programs clean, 0 bytes leaked.

**The gate.** *sanitizer gate: leak detection on.* `entrypoint/sanitizer_gate.sh` runs
its ASan half with LeakSanitizer on, so a new leak fails `make sanitize` and
`make image`.

**The migration, five commits:**

- *tile, screen_mask, screen_data, screen, crop_state: own through unique_ptr.*
  `clone()` in both hierarchies returns `std::unique_ptr` of the base.
  `screen_data::add_tile(tile*)` is removed. The generated `epix.h` includes `<memory>`,
  and Meson regenerates it when `build-aux/make_header` changes.
- *format, Color: own through unique_ptr.* The five neutral colors became function-local
  static values. `Neutral_Color::filter()` returned a reference to a clone it leaked; it
  returns `*this`.
- *Lens, Camera, legend_item, legend, legend_tile: own through unique_ptr.*
- *scenery, data_bins, path: no raw owning pointers.* `scenery` and `data_bins` hold
  lists of values (`std::list<facet>`, `std::list<d_bin>`), so their copy operations and
  destructors are defaulted. Removed, having no caller left: `facet::clone()`,
  `d_bin::clone()`, `path_data::clone()`, `paint_state::clone()` and `by_distance`'s
  pointer overload.
- *the global state objects are function-local static values.* The twenty
  `static auto* x(new T)` singletons are `static T x`.

**Result.** `src/` and `include/epix/` contain no `new` and no `delete` (the review
counted 119 and 49). The one raw pointer container left is `screen_broker::m_screens`, a
stack of borrowed screens, marked as such. 80 files changed, 406 lines added and 526
removed.

## Decisions

- **`clone()` returns a `unique_ptr` of the hierarchy's base**, not of the derived
  class: a virtual function cannot return covariant smart pointers. Where a member needs
  the derived type (the border and backing of `screen_data`), it is copy-constructed
  with `std::make_unique<pen_line>(*other)`.
- **Values where the class is concrete.** `facet` and `d_bin` are not polymorphic, so a
  list of values replaces a list of pointers and no smart pointer is needed. `std::list`
  of a class that is only forward-declared in the header is allowed since C++17,
  provided the owner's special members are defined where the class is complete, which
  they are.
- **The deleted `screen_data::operator=`** was removed in preference to a copy-and-swap
  rewrite, because no code assigns a `screen_data` (a `screen` replaces its data by
  cloning).
- **The singletons are destroyed at exit.** The earlier form, a `new` that is never
  freed, is the usual defence against static-destruction order. It is not needed here:
  the destructors of these objects free their own members and touch no other global. A
  program that keeps its own static object whose destructor calls into libepix after
  `main` returns would now find the state destroyed; no sample or notebook does.
- **No move operations were added.** The classes that deep-copy (`Color`, `Camera`,
  `crop_state`, `legend`, `legend_tile`, `path`, `picture_data`, `screen`,
  `screen_data`) keep hand-written copy operations, because a `unique_ptr` member is not
  copyable; with those declared the compiler generates no moves and a move request
  copies, as before. Adding moves would be an optimisation, which this task did not
  need.
- **`Color(const Color_Base*)`** stays: it clones what it is given and owns the clone,
  so the pointer is a borrowed input.

## Verification

- After every commit: the library built without warnings, `tests/regressions.cc` passed
  (60 checks), the eepic of all 108 figures was identical to the state before the task,
  and all 109 programs were clean under ASan with leak detection (which also reports a
  double free, the failure a compile-clean ownership change can hide).
- At the end: `make test`, `make sanitize` and `make format` passed (79/79 ports, 60
  regression checks, 80/80 notebooks in one process; 109/109 programs under each
  sanitizer), and the Python interpreter exited with status 0 and nothing on stderr
  after running `notebooks/koch.py`, `cube.py` (an animation) and `legend.py`, the path
  on which the singletons are destroyed with the extension loaded.
- The two inner-loop scripts, `check.sh` (output) and `leaks.sh` (leaks), were under
  `tasks/adhoc/fix-leaks-and-move-ownership-to-unique-ptr/` and are removed with this
  task's archive commit; the leak half lives on as the sanitizer gate.

## Found along the way

- `build/epix.h` was not regenerated when only `build-aux/make_header` changed (fixed,
  above).
- `Neutral_Color::filter()` leaked by design (fixed, above).
