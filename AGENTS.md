# pro-fonts

Patched coding fonts (Iosevka Pro, Maple Mono Pro, Google Sans Code Pro, Commit Mono Pro) and the scripts that build them.

## Commands
- `scripts/setup.sh` once, then `scripts/build.sh iosevka|google-sans-code|maple|commit-mono|all` (writes `fonts/<family>/`, ~15 min for all)
- `python scripts/verify.py fonts/<family> "<Family Name>" [--ligatures] [--hinted]` checks a built family

## Gotchas
- apt `python3-fontforge` binds to `/usr/bin/python3.12`, not a custom Python; `setup.sh` finds it.
- font-patcher names output files from the name table: name statics per weight *before* patching or outputs overwrite each other.
- Patching drops TrueType hints, so `ttfautohint` runs after it (Iosevka's own hints survive; skipped there).
- Cloud sessions block GitHub release assets and the REST API, so use `git` only. This is why Google Sans Code is compiled from source.
- Google Sans Code has no ligatures and its `wght` axis starts at 300 (no Thin).
- Commit Mono has no GPOS kerning: its ligatures and "smart kerning" are GSUB stylistic sets (`ss01`-`ss05`), which `calt_features.py` copies into `calt`. Its `wght` axis is 200-700, so no Thin.
- The auto-mode classifier blocks running third-party build scripts (`make build`, Ligaturizer). Don't work around it; ask the user.

## Workflow
Conventional commits, no AI attribution lines. Push straight to `main`.

Builds are byte-reproducible (fixed timestamps), so `fonts/` only changes when a pin in `scripts/setup.sh` or a build config changes. After a rebuild, `git status` showing no diff in `fonts/` means there is nothing to commit. Never recommit unchanged fonts: each recommit adds ~40 MB of history.
