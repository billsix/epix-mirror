# Python: wrapped calls stack one argument per line (trailing commas)

**Created:** 2026-12-04 (William Emerison Six <billsix@gmail.com>). **Done:**
2026-12-04, overnight batch, branch `overnight-2026-12-04`.

## What was done

The shared Python coding standard says a wrapped call, signature or display stacks its
items one per line, by a trailing comma after the last item
(github.com/billsix/runClaudeInContainer
`tasks/reference/coding-standards/python-coding-standard.md`, "A wrapped call stacks its
arguments one per line"). The shared tool `add_trailing_commas.py` (same repository,
`tasks/reference/`) added the commas, and `ruff format` stacked them.

- **Scope:** every tracked `.py` file: `python/`, `notebooks/`, `tools/` and
  `build-aux/`, formatted with `python/pyproject.toml`'s ruff settings, as
  `entrypoint/format.sh` does.

- **Commits:** 179 commas in 81 files, then `ruff format` (`dfa3ee8`). A second run of
  the tool added nothing. The format commits are in `.git-blame-ignore-revs`.

- **Gates:** `entrypoint/format.sh` (clang-format, ruff) clean; `make type-check` clean;
  `make test` passed (every port byte-identical to its C++ sample, 81/81 identical in
  one process, `## result: PASS`).
