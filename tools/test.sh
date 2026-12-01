#!/usr/bin/env bash
# test.sh -- the repository's test gate. `make test` builds the library and the
# extension, then runs this in the container; by hand, after `make build`:
#
#   make shell-exec SCRIPT=tools/test.sh
#
# Six checks, each run whatever the others did; exit is nonzero if any failed:
#   1. every port: build-aux/verify_ports.py NAME, one process per port (run in
#      parallel), for each notebook that has a sample of the same name;
#   2. tests/regressions.cc, one case per bug fixed in libepix, compiled against the
#      library the ports were checked with;
#   3. tools/check_stub.sh: the committed type stub matches the built extension;
#   4. tools/check_headers.sh: every header of include/epix/ compiles on its own;
#   5. ty check: the Python of python/, notebooks/, tools/ and build-aux/ type-checks;
#   6. tools/one_process_check.py all: every notebook drawn in one process matches
#      the same notebook drawn alone.
# Needs g++, libepix and the extension only, so it runs on the lean image too.
set -u
export VIRTUAL_ENV_DISABLE_PROMPT=1
[ -f /venv/bin/activate ] && source /venv/bin/activate
cd "$(dirname "$0")/.." || exit 2
status=0

echo "## ports (byte-identity with the C++ samples)"
# A port is a notebook with a sample of the same name. hello.py has one too, but it
# only displays samples/hello.xp (epix.show) and builds no figure of its own.
ports=()
shopt -s nullglob
for notebook in notebooks/*.py; do
    name=$(basename "$notebook" .py)
    if [ "$name" != hello ] && { [ -f "samples/$name.xp" ] || [ -f "samples/$name.flx" ]; }; then
        ports+=("$name")
    fi
done
shopt -u nullglob
# One process per port, several at a time: a port's cost is compiling its oracle.
results=$(mktemp) || exit 2
trap 'rm -f "$results"' EXIT
printf '%s\n' "${ports[@]}" \
    | xargs -r -P "$(nproc)" -I{} python3 build-aux/verify_ports.py {} \
    | tee "$results"
[ "${PIPESTATUS[1]}" -eq 0 ] || status=1
passed=$(grep -c ': PASS' "$results")
echo "ports: $passed/${#ports[@]} identical (${SECONDS}s)"
[ "$passed" -eq "${#ports[@]}" ] || status=1
if [ "${#ports[@]}" -eq 0 ]; then
    echo "test: no ports found under notebooks/ and samples/" >&2
    status=1
fi

echo "## regressions (one case per bug fixed in libepix)"
# The library entrypoint/build_py.sh links the extension against; the headers are the
# tree's own, since the cases reach classes the installed epix.h leaves out.
if [ -f build/libepix.a ] && [ -f build/epix.h ]; then
    library=build/libepix.a
else
    library=/usr/local/lib64/epix/libepix.a
fi
regressions=$(mktemp) || exit 2
trap 'rm -f "$results" "$regressions"' EXIT
if g++ -std=c++20 -Iinclude/epix tests/regressions.cc "$library" -lm -o "$regressions"; then
    "$regressions" || status=1
else
    status=1
fi

echo "## type stub"
bash tools/check_stub.sh || status=1

echo "## headers (each compiles alone)"
bash tools/check_headers.sh || status=1

echo "## Python types"
ty check python notebooks tools build-aux || status=1

started=$SECONDS
echo "## one process (reset_state covers all global state)"
python3 tools/one_process_check.py all || status=1
echo "one process: $((SECONDS - started))s"

echo "## result: $([ "$status" -eq 0 ] && echo PASS || echo FAIL)"
exit "$status"
