# Bring the container build onto the standard template

**Done:** 2026-10-06 (requested by William Emerison Six <billsix@gmail.com>, in a
written note: "Do updates for jupyter Dockerfile, as done in modelviewprojection and
geometricalgebra, such as turning off those notifications, and make py files open as
notebooks by default. Epix 1) dockerfile change to be like standard, dnf install script,
etc 2) use uv in venv instead of pip --break-system-packages, or do whatever will be
compatible with geometricalgebra and mvp")

## What was asked

Build, enter and format the epix-mirror image the way
github.com/billsix/geometricalgebra and github.com/billsix/modelviewprojection are,
without changing what the C++ build produces or what the byte-identity harness verifies.

## What was done

- **System packages in two scripts a bare Fedora host can run,** dispatched by the
  `Dockerfile`: `entrypoint/01-install-base.sh` (build, Python and format tools) and
  `entrypoint/02-install-render.sh` (TeX-Live, ghostscript, ImageMagick).
- **The Python stack in `/venv`,** made with `--system-site-packages` and filled with
  `uv pip`: JupyterLab, jupytext, ipython, ipykernel, nanobind. Before,
  `pip install --break-system-packages` put them in the system Python.
- **The `epix` package installed editable** into the venv, at image build and again,
  offline, on every shell entry; the bind mount covers the baked copy at the same path,
  so host edits win. Before, it was reached through `PYTHONPATH`.
- **JupyterLab:** announcements off, and a `.py` file opens as a notebook.
- **`shell.sh`** became `set -e`, set up, `exec bash "$@"`, and the Makefile gained
  `shell-exec`, which shares one flag block with `shell`.
- **Format on exit** moved from `shell.sh` to an `exit()` function in
  `entrypoint/dotfiles/.extrabashrc`; it runs on `exit`, not on Ctrl-D, and never for
  `shell-exec`.
- **`entrypoint/format.sh` reports failure.** Every step used to end in `|| true`, which
  had hidden 17 ruff errors; they were fixed.

## Decisions

- **Follow geometricalgebra literally** (the venv path, `uv` from dnf, scripts that
  activate the venv), since the request was compatibility with it.
- **Two package groups, not gated by a flag here:** both always ran. Gating them was the
  next task (`tasks/archive/2026/10/06/minimal-nested-image.md`).
- **The notebooks keep the C++ samples' names** (`F`, `Phi`, `P_n`), with ruff's naming
  rules switched off for `notebooks/*.py`, so a port reads beside its oracle (William
  Emerison Six <billsix@gmail.com>, 2026-10-06: keep the exemption; the alternative was
  renaming about 30 notebooks).
- **`tasks/` is excluded from ruff:** it formats Python blocks inside Markdown, and had
  reflowed aligned comments in four archived docs.
- **Not done here:** a type-check step (added 2026-11-30,
  `tasks/archive/2026/11/30/gates-warning-free-werror-and-python-type-check.md`).

## Package parity

The old single `dnf install` named 25 packages and the two scripts 28. The differences
were the intended ones: `python3-pip` dropped (uv replaces it); `python3-setuptools`,
`python3-wheel`, `uv` and `ruff` added.

## Two things learned

- In `make shell-exec CMD='...'`, a payload with double quotes breaks the Makefile's
  emptiness test, and make expands `$name`; use `SCRIPT=` for anything longer than one
  command.
- `shell-exec` depended on `image`, so it rebuilt the image whenever the tree had
  changed (removed 2026-11-30,
  `tasks/archive/2026/11/30/container-jupyter-on-localhost-and-shell-exec-without-rebuild.md`).

Both are in github.com/billsix/runClaudeInContainer
`tasks/reference/shell-exec-and-container-template.md`.

## Verification, at the time (nested)

`make image` from scratch; `make build`; the smoke script (promoted at archive from an
ad-hoc script to `tools/verify_image.sh`) showed the venv active and the package
imported from the mount; 7 sampled ports passed the harness; `make notebooks` wrote 81
notebooks; `make format` twice, unchanged; the two JupyterLab settings present in the
image; an entry with `--network=none` re-ran the editable install and imported `epix`;
every `entrypoint/*.sh` mode 755.
