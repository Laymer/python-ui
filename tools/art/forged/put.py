"""Takes the pictures of pieces.py into the addon, with the new colors of the themes and of the class resources.

    python put.py OLD NEW       OLD: Media of version 2.7.5, NEW: what pieces.py has made
"""
import re
import shutil
import sys
from pathlib import Path
from pieces import OLD_HUE, folder, main_hue, rehue
import numpy as np
from PIL import Image
from build import ROOT, tga
from looks import LOOKS

old, new = map(Path, sys.argv[1:3])
for p in new.rglob('*.tga'):
    to = ROOT / 'Media' / p.relative_to(new); assert to.exists(), to; shutil.copyfile(p, to)
line = lambda name, c: f'{name} = {{ {c[0]:.3f}, {c[1]:.3f}, {c[2]:.3f}, 1 }}'
for look, (_, _, metal, jewel, colors) in LOOKS.items():
    if not colors: continue
    token, spec = look.split('_', 1); path = ROOT / f'Themes/{token.title()}.lua'; text = path.read_bytes().decode('utf-8')
    at = text.index(f'Register("{token}", "{spec}"'); part = text[at:]
    for name, c in zip(('primary', 'accent', 'glow', 'secondary'), (*colors, metal)): part = re.sub(rf'\b{name} = \{{[^}}]*\}}', line(name, c), part, count=1)
    path.write_bytes((text[:at] + part).encode('utf-8'))
    for kind in ('Cast', 'Point'):
        p = old / f'Resources/{kind}_{look}.tga'
        if p.exists():
            a = np.asarray(Image.open(p).convert('RGBA'), np.float32) / 255; b = rehue(a, main_hue(a), jewel, .16)
            if look == 'ROGUE_SUBTLETY' and kind == 'Cast': b[..., :3] *= .86
            (ROOT / 'Media/Resources' / p.name).write_bytes(tga(b))
print('in the addon')
