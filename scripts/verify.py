#!/usr/bin/env python3
"""verify.py DIR FAMILY [--ligatures] [--hinted] -- exits non-zero if any font fails a check."""
import argparse, glob, sys
from fontTools.ttLib import TTFont

ap = argparse.ArgumentParser(); ap.add_argument('dir'); ap.add_argument('family')
ap.add_argument('--ligatures', action='store_true'); ap.add_argument('--hinted', action='store_true')
a = ap.parse_args()
ICONS = {'Powerline': (0xE0B0, 0xE0B3), 'Seti': (0xE5FA, 0xE6B7), 'Devicons': (0xE700, 0xE8EF), 'Codicons': (0xEA60, 0xEC1F)}
DROPPED = {'Material': 0xF0001, 'Weather': 0xE300, 'FontAwesome': 0xF000, 'Octicons': 0xF400, 'FontLogos': 0xF300}
bad = 0; files = sorted(glob.glob(f'{a.dir}/*.ttf'))
if not files: sys.exit(f'no fonts in {a.dir}')
for p in files:
    f = TTFont(p); n = f['name']; cm = f.getBestCmap(); errs = []
    adv = {f['hmtx'][g][0] for g in f.getGlyphOrder() if f['hmtx'][g][0]}
    if len(adv) != 1: errs.append(f'advances {sorted(adv)} (not single-width)')
    if not f['post'].isFixedPitch: errs.append('isFixedPitch=0')
    if n.getDebugName(16) != a.family: errs.append(f'family(16)={n.getDebugName(16)!r}')
    if n.getDebugName(1) != a.family and not n.getDebugName(1).startswith(a.family + ' '): errs.append(f'nameID1={n.getDebugName(1)!r}')
    for k, c in DROPPED.items():
        if c in cm: errs.append(f'{k} glyphs present (should be trimmed)')
    for k, (lo, hi) in ICONS.items():
        if not any(lo <= c <= hi for c in cm): errs.append(f'missing icon set {k}')
    feats = {r.FeatureTag for r in f['GSUB'].table.FeatureList.FeatureRecord}
    if a.ligatures and 'calt' not in feats: errs.append('no calt (ligatures)')
    if a.hinted and not ('fpgm' in f and 'prep' in f): errs.append('not hinted')
    print(('FAIL ' if errs else 'ok   ') + n.getDebugName(4).ljust(36), f'w{f["OS/2"].usWeightClass}', f'{len(f.getGlyphOrder())} glyphs', '; '.join(errs))
    bad += bool(errs)
sys.exit(1 if bad else 0)
