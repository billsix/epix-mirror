#!/usr/bin/env bash
# check.sh -- the output half of the ownership task's inner loop (leaks.sh is the other half). Run in the container from the
# repository root (make -o image shell-exec SCRIPT=tasks/adhoc/fix-leaks-and-move-ownership-to-unique-ptr/check.sh,
# with ARGS in the environment of the caller as CHECK_ARGS, or directly: bash check.sh [baseline]):
#
#   1. rebuild build/libepix.a from the sources as they are;
#   2. compile and run tests/regressions.cc against it;
#   3. compile every samples/ and doc/ figure against it and save each one's eepic
#      under build/snapshots/current/ (two frames per .flx);
#   4. with the argument `baseline`, copy that to build/snapshots/baseline/; otherwise
#      list the figures whose eepic differs from the baseline.
# With the argument `quick`, stop after step 2.
#
# Exit is nonzero if the library does not build or a regression case fails. A changed
# figure is reported, not failed: a bug fix may change output on purpose.
set -u
cd "$(dirname "$0")/../../.." || exit 2
status=0
SNAP=build/snapshots

meson compile -C build >build/compile.log 2>&1 || { tail -30 build/compile.log; exit 1; }

g++ -std=c++20 -g -Wall -Wextra -Iinclude/epix tests/regressions.cc build/libepix.a -lm -o build/regressions \
    && ./build/regressions || status=1

[ "${1:-}" = quick ] && exit "$status"

# one_figure SOURCE: write SOURCE's eepic (timestamp lines removed) under $SNAP/current.
one_figure() {
    local source=$1 scratch extra=() frames frame out
    out="$SNAP/current/$(dirname "$source")/$(basename "$source")"
    scratch=$(mktemp -d) || return 2
    [ -f "${source%.*}.cc" ] && extra=("${source%.*}.cc")
    if ! g++ -std=c++20 -DEPIX_FMT_EEPIC -Ibuild -I"$(dirname "$source")" -x c++ "$source" \
        "${extra[@]}" -x none build/libepix.a -lm -o "$scratch/bin" 2>"$scratch/log"; then
        echo "does not compile" >"$out.eepic"
    else
        case $source in
            *.flx) frames=("0 4" "2 4") ;;
            *) frames=("") ;;
        esac
        for frame in "${frames[@]}"; do
            # shellcheck disable=SC2086  # $frame is zero or two arguments
            (cd "$scratch" && ./bin $frame 2>&1) | grep -v 'Generated\|Automatically'
            echo "exit ${PIPESTATUS[0]}"
        done >"$out.eepic"
    fi
    rm -rf "$scratch"
}
export -f one_figure
export SNAP

rm -rf "$SNAP/current"
mkdir -p "$SNAP/current/samples" "$SNAP/current/doc"
printf '%s\n' samples/*.xp samples/*.flx doc/*.xp | xargs -P "$(nproc)" -I{} bash -c 'one_figure "$1"' _ {}
echo "figures: $(find "$SNAP/current" -name '*.eepic' | wc -l) snapshots"

if [ "${1:-}" = baseline ]; then
    rm -rf "$SNAP/baseline"
    cp -r "$SNAP/current" "$SNAP/baseline"
    echo "baseline saved"
else
    changed=$(diff -rq "$SNAP/baseline" "$SNAP/current" | sed 's/^/  /')
    echo "changed figures: $(grep -c . <<<"$changed")"
    [ -n "$changed" ] && echo "$changed"
fi
exit "$status"
