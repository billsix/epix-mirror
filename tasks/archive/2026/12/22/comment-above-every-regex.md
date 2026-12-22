# A comment above every regular expression

**Completed:** 2026-12-22, on branch `regex-comments-2026-12-22` (William Emerison Six
<billsix@gmail.com>, 2026-12-22: approved the fan-out,
`tasks/archive/2026/12/22/comment-above-every-regex-fan-out.md` in
github.com/billsix/runClaudeInContainer).

## What was done

Every regular expression in this repository's own code got a plain-words comment above
it, per "A regular expression gets a comment above it" in
github.com/billsix/runClaudeInContainer `tasks/reference/code-style-conventions.md`.
`tasks/adhoc/comment-above-every-regex/discover.sh` (the fan-out's discovery script,
plus `--extended-regexp` and the C, JavaScript and Emacs Lisp idioms) listed 11 sites in
`data/regex-sites.txt`; 11 comments were added. The script and its list were removed
when this task was archived; they are in the work commit.

- `Makefile`: the `help` target's `grep --extended-regexp` (which lists each target with
  a `## description` comment) got its comment above `.PHONY: help`, outside the recipe.
- `python/epix/render.py`: the `#RRGGBB` background-colour pattern.
- `scripts/epix.el.in` (the Emacs mode): nine `string-match` / `re-search-forward` /
  `looking-at` calls, from the process-finished event to the `-*-ePiX-*-` and
  `-*-flix-*-` mode markers.
- Nothing was excluded beyond the fan-out's standing exclusions.

## Verification

`make help` still prints the target list. `python3 -m py_compile` and
`ruff format --check` pass on `render.py`. Emacs reads every form of `epix.el.in` to the
end without a read error (it is a configure template, so it was not byte-compiled).
