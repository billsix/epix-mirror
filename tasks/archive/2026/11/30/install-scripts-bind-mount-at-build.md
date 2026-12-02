# Bind-mount build-only install scripts into their RUN instead of COPYing them

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Created:** 2026-11-26 (William Emerison Six <billsix@gmail.com>)

**Source:** github.com/billsix/runClaudeInContainer
`tasks/reference/build-time-bind-mounts-for-install-scripts.md` (the research and its
measurements)

## What was asked

Replace each `COPY` of a build-only script or input file in the `Dockerfile` with a
`RUN --mount=type=bind` on the `RUN` that uses it. Done = each candidate is converted or
kept with a reason, `make image` builds, and the gate passes against the new image.

## What was done

All three candidates of the 2026-11-26 survey were read and converted; none is named by
the `Makefile`, a script or the finished image:

| File | Was | Now |
| -- | -- | -- |
| `entrypoint/01-install-base.sh` | `COPY` to `/usr/local/bin/` | mounted there for the package `RUN` |
| `entrypoint/02-install-render.sh` | `COPY` to `/usr/local/bin/` | mounted there for the same `RUN` |
| `constraints.txt` | `COPY` to `/tmp/constraints.txt` | mounted there for the venv `RUN` |

One mount per file, target paths unchanged, so the `RUN` bodies are as they were. No
`z`/`Z` option. Both scripts are committed with mode 755, which a mount keeps.
`.dockerignore` had no re-include for them. Still copied, because the running container
uses them: `entrypoint/dotfiles/`, `entrypoint/entrypoint.sh`, and the source tree.

## Verification

- `make image` built (4 min 3 s with the package layers rebuilt from the dnf cache),
  including the `-Dwerror=true` install build and the sanitizer gate (109/109 under each
  sanitizer).
- In the new image `/usr/local/bin/01-install-base.sh`, `02-install-render.sh` and
  `/tmp/constraints.txt` do not exist.
- `make test` against it passed: 79/79 ports, 62 regression checks, the stub current, 86
  headers, the type check, 81/81 notebooks in one process.
- Not checked: a build with Docker. The repository has no workflow that builds the
  image.
