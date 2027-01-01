"""Everything else of the book "Your Legend": the frames of the cards, their back, their signs, paper, leather and the page curl.

    python cards.py OUT
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent), str(HERE.parent / 'forged')]
import numpy as np
from scipy import ndimage as ndi
from icons import BO, G, GO, LE, M, ST, WO, Canvas, Pen, T, poly
from land import fractal
from kit import BODY, HOLE, JEWEL, METAL, Forge, sm
from weather import blp

f = lambda s: np.array([int(s[i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32)
# one frame for each rarity, the richer the rarer: material, color, metal, jewel
RARE = {1: ('wood', (.30, .21, .13), (.50, .50, .52), (.80, .82, .86)), 2: ('stone', (.17, .24, .36), (.64, .72, .82), (.16, .46, .98)),
        3: ('stone', (.22, .11, .32), (.74, .60, .84), (.66, .24, .96)), 4: ('stone', (.30, .10, .04), (.95, .68, .24), (1., .52, .06))}
CARD = (88., 128.)  # units of half its picture: it is drawn 2.9 pixels a unit, 512 x 768 for a card of 176 x 256


def frame(n):
    look = RARE[n]; g = Forge(512, 768, 2.72, look, 40 + n); w, h = 84., 128.; top = -h + 10
    g.frame(-w + 13, -h + 13, w - 13, h - 13, 13, 6.5, .7, joint=0); g.rail(-w + 1.5, -h + 1.5, w - 1.5, h - 1.5, 1.7, 6, 7); g.rail(-w + 12, -h + 12, w - 12, h - 12, 1.6, 6.4, 3)
    # the picture above, the plate for the name across, the text below
    q = g.box(-w + 13, 18, w - 13, h - 13, 0); on = (abs(g.X[q]) < w - 13) & (g.Y[q] > 18) & (g.Y[q] < h - 13); g.a[q] = np.where(on, 1.4 + .5 * g.n1[q], g.a[q]); g.m[q] = np.where(on, BODY, g.m[q]); g.tone[q] = np.where(on, .34, g.tone[q]); g.u[q] = np.where(on, g.X[q], g.u[q]); g.v[q] = np.where(on, g.Y[q], g.v[q])
    if look[0] == 'wood': g.dark = np.zeros_like(g.a); g.dark[q] = np.where(on, .55, 0)
    g.body(-w - .5, 8, w + .5, 30, 9.5, 5, .5, joint=0); g.rail(-w + .5, 9, w - .5, 29, 1.5, 9.6, 5)
    q = g.box(-w + 7, 12, w - 7, 26, 0); on = (abs(g.X[q]) < w - 7) & (abs(g.Y[q] - 19) < 7.2); g.a[q] = np.where(on, 6.6 + .4 * g.n1[q], g.a[q]); g.tone[q] = np.where(on, .30, g.tone[q]); g.m[q] = np.where(on, BODY, g.m[q])
    if look[0] == 'wood': g.dark[q] = np.where(on, .6, g.dark[q])
    corner = lambda x, y, a: [g.plate(x * (w - 2.5), y * (h - 2.5), -x, -y, a)]
    for x in (-1, 1):
        for y in (-1, 1): corner(x, y, 13 + 2.4 * n)
        if n > 1: g.gem(x * (w - 6), -h * .42, 2.4 + .5 * n, 8)
        if n > 2: g.strap(x * (w - 6.5) - 0, -h * .1, -9, 9, 0, 6.2)
    if n > 2:  # a crown of metal above
        for x in (-1, 1):
            for i in range(3 if n == 3 else 5): g.leaf_ = None; t = (i + 1) * (7.5 if n == 4 else 8.5); g.bar(x * (t + 4), -h + 6, x * (t + 9), -h - 0 + 1.5 + i * .4, 2.6 - .3 * i, 9)
    if n == 4:
        for x in (-1, 1): g.bar(x * 14, h - 6, x * 46, h - 6, 2.2, 8.5); g.gem(x * 52, h - 6.5, 3.2, 8.5)
    g.gem(0, h - 6.5, 4.6 + .7 * n, 11.5)  # on the lower rim: the plate belongs to the name
    a = g.shade(shadow=.5); y, x = np.mgrid[:768, :512]; X, Y = (x + .5 - 256) / 2.72, (y + .5 - 384) / 2.72; hole = (abs(X) < w - 12.4) & (Y > -h + 12.4) & (Y < 9) & ~((np.hypot(X, Y - 8) < 13)); a[..., 3] = np.where(hole & (a[..., 3] < .9), a[..., 3], a[..., 3])
    return a


def back(_):
    g = Forge(512, 768, 2.72, ('stone', (.13, .125, .13), (.62, .60, .58), (.6, .6, .6)), 71); w, h = 84., 128.
    g.body(-w, -h, w, h, 4, 8, .7, joint=0); g.frame(-w + 13, -h + 13, w - 13, h - 13, 13, 7, .7, joint=0)
    for d, r in ((1.5, 1.7), (12, 1.5), (18, .8)): g.rail(-w + d, -h + d, w - d, h - d, r, 6.4, 6)
    for r, k in ((44, 1.6), (50, 1.), (62, .9)): g.hoop(0, 0, r, k, 5.6)
    for i in range(24): t = i * np.pi / 12; g.bar(np.sin(t) * 51, np.cos(t) * 51, np.sin(t) * 61, np.cos(t) * 61, .8 if i % 2 else 1.5, 5.4)
    for y in (-1, 1):
        for i in range(3): g.rail(-46 + i * 9, y * 92 - 14 + i * 5, 46 - i * 9, y * 92 + 14 - i * 5, .9, 5.4, 6)
    for x in (-1, 1):
        for y in (-1, 1): g.plate(x * (w - 2.5), y * (h - 2.5), -x, -y, 21); g.stud(x * 58, y * 58, 3.4, 6)
    return g.shade(shadow=.5)


BLUE, RED, GREEN, VIO, LIGHT, ICE = (M(s) for s in ('#0c2050 #2458b0 #70a8f0 #e8f4ff', '#3c0404 #a01410 #f04838 #ffd0b8', '#0c300c #2c7c24 #7cc850 #e8ffd0', '#280c50 #6c34b8 #b888f0 #f4e8ff', '#7c5c20 #dcb048 #fff0b0 #ffffff', '#2c5078 #6cacdc #c0e8ff #ffffff'))
def flag(p, m): from pyart.shapes import taper; p(taper([(-30, 56), (-30, -54)], [6, 6]), WO, 3); p(poly((-27, -50), (14, -46), (40, -52), (36, -26), (42, -4), (12, -10), (-27, -6)), m, 7, eng=[[(-20, -28), (34, -28)]], ewidth=2); p(poly((-36, -54), (-30, -66), (-24, -54)), GO, 3)
def crown(p, m): from pyart.shapes import circle; p(poly((-44, 30), (-50, -26), (-26, 0), (-16, -44), (0, -6), (16, -44), (26, 0), (50, -26), (44, 30)), m, 8); p(poly((-46, 24), (46, 24), (44, 42), (-44, 42)), m, 6); [p(circle(x, y, 6), n, 4) for x, y, n in ((-50, -30, RED), (-16, -48, BLUE), (16, -48, BLUE), (50, -30, RED), (0, 32, RED), (-24, 32, BLUE), (24, 32, BLUE))]
def gate(p, m): from pyart.shapes import blob, taper; p(blob((-42, 50), (-42, -16), (-24, -44), (0, -52), (24, -44), (42, -16), (42, 50)), ST, 8); p(blob((-27, 50), (-27, -10), (-14, -30), (0, -34), (14, -30), (27, -10), (27, 50)), M('#020204 #08080c #101018 #20202c'), 2); [p(taper([(x, 50), (x, -28 + abs(x) * .5)], [4, 4]), m, 2) for x in (-16, 0, 16)]; [p(taper([(-26, y), (26, y)], [4, 4]), m, 2) for y in (2, 26)]
def stone_(p, m): from pyart.shapes import blob; p(blob((-32, 50), (-34, -20), (-20, -46), (0, -52), (20, -46), (34, -20), (32, 50)), m, 11, eng=[[(0, -34), (0, 6)], [(-13, -20), (13, -20)], [(-18, 20), (18, 20)], [(-14, 30), (14, 30)]], ewidth=3)
def scroll(p, m): p(poly((-32, -40), (32, -40), (28, 40), (-36, 40)), m, 6, eng=[[(-22, y), (22 - k, y)] for y, k in ((-24, 0), (-12, 8), (0, 2), (12, 14))], ewidth=2.2); p(poly((-42, -50), (40, -50), (40, -36), (-42, -36)), BO, 6); p(poly((-44, 36), (36, 36), (36, 50), (-44, 50)), BO, 6); from pyart.shapes import circle; p(circle(16, 24, 11), RED, 5)
def compass(p, m): from pyart.shapes import circle; p(circle(0, 0, 50), m, 9); p(circle(0, 0, 38), M('#141c24 #2c3c4c #50687c #90a8b8'), 4); [p.to(T(rot=a))(poly((-6, 0), (0, -34 if a % 90 == 0 else -22), (6, 0)), n, 3) for a, n in ((45, BO), (135, BO), (225, BO), (315, BO), (90, ST), (180, ST), (270, ST), (0, RED))]; p(circle(0, 0, 6), m, 4)
def fire(p, m): from pyart.shapes import taper; [p.to(T(0, 40, a))(taper([(-46, 0), (46, 0)], [11, 9]), WO, 5) for a in (14, -14)]; G['flames'](p.to(T(0, -10, 0, .86)), m)
def coins(p, m): from pyart.shapes import circle; [(p(circle(x, y, 19, 9), m, 4), p(circle(x, y - 1, 12, 5), m, 2)) for x, n in ((-24, 3), (22, 5), (0, 2)) for y in range(44 if x else 52, (44 if x else 52) - n * 11, -11)]
def laurel(p, m): from pyart.motifs import leaf; [p.to(T(s * 40 * np.sin(t), 6 - 40 * np.cos(t), s * np.degrees(t) + s * 38))(leaf(26, 13), m, 4) for t in np.linspace(.5, 2.9, 8) for s in (-1, 1)]; p(poly((0, -22), (6, -6), (22, -6), (9, 4), (14, 20), (0, 10), (-14, 20), (-9, 4), (-22, -6), (-6, -6)), GO, 5)
def chest(p, m): p(poly((-46, -4), (46, -4), (42, 42), (-42, 42)), WO, 7, eng=[[(-44, 14), (44, 14)], [(-43, 28), (43, 28)]], ewidth=2); from pyart.shapes import blob, circle; p(blob((-48, -4), (-44, -34), (0, -44), (44, -34), (48, -4)), WO, 10); [p(poly((x - 6, -40), (x + 6, -40), (x + 6, 42), (x - 6, 42)), m, 4) for x in (-30, 30)]; p(poly((-48, -9), (48, -9), (48, 1), (-48, 1)), m, 4); p(circle(0, 0, 11), m, 5); p(circle(0, 1, 4), M('#040404 #080808 #101010 #202020'), 1)
OWN = dict(flag=flag, crown=crown, gate=gate, tomb=stone_, scroll=scroll, compass=compass, fire=fire, coins=coins, laurel=laurel, chest=chest)
SIGNS = {'Friend': ('scroll', BO), 'Hero': ('laurel', GREEN), 'Camp': ('fire', M('#7c1c00 #e05008 #ffb020 #fffcc8')), 'Boss': ('skull', RED), 'Clear': ('crown', GO), 'Flawless': ('wingg', LIGHT),
         'Close': ('drops', RED), 'Fall': ('tomb', ST), 'Quests': ('book', RED), 'Gold': ('coins', GO), 'Explore': ('boot', LE), 'Battle': ('flag', RED), 'Rank': ('shield', BLUE)}


def sign(name):
    g, m = SIGNS[name]; c = Canvas(256, 256, 2, name); (OWN.get(g) or G[g])(Pen(c, T(0, 2, 0, 1.92)), m); a = np.asarray(c.finish(), np.float32); e = a[..., 3]; e[:3] = e[-3:] = 0; e[:, :3] = e[:, -3:] = 0; return a


def paper(_):
    """A page: warm in the middle, worn and brown at its edges, darker toward the spine on the left"""
    n, k = fractal(5, 8, .6, 5), fractal(8, 6, .6, 7); g = np.random.default_rng(1).random((1024, 1024)); r = np.random.default_rng(2); y, x = np.mgrid[:1024, :1024] + .5
    fib = ndi.gaussian_filter(g, (.7, 6)) + ndi.gaussian_filter(r.random((1024, 1024)), (5, .7)); fib = (fib - fib.mean()) / fib.std()
    c = f('#b08f5e') + (f('#dcc79a') - f('#b08f5e')) * np.clip(n * 1.5 - .15, 0, 1)[..., None]; c = c * (1 + fib * .020)[..., None] * (1 + .10 * (fractal(9, 7, .8, 60) - .5))[..., None]
    e = np.minimum(np.minimum(1024 - x, y), 1024 - y) + (n - .5) * 90; c = c * (1 - .58 * np.exp(-np.clip(e, 0, None) / 34))[..., None]; c = c * (1 - .16 * np.clip((k - .66) * 6, 0, 1))[..., None]
    c = c * (1 - .55 * np.exp(-x / 60))[..., None] * (1 + .05 * np.exp(-((x - 150) / 70) ** 2))[..., None]
    torn = sm((np.minimum(np.minimum(1024 - x, y), 1024 - y) + (fractal(12, 6, .65, 24) - .5) * 13 - 6) / 2.5); return np.dstack([c, torn])


def leather(_):
    """Grain of leather, gray: the book gets the color of the specialization. It repeats."""
    from scipy.spatial import cKDTree
    p = np.random.default_rng(4).random((3400, 2)) * 512; q = np.concatenate([p + [i * 512, j * 512] for i in (-1, 0, 1) for j in (-1, 0, 1)]); y, x = np.mgrid[:512, :512]
    d, _ = cKDTree(q).query(np.stack([x, y], -1).reshape(-1, 2), k=2); z = ndi.gaussian_filter(np.clip((d[:, 1] - d[:, 0]).reshape(512, 512) / 4, 0, 1), .8, mode='wrap'); gx = np.roll(z, -1, 1) - np.roll(z, 1, 1); gy = np.roll(z, -1, 0) - np.roll(z, 1, 0)
    v = np.clip((.58 + (-gx - gy) * .5) * (.62 + .38 * z), 0, 1); return np.dstack([v, v, v, np.ones_like(v)])


def patch(_):
    """Soft edge for the pictures on the pages: the paint runs out on the paper"""
    y, x = np.mgrid[:256, :512]; n = fractal(21, 6, .6, 9)[:256, :512]; e = np.minimum(np.minimum(x, 511 - x), np.minimum(y, 255 - y)) - 4 - n * 15; return np.dstack([np.ones((256, 512, 3)), sm(e / 5)])


def ribbon(_):
    """A bookmark that hangs out of the book, white: colored by the addon"""
    c = Forge(256, 64, 2.4, ('wood', (.62, .60, .58), (.8, .8, .8), (.8, .8, .8)), 5); c.kind = 'stone'; c.body(-60, -10.5, 52, 10.5, 2.4, 2, .3, joint=0); a = c.shade(shadow=.55); y, x = np.mgrid[:64, :256]; tail = 128 + 50 * 2.4 - np.clip(11 - abs(y - 31.5) * .42, 0, 12) * 1.3
    X, Y = (x - 128) / 2.4, (y - 31.5) / 2.4; a[..., :3] *= (1 - .45 * np.exp(-((abs(Y) - 8) / .5) ** 2))[..., None]; a[..., 3] *= sm((tail - x) / 2 + .5); return a


FILES = {**{f'Card{n}': (frame, n) for n in RARE}, 'CardBack': (back, 0), 'Paper': (paper, 0), 'Leather': (leather, 0), 'Patch': (patch, 0), 'Ribbon': (ribbon, 0), **{f'Sign{n}': (sign, n) for n in SIGNS}}


def job(a):
    name, out = a; fn, k = FILES[name]; p = np.asarray(fn(k), np.float32)
    if len(p) == 768: p = np.stack([ndi.zoom(np.pad(p[..., i], ((2, 2), (0, 0)), 'edge'), (4 / 3, 1), order=1)[2:-2][:1024] for i in range(4)], -1); p = np.pad(p, ((0, 1024 - len(p)), (0, 0), (0, 0)), 'edge')  # the game wants powers of two
    (Path(out) / f'{name}.blp').write_bytes(blp(p, name != 'Leather', small=name.startswith(('Card', 'Sign')))); return name


if __name__ == '__main__':
    out, *only = sys.argv[1:]; Path(out).mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(6) as p: print(*p.map(job, [(n, out) for n in only or FILES]))
