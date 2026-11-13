# pro-fonts

Three monospaced coding fonts, patched with trimmed [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts) icons and renamed to a single clean family each. One folder per font in `fonts/`, ready to install.

| Family | Weights (+ italics) | Ligatures | Base |
|---|---|---|---|
| **Iosevka Pro** | Thin, ExtraLight, Light, Regular, Medium, Bold | yes | [Iosevka](https://github.com/be5invis/Iosevka) 34.9.1, custom plan |
| **Maple Mono Pro** | Thin, ExtraLight, Light, Regular, Medium, Bold | yes | [Maple Mono](https://github.com/subframe7536/maple-font) 7.000 |
| **Google Sans Code Pro** | Light, Regular, Medium, SemiBold, Bold, ExtraBold | no | [Google Sans Code](https://github.com/googlefonts/googlesans-code) 7.001 |

![Iosevka Pro](assets/iosevka-pro.png)
![Maple Mono Pro](assets/maple-mono-pro.png)
![Google Sans Code Pro](assets/google-sans-code-pro.png)

## What's different from stock Nerd Fonts

- **One family name**, exactly as above. No "Nerd Font Mono" suffix.
- **Strictly monospace**: every glyph is one cell wide, icons included.
- **Trimmed icons** (~2,400 glyphs instead of ~9,700): Powerline (+Extra), Seti, Devicons, Font Awesome, Octicons, Codicons, Font Logos. Dropped Material Design (`nf-md-*`, 71% of the icon glyphs), Weather, FA Extension, Pomicons, Power Symbols. If a prompt or plugin shows empty boxes, it probably uses `nf-md-*`.
- Hinted (`ttfautohint`) for crisp rendering on Windows.

## Install and use

Install the `.ttf` files from one folder in `fonts/` (on Windows, install for all users). Then:

```jsonc
// VS Code / VSCodium
"editor.fontFamily": "'Iosevka Pro', monospace",
"editor.fontLigatures": true,
"terminal.integrated.fontFamily": "'Iosevka Pro', monospace"
```

Non-Regular/Bold weights appear on Windows as their own families (`Iosevka Pro Thin`, `Maple Mono Pro Light`, ...). Reinstalling? Uninstall the old files and restart the app first.

## Rebuild

```bash
scripts/setup.sh                 # apt (fontforge, ttfautohint), pinned venv, pinned upstream sources in .work/
scripts/build.sh all             # or: iosevka | google-sans-code | maple  -> fonts/<family>/
```

Needs Ubuntu/Debian with apt, Node 18+ (Iosevka) and network access to GitHub. About 15 minutes for all three. Builds are byte-reproducible: if `git status` shows no changes in `fonts/` after a rebuild, there is nothing to commit.

Pipeline per family: upstream source → static instances (variable fonts only) → name statics → Nerd Fonts patch (`--mono`, trimmed icon sets) → set final family/style names → `ttfautohint` → `scripts/verify.py` checks (single advance width, family name, icon sets present, no Material glyphs, ligatures, hinting).

Customize: edit `scripts/iosevka-private-build-plans.toml` (Iosevka design, weights, ligatures), the weight lists in `scripts/build.sh`, or `ICON_FLAGS` in `scripts/patch_icons.sh`.

## Upstream pins

Nerd Fonts `adbd16a` (font-patcher 4.27.3), Iosevka `v34.9.1`, Google Sans Code `v7.001` (compiled from source with `fontc 0.6.0`), Maple Mono `5ee9315`. Bump them in `scripts/setup.sh`.

## Licenses

All fonts are under the SIL Open Font License 1.1; see `licenses/`. Google's [TRADEMARKS.md](licenses/GoogleSansCode-TRADEMARKS.md) restricts use of the "Google Sans Code" name, so check it before redistributing that family under this name.
