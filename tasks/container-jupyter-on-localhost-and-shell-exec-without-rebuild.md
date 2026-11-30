# Container: publish JupyterLab on localhost only, and stop `shell-exec` rebuilding the image

**Status:** proposed — needs go-ahead
**Priority:** 4
**Difficulty:** 1
**Created:** 2026-11-30 (William Emerison Six <billsix@gmail.com>)
**Source:** tasks/review/2026/11/30/repo-review.md §8.1, §8.2 F14 F16

## BLUF

`make jupyter` publishes a token-less JupyterLab, running as root, on every interface of the host, and
`make shell-exec` (which every documented gate goes through) depends on `image`, so each use can re-run
`podman build`. Done = the published port is bound to `127.0.0.1`, and `shell-exec` and `update-pins` run
against an existing image without building.

## Context

- **§8.2:** `Makefile:150` `-p 8888:8888`; `entrypoint/jupyter.sh:27-31` (`--ip=0.0.0.0`, empty token, XSRF
  off). Inside the container `0.0.0.0` is needed; the fix is the host side, `-p 127.0.0.1:8888:8888`.
- **§8.1:** `Makefile:101` `shell-exec: image`, `:168` `update-pins: image`. The nested rebuild problem is
  described in the nested-run-and-gates reference doc of github.com/billsix/runClaudeInContainer.
- The `-it` on `jupyter` (`Makefile:148`) has no comment naming the interactive tool; add one.
- The other projects' answer for a missing image is a preflight that names the target to run.

## Plan

1. Bind the port to localhost; say so in `README.md`.
2. Replace the `image` prerequisite on `shell-exec` and `update-pins` with a check that the image exists and
   a message naming `make image` when it does not.
3. `make -n` each changed target; run `make shell-exec CMD='true'` nested and confirm no build starts.

## Open questions

None.
