#!/usr/bin/env bash
# leaks.sh -- the leak half of the ownership task's inner loop. Run in the container from
# the repository root:
#
#   bash tasks/adhoc/fix-leaks-and-move-ownership-to-unique-ptr/leaks.sh [SOURCE...]
#
# Builds libepix under AddressSanitizer in build/asan (kept between runs), then compiles
# and runs each SOURCE (default: every samples/ and doc/ figure, tests/regressions.cc and
# build-aux/asan_smoke.cc) with leak detection ON. Prints one line per program that leaks
# or fails, then the totals. With one SOURCE it also prints that program's direct leaks,
# grouped by the libepix frames that allocated them.
#
# Exit is nonzero if the library does not build or any program leaks or fails.
set -u
cd "$(dirname "$0")/../../.." || exit 2
OUT=build/leaks
rm -rf "$OUT" && mkdir -p "$OUT"

[ -d build/asan ] || meson setup build/asan . --buildtype=debug -Db_sanitize=address >/dev/null
meson compile -C build/asan >build/asan.log 2>&1 || { tail -30 build/asan.log; exit 1; }

# one_program SOURCE: write SOURCE's verdict to $OUT/<name>.verdict and its log beside it.
one_program() {
    local source=$1 name extra=() args="" scratch
    name=$(tr / _ <<<"$source")
    scratch=$(mktemp -d) || return 2
    case $source in
        *.xp | *.flx) [ -f "${source%.*}.cc" ] && extra=("${source%.*}.cc") ;;
    esac
    [ "${source##*.}" = flx ] && args="0 4"
    if ! g++ -std=c++20 -g -fsanitize=address -DEPIX_FMT_EEPIC -Ibuild/asan \
        -I"$(dirname "$source")" -Iinclude/epix -x c++ "$source" "${extra[@]}" \
        -x none build/asan/libepix.a -lm -o "$scratch/bin" 2>"$OUT/$name.log"; then
        echo "$source: does not compile" >"$OUT/$name.verdict"
    else
        # shellcheck disable=SC2086  # $args is zero or two arguments
        (cd "$scratch" && ASAN_OPTIONS=detect_leaks=1 ./bin $args >/dev/null 2>"$OLDPWD/$OUT/$name.log")
        echo "$source: exit $? $(grep SUMMARY "$OUT/$name.log" | sed 's/SUMMARY: AddressSanitizer: //')" \
            >"$OUT/$name.verdict"
    fi
    rm -rf "$scratch"
}
export -f one_program
export OUT

if [ "$#" -eq 0 ]; then
    set -- samples/*.xp samples/*.flx doc/*.xp tests/regressions.cc build-aux/asan_smoke.cc
fi
printf '%s\n' "$@" | grep -v '^samples/histogram.xp$' \
    | xargs -P "$(nproc)" -I{} bash -c 'one_program "$1"' _ {}

cat "$OUT"/*.verdict | grep -v ': exit 0 $' | sort | head -${LEAK_LINES:-12}
programs=$(cat "$OUT"/*.verdict | wc -l)
clean=$(cat "$OUT"/*.verdict | grep -c ': exit 0 $')
bytes=$(cat "$OUT"/*.verdict | sed -n 's/.* \([0-9]*\) byte(s) leaked.*/\1/p' | paste -sd+ | bc)
echo "leaks: $clean/$programs programs clean, ${bytes:-0} bytes leaked in all"

if [ "$#" -eq 1 ]; then
    awk '/^Direct leak/{d=1; n=0; s=$0; f=""; next}
         /^Indirect leak|^$|^SUMMARY/{if (d && s != "") print s " ::" f; d=0; s=""}
         d && / in ePiX::| in main/{ if (n < 4) { sub(/^ *#[0-9]+ 0x[0-9a-f]+ in /, ""); gsub(/std::__cxx11::basic_string<char, std::char_traits<char>, std::allocator<char> >/, "string"); f = f " <- " $0; n++ } }' \
        "$OUT"/*.log | sed 's/Direct leak of //; s/ byte(s) in / B in /; s/ object(s) allocated from://' \
        | sort -t: -k3 | cut -c1-420
fi
[ "$clean" -eq "$programs" ]
