#!/usr/bin/env bash
# sanitizer_gate.sh -- build libepix under UndefinedBehaviorSanitizer (trap mode) and
# under AddressSanitizer, then compile and run against each: every figure in samples/
# and doc/, build-aux/asan_smoke.cc and tests/regressions.cc. A program that traps
# (undefined behaviour) or that ASan aborts (a memory error) fails the gate. Run by the
# image build when RUN_SANITIZERS=1 (`make image` sets it) and by `make sanitize`.
#
#   sanitizer_gate.sh [SOURCE_DIR]      SOURCE_DIR defaults to this script's repository
#
# The sanitized builds go to scratch directories; the installed libepix and the Python
# extension are not instrumented. The ASan run includes LeakSanitizer, so memory a
# program allocated and can no longer reach when it exits fails the gate too; libepix's
# global state is still reachable then, and is not reported. Every figure runs under
# both sanitizers; exit is nonzero if any failed.
set -u
SRC=$(cd "${1:-$(dirname "$0")/..}" && pwd) || exit 2
WORK=$(mktemp -d) || exit 2
trap 'rm -rf "$WORK"' EXIT
status=0

# Figures that cannot run as they stand, each with its reason. They are skipped under
# both sanitizers.
#   samples/histogram.xp: reads samples/binom.dat, which the repository does not have.
SKIP=" samples/histogram.xp "

# one_figure MODE FLAGS SOURCE: compile SOURCE against the MODE build and run it.
# Prints one line, "ok"/"FAIL", and returns nonzero on a failure.
one_figure() {
    local mode=$1 flags=$2 source=$3
    local name=${source#"$SRC"/} build="$WORK/$mode" scratch extra=() frames
    scratch=$(mktemp -d -p "$WORK") || return 2
    # A sample may ship an implementation file beside it (std_F.xp + std_F.cc).
    case $source in
        *.xp | *.flx) [ -f "${source%.*}.cc" ] && extra=("${source%.*}.cc") ;;
    esac
    # $build has the generated epix.h; include/epix is for tests/regressions.cc, which
    # includes the library's own headers.
    # shellcheck disable=SC2086  # $flags is a list of compiler flags
    if ! g++ -std=c++20 -g $flags -DEPIX_FMT_EEPIC -I"$build" -I"$(dirname "$source")" \
        -I"$SRC/include/epix" \
        -x c++ "$source" "${extra[@]}" -x none "$build/libepix.a" -lm \
        -o "$scratch/bin" 2>"$scratch/compile.log"; then
        echo "FAIL $mode $name (does not compile)"
        tail -5 "$scratch/compile.log" | sed 's/^/      | /'
        return 1
    fi
    # An animation takes its frame and frame count; two frames of four are run.
    case $source in
        *.flx) frames=("0 4" "2 4") ;;
        *) frames=("") ;;
    esac
    local frame exited
    for frame in "${frames[@]}"; do
        # In a subshell of its own, so the shell's "Illegal instruction" notice for a
        # trap goes to the log too. The report's first lines name the error and site.
        # shellcheck disable=SC2086  # $frame is zero or two arguments
        (cd "$scratch" && ASAN_OPTIONS=detect_leaks=1 ./bin $frame >/dev/null) \
            2>"$scratch/run.log"
        exited=$?
        if [ "$exited" -ne 0 ]; then
            echo "FAIL $mode $name${frame:+ (frame $frame)}: exit $exited$(
                [ "$exited" -eq 132 ] && echo ', a trap: undefined behaviour'
            )"
            { head -12 "$scratch/run.log"; grep SUMMARY "$scratch/run.log"; } | sed 's/^/      | /'
            return 1
        fi
    done
    rm -rf "$scratch"
    echo "ok   $mode $name"
}
export -f one_figure
export SRC WORK

figures=()
for source in "$SRC"/samples/*.xp "$SRC"/samples/*.flx "$SRC"/doc/*.xp \
    "$SRC"/build-aux/asan_smoke.cc "$SRC"/tests/regressions.cc; do
    case "$SKIP" in
        *" ${source#"$SRC"/} "*) echo "skip ${source#"$SRC"/}" ;;
        *) [ -f "$source" ] && figures+=("$source") ;;
    esac
done
if [ "${#figures[@]}" -eq 0 ]; then
    echo "sanitizer_gate: no figures found under $SRC" >&2
    exit 1
fi

# run_mode MODE FLAGS MESON_ARGS...: build libepix in $WORK/MODE, then every figure.
run_mode() {
    local mode=$1 flags=$2 passed
    shift 2
    echo "## $mode: building libepix"
    if ! { meson setup "$WORK/$mode" "$SRC" --buildtype=debug "$@" \
        && meson compile -C "$WORK/$mode"; } >"$WORK/$mode.build.log" 2>&1; then
        echo "FAIL $mode: libepix did not build"
        tail -20 "$WORK/$mode.build.log"
        status=1
        return
    fi
    echo "## $mode: ${#figures[@]} figures"
    printf '%s\0' "${figures[@]}" \
        | xargs -0 -P "$(nproc)" -I{} bash -c 'one_figure "$1" "$2" "$3"' _ "$mode" "$flags" {} \
        | tee "$WORK/$mode.results" | grep -v '^ok '
    passed=$(grep -c '^ok ' "$WORK/$mode.results")
    echo "$mode: $passed/${#figures[@]} clean"
    [ "$passed" -eq "${#figures[@]}" ] || status=1
}

UBSAN='-fsanitize=undefined -fsanitize-trap=undefined'
run_mode ubsan-trap "$UBSAN" -Dcpp_args="$UBSAN" -Dcpp_link_args="$UBSAN"
run_mode asan '-fsanitize=address' -Db_sanitize=address

echo "## result: $([ "$status" -eq 0 ] && echo PASS || echo FAIL)"
exit "$status"
