# Raise `warning_level` in `meson.build` and clear what it reports

**Done:** 2026-10-06 (William Emerison Six <billsix@gmail.com>: "yes file it", then "go
ahead and do the warning level task")

## What was asked

`meson.build` pinned `warning_level=0`, so the library built with no compiler warnings
at all: in particular without `-Wswitch`, which checks the six `switch` statements over
the `enum class` types of the June modernization. Turn the warnings on again without
changing a byte of rendered output.

## What was done

`warning_level=3` (`-Wall -Wextra -Wpedantic`). The plan said 2, or 3 if what was left
allowed it; nothing was left. All 207 warnings were fixed at the source: no `-Wno-…`
flag and no suppression.

| Class | Count | What it was | Fix |
| -- | -- | -- | -- |
| `-Wignored-qualifiers` | 138 (10 places) | `const bool` return type on `Color` and `Complex` comparisons, reported once per file that includes the header | `const` dropped |
| `-Wunused-parameter` | 61 | no-op methods of the colour layers, stubs, backend methods that ignore an argument, projections in `map.h` | the name commented out, `/*name*/` |
| `-Winfinite-recursion` | 1 | **a real bug:** `Complex::operator!=` was `return *this != arg;` | `return !(*this == arg);` |
| `-Wvexing-parse` | 1 | `double normal_length();` in `intersections.cc`, a function declaration where a variable was meant, never used | line deleted |
| `-Wcatch-value` | 2 | `catch (std::out_of_range)` by value in `data_file.cc` | caught by `const&` |
| `-Wunused-but-set-variable` | 1 | `perp_count` in `rect()` of `curves.cc`, counted and never read | removed |
| `-Wparentheses` | 1 | `label_data.cc`: `m_mark == HTICK && A == t \|\| A == b` | parenthesized as the compiler already read it |

The 61 unused parameters were commented out by a one-time script working from the
compiler's own column numbers. Also fixed: `build-aux/make_header` used
`grep -v "\#include"`, which newer grep reports as a stray backslash; the filtered
output is identical.

## Decisions

- **Level 3, not 2:** with everything fixed, nothing argued for the lower level. The six
  `switch` statements gave no `-Wswitch` warning: each covers its enumeration or has a
  `default:`.
- **`/*name*/`, not `[[maybe_unused]]`,** for an unused parameter: the signature stays
  readable and the omission is visible.
- **The `label_data.cc` precedence stays** (William Emerison Six <billsix@gmail.com>,
  2026-10-06): the parentheses make explicit what the compiler already did. The other
  reading, `HTICK && (t || b)`, would have changed behaviour.

## Verification, at the time (nested)

- A level-3 build: 0 warnings, from 207. The image's own Meson build: 0.
- `make examples` before and after, 96 figures: no difference but the timestamp line.
- 8 sampled ports passed the harness; the ASan smoke passed; `make format` twice,
  unchanged.
