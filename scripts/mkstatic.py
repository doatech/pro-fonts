#!/usr/bin/env python3
"""Cut static instances from a variable font: mkstatic.py VF OUT_DIR --weights 100,200,... [--italic] [--pin MONO=1] [--italic-angle -9.5]

Output files are named w<weight>[i].ttf (distinct per weight); real names are set later by rename_family.py.
"""
import argparse, os
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

ap = argparse.ArgumentParser()
ap.add_argument('vf'); ap.add_argument('out')
ap.add_argument('--weights', required=True)
ap.add_argument('--italic', action='store_true')
ap.add_argument('--pin', action='append', default=[], help='extra axis pin, e.g. MONO=1')
ap.add_argument('--italic-angle', type=float, help='set post.italicAngle (an ital axis does not vary it)')
a = ap.parse_args()
os.makedirs(a.out, exist_ok=True)
extra = {k: float(v) for k, v in (s.split('=') for s in a.pin)}
for w in (int(x) for x in a.weights.split(',')):
    f = instancer.instantiateVariableFont(TTFont(a.vf), {'wght': w, **extra}, inplace=False, updateFontNames=False)
    o = f['OS/2']; o.usWeightClass = w
    f['post'].isFixedPitch = 1; o.panose.bProportion = 9
    if a.italic:
        o.fsSelection = (o.fsSelection | 1) & ~(1 << 6); f['head'].macStyle |= 2   # italic, clear REGULAR
        if a.italic_angle is not None: f['post'].italicAngle = a.italic_angle
    f.save(os.path.join(a.out, f"w{w}{'i' if a.italic else ''}.ttf"))
print('statics ->', a.out)
