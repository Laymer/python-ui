"""The border of a button. The class gives the corners, the specialization the edge and its middle: no two are alike.
A band in the color of the jewel lies between two thin rails of metal."""
import numpy as np
from kit import BODY, JEWEL, METAL, sm
from looks import LOOKS

SPECS = [i for i in LOOKS if 'DEFAULT' not in i and 'MONSTER' not in i]
OUT = 28.6  # as far out as a corner reaches


def corner(n, u, v, a):
    """Inside > 0. u, v: how far in from the outer corner along both sides"""
    lo, hi = np.minimum(u, v), np.maximum(u, v)
    if n == 0: return np.minimum(a - hi, u + v - 2.6)                                         # riveted plate, its tip cut off
    if n == 1: return a * .62 - np.hypot(u - a * .46, v - a * .46)                             # round boss
    if n == 2: return np.maximum(1.5 - np.abs(hi - a * .92), np.maximum(1.5 - np.abs(hi - a * .5), 1.3 - np.abs(u - v)))  # lacing
    if n == 3: return np.minimum(a * 1.25 - hi, (a * 1.25 - hi) * .42 - np.abs(lo - 2.6) + 1.2)  # two blades that meet
    if n == 4: return np.max([a * .3 - np.hypot(u - i, v - j) for i, j in ((a * .3, a * .3), (a * .82, a * .3), (a * .3, a * .82))], 0)  # clover
    if n == 5: return np.where((hi % (a * .52)) < a * .1, -1, np.minimum(a * 1.05 - hi, 5.4 - hi // (a * .52) * 1.1 - lo))  # stacked blocks
    if n == 6: return a * .66 - np.abs(u - a * .5) - np.abs(v - a * .5)                          # cut crystal
    if n == 7: return 2.7 * np.clip(1 - hi / (a * 1.5), 0, 1) ** .6 - np.abs(lo - .9 - 3.2 * (np.maximum(hi, 0) / a) ** 1.6)  # claw
    return np.minimum(2.9 * np.sin(np.pi * np.clip((hi - 1) / (a * 1.35), 0, 1)) ** .8 - np.abs(lo - 2.9), hi - 1)  # two leaves


def round_(s, f, x):
    """The same border for a round button: an opening of 52 pixels as in the square one"""
    known = s.id in SPECS; n = SPECS.index(s.id) if known else 0; c, k = divmod(n, 3) if known else (0, -1)
    X, Y = f.X - x, f.Y; r = np.hypot(X, Y); t = np.arctan2(X, -Y); all_ = (slice(None), slice(None))
    band = 25.9; on = abs(r - band) < 1.7; f.put(all_, 5.2 + .3 * f.n1, on, BODY); f.ink = np.where(on & (f.m == BODY), .60, f.ink)
    for q, w in ((24.5, .95), (27.3, .85)):
        h = 1 if k < 1 else .45 + .55 * (np.abs(np.sin(t * 24)) > .28) if k == 1 else .62 + .38 * np.abs(np.sin(t * 32 + (r - band) * 1.2))
        f.put(all_, 5.6 + np.sqrt(np.clip(w * w - (r - q) ** 2, 0, None)) * 1.5 * h + .15 * f.n2, abs(r - q) < w, METAL)
    # Fittings in the shape of the class. Their number and their length tell the specializations apart.
    many, turn, long = (4, .785, 9.5) if k < 1 else (6, 0, 5.) if k == 1 else (8, .393, 5.2)
    w = (t - turn) / 6.2832 * many; u = (w - np.round(w)) / many * 6.2832 * 26; v = r - 25.9; w = np.abs(u) / long; h = np.abs(v)
    d = (np.minimum(long - np.abs(u), 2.7 - h),                                         # plate
         2.8 * np.sqrt(np.clip(1 - w * w, 0, 1)) - h,                                   # long boss
         np.where(np.abs(u) % 2.2 < 1.3, np.minimum(long * .9 - np.abs(u), 2.5 - h), -1),  # lacing
         2.8 * (1 - w) - h,                                                             # two blades
         np.max([2.5 * (1 - .2 * abs(j)) - np.hypot(u - j * long * .5, v) for j in (-1, 0, 1)], 0),  # clover
         np.minimum(long - np.abs(u), 2.8 - 1.3 * np.floor(w * 2.99) / 2 - h),          # stacked blocks
         2.8 * np.clip(1.5 - 1.5 * w, 0, 1) - h,                                        # cut crystal
         2.4 * np.sqrt(np.clip(1 - w, 0, 1)) - np.abs(v + np.sign(u) * .7 * w),  # claws
         2.7 * np.sin(np.pi * np.clip(w, 0, 1)) ** .8 - h)[c]                           # two leaves
    on = d > 0; f.put(all_, 7.2 + 2. * sm(d / 1.2) + .4 * f.n1 + .25 * f.n2, on, METAL); f.ink = np.where(on, 0, f.ink)
    for i in range(many):
        a = turn + i * 6.2832 / many; p, q = x + np.sin(a) * 25.9, -np.cos(a) * 25.9
        if c != 8: f.stud(p, q, 1.5, 9.9, JEWEL)


def rim(s, f, x):
    known = s.id in SPECS; n = SPECS.index(s.id) if known else 0; c, k = divmod(n, 3)
    if not known: c, k = [i.split('_')[0] for i in SPECS[::3]].index(s.id.split('_')[0]) if 'DEFAULT' in s.id else 0, -1
    X, Y = f.X - x, f.Y; m, t = np.maximum(abs(X), abs(Y)), np.minimum(abs(X), abs(Y)); all_ = (slice(None), slice(None))
    band = 25.9; on = abs(m - band) < 1.5; f.put(all_, 5.2 + .3 * f.n1, on, BODY); f.ink = np.where(on & (f.m == BODY), .60, f.ink)
    for r, w in ((24.5, .95), (27.1, .75)):
        h = 1 if k < 0 or k == 0 else .45 + .55 * (np.abs(np.sin(t * 1.02)) > .28) if k == 1 else .62 + .38 * np.abs(np.sin((t + (m - band) * .8) * 1.5))
        f.put(all_, 5.6 + np.sqrt(np.clip(w * w - (m - r) ** 2, 0, None)) * 1.5 * h + .15 * f.n2, abs(m - r) < w, METAL)
    a = {0: 7.2, 1: 8.6, 2: 6.4}.get(k, 6.)
    for i in (-1, 1):
        for j in (-1, 1):
            u, v = OUT - X * i, OUT - Y * j; d = corner(c, u, v, a); d = np.where((u > -1) & (v > -1) & (np.maximum(u, v) < a * 2.2), d, -1)
            hh = 7.2 + 2. * sm(d / 1.2) + .4 * f.n1 + .25 * f.n2; q = f.put(all_, hh, d > 0, METAL); f.ink = np.where(q, 0, f.ink)
            if c in (1, 4, 6): e = d - a * (.34 if c != 4 else .17); q = f.put(all_, 9.6 + 1.3 * sm(e / 1.3), e > 0, JEWEL)
            elif c in (0, 5): [f.stud(x + i * (OUT - p), j * (OUT - q_), .95, 9.2) for p, q_ in ((3, 3), (a - 1.6, 2.6), (2.6, a - 1.6))]
    if k == 1:   # a small jewel in the middle of each side
        for i, j in ((0, 1), (0, -1), (1, 0), (-1, 0)): f.stud(x + i * 25.9, j * 25.9, 2., 7); f.stud(x + i * 25.9, j * 25.9, 1.25, 9.4, JEWEL)
    if k == 2:   # clasps across the band
        for p in (-6.5, 6.5): f.put(all_, 7.4 + .3 * f.n2, (abs(m - band) < 1.9) & (abs(t - abs(p)) < 1.1), METAL); f.ink = np.where((abs(m - band) < 1.9) & (abs(t - abs(p)) < 1.1), 0, f.ink)
