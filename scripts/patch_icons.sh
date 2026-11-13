#!/usr/bin/env bash
# Usage: patch_icons.sh IN_DIR OUT_DIR   (needs scripts/setup.sh to have run)
# Nerd Fonts patch with the trimmed "pareto" icon set, strictly monospace (--mono).
#   Always included by font-patcher: Seti-UI+Custom, Devicons.
#   Added here: Powerline, Powerline Extra, Font Awesome, Octicons, Codicons, Font Logos.
#   Deliberately NOT added: Material Design (71% of all icon glyphs), Weather, FA Extension, Pomicons, Power Symbols.
# NOTE: the patcher derives its output filename from the font's name table, so inputs must already have
# distinct names per weight (run rename_family.py first) or the outputs overwrite each other.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; . "$ROOT/.work/env.sh"
IN="$(cd "$1" && pwd)"; mkdir -p "$2"; OUT="$(cd "$2" && pwd)"
export NF FF_PY OUT
ICON_FLAGS="--mono --careful --powerline --powerlineextra --fontawesome --octicons --codicons --fontlogos --no-progressbars"
export ICON_FLAGS
n_in=$(ls "$IN"/*.ttf | wc -l)
ls "$IN"/*.ttf | xargs -P "${JOBS:-4}" -I{} bash -c \
  'cd "$NF" && "$FF_PY" font-patcher "{}" $ICON_FLAGS -out "$OUT" >/dev/null 2>&1 || { echo "PATCH FAILED: {}" >&2; exit 255; }'
n_out=$(ls "$OUT"/*.ttf | wc -l)
[ "$n_in" -eq "$n_out" ] || { echo "expected $n_in patched fonts, found $n_out (filename collision?)" >&2; exit 1; }
echo "patched $n_out fonts -> $OUT"
