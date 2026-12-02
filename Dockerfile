FROM registry.fedoraproject.org/fedora:45

# Optional-feature flags. Each defaults to 0 so a bare `podman build` is lean; the
# Makefile passes the real values (1 by default, 0 under `make image MINIMAL_IMAGE=1`).
#   BUILD_DOCS  -- the figure-rendering stack (TeX-Live, ghostscript, ImageMagick):
#                 `make examples`/`examples-anim` and the notebooks' inline PNGs.
#   USE_JUPYTER -- JupyterLab + jupytext + ipykernel: `make jupyter`/`notebooks`.
# Neither is needed to build libepix, the drivers, or the Python extension, nor by the
# gates (`make test`, `make sanitize`).
ARG BUILD_DOCS=0
ARG USE_JUPYTER=0

# Keep the dnf package cache across builds (BuildKit cache mounts), so iterating
# on this file doesn't re-download the (large) TeX-Live stack every time. The cache
# mount is build plumbing only: the installed packages land in committed layers, so
# an exported image is self-contained.
RUN --mount=type=cache,target=/var/cache/libdnf5 \
    --mount=type=cache,target=/var/lib/dnf \
    echo "keepcache=True" >> /etc/dnf/dnf.conf && \
    dnf upgrade -y

# Shell dotfiles (.extrabashrc: prompt + the format-on-exit hook).
COPY entrypoint/dotfiles/ /root/

# System packages: per-group, host-runnable scripts (see each script's header for
# what the group is and why). 01 = build + Python + format toolchain, always;
# 02 = the TeX/ghostscript/ImageMagick rendering stack, only when BUILD_DOCS=1.
# The scripts are bind-mounted for this RUN only: nothing in the finished image
# runs them, and a mount keys the layer on each script's content, one per mount.
RUN --mount=type=bind,source=entrypoint/01-install-base.sh,target=/usr/local/bin/01-install-base.sh \
    --mount=type=bind,source=entrypoint/02-install-render.sh,target=/usr/local/bin/02-install-render.sh \
    --mount=type=cache,target=/var/cache/libdnf5 \
    --mount=type=cache,target=/var/lib/dnf \
    /usr/local/bin/01-install-base.sh && \
    if [ "$BUILD_DOCS" = "1" ]; then /usr/local/bin/02-install-render.sh ; fi

# Python environment: a venv at /venv (--system-site-packages, so it also sees the
# dnf-installed setuptools/wheel/ruff), populated with pip. The entry scripts that need
# Python activate it. Deps land in the committed /venv layer (the pip cache mount only
# speeds rebuilds), so an exported image runs offline.
#   nanobind (always): headers + nb_combined.cpp for the extension build
#     (entrypoint/build_py.sh) -- part of the `make build` gate.
#   jupyterlab/jupytext/ipython/ipykernel (USE_JUPYTER=1): the notebook front-end.
# JupyterLab tweaks (same as geometricalgebra / modelviewprojection):
#   jupytext-config set-default-viewer python: a .py (jupytext percent) file opens as a
#     notebook by default.
#   labextension disable ...announcements: no "news"/update banners. --level=user
#     writes /root/.jupyter/labconfig/, read under any prefix.
# Every version comes from constraints.txt (`make update-pins` regenerates it), so a
# rebuild installs the same set. --force-reinstall gives /venv its own copy of every
# package even where a dnf python3-* package is visible through --system-site-packages
# (without it pip writes no /venv/bin script for those). pip's check for a newer pip
# needs the network, and the entry scripts run offline.
ENV PIP_DISABLE_PIP_VERSION_CHECK=1
RUN --mount=type=bind,source=constraints.txt,target=/tmp/constraints.txt \
    --mount=type=cache,target=/root/.cache/pip \
    python3 -m venv --system-site-packages /venv/ && \
    export VIRTUAL_ENV_DISABLE_PROMPT=1 && \
    source /venv/bin/activate && \
    pip install --force-reinstall -c /tmp/constraints.txt nanobind && \
    if [ "$USE_JUPYTER" = "1" ]; then \
      pip install --force-reinstall -c /tmp/constraints.txt \
        jupyterlab jupytext ipython ipykernel && \
      jupytext-config set-default-viewer python && \
      jupyter labextension disable --level=user "@jupyterlab/apputils-extension:announcements" ; \
    fi && \
    echo "source ~/.extrabashrc" >> ~/.bashrc && \
    echo "elaps --pdf samples/hello.xp" >> ~/.bash_history && \
    echo "/build.sh" >> ~/.bash_history && \
    echo "/usr/local/bin/jupyter.sh # JupyterLab on http://127.0.0.1:8888/lab" >> ~/.bash_history

# Whole source tree (trimmed by .dockerignore).  At runtime `make shell`/`build`
# bind-mount the live host tree over /epix, so this copy only feeds the two
# in-image installs below.  Placed after the slow layers so editing source doesn't
# re-run them.
COPY . /epix

# Build + install with Meson so epix/elaps/flix/laps land on PATH (plus the lib,
# headers, epix-lib.sh, man pages, samples, and epix.info).  The printable LaTeX
# manual stays off by default (-Dmanual), so it is NOT built here.  Out-of-source
# build in /tmp/build; nothing is left in /epix.
RUN cd /epix && \
    meson setup /tmp/build --prefix=/usr/local -Dwerror=true && \
    meson install -C /tmp/build && \
    rm -rf /tmp/build

# Sanitizer gate (RUN_SANITIZERS=1; `make image` sets it, a bare `podman build` skips
# it). entrypoint/sanitizer_gate.sh builds libepix twice more in scratch directories,
# under UBSan in trap mode and under ASan, and runs every figure of samples/ and doc/
# against each; undefined behaviour or a memory error in any of them fails the image.
# The libepix installed above is not instrumented. After the install, so a failure
# here is plainly the gate's.
ARG RUN_SANITIZERS=0
RUN if [ "$RUN_SANITIZERS" = "1" ]; then /epix/entrypoint/sanitizer_gate.sh /epix ; fi

# The project's own Python package, installed EDITABLE into the venv, offline,
# from the fixed path /epix/python. At runtime the bind mount shadows this copy at
# the same path, so host edits (and the _epix*.so that `make py-ext` builds into
# python/epix/) are what `import epix` sees; shell.sh/jupyter.sh re-run this same
# idempotent install on entry.
RUN source /venv/bin/activate && cd /epix && \
    pip install --no-deps --no-index --no-build-isolation -e python

COPY entrypoint/entrypoint.sh /entrypoint.sh
ENTRYPOINT ["/entrypoint.sh"]

# mdformat, the Markdown formatter `make format-markdown` runs (entrypoint/format-markdown.sh),
# in its own pinned venv: github.com/billsix/runClaudeInContainer
# tasks/reference/soft-line-length.md.
RUN --mount=type=bind,source=entrypoint/install-mdformat.sh,target=/usr/local/bin/install-mdformat.sh \
    --mount=type=bind,source=entrypoint/mdformat-requirements.txt,target=/usr/local/bin/mdformat-requirements.txt \
    /usr/local/bin/install-mdformat.sh
