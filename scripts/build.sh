#!/usr/bin/env bash
# Usage: scripts/build.sh [iosevka|google-sans-code|maple|commit-mono|jetbrains-mono|all]   (run scripts/setup.sh once first)
# Result: fonts/<family>/*.ttf   (intermediates live in .work/, git-ignored)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$HERE/.."; . "$ROOT/.work/env.sh"
JOBS="${JOBS:-4}"; export JOBS
STEP="$HERE"
hint() {  # ttfautohint with default params (ttfautohint strips nothing we need; run AFTER patching, which drops hints)
  mkdir -p "$2"; for f in "$1"/*.ttf; do echo "$f"; done | xargs -P "$JOBS" -I{} bash -c 'ttfautohint "{}" "'"$2"'/$(basename "{}")" >/dev/null 2>&1 || { echo "HINT FAILED {}" >&2; exit 255; }'
}
publish() { rm -rf "$ROOT/fonts/$1"; mkdir -p "$ROOT/fonts/$1"; cp "$2"/*.ttf "$ROOT/fonts/$1/"; echo "-> fonts/$1"; }

iosevka() {   # ~5 min. Own hinting survives the patcher, so no ttfautohint step.
  local d="$SRC/iosevka"; cp "$STEP/iosevka-private-build-plans.toml" "$d/private-build-plans.toml"
  [ -d "$d/node_modules" ] || (cd "$d" && npm ci --silent)
  rm -rf "$d/dist"; (cd "$d" && npm run build -- ttf::IosevkaPro >"$W/iosevka-build.log" 2>&1)
  rm -rf "$W/iosevka-out"; "$STEP/patch_icons.sh" "$d/dist/IosevkaPro/TTF" "$W/iosevka-out/raw"
  "$PY" "$STEP/rename_family.py" "$W/iosevka-out/raw" "$W/iosevka-out/final" --family "Iosevka Pro" --ps-prefix IosevkaPro --version "Version 34.9.1"
  "$PY" "$STEP/verify.py" "$W/iosevka-out/final" "Iosevka Pro" --ligatures --hinted
  publish iosevka-pro "$W/iosevka-out/final"
}

google_sans_code() {  # Google ships fonts only as release assets; compile the upstream .glyphspackage with pinned fontc instead.
  local o="$W/gsc-out" u="$SRC/googlesans-code"; rm -rf "$o"; mkdir -p "$o/vf"
  "$W/venv/bin/fontc" "$u/sources/GoogleSansCode.glyphspackage" --flatten-components --decompose-transformed-components --output-file "$o/vf/up.ttf"
  "$W/venv/bin/fontc" "$u/sources/GoogleSansCode-Italic.glyphspackage" --flatten-components --decompose-transformed-components --output-file "$o/vf/it.ttf"
  local W6=300,400,500,600,700,800     # upstream's wght axis is 300-800 (no Thin/ExtraLight possible)
  "$PY" "$STEP/mkstatic.py" "$o/vf/up.ttf" "$o/static" --weights $W6 --pin MONO=1           # MONO axis: 1 = monospaced
  "$PY" "$STEP/mkstatic.py" "$o/vf/it.ttf" "$o/static" --weights $W6 --pin MONO=1 --italic
  common_tail "$o" "Google Sans Code Pro" GoogleSansCodePro "Version 7.001" google-sans-code-pro --hint
}

maple() {     # Maple commits its compiled variable fonts, so no need to run its heavy build.py
  local o="$W/maple-out" u="$SRC/maple-font/source"; rm -rf "$o"
  local W6=100,200,300,400,500,700
  "$PY" "$STEP/mkstatic.py" "$u/MapleMono[wght]-VF.ttf" "$o/static" --weights $W6
  "$PY" "$STEP/mkstatic.py" "$u/MapleMono-Italic[wght]-VF.ttf" "$o/static" --weights $W6 --italic
  common_tail "$o" "Maple Mono Pro" MapleMonoPro "Version 7.000" maple-mono-pro --hint --ligatures
}

commit_mono() {  # upstream commits its variable font (wght 200-700, ital 0-1); the site's custom downloads are cut from it
  local o="$W/commit-out" vf="$SRC/commit-mono/src/fonts/fontlab/CommitMonoV143-VF.ttf"; rm -rf "$o"
  local W6=200,300,400,500,600,700
  "$PY" "$STEP/mkstatic.py" "$vf" "$o/static" --weights $W6 --pin ital=0
  "$PY" "$STEP/mkstatic.py" "$vf" "$o/static" --weights $W6 --pin ital=1 --italic --italic-angle -9.5
  # Like commitmono.com's "Download custom for dev": turn stylistic sets on via calt. Site defaults (ss03 smart case,
  # ss04 symbol spacing, ss05 smart kerning) plus its ligatures (ss01 <= != ===, ss02 arrows). cv01-cv11 stay opt-in.
  "$PY" "$STEP/calt_features.py" "$o/static" --features ss01,ss02,ss03,ss04,ss05
  common_tail "$o" "Commit Mono Pro" CommitMonoPro "Version 1.143" commit-mono-pro --hint --ligatures
}

jetbrains_mono() {  # upstream commits its variable fonts (wght 100-800); ligatures are already in calt
  local o="$W/jbm-out" u="$SRC/jetbrains-mono/fonts/variable"; rm -rf "$o"
  local W6=100,200,300,400,500,700
  "$PY" "$STEP/mkstatic.py" "$u/JetBrainsMono[wght].ttf" "$o/static" --weights $W6
  "$PY" "$STEP/mkstatic.py" "$u/JetBrainsMono-Italic[wght].ttf" "$o/static" --weights $W6 --italic
  common_tail "$o" "JetBrains Mono Pro" JetBrainsMonoPro "Version 2.304" jetbrains-mono-pro --hint --ligatures
}

common_tail() {  # $1 outdir $2 family $3 ps-prefix $4 version $5 fonts-dir-name [--hint] [--ligatures]
  local o=$1 fam=$2 ps=$3 ver=$4 dir=$5; shift 5; local hint=0 liga=""
  for x in "$@"; do [ "$x" = --hint ] && hint=1; [ "$x" = --ligatures ] && liga=--ligatures; done
  # pre-rename: statics from a VF share one name table -> patcher output filenames would collide
  "$PY" "$STEP/rename_family.py" "$o/static" "$o/named" --family "$fam" --ps-prefix "$ps" --version "$ver" >/dev/null
  "$STEP/patch_icons.sh" "$o/named" "$o/raw"
  "$PY" "$STEP/rename_family.py" "$o/raw" "$o/final" --family "$fam" --ps-prefix "$ps" --version "$ver" >/dev/null
  local pub="$o/final"
  # ttfautohint rewrites head.modified; the second rename pass restores the fixed timestamp (reproducible bytes)
  [ "$hint" = 1 ] && { hint "$o/final" "$o/hinted"
    "$PY" "$STEP/rename_family.py" "$o/hinted" "$o/stamped" --family "$fam" --ps-prefix "$ps" --version "$ver" >/dev/null; pub="$o/stamped"; }
  "$PY" "$STEP/verify.py" "$pub" "$fam" $liga $([ "$hint" = 1 ] && echo --hinted)
  publish "$dir" "$pub"
}

case "${1:-all}" in
  iosevka) iosevka ;; google-sans-code) google_sans_code ;; maple) maple ;; commit-mono) commit_mono ;; jetbrains-mono) jetbrains_mono ;;
  all) iosevka; google_sans_code; maple; commit_mono; jetbrains_mono ;;
  *) echo "usage: $0 [iosevka|google-sans-code|maple|commit-mono|jetbrains-mono|all]"; exit 2 ;;
esac
