#!/usr/bin/env bash
# verify_image.sh -- smoke test of a freshly built image (`make test` is the full
# gate): the venv is active and `epix` imports from the live mount; the byte-identity
# harness PASSes on a sample of ports; the committed type stub matches the extension;
# on an image with JupyterLab, the two JupyterLab settings are baked. Run from the repo
# root inside the image (`make build` first, so the extension exists):
#   make shell-exec SCRIPT=tools/verify_image.sh
# Every step runs; exit is nonzero if any failed. The lean image (USE_JUPYTER=0) has no
# JupyterLab, so the JupyterLab steps are skipped there, and say so.
status=0

echo "## environment"
which python
python -c 'import epix, sys; print("epix from", epix.__file__); print("prefix", sys.prefix)' || status=1
pip --version || status=1
ruff --version || status=1

echo "## byte-identity harness (sample)"
for n in cube koch lorenz steiner stereo_proj plotting3 tori decorate; do
    python3 build-aux/verify_ports.py "$n" || status=1
done

echo "## type stub"
bash tools/check_stub.sh || status=1

echo "## jupyter"
if command -v jupyter >/dev/null 2>&1; then
    jupyter lab --version || status=1
    # A .py (jupytext percent) file opens as a notebook.
    jupytext-config list-default-viewer | grep python || status=1
    # The announcements extension (news and update banners) is disabled.
    grep announcements /root/.jupyter/labconfig/page_config.json || status=1
else
    echo "skipped: this image has no JupyterLab (USE_JUPYTER=0)"
fi

echo "## result: $status"
exit $status
