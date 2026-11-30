# The C++ work on upstream ePiX: an umbrella, under the fork policy

**Status:** proposed — needs go-ahead
**Priority:** 4
**Difficulty:** 8
**Created:** 2026-11-17 (William Emerison Six <billsix@gmail.com>); rewritten 2026-11-30 after the deep review
**Source:** tasks/review/2026/11/30/repo-review.md §4, §9.1, §9.6 F5
**Related:** the C++ standard, ownership-migration, build-modernization and output-oracle reference docs
of github.com/billsix/runClaudeInContainer (`tasks/reference/cpp-coding-standard.md`,
`cpp-ownership-migration.md`, `cpp-build-modernization.md`, `porting-with-an-output-oracle.md`)

## BLUF

This task began as "apply the shared C++ coding standard to the whole C/C++ codebase". The deep review of
2026-11-30 and the maintainer's fork policy of the same day changed its shape: the upstream C++ is changed
where there is a good reason (a bug, a leak, a header that cannot be used correctly) and is not restyled.
It is now the umbrella for the step tasks below. Done = every step is archived.

## Context

- **The policy:** `CLAUDE.md`, "Conventions for working here". The checkout is in effect a fork;
  compatibility with upstream is not a goal, hard drift is not wanted; the code and the API may change
  for a good reason; a correct fix wins over byte-identity with upstream's output; style alone is not a
  reason.
- **Size:** 78 files in `src/` (16,900 lines), 87 headers in `include/epix/` (9,200 lines), the nanobind
  binding `python/epix/_epix.cc`. `samples/` (86 files) is the oracle and the user-facing examples, and is
  not swept.
- **Tooling today:** `meson.build` sets `warning_level=3` and `cpp_std=c++20`; `.clang-format` (Google
  style) runs from `entrypoint/format.sh`; `.clang-tidy` only disables three checks and no gate runs it;
  `make format` is green.
- **The oracle:** ePiX's output is text, so each step compiles every sample before and after and diffs
  the output. A step that fixes a bug expects a diff and reviews it; a step that only restructures
  (ownership, headers, dead code) expects none.
- **Public names** are called by `.xp` figures, the samples, the manual and the Python binding. Under the
  policy a public name changes only for a good reason, and every such change is listed in `CLAUDE.md`.
- `enum class` is already in use (`include/epix/enums.h:40`).
- Mechanical reformat commits go in `.git-blame-ignore-revs`.

## The steps, in order

1. `tasks/verification-same-libepix-saved-port-sweep-and-make-test.md`: the oracle must link the library
   under test, and there must be one command that runs everything. First, because every later step is
   judged by it.
2. `tasks/add-sanitizer-gate.md`: ASan and UBSan, before the ownership work, which it proves.
3. `tasks/fix-upstream-correctness-bugs.md`: about twenty bugs, one commit each.
4. `tasks/fix-leaks-and-move-ownership-to-unique-ptr.md`.
5. `tasks/headers-self-contained-and-remove-declared-only-functions.md`.
6. `tasks/remove-dead-code-and-stale-comments.md`.
7. `tasks/gates-warning-free-werror-and-python-type-check.md`, when the tree is clean.

- [x] step 1  - [x] step 2  - [x] step 3  - [x] step 4  - [x] step 5  - [ ] step 6  - [ ] step 7

## Options considered and what was decided

Decided by William Emerison Six <billsix@gmail.com>, 2026-11-30, in answer to the review's open questions.

1. **Is upstream code in scope?**
   - (a) Yes, where there is a good reason (correctness, ownership, header hygiene). **Chosen**: "we are
     basically forking … I'm ok with changing the code, including the API, but only if there's a good
     reason."
   - (b) No, the mirror rule stands and only formatting touches upstream code. Rejected.
2. **Style items in upstream code** (48 C-style casts, 57 `std::endl`, by-value strings, reserved
   `__epix_*` names, non-`explicit` constructors, `constexpr`/`noexcept`/`[[nodiscard]]`, the duplicated
   constructors and polyhedra; record §4.5, §4.6, §4.3.4, §4.3.5, follow-up F22):
   - (a) Leave them out of every task. **Chosen**: style alone is not a good reason, and a restyle is the
     hard drift the maintainer does not want.
   - (b) One low-priority task for them. Rejected.
3. **When a correct fix changes a sample's output:** the fix wins, one bug per commit, the new output
   reviewed and the fix listed in `CLAUDE.md`. Byte-identity with upstream was the alternative; rejected.
4. **Structure:** an umbrella with step tasks, each committed and archived on its own. The alternative,
   one task for the whole sweep, was too large for one document.
5. **`samples/`** stays out: it is the oracle.
6. **clang-tidy:** the earlier plan had a `make tidy` gate over `modernize-*` and similar checks. Most of
   what those report is style under decision 2, so no tidy gate is planned; `bugprone-*` alone could be
   run once as a source of leads for step 3.
