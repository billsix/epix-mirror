# Add `image-export` and `image-import` Makefile targets

**Done:** 2026-06-16 (created 2026-06-13)

## What was asked

Add the targets that save the built image to a tar and load one back, so an image can be
moved to a machine with no network or kept as a known-good build. It was part of giving
every project of the container template the same pair (the "Makefile contract" of
github.com/billsix/runClaudeInContainer); github.com/billsix/modelviewprojection was the
one project that had them.

## What was done

```make
.PHONY: image-export
image-export: ## export the OCI image to a timestamped tar in the repo root
	$(CONTAINER_CMD) save $(CONTAINER_NAME) -o $(CONTAINER_NAME)-$(shell date +%m-%d-%Y_%H-%M-%S).tar

.PHONY: image-import
image-import: ## import an OCI image tar: make image-import FILE=foo.tar
	$(CONTAINER_CMD) load -i $(FILE)
```

`epix-*.tar` is in `.gitignore` and in `.dockerignore`.

## Decisions

- **`$(CONTAINER_CMD)`, `.PHONY` and the ignore pattern** are improvements on the copy
  this was modelled on, which named `podman` outright, declared neither target phony and
  did not ignore the tar.
- **`image-export` does not depend on `image`.** Saving needs the image to exist;
  without the prerequisite it fails plainly when there is none, where with it a long
  build would start unasked.
- **Nested podman needs nothing extra:** `save` and `load` start no container.
