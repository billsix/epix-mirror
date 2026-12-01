#!/usr/bin/env bash
# check_headers.sh -- every header in include/epix/ compiles on its own, and every
# header has an include guard. Run from anywhere, in the container or on a host with
# g++ (`make test` runs it):
#
#   bash tools/check_headers.sh
#
# A header that needs another to be included first works only while epix.h happens to
# list it after that one. Each header is compiled alone with -fsyntax-only; every
# header is checked, and exit is nonzero if any failed or if none was found.
set -u
cd "$(dirname "$0")/../include/epix" || exit 2
status=0
checked=0
log=$(mktemp) || exit 2
trap 'rm -f "$log"' EXIT

for header in *.h; do
    [ -f "$header" ] || continue
    checked=$((checked + 1))
    if ! g++ -std=c++20 -fsyntax-only -Wall -Wextra -I. -x c++ "$header" 2>"$log"; then
        echo "FAIL $header: does not compile alone"
        grep -m2 'error' "$log" | sed 's/^/      | /'
        status=1
    fi
    if ! grep -q '^#ifndef EPIX_' "$header" && ! grep -q '^#pragma once' "$header"; then
        echo "FAIL $header: no include guard"
        status=1
    fi
done

echo "headers: $checked checked"
if [ "$checked" -eq 0 ]; then
    echo "check_headers: no headers found in include/epix" >&2
    status=1
fi
exit "$status"
