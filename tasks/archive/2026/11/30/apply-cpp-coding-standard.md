# The C++ work on upstream ePiX: an umbrella, under the fork policy

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Created:** 2026-11-17 (William Emerison Six <billsix@gmail.com>); rewritten 2026-11-30
after the deep review

**Source:** tasks/review/2026/11/30/repo-review.md §4, §9.1, §9.6 F5

## What was asked

This task began as "apply the shared C++ coding standard to the whole C/C++ codebase".
The deep review of 2026-11-30 and the maintainer's fork policy of the same day changed
its shape: the upstream C++ is changed where there is a good reason (a bug, a leak, a
header that cannot be used correctly) and is not restyled. It became the umbrella for
seven step tasks. Done = every step is archived.

## The steps, each archived under `tasks/archive/2026/11/30/`

1. `verification-same-libepix-saved-port-sweep-and-make-test.md`: the oracle links the
   library under test, and `make test` runs everything.
2. `add-sanitizer-gate.md`: every figure under UBSan (trap) and ASan, in `make image`
   and `make sanitize`.
3. `fix-upstream-correctness-bugs.md`: 20 defects fixed, one commit each, with
   `tests/regressions.cc`; 2 left with reasons.
4. `fix-leaks-and-move-ownership-to-unique-ptr.md`: no leak in any of 109 programs, no
   `new` or `delete` left in the library, LeakSanitizer on in the gate.
5. `headers-self-contained-and-remove-declared-only-functions.md`: every header compiles
   alone; seven declared-only functions defined or removed.
6. `remove-dead-code-and-stale-comments.md`.
7. `gates-warning-free-werror-and-python-type-check.md`: warnings are errors in the
   container; the Python is type-checked.

## Where the result is described

`CLAUDE.md`: "Containerized build" (`make test`, `make sanitize`, `make type-check`),
"libepix bugs fixed here", "Sanitizer gate", "Ownership", and "Generated files" (the
header rules).

## What was left out, by decision

The style items of the review (C-style casts, `std::endl`, by-value strings, reserved
`__epix_*` names, non-`explicit` constructors, `constexpr`/`noexcept`/`[[nodiscard]]`),
the duplicated constructors and polyhedra, and a clang-tidy gate: decisions 2 and 6
below.

## Options considered and what was decided

Decided by William Emerison Six <billsix@gmail.com>, 2026-11-30, in answer to the
review's open questions.

1. **Is upstream code in scope?**
   - (a) Yes, where there is a good reason (correctness, ownership, header hygiene).
     **Chosen**: "we are basically forking … I'm ok with changing the code, including
     the API, but only if there's a good reason."
   - (b) No, the mirror rule stands and only formatting touches upstream code. Rejected.
2. **Style items in upstream code** (48 C-style casts, 57 `std::endl`, by-value strings,
   reserved `__epix_*` names, non-`explicit` constructors,
   `constexpr`/`noexcept`/`[[nodiscard]]`, the duplicated constructors and polyhedra;
   record §4.5, §4.6, §4.3.4, §4.3.5, follow-up F22):
   - (a) Leave them out of every task. **Chosen**: style alone is not a good reason, and
     a restyle is the hard drift the maintainer does not want.
   - (b) One low-priority task for them. Rejected.
3. **When a correct fix changes a sample's output:** the fix wins, one bug per commit,
   the new output reviewed and the fix listed in `CLAUDE.md`. Byte-identity with
   upstream was the alternative; rejected.
4. **Structure:** an umbrella with step tasks, each committed and archived on its own.
   The alternative, one task for the whole sweep, was too large for one document.
5. **`samples/`** stays out: it is the oracle.
6. **clang-tidy:** the earlier plan had a `make tidy` gate over `modernize-*` and
   similar checks. Most of what those report is style under decision 2, so no tidy gate
   is planned; `bugprone-*` alone could be run once as a source of leads for step 3.
