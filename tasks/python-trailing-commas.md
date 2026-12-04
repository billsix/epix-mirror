# Python: wrapped calls stack one argument per line (trailing commas)

**Status:** in progress (overnight batch, 2026-12-04)

**Priority:** 3

**Difficulty:** 2

**Created:** 2026-12-04 (William Emerison Six <billsix@gmail.com>)

## BLUF

The shared Python coding standard says a wrapped call, signature or display stacks its
items one per line, by a trailing comma after the last item
(github.com/billsix/runClaudeInContainer `tasks/reference/python-coding-standard.md`, "A
wrapped call stacks its arguments one per line"). Add those commas with the shared tool
`add_trailing_commas.py` (same repository, `tasks/reference/`), then `ruff format`. Done
means a second run of the tool adds nothing and the gates pass.

## Scope

every tracked `.py` file: `python/`, `notebooks/`, `tools/` and `build-aux/`, formatted
with `python/pyproject.toml`'s ruff settings, as `entrypoint/format.sh` does.

## Progress

- [x] The tool added 179 commas in 81 files (this commit).
- [ ] `ruff format`, then the gates.
