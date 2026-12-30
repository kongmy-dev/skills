#!/usr/bin/env bash
# preview-iteration compare helper — snapshot a baseline, then diff after edits.
#
# The renderer writes PNGs to a previews output dir (override with PREVIEW_OUT; default below).
# This script manages a sibling
# baseline/ copy so you can eyeball "before vs after" a Compose edit. It is dependency-free;
# if ImageMagick (`magick`/`montage`) is installed it also stitches a side-by-side compare PNG.
#
# Usage (run from repo root or anywhere — paths are resolved from this script's location):
#   compare.sh save            # snapshot ALL current previews  -> previews/baseline/
#   compare.sh save vault      # snapshot only names matching "vault*"
#   compare.sh diff            # list current vs baseline; build montages if ImageMagick present
#   compare.sh clean           # remove the baseline snapshot
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
OUT="${PREVIEW_OUT:-$REPO_ROOT/kmp/shared/build/previews}"  # set PREVIEW_OUT to your renderer's output dir
BASE="$OUT/baseline"
CMP="$OUT/compare"
cmd="${1:-diff}"
filter="${2:-}"

have() { command -v "$1" >/dev/null 2>&1; }

case "$cmd" in
  save)
    mkdir -p "$BASE"
    n=0
    for f in "$OUT"/${filter:+$filter}*.png; do
      [ -e "$f" ] || continue
      cp "$f" "$BASE/$(basename "$f")"
      n=$((n+1))
    done
    echo "[compare] saved $n baseline frame(s) -> $BASE"
    ;;
  diff)
    [ -d "$BASE" ] || { echo "[compare] no baseline yet — run: compare.sh save"; exit 1; }
    mkdir -p "$CMP"
    montage_tool=""
    have magick && montage_tool="magick montage"
    have montage && montage_tool="montage"
    for cur in "$OUT"/${filter:+$filter}*.png; do
      [ -e "$cur" ] || continue
      name="$(basename "$cur")"
      old="$BASE/$name"
      if [ ! -e "$old" ]; then echo "  NEW   $name (no baseline)"; continue; fi
      if cmp -s "$cur" "$old"; then echo "  same  $name"; continue; fi
      echo "  DIFF  $name"
      if [ -n "$montage_tool" ]; then
        $montage_tool -label 'baseline' "$old" -label 'current' "$cur" \
          -tile 2x1 -geometry +6+6 -background '#0b0e14' "$CMP/$name" 2>/dev/null \
          && echo "        -> $CMP/$name"
      fi
    done
    [ -z "$montage_tool" ] && echo "[compare] (install ImageMagick for auto side-by-side PNGs; else read baseline/ vs current PNGs directly)"
    ;;
  clean)
    rm -rf "$BASE" "$CMP"
    echo "[compare] cleared baseline + compare"
    ;;
  *)
    echo "usage: compare.sh {save [filter] | diff [filter] | clean}"; exit 2;;
esac
