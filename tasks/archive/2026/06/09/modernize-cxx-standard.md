# Update the C++ standard and modernize the syntax

**Done:** 2026-06-09 (requested by William Emerison Six <billsix@gmail.com>)

## What was asked

Decide a target C++ standard for ePiX, pin it in the build, and say which code should be
rewritten with newer syntax. It began as an investigation; the rewrites it recommended
were then done the same day.

## Where the code stood

The library was C++03 in style and happened to compile under a modern compiler: no
`cpp_std` pinned (so the compiler's default applied), 98 virtual functions of which 3
were marked `override`, no `nullptr`, no `auto`, 11 `typedef`s, 254 C-style `for` loops,
four plain `enum`s. There is no C code, so the C standard does not come into it.

## Decisions (2026-06-09)

- **C++20,** pinned as `cpp_std=c++20` in `meson.build`. The recommendation had been
  C++17; C++20 was chosen because `using enum` lets the `enum class` conversion keep
  call sites short. It raises the minimum compiler to about GCC 11.
- **Scope: all three tiers,** each of which leaves output unchanged: the mechanical
  fixes, the loops and `auto`, and `enum class`.
- **The run-time compile of a user's figure also gets `-std=c++20`,** baked into
  `scripts/epix.in` and `scripts/flix.in`; a user's own flags still override it. The
  installed headers use C++20, so a figure must be compiled at that standard too.

## What was done

- **Tiers 1 and 2, with `run-clang-tidy -fix`** over Meson's compile database, which
  knows which functions override and which `0` is a pointer: 262 `override`, 11
  `typedef` to `using`, 10 `= default` or `= delete`, 1 `nullptr`, 65 range-`for` loops,
  123 `auto`.
- **Tier 3, `enum class`** for the four enumerations of `enums.h`. The motive was a real
  hazard: the one-letter members of `epix_label_posn` (`c`, `r`, `t`, `l`, `b`) entered
  every user's scope through `using namespace ePiX;`, where a `double t` silently hid
  one.
  - In the library, `using enum` at namespace scope in the nine `.cc` files that name
    the members, and qualified names in the default arguments of the public headers.
  - In `samples/` and `doc/`, 22 files got a one-line `using enum`, and the rest were
    qualified at the exact places a compiler reported: 61 places in 24 files and 9 in
    `doc/marker.xp`. clang with `-ferror-limit=0` listed every one in a single pass,
    where gcc stops repeating itself.

## Left alone

- `intersections.cc`, `double normal_length();`: a declaration where a variable was
  meant (the "most vexing parse"). A matter of behaviour, outside a syntax pass.
- `src/label_data.cc`, the precedence of `(m_mark == HTICK && A == t) || A == b`: left
  as it was.
- `#pragma once`, `constexpr` constants, smart pointers: not done here. (Ownership moved
  to `unique_ptr` on 2026-11-30,
  `tasks/archive/2026/11/30/fix-leaks-and-move-ownership-to-unique-ptr.md`.)

## A consequence that is still in force

An old user figure that names an enumerator unqualified (`label(p, "x", t)`) no longer
compiles; it needs `using enum epix_label_posn;` or the qualified name. `CLAUDE.md`,
"Decisions still in force".

## Verification, at the time

Every figure was rendered to `.eepic` before and after, the timestamp line removed, and
the two compared: 96 figures, no difference (a scoped enumeration keeps its values).
`samples/std_F.xp` does not render alone, before or after. The library compiled cleanly
at strict C++17 before the bump to 20.
