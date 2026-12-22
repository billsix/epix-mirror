# Makefile -- containerized build/run wrapper for ePiX.
#
# Invoke as:   make <target>     (make help for the list)
# This is NOT the project build (ePiX builds with Meson: meson setup build).
# It's a thin convenience wrapper that drives the Meson build inside a Fedora
# `podman` image, so you don't need the toolchain on your host.
#
# Pattern: the host stays clean, all toolchain lives in a pinned OCI image, and
# this file is a thin UX layer over `podman run`.

.DEFAULT_GOAL := help

# This wrapper drives heavy, ordered `podman run` steps; never parallelize them
# (e.g. `build: lib py-ext` must run lib before py-ext links its output).
.NOTPARALLEL:

CONTAINER_CMD  ?= $(shell command -v podman >/dev/null 2>&1 && echo podman || echo docker)
CONTAINER_NAME = epix

# Optional-feature flags. Full image by default; a LEAN image is opt-in with
# MINIMAL_IMAGE=1, which flips each feature OFF -- `make image MINIMAL_IMAGE=1` drops the
# TeX-Live/ghostscript/ImageMagick rendering stack (BUILD_DOCS) and JupyterLab (USE_JUPYTER),
# neither of which the gates need (`make test` and `make sanitize` run on g++ + libepix +
# nanobind). MINIMAL_IMAGE is a BUILD-CONTENT signal and is deliberately
# SEPARATE from NESTED_PODMAN (a RUN-capability signal, used only by PODMAN_RUN_FLAGS below):
# the sandbox does NOT auto-set MINIMAL_IMAGE, so a nested `make image` builds the full image
# unless you ask for lean. Override a single flag too (`make image MINIMAL_IMAGE=1 BUILD_DOCS=1`).
# A bare `podman build` stays lean regardless (each Dockerfile ARG defaults to 0).
# Convention: runClaudeInContainer tasks/reference/minimal-nested-images.md.
BUILD_DOCS  ?= $(if $(filter 1,$(MINIMAL_IMAGE)),0,1)
USE_JUPYTER ?= $(if $(filter 1,$(MINIMAL_IMAGE)),0,1)

# The sanitizer gate (entrypoint/sanitizer_gate.sh: every figure under UBSan in trap mode
# and under ASan) runs during `make image`, which fails on any finding; RUN_SANITIZERS=0
# skips it. A bare `podman build` skips it too (the Dockerfile ARG defaults to 0).
RUN_SANITIZERS ?= 1

# Host folder for rendered examples; bind-mounted into the container at /output.
OUTPUT_DIR ?= $(CURDIR)/output

# Extra flags for every container `run`. Auto-set when running nested inside a
# runClaudeInContainer/runCrushInContainer sandbox (which exports NESTED_PODMAN=1,
# making --cgroups=disabled apply so podman-in-podman works); empty — and
# byte-identical behavior — on a normal host. Overridable:
#   make shell PODMAN_RUN_FLAGS='--cgroups=disabled --network=host'
# On `run` lines only, never `build` (podman build rejects --cgroups). Convention:
# runClaudeInContainer tasks/reference/nested-podman-design.md.
# Only where the cgroup tree is read-only (an older host stack); elsewhere a nested run keeps
# its cgroup, so --memory, --cpus, --pids-limit and podman stats work.
PODMAN_RUN_FLAGS   ?= $(if $(filter 1,$(NESTED_PODMAN)),$(if $(shell test -w /sys/fs/cgroup/cgroup.subtree_control || echo ro),--cgroups=disabled))
PODMAN_BUILD_FLAGS ?=

# Passed through to the render scripts.
RENDER ?=     # examples:       empty => .eepic only;  pdf => also render PDF
FMT    ?=     # examples-anim:  empty => mng;          gif => animated GIF

# Optional host-file bind mounts -- included only when the file exists, so this
# never breaks on a machine that lacks them.  readlink -f resolves dotfile
# symlink farms; :Z is the SELinux relabel.
GITCONFIG_REAL  := $(shell readlink -f $(HOME)/.gitconfig 2>/dev/null)
GITCONFIG_MOUNT := $(shell [ -f "$(GITCONFIG_REAL)" ] && echo "-v $(GITCONFIG_REAL):/root/.gitconfig:Z")
TMUX_REAL       := $(shell readlink -f $(HOME)/.tmux.conf 2>/dev/null)
TMUX_MOUNT      := $(shell [ -f "$(TMUX_REAL)" ] && echo "-v $(TMUX_REAL):/root/.tmux.conf:Z")

# Live source tree + entrypoint scripts, bind-mounted so script edits take
# effect without an image rebuild.
SRC_MOUNT = -v $(CURDIR):/epix:Z
SCRIPT_MOUNTS = \
	-v $(CURDIR)/entrypoint/shell.sh:/shell.sh:Z \
	-v $(CURDIR)/entrypoint/build.sh:/build.sh:Z \
	-v $(CURDIR)/entrypoint/examples.sh:/examples.sh:Z \
	-v $(CURDIR)/entrypoint/examples-anim.sh:/examples-anim.sh:Z \
	-v $(CURDIR)/entrypoint/format.sh:/format.sh:Z \
	-v $(CURDIR)/entrypoint/jupyter.sh:/usr/local/bin/jupyter.sh:Z

RUN = $(CONTAINER_CMD) run --rm $(PODMAN_RUN_FLAGS) --entrypoint /bin/bash

# `shell` and `shell-exec` share ONE flag block so the batch twin can never drift
# from the interactive shell (scoped to this pair only). Convention:
# github.com/billsix/runClaudeInContainer, tasks/archive/2026/08/29/add-shell-exec-target.md.
SHELL_RUN_FLAGS = \
	--entrypoint /bin/bash \
	$(SRC_MOUNT) $(SCRIPT_MOUNTS) \
	$(GITCONFIG_MOUNT) $(TMUX_MOUNT)

# In-container repo mount path (matches SRC_MOUNT: -v $(CURDIR):/epix).
REPO_MOUNT = /epix

# shell-exec payload: cd to the repo root (independent of shell.sh's own cd), then
# run the inline CMD, else the repo-relative SCRIPT. Prefers CMD when both are set.
SHELL_EXEC_ARGS = -c 'cd $(REPO_MOUNT) && $(if $(CMD),$(CMD),exec bash $(SCRIPT))'

# First line of a target that runs in the image and must not build it: say what to run
# when the image is absent. (A prerequisite on `image` would re-run `podman build` on every
# use, and nested that can be the whole build; it would also copy the working tree into the
# image and install from it.)
REQUIRE_IMAGE = @$(CONTAINER_CMD) image exists $(CONTAINER_NAME) || \
	{ echo "no '$(CONTAINER_NAME)' image: run 'make image' first"; exit 2; }

.PHONY: all
all: image shell ## Build the image, then drop into a shell

.PHONY: image
image: ## Build the OCI image (full; MINIMAL_IMAGE=1 for lean -- see the flag block)
	$(CONTAINER_CMD) build $(PODMAN_BUILD_FLAGS) \
		--build-arg BUILD_DOCS=$(BUILD_DOCS) \
		--build-arg USE_JUPYTER=$(USE_JUPYTER) \
		--build-arg RUN_SANITIZERS=$(RUN_SANITIZERS) \
		-t $(CONTAINER_NAME) .

.PHONY: shell
shell: ## Interactive dev shell (live tree bind-mounted; epix/elaps/flix on PATH)
	$(CONTAINER_CMD) run --rm $(PODMAN_RUN_FLAGS) -it $(SHELL_RUN_FLAGS) $(CONTAINER_NAME) /shell.sh

.PHONY: shell-exec
shell-exec: ## Run a script/command in the shell env (no TTY): make shell-exec SCRIPT=path | CMD='...'
	$(if $(strip $(SCRIPT)$(CMD)),,$(error usage: make shell-exec SCRIPT=<repo-relative path> | CMD="..."))
	$(REQUIRE_IMAGE)
	$(CONTAINER_CMD) run --rm $(PODMAN_RUN_FLAGS) $(SHELL_RUN_FLAGS) $(CONTAINER_NAME) /shell.sh $(SHELL_EXEC_ARGS)

.PHONY: lib
lib: ## Build libepix.a + driver scripts (meson) from the bind-mounted sources
	$(RUN) \
		$(SRC_MOUNT) $(SCRIPT_MOUNTS) \
		$(CONTAINER_NAME) /build.sh

.PHONY: build
build: lib py-ext ## Full build: libepix.a + the Python extension (reflects edited sources)

# Depends on `build`, so the oracle and the extension both come from the sources as they
# are now (tools/test.sh says what runs). Not on `image`: nested, that would rebuild it.
.PHONY: test
test: build ## Run every check: all ports against their C++ samples, the type stub, the one-process check
	$(CONTAINER_CMD) run --rm $(PODMAN_RUN_FLAGS) $(SHELL_RUN_FLAGS) $(CONTAINER_NAME) /shell.sh \
		-c 'cd $(REPO_MOUNT) && exec bash tools/test.sh'

.PHONY: type-check
type-check: ## Type-check the Python (ty): the package, the notebooks, tools/ and build-aux/
	$(CONTAINER_CMD) run --rm $(PODMAN_RUN_FLAGS) $(SHELL_RUN_FLAGS) $(CONTAINER_NAME) /shell.sh \
		-c 'cd $(REPO_MOUNT) && ty check python notebooks tools build-aux'

.PHONY: examples
examples: ## Render samples/+doc/ figures -> $(OUTPUT_DIR) (.eepic; add RENDER=pdf for PDF)
	mkdir -p $(OUTPUT_DIR)
	$(RUN) \
		$(SRC_MOUNT) $(SCRIPT_MOUNTS) \
		-v $(OUTPUT_DIR):/output:Z \
		-e RENDER=$(RENDER) \
		$(CONTAINER_NAME) /examples.sh

.PHONY: examples-anim
examples-anim: ## Render .flx animations -> $(OUTPUT_DIR)/anim (FMT=mng|gif)
	mkdir -p $(OUTPUT_DIR)
	$(RUN) \
		$(SRC_MOUNT) $(SCRIPT_MOUNTS) \
		-v $(OUTPUT_DIR):/output:Z \
		-e FMT=$(FMT) \
		$(CONTAINER_NAME) /examples-anim.sh

.PHONY: py-ext
py-ext: ## Build the nanobind extension (_epix*.so); links build/libepix.a if present, else installed
	$(RUN) \
		$(SRC_MOUNT) \
		-v $(CURDIR)/entrypoint/build_py.sh:/build_py.sh:Z \
		-e EPIX_WERROR=1 \
		$(CONTAINER_NAME) /build_py.sh

.PHONY: sanitize
sanitize: ## Sanitizer gate on the live tree: every samples/ + doc/ figure under UBSan (trap) and ASan
	$(RUN) \
		$(SRC_MOUNT) \
		$(CONTAINER_NAME) $(REPO_MOUNT)/entrypoint/sanitizer_gate.sh

.PHONY: jupyter
# -it: JupyterLab runs in the foreground until Ctrl-C. The port is published on the
# host's loopback address only: the server has no token and runs as root in the container.
jupyter: py-ext ## Launch JupyterLab (http://127.0.0.1:8888/lab) with the epix package; builds the extension first
	$(RUN) -it \
		$(SRC_MOUNT) $(SCRIPT_MOUNTS) \
		-p 127.0.0.1:8888:8888 \
		$(CONTAINER_NAME) /usr/local/bin/jupyter.sh

.PHONY: notebooks
notebooks: ## Convert notebooks/*.py (jupytext percent) to .ipynb
	$(RUN) \
		$(SRC_MOUNT) \
		-v $(CURDIR)/entrypoint/percentToIpynb.sh:/usr/local/bin/percentToIpynb.sh:Z \
		$(CONTAINER_NAME) /usr/local/bin/percentToIpynb.sh

.PHONY: format
format: ## Format C++ (clang-format) + Python (ruff) in place
	$(RUN) \
		$(SRC_MOUNT) \
		-v $(CURDIR)/entrypoint/format.sh:/format.sh:Z \
		$(CONTAINER_NAME) /format.sh
	$(MAKE) format-markdown

.PHONY: update-pins
update-pins: ## (container, network) re-resolve constraints.txt, the image's pinned Python versions
	$(REQUIRE_IMAGE)
	$(RUN) $(SRC_MOUNT) $(CONTAINER_NAME) \
		-c 'cd $(REPO_MOUNT) && \
			python3 -m venv /tmp/lock && \
			/tmp/lock/bin/pip install --quiet -r entrypoint/image-requirements.in && \
			{ echo "# Generated by make update-pins (pip freeze of a clean venv). Do not edit."; \
			  /tmp/lock/bin/pip freeze --all | grep -v "^pip=="; } > constraints.txt'

.PHONY: clean
clean: ## Remove the host $(OUTPUT_DIR) folder
	rm -rf $(OUTPUT_DIR)

.PHONY: image-export
image-export: ## export the OCI image to a timestamped tar in the repo root
	$(CONTAINER_CMD) save $(CONTAINER_NAME) -o $(CONTAINER_NAME)-$(shell date +%m-%d-%Y_%H-%M-%S).tar

.PHONY: image-import
image-import: ## import an OCI image tar: make image-import FILE=foo.tar
	$(CONTAINER_CMD) load -i $(FILE)

# Lists each target whose line carries a "## description" comment, such as
# "image: ## Build the image". The pattern matches a target name (letters, digits,
# "_", "-") and a colon, then "## " and the text; awk splits each match at
# ":...## " into the name and the description.
.PHONY: help
help:
	@grep --extended-regexp '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-16s\033[0m %s\n", $$1, $$2}'

.PHONY: format-markdown
format-markdown: image ## Rewrap the repo's Markdown to 88 columns (mdformat in the image; .mdformat.toml)
	$(CONTAINER_CMD) run $(PODMAN_RUN_FLAGS) --rm --entrypoint /bin/bash \
		-v $(CURDIR):/markdown:z -w /markdown $(CONTAINER_NAME) \
		entrypoint/format-markdown.sh
