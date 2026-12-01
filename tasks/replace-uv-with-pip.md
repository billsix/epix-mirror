# Install the image's Python packages with pip, not uv

**Status:** in progress (go-ahead from William Emerison Six <billsix@gmail.com>, 2026-12-01)
**Priority:** 3
**Difficulty:** 2
**Part of:** github.com/billsix/runClaudeInContainer `tasks/replace-uv-with-pip-in-python-image-advice.md` (the decision and the new rule)

## BLUF

Replace every `uv` call in the image build, the entry scripts and `make update-pins` with pip, per
runClaudeInContainer `tasks/reference/python-coding-standard.md` ("Pin direct dependencies"):
`pip install --force-reinstall -c constraints.txt` for packages, plain `pip install --no-deps
--no-index --no-build-isolation -e python` for the `epix` package, and `update-pins` as a
`pip freeze` of a clean venv. Done means no `uv` in the build, and the image and `make test` pass.

## Context

- uv sites: the venv layer in `Dockerfile` (with `UV_LINK_MODE`), the baked editable install,
  `entrypoint/shell.sh`, `entrypoint/jupyter.sh`, the `update-pins` recipe, `uv` in
  `entrypoint/01-install-base.sh`, and `uv --version` in `tools/verify_image.sh`.
- Docs: `CLAUDE.md` (the image paragraph) and `README.md`.
- No CI workflow, so the check is `make image`, `make test` and `tools/verify_image.sh`.
