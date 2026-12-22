# pro-fonts

Patched coding fonts (Iosevka Pro, Maple Mono Pro, GSC Pro, Commit Mono Pro, JetBrains Mono Pro) and the scripts that build them.

## Commands
- `scripts/setup.sh` once, then `scripts/build.sh iosevka|google-sans-code|maple|commit-mono|jetbrains-mono|all` (writes `fonts/<family>/`, ~10 min for all)
- `python scripts/verify.py fonts/<family> "<Family Name>" [--ligatures] [--hinted]` checks a built family
- `NODE_PATH=$(npm root -g) node scripts/preview.js [family-dir ...]` renders `assets/<family-dir>.png` for the README

## Gotchas
- apt `python3-fontforge` binds to `/usr/bin/python3.12`, not a custom Python; `setup.sh` finds it.
- font-patcher names output files from the name table: name statics per weight *before* patching or outputs overwrite each other.
- Patching drops TrueType hints, so `ttfautohint` runs after it (Iosevka's own hints survive; skipped there).
- Cloud sessions block GitHub release assets and the REST API, so use `git` only. This is why Google Sans Code is compiled from source.
- Google Sans Code has no ligatures and its `wght` axis starts at 300 (no Thin). Our build is named GSC Pro because Google's trademark terms (`licenses/`) forbid modifying its name; don't rename it back.
- Commit Mono has no GPOS kerning: its ligatures and "smart kerning" are GSUB stylistic sets (`ss01`-`ss05`), which `calt_features.py` copies into `calt`. Its `wght` axis is 200-700, so no Thin.
- Icons are kept minimal on purpose (Powerline, Seti, Devicons, Codicons; set in `scripts/patch_icons.sh`). The preview icon row must only use those sets.
- The auto-mode classifier blocks running third-party build scripts (`make build`, Ligaturizer). Don't work around it; ask the user.

## Workflow
Conventional commits, no AI attribution lines. Push straight to `main`.

Builds are byte-reproducible (fixed timestamps), so `fonts/` only changes when a pin in `scripts/setup.sh` or a build config changes. After a rebuild, `git status` showing no diff in `fonts/` means there is nothing to commit. Never recommit unchanged fonts: each recommit adds ~40 MB of history.
