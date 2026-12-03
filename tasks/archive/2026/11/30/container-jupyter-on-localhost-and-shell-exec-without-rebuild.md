# Container: publish Jupyter on localhost only, and stop `shell-exec` from rebuilding the image

**Done:** 2026-11-30, in the batch William Emerison Six <billsix@gmail.com> authorized
that day

**Source:** tasks/review/2026/11/30/repo-review.md §8.1, §8.2 F14 F16

## What was asked

`make jupyter` published a token-less JupyterLab, running as root, on every interface of
the host, and `make shell-exec` depended on `image`, so each use could re-run
`podman build`. Done = the published port is bound to `127.0.0.1`, and `shell-exec` and
`update-pins` run against an existing image without building.

## What was done

- **`make jupyter`** publishes `-p 127.0.0.1:8888:8888`. Inside the container the server
  still listens on `0.0.0.0`, which the port mapping needs. A comment says why the
  target keeps `-it`.
- **`make shell-exec` and `make update-pins`** no longer have `image` as a prerequisite.
  Each starts with `REQUIRE_IMAGE`, which exits 2 with "no 'epix' image: run 'make
  image' first" when the image is absent.
- `README.md` and `CLAUDE.md` say the port is local.

## Why the prerequisite mattered more than its cost in time

A `shell-exec` that builds the image also copies the working tree into it and installs
libepix from that tree. During the verification task this put a deliberately edited
library into the image's installed copy
(`tasks/archive/2026/11/30/verification-same-libepix-saved-port-sweep-and-make-test.md`,
"Found along the way").

## Verification

- `make -n jupyter` shows `-p 127.0.0.1:8888:8888`; `make -n update-pins` shows the
  image check and no build.
- `make shell-exec CMD='true'` nested ran with no build step in its output.
- `make shell-exec CMD='true' CONTAINER_NAME=nosuchimage` printed the message and exited
  2\.
- Not run: `make jupyter` itself (it needs a person to stop it) and `make update-pins`
  (it needs the network and would change `constraints.txt`).
