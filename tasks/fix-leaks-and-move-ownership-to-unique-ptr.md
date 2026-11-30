# Fix the leaks in the tile and screen code and move raw owning pointers to `unique_ptr`

**Status:** proposed — needs go-ahead
**Priority:** 4
**Difficulty:** 7
**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)
**Source:** tasks/review/2026/11/30/repo-review.md §4.2 F8

## BLUF

libepix leaks tiles on every figure and a format object on every format switch, and one assignment
operator destroys its own data. Fix those first, then replace raw owning pointers with `unique_ptr` so
the class of bug cannot return. Done = a figure and an animation run clean under LeakSanitizer for
libepix's own allocations, no class in `include/epix/` owns through a raw pointer, and every sample's
output is unchanged.

## Context

- **Part of:** `tasks/apply-cpp-coding-standard.md`. **Depends on:** the verification task and
  `tasks/add-sanitizer-gate.md` (ASan and LeakSanitizer are how this is proved).
- Read first: the ownership-migration and C++ standard reference docs of
  github.com/billsix/runClaudeInContainer (`tasks/reference/cpp-ownership-migration.md`,
  `cpp-coding-standard.md`). Policy: `CLAUDE.md`, "Conventions for working here" (the fork policy of 2026-11-30: upstream code and the API may change when there is a good reason; a correct fix wins over byte-identity with upstream's output; style alone is not a reason).
- **The leaks (§4.2.1–4.2.4):** `src/screen_data.cc:203` (`clear()` empties `m_tiles` without deleting),
  `:307-319` (`add_tile` leaks an empty clone), `:219-225` (`crop_to`), `:146-159, 178-192` (`paste`, 6
  sites); `src/screen.cc:129-147` (3 sites); `src/picture_data.cc:109` (`set_format`);
  `src/legend.cc:99`, `src/legend_tile.cc:104`.
- **`src/screen_data.cc:88-117`:** `operator=` adds the source's tiles to its own list, deletes them all
  and swaps in an empty list. No caller was found; delete it or write copy-and-swap.
- **Size (§4.2.5–4.2.6):** 119 `new`, 49 `delete`; 33 `clone()` returning raw owners in six hierarchies
  (`Color_Base`, `format`, `legend_item`, `Lens`, `screen_mask`, `tile`); owning containers
  `screen_data::m_tiles`, `legend::m_items`, `legend_tile::m_items`, `scenery::m_data`, `data_bins`'
  `std::list<d_bin*>` (a value type; `std::vector<d_bin>` needs no pointers); 24 `static auto* x(new T)`
  singletons; 11 classes with copy operations and a destructor and no moves.
- `clone()` is called by the Python binding nowhere, but the classes are bound: re-run
  `tools/check_stub.sh`.
- Behaviour must not change here: this is the one C++ task where every sample's output stays identical.

## Plan

1. Fix the leaks and the assignment operator with the smallest change, each proved under the sanitizer.
2. Migrate one hierarchy at a time: `clone()` returns `std::unique_ptr`, members and containers hold
   `unique_ptr`, the hand-written copy operations become clone-based, the destructors go. Order: `tile`
   and `screen_data` (the leaks), `format`, `Color`, `Lens`, `screen_mask`, `legend_item`, then
   `data_bins`, `path`, `Camera`.
3. Turn the `new`-ed singletons into function-local static values where their order of destruction
   allows it; leave any that must outlive static destruction, with a comment saying why.
4. After each hierarchy: build warning-free, the sanitizer gate, the port sweep, the output diff.

## Open questions

None.
