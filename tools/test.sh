#!/usr/bin/env bash
# test.sh -- the repository's test gate. `make test` builds the library and the
# extension, then runs this in the container; by hand, after `make build`:
#
#   make shell-exec SCRIPT=tools/test.sh
#
# Three checks, each run whatever the others did; exit is nonzero if any failed:
#   1. every port: build-aux/verify_ports.py NAME, one process per port (run in
#      parallel), for each notebook that has a sample of the same name;
#   2. tools/check_stub.sh: the committed type stub matches the built extension;
#   3. tools/one_process_check.py all: every notebook drawn in one process matches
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

echo "## type stub"
bash tools/check_stub.sh || status=1

started=$SECONDS
echo "## one process (reset_state covers all global state)"
python3 tools/one_process_check.py all || status=1
echo "one process: $((SECONDS - started))s"

echo "## result: $([ "$status" -eq 0 ] && echo PASS || echo FAIL)"
exit "$status"
