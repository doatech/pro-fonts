#!/usr/bin/env python3
"""Turn optional GSUB features on by default: calt_features.py DIR --features ss01,ss02,...   (edits fonts in place)

Copies the lookups of the given features into `calt`, which editors and terminals apply by default
(VS Code with "editor.fontLigatures": true). Same idea as commitmono.com's "Download custom for dev".
The original features stay, so they can still be toggled on their own.
"""
import argparse, glob, os
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables import otTables as ot

ap = argparse.ArgumentParser(); ap.add_argument('dir')
ap.add_argument('--features', required=True, help='comma-separated feature tags, e.g. ss03,ss04,ss05')
a = ap.parse_args()
tags = a.features.split(',')

for p in sorted(glob.glob(os.path.join(a.dir, '*.ttf'))):
    f = TTFont(p, recalcTimestamp=False); t = f['GSUB'].table
    recs = t.FeatureList.FeatureRecord
    if getattr(t, 'FeatureVariations', None): raise SystemExit(f'{p}: FeatureVariations not supported')
    if any(r.FeatureTag == 'calt' for r in recs): raise SystemExit(f'{p}: already has calt')
    lookups = sorted({i for r in recs if r.FeatureTag in tags for i in r.Feature.LookupListIndex})
    missing = set(tags) - {r.FeatureTag for r in recs}
    if missing: raise SystemExit(f'{p}: no features {sorted(missing)}')
    calt = ot.FeatureRecord(); calt.FeatureTag = 'calt'; calt.Feature = ot.Feature()
    calt.Feature.FeatureParams = None; calt.Feature.LookupListIndex = lookups; calt.Feature.LookupCount = len(lookups)
    # FeatureList must stay sorted by tag: insert calt, then renumber every LangSys that points into it
    order = sorted(range(len(recs) + 1), key=lambda i: (recs + [calt])[i].FeatureTag)
    new_index = {old: new for new, old in enumerate(order)}
    t.FeatureList.FeatureRecord = [(recs + [calt])[i] for i in order]; t.FeatureList.FeatureCount = len(order)
    for s in t.ScriptList.ScriptRecord:
        for ls in [s.Script.DefaultLangSys] + [r.LangSys for r in s.Script.LangSysRecord]:
            if ls is None: continue
            ls.FeatureIndex = sorted([new_index[i] for i in ls.FeatureIndex] + [new_index[len(recs)]])
            ls.FeatureCount = len(ls.FeatureIndex)
    f.save(p)
print(f'calt <- {",".join(tags)} in', a.dir)
