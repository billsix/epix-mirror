#!/usr/bin/env bash
# prove.sh -- show that the port check compares an oracle and a port built from the
# same libepix, and that `make test` fails when it should. Run from anywhere in the
# repository, outside the container (it drives `make`), with a clean src/ and
# notebooks/:
#
#   bash tasks/adhoc/verification-same-libepix-saved-port-sweep-and-make-test/prove.sh
#
# It edits src/eepic.cc and notebooks/koch.py and restores both on exit. Every step
# runs; exit is nonzero if any step did not behave as expected.
set -u
cd "$(git rev-parse --show-toplevel)" || exit 2

# The harness as it was before this task: its oracle always links the installed copy.
BEFORE=092ec0a
OLD_HARNESS=build/verify_ports_before.py

status=0
restore() {
    git checkout -- src/eepic.cc notebooks/koch.py
    rm -f "$OLD_HARNESS"
}
trap restore EXIT

# expect DESCRIPTION WANTED_EXIT PATTERN COMMAND...: run COMMAND; it must exit
# WANTED_EXIT ("nonzero" for any failure) and print a line matching PATTERN.
expect() {
    local description=$1 wanted=$2 pattern=$3 output actual verdict=ok
    shift 3
    output=$("$@" 2>&1)
    actual=$?
    case $wanted in
        nonzero) [ "$actual" -ne 0 ] || verdict=WRONG ;;
        *) [ "$actual" -eq "$wanted" ] || verdict=WRONG ;;
    esac
    grep -q -- "$pattern" <<<"$output" || verdict=WRONG
    echo "[$verdict] $description (exit $actual, wanted $wanted)"
    grep -- "$pattern" <<<"$output" | head -3 | sed 's/^/        /'
    if [ "$verdict" != ok ]; then
        status=1
        tail -15 <<<"$output" | sed 's/^/      | /'
    fi
}

# -o image: shell-exec depends on the image target, and rebuilding the image here
# would copy the edited library into it, so the installed copy would be edited too.
in_container() { make --no-print-directory -o image shell-exec CMD="$1"; }

echo "## 1. edit the library so every figure's output changes, and rebuild"
sed -i 's|\\\\end{picture}%"|\\\\end{picture}% edited library"|' src/eepic.cc
git diff --stat -- src/eepic.cc | tail -1
expect "make build with the edited library" 0 "wrote python/epix/_epix.pyi" make --no-print-directory build
mkdir -p build && git show "$BEFORE:build-aux/verify_ports.py" >"$OLD_HARNESS"

echo "## 2. the old harness compares the edited port with the installed, unedited oracle"
expect "old harness, koch" nonzero "koch: FAIL (eepic mismatch)" \
    in_container "python3 $OLD_HARNESS koch"

echo "## 3. the new harness builds the oracle from the edited library too"
expect "new harness, koch" 0 "koch: PASS (libepix: /epix/build/libepix.a)" \
    in_container "python3 build-aux/verify_ports.py koch"

echo "## 4. make test under the edit: every port passes against the edited oracle"
expect "make test, edited library" 0 "ports: 79/79 identical" make --no-print-directory test

echo "## 5. an extension older than its source is a failure, in both checks"
touch python/epix/_epix.cc
expect "new harness, stale extension" nonzero "is older than /epix/python/epix/_epix.cc" \
    in_container "python3 build-aux/verify_ports.py koch"
expect "check_stub, stale extension" 2 "is older than python/epix/_epix.cc" \
    in_container "bash tools/check_stub.sh"

echo "## 6. a port that really differs fails make test (which relinks the extension first)"
sed -i 's/for i in range(1, 5):/for i in range(1, 4):/' notebooks/koch.py   # three panels, not four
git diff --stat -- notebooks/koch.py | tail -1
expect "make test, koch altered" nonzero "ports: 78/79 identical" make --no-print-directory test
expect "new harness names the port" nonzero "koch: FAIL (eepic mismatch" \
    in_container "python3 build-aux/verify_ports.py koch"

echo "## 7. restore, rebuild, and the gate is green again"
restore
expect "make test, restored tree" 0 "## result: PASS" make --no-print-directory test

echo "## proof: $([ "$status" -eq 0 ] && echo "all steps as expected" || echo "SOME STEP WRONG")"
exit "$status"
