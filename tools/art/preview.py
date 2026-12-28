"""Checkpoint sheets. Usage: preview.py shapes OUTDIR [class ...]"""
import itertools
import sys
import time
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from build import WORKERS
from pyart.kit import render_group
from pyart.render import over, to_image
from pyart.theme import render_border
from themes import CLASSES, load
from themes.wraps import WRAPS


cached = lru_cache(load)


def job(a):
    names, i = a
    th = cached(names)[i]
    w = WRAPS[th.id]
    d = render_group(th, w, 'ring')
    return i, over(d['minimapOrnament'], d['minimapRing']), render_border(th, w.rail)


def iou(a, b):
    return (a & b).sum() / max(1, (a | b).sum())


if __name__ == '__main__':
    t0 = time.time()
    out, names = Path(sys.argv[2]), tuple(sys.argv[3:] or CLASSES)
    out.mkdir(parents=True, exist_ok=True)
    ALL = load(names)
    with ProcessPoolExecutor(WORKERS) as p:
        res = list(p.map(job, [(names, i) for i in range(len(ALL))]))
    font = ImageFont.load_default(15)
    specs = [(ALL[i], r, b) for i, r, b in res if ALL[i].key != 'DEFAULT']
    defs = [(ALL[i], r, b) for i, r, b in res if ALL[i].key == 'DEFAULT']

    def sheet(items, name, gray=False, labels=True, S=256, rows=3, bg=(62, 74, 66)):
        cols = -(-len(items) // rows)
        im = Image.new('RGB', (cols * (S + 14), rows * (S + 118)), (225, 225, 225) if gray else bg)
        d = ImageDraw.Draw(im)
        for n, (th, r, b) in enumerate(items):
            x, y = (n // rows) * (S + 14) + 7, (n % rows) * (S + 118) + 4
            for a, s, dx, dy in ((r, S, 0, 16), (b, 88, (S - 88) // 2, S + 20)):
                if gray:
                    a = a.copy()
                    a[..., :3] = .13
                t = to_image(a).resize((s, s), Image.LANCZOS)
                im.paste(t, (x + dx, y + dy), t)
            if labels:
                d.text((x, y), f'{th.token.title()} - {th.name}', fill=(0, 0, 0) if gray else (255, 255, 255), font=font)
        im.save(out / name)

    sheet(specs, 'A_silhouettes.png', True)
    sheet(specs, 'A_silhouettes_nolabels.png', True, False)
    sheet(specs, 'A_shaded.png')
    if defs:
        sheet(defs, 'A_defaults.png', rows=min(3, len(defs)))
    y, x = np.mgrid[0:512, 0:512]
    outer = np.hypot(x - 255.5, y - 255.5) > 208
    m = [(t, (r[..., 3] > .4) & outer, b[..., 3] > .4) for t, r, b in specs]
    pr = [(iou(a[1], b[1]), iou(a[2], b[2]), a[0].id, b[0].id) for a, b in itertools.combinations(m, 2)]
    print('ring outline overlap (above .55 the colors must differ, see validate.py):', *[f'{p[0]:.2f} {p[2]}/{p[3]}' for p in sorted(pr, reverse=True)[:8]], sep='\n  ')
    print('button outline overlap (above .85 the colors must differ):', *[f'{p[1]:.2f} {p[2]}/{p[3]}' for p in sorted(pr, key=lambda q: -q[1])[:12]], sep='\n  ')
    print('button pairs over .85:', sum(p[1] > .85 for p in pr), 'of', len(pr), f'| {time.time() - t0:.0f}s')
