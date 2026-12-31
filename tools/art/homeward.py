"""Art for the way home (Skins/Homeward.lua): the portal that closes over the screen while the hearthstone is cast, and the
wreath of its specialization around it. The smoke, snow and fire in it come from weather.py.

homeward.py [--out DIR] [NAME ...]      DIR defaults to the repository's PythonUI folder.

Media/Shared/Fold<Kind>            the portal: its runes, the dark behind it and the sign of the hearth, all white
Media/Shared/Sign<Shape>           the frame of the portal, a wreath of that shape, white, the addon colors it
"""
import argparse
import math
import time
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi
from build import ROOT, WORKERS, tga, write
from pyart.growth import *
from pyart.kit import flat
from pyart.render import Canvas
from pyart.shapes import *
from weather import noise

OPEN, RIM = 512, 256

turned = lambda s, a, x=0, y=0: s.tf(T(x, y, a)).polys
slash = lambda x, a, l=94, w=30, y=0: turned(taper([(7, -l), (-1, -l * .5), (-4, 0), (-1, l * .5), (7, l)], [1, w * .74, w, w * .74, 1]), a, x, y)
rag = lambda n, r, d, seed: poly(*[(math.cos(t) * k, math.sin(t) * k) for t, k in zip(np.linspace(0, 2 * math.pi, n, endpoint=False), r + d * np.random.default_rng(seed).uniform(-1, 1, n))])
def crescent():
    a, b = np.linspace(-2.2, 2.2, 40), np.linspace(1.75, -1.75, 40)
    out = np.stack([-86 * np.cos(a), 86 * np.sin(a)], 1)
    x, y = out[-1]
    return [np.vstack([out, np.stack([18 - 62 * np.cos(b), y * np.sin(b) / np.sin(1.75)], 1)])]


OPENINGS = {
    'Cut': lambda: [slash(0, 38, 98, 34)],
    'Cross': lambda: [slash(0, 40, 96, 32), slash(0, -40, 96, 32)],
    'Shield': lambda: [poly((0, -88), (62, -68), (66, 6), (40, 56), (0, 90), (-40, 56), (-66, 6), (-62, -68)).polys],
    'Gate': lambda: [Shape([spline([(-46, 92), (-46, -20), (-34, -58), (0, -94), (34, -58), (46, -20), (46, 92)])]).polys],
    'Sun': lambda: [star(16, 92, 52).polys],
    'Star': lambda: [star(4, 96, 30).polys, star(4, 58, 30, 45).polys],
    'Arrow': lambda: [poly((0, -94), (56, 6), (22, -4), (22, 92), (0, 76), (-22, 92), (-22, -4), (-56, 6)).polys],
    'Iris': lambda: [circle(0, 0, 66).polys] + [turned(poly((-5, -60), (-3, -94), (3, -94), (5, -60)), a) for a in range(0, 360, 90)],
    'Jaw': lambda: [poly(*[(x, -44 if i % 2 else -10) for i, x in enumerate(range(-96, 97, 24))], *[(x, 44 if i % 2 else 10) for i, x in enumerate(range(96, -97, -24))]).polys],
    'Drop': lambda: [Shape([np.vstack([spline([(0, -94), (-26, -26), (-56, 24), (-40, 70), (0, 88)]), spline([(0, 88), (40, 70), (56, 24), (26, -26), (0, -94)])])]).polys],
    'Wings': lambda: [blob(*[(s * x, y) for x, y in ((0, -30), (24, -50), (60, -64), (96, -56), (80, -34), (72, -30), (66, -8), (54, -6), (46, 16), (32, 14), (16, 40))], (0, 60)).polys for s in (-1, 1)],
    'Eye': lambda: [blob((-96, 0), (-50, -36), (0, -50), (50, -36), (96, 0), (50, 36), (0, 50), (-50, 36)).polys],
    'Bolt': lambda: [poly((26, -96), (-50, 14), (-8, 10), (-30, 96), (54, -22), (12, -18), (60, -96)).polys],
    'Gust': lambda: [turned(taper([(-6, 0), (30, -26), (72, -12), (90, 34)], [44, 46, 26, 1]), a) for a in range(0, 360, 90)],
    'Diamond': lambda: [poly((0, -94), (54, 0), (0, 94), (-54, 0)).polys] + [turned(poly((0, -14), (11, 0), (0, 14), (-11, 0)), 0, x, y) for x, y in ((-64, -48), (64, -48), (-64, 48), (64, 48))],
    'Flame': lambda: [flame(180, 104, 14).tf(T(0, 90)).polys],
    'Flake': lambda: [turned(poly((-13, 0), (-9, -52), (-26, -70), (-7, -66), (0, -96), (7, -66), (26, -70), (9, -52), (13, 0)), a) for a in range(0, 360, 60)] + [star(6, 44, 34).polys],
    'Portal': lambda: [rag(26, 70, 17, 3).polys],
    'Crack': lambda: [poly((-14, -96), (4, -52), (-22, -26), (-6, -16), (-52, 10), (-94, 4), (-48, 26), (-18, 22), (-24, 56), (-2, 94), (6, 52), (26, 30), (18, 14), (54, 6), (94, -22), (46, -14), (22, -24), (34, -48), (10, -58)).polys],
    'Moon': lambda: [crescent()] + [turned(star(4, 20, 6), 0, 30, -6)],
    'Claws': lambda: [slash(-50, 24, 88, 26, 6), slash(0, 24, 98, 32), slash(50, 24, 88, 26, -6)],
    'Leaf': lambda: [leaf(188, 96, 10).tf(T(-4, 94)).polys],
}


SMALL = {'Iris', 'Moon', 'Flake', 'Sun', 'Portal', 'Star', 'Gust', 'Crack'}  # as wide as high: fewer of them, and larger


def distance(polys, size):
    """How far each pixel lies outside of the shapes, in units of the finished picture."""
    c = Canvas(size, size, 1)
    inside = np.zeros((size, size), bool)
    for q in polys: inside |= np.asarray(c.raster(Shape([q]))) > .5
    inside = ndi.gaussian_filter(inside.astype(np.float32), 3) > .5  # no hard corners
    d = ndi.distance_transform_edt(~inside) - ndi.distance_transform_edt(inside)
    return ndi.gaussian_filter(d.astype(np.float32), 1) * OPEN / size


def wreath(shapes, n, radius, high, size, lean=0):
    """The shape n times around the middle, its top to the outside. radius, high: as a part of the picture."""
    out = []
    for i in range(n):
        a = 2 * np.pi * (i + lean) / n
        c, s_ = np.cos(a), np.sin(a)
        for q in (q for polys in shapes for q in polys):
            q = np.asarray(q, float) * high * size / 190
            x, y = q[:, 0], q[:, 1] - radius * size
            out.append(np.stack([x * c - y * s_, x * s_ + y * c], 1))
    return distance(out, size)


def sign(name):
    """The frame of the portal: the shape of the specialization as a wreath that the smoke has formed: soft edges,
    brighter at its rim, and uneven like the smoke itself. Its middle is empty."""
    size = OPEN * 2
    r, _ = polar(size)
    width = np.ptp(np.concatenate([np.asarray(q, float) for polys in OPENINGS[name]() for q in polys])[:, 0]) / 190
    v = np.zeros_like(r)

    def lay(d, rim, fill):
        nonlocal v
        art = np.where(d > 0, rim * np.exp(-(d / 1.7) ** 2), fill + (rim - fill) * np.exp(-(np.minimum(d, 0) / 4.5) ** 2))
        v = np.maximum(v * np.where(d < 0, .25, 1), art)

    n = int(np.clip(round(2 * np.pi * .345 / (max(width, .36) * .185)), 8, 14))
    lay(wreath(OPENINGS[name](), n, .33, .19 if name in SMALL else .235, size, .5), .3, .1)  # behind, between the others
    lay(wreath(OPENINGS[name](), n, .335, .15 if name in SMALL else .175, size), .95, .34)
    if name == 'Eye': lay(wreath([circle(0, 0, 30).polys], n, .335, .175, size), .95, .6)
    v = v * np.clip(.78 + .75 * noise(size, 9, len(name) * 7 + ord(name[0]), .5, 4), .35, 1.1)
    return v * np.clip((.497 - r) / .03, 0, 1)


def runes():
    """The circles of the portal with small runes between them. They turn against the wreath."""
    r, u = polar()
    v = np.zeros_like(r)

    def ring(at, line, thick=.9):
        nonlocal v
        v = np.maximum(v, line * np.exp(-((r - at) * OPEN / thick) ** 2))

    for at, line, thick in ((.2, .95, 1.3), (.212, .45, .7), (.247, .4, .7), (.425, .28, .7)): ring(at, line, thick)
    n = 12
    k = n * 4  # small runes: strokes and dots between the two inner circles
    x = (u * k) % 1 - .5
    kind = np.floor(u * k).astype(int) % 4
    y = (r - .2295) * OPEN
    across = x * 2 * np.pi * .2295 / k * OPEN
    rune = np.where(kind == 0, np.hypot(across, y) - 1.6, np.where(kind == 2, np.abs(np.hypot(across, y) - 3.6), np.hypot(np.maximum(np.abs(y) - 4, 0), across + y * .45 * np.where(kind == 1, 1, -1))))
    v = np.maximum(v, .6 * np.exp(-(np.maximum(rune, 0) / .9) ** 2))
    dot = np.hypot((((u * n) % 1) - .5) * 2 * np.pi * .425 / n * OPEN, (r - .425) * OPEN)
    v = np.maximum(v, .7 * np.exp(-(np.maximum(dot - 1.6, 0) / .9) ** 2))
    return v * np.clip((.497 - r) / .03, 0, 1)


def hearth():
    """The sign of the hearth: one soft stroke that winds home into the middle, in a warm light."""
    r, u = polar()
    turns, far = 2.6, .3
    best = np.zeros_like(r)
    for k in range(-1, 4):
        t = (u + k + .25) / turns  # 0 in the middle, 1 at the end of the stroke
        at = far * np.clip(t, 0, 1) ** 1.15
        half = .017 * np.sin(np.pi * np.clip(t, 0, 1) ** .75) ** .7 + 1e-4
        d = np.abs(r - at) / half
        best = np.maximum(best, np.where((t > 0) & (t < 1), 1 / (1 + np.exp(np.minimum((d - 1) * 5, 50))), 0))
    glow = .5 * np.exp(-(r / .2) ** 2) * np.clip((.5 - r) / .2, 0, 1)
    return np.maximum(best * .85, 0) * .9 + glow * (1 - best * .5)


# --- the portal ---

FOLDS = 'Hearth', 'Runes', 'Dark'
HOLE = .26  # the radius of the hole in the dark, as a part of the picture


def polar(size=OPEN * 2):
    y, x = (np.mgrid[:size, :size] + .5) / size - .5
    return np.hypot(x, y), np.arctan2(y, x) / (2 * np.pi)


def fold(name):
    if name == 'Dark':  # what lies behind it all: a hole with a soft edge, and solid from there on over the whole screen
        r, _ = polar(RIM)
        t = np.clip((r / HOLE - 1) / .85, 0, 1)
        return flat((1, 1, 1), t * t * (3 - 2 * t))
    v = hearth() if name == 'Hearth' else runes()
    v = np.asarray(v, np.float32).clip(0, 1).reshape(OPEN, 2, OPEN, 2).mean((1, 3))
    return flat((1, 1, 1), np.round(((v - .05) / .95).clip(0, 1) * (n := 60 if name == 'Hearth' else 24)) / n)


def job(a):
    name, out = a
    if name in FOLDS: return write(out / 'Media/Shared' / f'Fold{name}.tga', tga(fold(name), 0))
    v = np.asarray(sign(name), np.float32).clip(0, 1).reshape(RIM, 4, RIM, 4).mean((1, 3))
    write(out / 'Media/Shared' / f'Sign{name}.tga', tga(flat((1, 1, 1), np.round(v * 28) / 28), 5))


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', type=Path, default=ROOT)
    ap.add_argument('names', nargs='*', help='only these pictures')
    o, t0 = ap.parse_args(), time.time()
    names = o.names or [*OPENINGS, *FOLDS]
    with ProcessPoolExecutor(WORKERS) as pool:
        list(pool.map(job, [(n, o.out) for n in names]))
    print(f'{len(names)} pictures in {time.time() - t0:.0f}s')
