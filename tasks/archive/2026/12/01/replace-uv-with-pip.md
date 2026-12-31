# Install the image's Python packages with pip, not uv

**Archived:** 2026-12-01

**Part of:** github.com/billsix/runClaudeInContainer
`tasks/archive/2026/12/01/replace-uv-with-pip-in-python-image-advice.md` (the decision
and the new rule)

The image no longer uses uv (rule: runClaudeInContainer
`tasks/reference/coding-standards/python-coding-standard.md`, "Pin direct
dependencies"):

- The venv layer installs nanobind, and with `USE_JUPYTER=1` the Jupyter set, with
  `pip install --force-reinstall -c /tmp/constraints.txt`, so `/venv` has its own copies
  and scripts even where a dnf package is visible through `--system-site-packages`. The
  cache mount is `/root/.cache/pip`; `UV_LINK_MODE` became
  `PIP_DISABLE_PIP_VERSION_CHECK=1`.
- The editable install of `python/` (baked, `entrypoint/shell.sh`,
  `entrypoint/jupyter.sh`) is plain pip.
- `make update-pins` installs `entrypoint/image-requirements.in` into a clean venv in
  the image and writes its `pip freeze --all` (minus pip) as `constraints.txt`.
- `uv` left `entrypoint/01-install-base.sh`; `tools/verify_image.sh` prints
  `pip --version` instead of `uv --version`; `CLAUDE.md` and `README.md` say pip.
  `constraints.txt` is unchanged.

**Checked 2026-12-01 (nested, default flags, so Jupyter included):** `make image`,
`make test` (81/81 ports identical in one process) and `make format` exit 0, and format
changed nothing. `make shell-exec SCRIPT=tools/verify_image.sh` exits 0: `epix` imports
from the mount, with `/venv` as the prefix. `make update-pins` produced the same package
names as the committed file, which was then restored. No CI workflow.
