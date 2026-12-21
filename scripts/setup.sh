#!/usr/bin/env bash
# One-time setup: system packages, a pinned Python venv, and pinned upstream sources under .work/
# Safe to re-run (idempotent). Written for Ubuntu 24.04 (apt), as used in Claude Code cloud sessions.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
W="$ROOT/.work"; SRC="$W/src"; mkdir -p "$SRC"

# ---- pins (bump deliberately; see README "Upstream pins") -------------------------------------
NERDFONTS_URL=https://github.com/ryanoasis/nerd-fonts.git
NERDFONTS_SHA=adbd16ab7ca911eaca7ce3b0f2b7994207c7ecae   # font-patcher 4.27.3 / Nerd Fonts 3.5.1
IOSEVKA_URL=https://github.com/be5invis/Iosevka.git;               IOSEVKA_TAG=v34.9.1
GSC_URL=https://github.com/googlefonts/googlesans-code.git;        GSC_TAG=v7.001
MAPLE_URL=https://github.com/subframe7536/maple-font.git
MAPLE_SHA=5ee93150fbafe59dc805c2f64ad879fd14c3ce78                # Maple Mono 7.000
COMMIT_URL=https://github.com/eigilnikolajsen/commit-mono.git
COMMIT_SHA=d407cd2bf8e01ca1db70544052fbbb9606406c3b               # Commit Mono 1.143 (CommitMonoV143-VF.ttf)
JBM_URL=https://github.com/JetBrains/JetBrainsMono.git
JBM_SHA=cd5227bd1f61dff3bbd6c814ceaf7ffd95e947d9                  # JetBrains Mono v2.304

# ---- system packages --------------------------------------------------------------------------
need=()
command -v ttfautohint >/dev/null || need+=(ttfautohint)
command -v fontforge   >/dev/null || need+=(fontforge python3-fontforge)
if [ ${#need[@]} -gt 0 ]; then
  SUDO=""; [ "$(id -u)" -ne 0 ] && SUDO=sudo
  $SUDO apt-get update -qq && $SUDO apt-get install -y "${need[@]}"
fi

# Python that can `import fontforge` (the apt package binds to the distro python, NOT a custom 3.13)
FF_PY=""
for p in /usr/bin/python3 /usr/bin/python3.*; do
  [ -x "$p" ] && "$p" -c 'import fontforge' 2>/dev/null && { FF_PY="$p"; break; }
done
[ -n "$FF_PY" ] || { echo "No python with fontforge bindings found (apt install python3-fontforge)"; exit 1; }

# ---- pinned python venv (fonttools, fontc) ----------------------------------------------------
[ -d "$W/venv" ] || python3 -m venv "$W/venv"
"$W/venv/bin/pip" install -q -r "$ROOT/scripts/requirements.txt"

# ---- sources ----------------------------------------------------------------------------------
# clone_tag DIR URL TAG        shallow clone of a tag
# clone_sha DIR URL SHA [paths] shallow clone, then fetch+checkout the exact commit
clone_tag() { [ -d "$1/.git" ] || git clone -q --depth 1 --branch "$3" "$2" "$1"; }
clone_sha() {
  local d=$1 url=$2 sha=$3; shift 3
  if [ ! -d "$d/.git" ]; then
    if [ $# -gt 0 ]; then git clone -q --depth 1 --filter=blob:none --sparse "$url" "$d"
    else git clone -q --depth 1 "$url" "$d"; fi
  fi
  [ $# -gt 0 ] && git -C "$d" sparse-checkout set --no-cone "$@"
  if [ "$(git -C "$d" rev-parse HEAD)" != "$sha" ]; then
    git -C "$d" fetch -q --depth 1 origin "$sha" && git -C "$d" checkout -q "$sha" \
      || echo "WARN: could not fetch pinned $sha for $d; using default-branch HEAD" >&2
  fi
}
clone_sha "$SRC/nerd-fonts" "$NERDFONTS_URL" "$NERDFONTS_SHA" /font-patcher /src/glyphs /bin/scripts/name_parser /LICENSE
clone_tag "$SRC/iosevka"    "$IOSEVKA_URL" "$IOSEVKA_TAG"
clone_tag "$SRC/googlesans-code" "$GSC_URL" "$GSC_TAG"
clone_sha "$SRC/maple-font" "$MAPLE_URL" "$MAPLE_SHA"
clone_sha "$SRC/commit-mono" "$COMMIT_URL" "$COMMIT_SHA" /src/fonts/fontlab/CommitMonoV143-VF.ttf /LICENSE-FONT
clone_sha "$SRC/jetbrains-mono" "$JBM_URL" "$JBM_SHA" /fonts/variable /OFL.txt

cat > "$W/env.sh" <<EOF
export ROOT="$ROOT" W="$W" SRC="$SRC" FF_PY="$FF_PY" PY="$W/venv/bin/python" NF="$SRC/nerd-fonts"
export PATH="$W/venv/bin:\$PATH"
EOF
echo "setup OK. python-with-fontforge: $FF_PY"
