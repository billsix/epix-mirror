#!/usr/bin/env bash
#
# examples.sh -- render the sample figures into /output (a host folder
# bind-mounted by `make examples`).
#
#   * Always emits .eepic (LaTeX picture macros) via `epix` -- needs g++ plus a
#     latex (ePiX runs latex to measure label sizes, even for eepic output).
#   * When RENDER=pdf, instead drives `elaps --pdf`, which writes a rendered
#     .pdf (needs the TeX-Live/ghostscript stack baked into the image).
#
# Sources: samples/*.xp and doc/*.xp, kept apart under /output/samples and
# /output/doc.  Each source subdir is COPIED into a scratch dir and rendered
# there, so epix's temp binaries and latex's transcripts never litter the
# (bind-mounted) host source tree -- and sibling #includes still resolve.
# epix derives its temp path from the input, so we run from the file's dir with
# a bare relative name (an absolute path makes it build nonexistent nested dirs).
#
# Each figure is compiled independently; a failure is logged and the run continues.
# The exit status is nonzero when nothing rendered, or when a figure failed that is
# not listed in EXPECTED_FAILURES below.
set -uo pipefail

# Lean image (BUILD_DOCS=0) has no TeX: say so instead of failing 96 times.
if ! command -v latex >/dev/null 2>&1; then
    echo "ERROR: make examples needs the TeX/ghostscript render stack (ePiX runs latex even for" >&2
    echo "       .eepic output); this image was built without it (BUILD_DOCS=0)." >&2
    echo "" >&2
    echo "Enable it persistently, then rebuild and run:" >&2
    echo "  echo 'export BUILD_DOCS=1' >> ~/.bashrc && source ~/.bashrc" >&2
    echo "  make image" >&2
    echo "  make examples" >&2
    echo "" >&2
    echo "(This session only: run  export BUILD_DOCS=1  instead of the echo/source line.)" >&2
    exit 2
fi

RENDER="${RENDER:-eepic}"          # "eepic" (default) or "pdf"
OUT=/output
SRC=/epix
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Figures known not to render on their own, each with its reason.
#   samples/std_F.xp: needs samples/std_F.cc compiled with it; `epix` takes one source.
EXPECTED_FAILURES=" samples/std_F.xp "

ok=0; fail=0; failed_list=(); unexpected=0

render_one() {                     # $1 = basename root, $2 = output/scratch subdir
    local root="$1" sub="$2" target
    mkdir -p "$OUT/$sub"
    # An output left by an earlier run must not stand in for this one.
    rm -f "$OUT/$sub/$root.eepic" "$OUT/$sub/$root.pdf"
    # -I. puts the source dir on the compiler's include path so samples that
    # #include a sibling header (e.g. lighting.h, std_F.h) resolve it.
    if [ "$RENDER" = "pdf" ]; then
        target="$OUT/$sub/$root.pdf"
        ( cd "$WORK/$sub" && elaps -I. --pdf -o "$target" "$root.xp" ) \
            >"$WORK/$sub/$root.render.log" 2>&1
    else
        target="$OUT/$sub/$root.eepic"
        ( cd "$WORK/$sub" && epix -I. -o "$target" "$root.xp" ) \
            >"$WORK/$sub/$root.render.log" 2>&1
    fi
    # Trust the artifact, not the exit code: the epix/elaps wrappers can exit 0
    # even when they produce nothing.  Require a non-empty output file.
    [ -s "$target" ]
}

echo "Rendering examples (RENDER=$RENDER) -> $OUT"
echo

for sub in samples doc; do
    [ -d "$SRC/$sub" ] || continue
    cp -r "$SRC/$sub" "$WORK/$sub"     # render from a scratch copy (no litter in source tree)
    shopt -s nullglob
    for xp in "$WORK/$sub"/*.xp; do
        root="$(basename "${xp%.xp}")"
        if render_one "$root" "$sub"; then
            ok=$((ok+1));   printf '  ok   %s/%s.xp\n' "$sub" "$root"
        else
            fail=$((fail+1)); failed_list+=("$sub/$root.xp")
            case "$EXPECTED_FAILURES" in
                *" $sub/$root.xp "*) printf '  FAIL %s/%s.xp (expected)\n' "$sub" "$root" ;;
                *) unexpected=$((unexpected+1)); printf '  FAIL %s/%s.xp\n' "$sub" "$root" ;;
            esac
        fi
    done
    shopt -u nullglob
done

echo
echo "Done: $ok rendered, $fail failed ($unexpected unexpected).  Output in $OUT/{samples,doc}/"
if [ "$fail" -gt 0 ]; then
    echo "Failed:"
    printf '    %s\n' "${failed_list[@]}"
fi
[ "$ok" -gt 0 ] && [ "$unexpected" -eq 0 ]
