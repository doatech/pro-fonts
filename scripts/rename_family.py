#!/usr/bin/env python3
"""Give every font in SRC_DIR the exact family name FAMILY and correct style linking; write to DST_DIR.

Weight comes from OS/2.usWeightClass, slope from OS/2.fsSelection bit0 / head.macStyle bit1,
so it works on raw upstream statics AND on font-patcher output (whose names it mangles).

Naming scheme (Windows/RIBBI-compatible):
  Regular/Bold (+Italic):  nameID1 = FAMILY,           nameID2 = Regular|Bold|Italic|Bold Italic
  every other weight:      nameID1 = "FAMILY <Weight>", nameID2 = Regular|Italic
  nameID16 (typographic family) = FAMILY always, nameID17 = full style name.
"""
import argparse, glob, os
from fontTools.ttLib import TTFont
from fontTools.misc.timeTools import epoch_diff

# fixed build timestamp (override with SOURCE_DATE_EPOCH) so identical inputs give byte-identical fonts
STAMP = int(os.environ.get('SOURCE_DATE_EPOCH', 1767225600)) - epoch_diff  # default 2026-01-01 UTC

WEIGHTS = {100: 'Thin', 200: 'ExtraLight', 300: 'Light', 400: 'Regular',
           500: 'Medium', 600: 'SemiBold', 700: 'Bold', 800: 'ExtraBold'}

ap = argparse.ArgumentParser()
ap.add_argument('src'); ap.add_argument('dst')
ap.add_argument('--family', required=True)
ap.add_argument('--ps-prefix', required=True, help='PostScript family prefix, e.g. IosevkaPro')
ap.add_argument('--version', required=True, help='e.g. "Version 7.000"')
a = ap.parse_args()
os.makedirs(a.dst, exist_ok=True)

for p in sorted(glob.glob(os.path.join(a.src, '*.ttf'))):
    f = TTFont(p, recalcTimestamp=False); n = f['name']; o = f['OS/2']
    it = bool(o.fsSelection & 1) or bool(f['head'].macStyle & 2)
    w = WEIGHTS[o.usWeightClass]
    bold = w == 'Bold'; ribbi = w in ('Regular', 'Bold')
    style = ('Italic' if w == 'Regular' else f'{w} Italic') if it else w
    nid1 = a.family if ribbi else f'{a.family} {w}'
    if ribbi: nid2 = ('Bold Italic' if bold else 'Italic') if it else ('Bold' if bold else 'Regular')
    else:     nid2 = 'Italic' if it else 'Regular'
    full = f'{a.family} {style}'
    ps = f"{a.ps_prefix}-{style.replace(' ', '')}"
    for rec in list(n.names):
        if rec.nameID in (1, 2, 3, 4, 6, 16, 17, 21, 22, 25):
            n.removeNames(nameID=rec.nameID)
    for pid, eid, lid in ((3, 1, 0x409), (1, 0, 0)):
        n.setName(nid1, 1, pid, eid, lid); n.setName(nid2, 2, pid, eid, lid)
        n.setName(f'{a.version};{ps}', 3, pid, eid, lid); n.setName(full, 4, pid, eid, lid)
        n.setName(ps, 6, pid, eid, lid); n.setName(a.family, 16, pid, eid, lid)
        n.setName(style, 17, pid, eid, lid)
    fs = o.fsSelection & ~(1 | (1 << 5) | (1 << 6))
    fs |= (1 if it else 0) | ((1 << 5) if bold else 0)
    if w == 'Regular' and not it: fs |= 1 << 6          # REGULAR bit
    o.fsSelection = fs
    f['head'].macStyle = (1 if bold else 0) | (2 if it else 0)
    f['post'].isFixedPitch = 1; o.panose.bProportion = 9  # monospaced
    # Reproducible bytes: fixed timestamps, drop fontforge's build-time FFTM table
    f['head'].created = f['head'].modified = STAMP
    if 'FFTM' in f: del f['FFTM']
    out = os.path.join(a.dst, ps + '.ttf'); f.save(out)
    print(f'{ps:34}| {nid1} / {nid2}')
