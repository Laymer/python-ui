"""What surrounds the action bars: every spec has a design of its own, and only a few have smoke. Run in the repository.

BarSmoke.tga has two rows of 512 x 128 pixels, outside up, seamless sideways: behind the edging (slow) and over it (fast).
Smoke.lua keeps both in place and lets them come and go with the light behind the bars, BarGlow.tga. The designs have no halo of their own."""
import math, re, subprocess, sys, zlib
from io import BytesIO
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi
from PIL import Image, ImageDraw
sys.path[:0] = ['tools/art']
import build
from pyart.render import rgb
from pyart.wrap import smoothstep, smoke

S, W, H = 3, 512, 128
BASE = 'ae6cac3'  # MinimapSmoke is taken from there: its strength on the screen stays about as it was
TAU = 2 * math.pi
LIGHT = 1.4  # of the colors on the screen, without any halo
YY, XX = (np.mgrid[:H * S, :W * S] + .5) / S
N = 110 - (YY - 6) * 1.1  # distance from the bar
X = XX[0]
yof = lambda n: 6 + (110 - n) / 1.1


def wave(c, *h):
    """n along the bar: c + a sin(k turns + p)."""
    return lambda s: c + sum(a * np.sin(TAU * k * s / W + p) for a, k, p in h)


def gate(k, p, lo=-.3, hi=.5):
    """Comes and goes along the bar."""
    return lambda s: smoothstep(lo, hi, np.sin(TAU * k * s / W + p) * .7 + np.sin(TAU * (k + 1) * s / W + p * 2.3) * .5)


class Row:
    def __init__(self, seed):
        self.a, self.g = np.zeros((H * S, W * S, 4)), np.random.default_rng(zlib.crc32(seed.encode()))

    def ink(self, m, c):
        m = np.clip(m, 0, 1)[..., None]
        c = np.asarray(rgb(c) if isinstance(c, str) else c)
        self.a = np.concatenate([c * m, m], -1) + self.a * (1 - m)

    def line(self, f, w, c, a=1, on=None):
        """A ribbon. w: a width, or one along the bar."""
        y = f(X)
        d = np.abs(N - y) / np.sqrt(1 + np.gradient(y, X) ** 2)
        w = w(X) if callable(w) else np.full_like(X, w)
        self.ink(np.exp(-(d / (w * .55 + .25)) ** 2) * a * np.minimum(w, 1) * (on(X) if on else 1), c)

    def licks(self, count, foot, size, c, a, seed, lean=8):
        """Thin tongues of flame that bend with the current."""
        g = np.random.default_rng(seed)
        at = [((i + g.uniform(.1, .9)) * W / count, foot + g.uniform(-4, 5), g.uniform(-12, 8), size * g.uniform(.55, 1.15), g.uniform(.6, 1)) for i in range(count)]

        def lick(p, i):
            t = np.linspace(0, 1, 18)
            x, y = lean * t ** 2 + (2.6 if i % 2 else -1.6) * np.sin(t * 4.4), -12 + 40 * t
            w = 5.6 * (1 - t) ** .9 * (.7 + .5 * np.sin(t * 3))
            p.poly(*zip(x - w, y), *zip((x + w)[::-1], y[::-1]))
        self.marks(at, lick, c, a, soft=.7, grow=1)

    def mist(self, ramp, a=.6, cell=70, reach=34, wisps=False, seed=1):
        f = dict(ramp=ramp, dens=.8, cell=cell, reach=reach, alpha=a)
        k = np.tile(XX[::S, :: S], (1, 3)) + np.repeat([-W, 0, W], W)[None]
        o = smoke(f, k.astype(np.float32), np.tile(N[::S, ::S], (1, 3)).astype(np.float32), seed, W, 108, wisps)[:, W:2 * W]
        o = np.stack([np.asarray(Image.fromarray(o[..., i].astype(np.float32)).resize((W * S, H * S), Image.BILINEAR)) for i in range(4)], -1)
        self.ink(o[..., 3], o[..., :3])

    def marks(self, places, draw, c, a=1, soft=0, grow=1.5):
        """draw(pen, i) for every (s, n, turn, size, strength); the pen takes points around the origin, y points out."""
        im = Image.new('L', (W * S, H * S))
        for i, (s, n, rot, size, k) in enumerate(places):
            one = Image.new('L', im.size)
            for shift in (-W, 0, W):
                if -60 < s + shift < W + 60:
                    draw(Mark(ImageDraw.Draw(one), s + shift, n, rot, size * grow), i)
            im = Image.fromarray(np.maximum(np.asarray(im), (np.asarray(one) * k).astype(np.uint8)))
        m = np.asarray(im) / 255.
        self.ink((ndi.gaussian_filter(m, soft * S, mode=('nearest', 'wrap')) if soft else m) * a, c)

    def spread(self, count, lo, hi, size=(1, 1), rot=(0, 360), k=(.6, 1)):
        """Evenly along the bar, at different heights."""
        g, u = self.g, self.g.uniform
        h = (np.arange(count) * .618 + u()) % 1
        return [((i + u(.2, .8)) * W / count, lo + (hi - lo) * h[i], u(*rot), u(*size), u(*k) * (1 - .35 * h[i])) for i in range(count)]

    def done(self):
        a = self.a.reshape(H, S, W, S, 4).mean((1, 3))
        a *= (smoothstep(-8 * 2.2, 11, N[S // 2::S, S // 2::S]) * smoothstep(6, 22, YY[S // 2::S, S // 2::S]) * smoothstep(122, 118, YY[S // 2::S, S // 2::S]))[..., None]
        a[..., :3] /= np.maximum(a[..., 3:], 1e-4)
        a[..., :3] *= LIGHT
        return a.clip(0, 1)


class Mark:
    def __init__(self, d, s, n, rot, k):
        r = math.radians(rot)
        self.d, self.f = d, lambda x, y: ((s + (x * math.cos(r) - y * math.sin(r)) * k) * S, (yof(n) - (x * math.sin(r) + y * math.cos(r)) * k) * S)
        self.k = k

    def poly(self, *q, v=255):
        self.d.polygon([self.f(*p) for p in q], fill=v)

    def cut(self, w, *q):
        self.path(w, *q, v=70)

    def path(self, w, *q, v=255):
        w = max(1, round(w * self.k * S))
        q = [self.f(*p) for p in q]
        self.d.line(q, fill=v, width=w, joint='curve')
        for x, y in (q[0], q[-1]):
            self.d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=v)

    def dot(self, x, y, r, v=255):
        (x, y), r = self.f(x, y), r * self.k * S
        self.d.ellipse((x - r, y - r, x + r, y + r), fill=v)

    def taper(self, w, *q):
        """A stroke that ends in a point on both sides."""
        q = np.array(q, float)
        t = np.linspace(0, 1, 24)
        u = np.linspace(0, 1, len(q))
        c = np.stack([np.polyval(np.polyfit(u, q[:, i], len(q) - 1), t) for i in (0, 1)], 1)
        v = np.gradient(c, axis=0)
        v = np.c_[-v[:, 1], v[:, 0]] / np.maximum(np.hypot(*v.T), 1e-6)[:, None] * (np.sin(math.pi * t) ** .8 * w / 2)[:, None]
        self.poly(*map(tuple, c + v), *map(tuple, (c - v)[::-1]))


# --- marks ----------------------------------------------------------------------
def star(p, i=0): p.poly((0, 5), (.8, .8), (5, 0), (.8, -.8), (0, -5), (-.8, -.8), (-5, 0), (-.8, .8))
def dot(p, i=0): p.dot(0, 0, 1)
def spark(p, i=0): p.taper(1.8, (-5, 0), (0, 0), (5, 0))
def chip(p, i=0): p.poly(*[((-3, -2), (-1, 3), (3, 1.6), (2, -2.6)), ((-2.4, 0), (0, 2.6), (3, -.4), (0, -2.4)), ((-3.4, -1), (-1, 2), (3.6, 1), (1, -2))][i % 3])
def bubble(p, i=0): p.dot(0, 0, 4); p.dot(0, 0, 3.1, 60); p.dot(-1.2, 1.3, .8)
def drop(p, i=0): p.poly((0, 7), (1.4, 3), (2.8, 0), (2.4, -2.4), (0, -3.6), (-2.4, -2.4), (-2.8, 0), (-1.4, 3))


def flake(p, i=0):
    for a in range(0, 360, 60):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        r = lambda x, y: (x * c - y * s, x * s + y * c)
        p.path(.9, (0, 0), r(6, 0))
        for k in (3.4,):
            p.path(.7, r(k + 1.6, 1.8), r(k, 0), r(k + 1.6, -1.8))


def leaf(p, i=0):
    p.poly((-8, 0), (-4, 2.8), (0, 3.6), (4, 2.4), (8, 0), (4, -2.4), (0, -3.6), (-4, -2.8))
    p.cut(.6, (-7, 0), (6, 0))
    p.path(.8, (-8, 0), (-11, -1))


def oak(p, i=0):
    p.poly((-7, 0), (-5, 2.4), (-3.4, 1.7), (-2, 4), (0, 2.4), (2, 4), (3, 2), (5, 2.4), (7.6, 0), (5, -2.4), (3, -2), (2, -4), (0, -2.4), (-2, -4), (-3.4, -1.7), (-5, -2.4))
    p.cut(.6, (-6, 0), (5, 0))
    p.path(.8, (-7, 0), (-10, .8))


def feather(p, i=0):
    p.taper(5.4, (-11, 0), (-3, 1.6), (4, 1.6), (11, -1.5))
    p.cut(.6, (-10, 0), (-3, 1.2), (4, 1.2), (9, -.8))
    for x in (-4, 2):
        p.cut(.6, (x, 1), (x + 2.4, 3.8))
    p.path(.7, (-10, 0), (-14, -1.2))


def paw(p, i=0):
    p.poly((-3.4, -3), (-3.6, 0), (-1.6, 2), (1.6, 2), (3.6, 0), (3.4, -3), (0, -2))
    for x, y in ((-4.4, 3.4), (-1.6, 5.6), (1.6, 5.6), (4.4, 3.4)):
        p.dot(x, y, 1.35)
        p.path(.5, (x, y + 1.6), (x * 1.06, y + 2.9))


def sign(p, i=0):
    """Arcane letters."""
    G = [([(-3, -5), (-3, 5), (3, 1), (-3, -1)],), ([(0, -5), (0, 5)], [(-3, 2), (0, 5), (3, 2)], [(-3, -2), (3, -2)]), ([(-3, 4), (3, 4), (-3, -4), (3, -4)],), ([(0, 5), (3.4, 0), (0, -5), (-3.4, 0), (0, 5)], [(0, 1.4), (0, -1.4)])]
    for q in G[i % 4]:
        p.path(.9, *q)


def curl(p, i=0):
    q = [(math.cos(t) * (1.4 + t * 1.15), math.sin(t) * (1.4 + t * 1.15)) for t in np.linspace(.4, 9.6, 40)]
    e = q[-1]
    p.path(1.1, *q)
    p.taper(1.6, e, (e[0] - 9, e[1] - 7), (e[0] - 26, e[1] - 7))


def arrow(p, i=0):
    p.path(.8, (-15, 0), (10, 0))
    p.poly((15, 0), (9, 2.2), (10.4, 0), (9, -2.2))
    p.poly((-17, 2.4), (-12, 0), (-17, -2.4), (-14.6, 0))


def strands(p, i=0):
    """A few long hairs that part toward their ends."""
    for j in range(3 + i % 2):
        y, w = (j - 1.4) * 2.1, 1.5 - .18 * j
        p.taper(w, (-22 + 3 * j, y * .3 - 2), (-6, y * .5 + 1.6), (9, y + 1.4), (25 - 4 * j, y * 2.1 - 1.5))


def hexa(p, i=0):
    q = [(math.cos(t) * 9, math.sin(t) * 9) for t in np.arange(7) * math.pi / 3]
    p.path(1, *q)
    if i % 3 == 0:
        p.poly(*[(x * .72, y * .72) for x, y in q], v=80)


def coil(p, i=0):
    """A tentacle that curls at its tip."""
    q = [(-26, -14), (-19, -3), (-11, 3), (-3, 4)] + [(math.sin(t) * 5.5 * (1 - t / 7.5), 9.5 - math.cos(t) * 5.5 * (1 - t / 7.5)) for t in np.linspace(0, 5.4, 18)]
    n = len(q)
    for j in range(n - 1):
        p.path(4.6 * (1 - j / n) + .7, q[j], q[j + 1])


def bolt(row, c, a, w, seeds, n, sway=11):
    g = np.random.default_rng(seeds)
    s0 = 0
    for s0, span in ((g.uniform(0, 60), g.uniform(120, 170)), (g.uniform(230, 290), g.uniform(130, 180))):
        x = np.r_[0, np.cumsum(g.uniform(7, 17, 40))]
        x = x[x < span]
        y = n + g.uniform(-sway, sway, len(x)) * np.sin(math.pi * x / span) ** .4
        t = x / span

        def draw(p, i, q=list(zip(x, y - n)), t=t):
            for j in range(len(q) - 1):
                p.path(w * (.35 + .65 * math.sin(math.pi * t[j])), q[j], q[j + 1])
            for j in (len(q) // 3, 2 * len(q) // 3):
                v = q[j]
                p.path(w * .4, v, (v[0] + 8, v[1] + 9), (v[0] + 12, v[1] + 8), (v[0] + 20, v[1] + 17))
        row.marks([(s0, n, 0, 1, 1)], draw, c, a, grow=1)


# --- the specs: back row, front row, strength, speed, sway ----------------------
F = {}


def flow(key, strength, speed, sway):
    def d(f):
        F[key] = (f, strength, speed, sway)
        return f
    return d


@flow('Mage/Arcane', 1.15, 0.72, 0.5)
def _(b, f):  # a stream of arcane energy: woven strands that swell and thin, with a few letters
    b.line(wave(44, (15, 3, 0), (5, 5, 1)), wave(9, (5, 4, 1)), '#3c2078', .6)
    b.line(wave(44, (-15, 3, 0), (5, 4, 2)), wave(8, (5, 5, 0)), '#2c2c84', .6)
    for i in range(5):
        f.line(wave(46, (14 - 2 * i, 3, i * 1.25), (4, 5 + i % 2, i * 2)), wave(2.4, (1.5, 4 + i % 3, i)), ('#8c50d8', '#5868dc', '#a070e4', '#7044c0', '#7c90e8')[i], .8, gate(2 + i % 2, i * 1.4, -.9, .4))
    f.marks(f.spread(5, 66, 82, (.95, 1.15), (-12, 12), (.6, .8)), sign, '#a078e4', .9)
    f.marks(f.spread(18, 26, 84, (.7, 1.3)), dot, '#c0a4f4', .8)


@flow('Mage/Fire', 1.1, 0.63, 1.2)
def _(b, f):  # flames that lick along the bar, and rising sparks
    b.mist('#1c0602 #6c1c04 #b04408', .85, 48, 32, seed=141)
    b.licks(24, 34, 1.15, '#a83c08', .75, 3)
    f.licks(20, 32, .85, '#dc7c20', .75, 4)
    f.marks(f.spread(24, 34, 98, (.45, .9), (10, 50)), spark, '#e87820')
    f.marks(f.spread(16, 38, 92, (.6, 1.1)), dot, '#f0a840', .85)


@flow('Mage/Frost', 1.26, 0.5, 0.5)
def _(b, f):  # snow on an icy wind
    for i in range(5):
        b.line(wave(26 + i * 13, (6, 2 + i % 3, i), (2, 5, i * 2)), 1.8, '#4c80a8', .55, gate(2 + i % 2, i * 1.7, .1, .9))
    b.marks(b.spread(16, 24, 88, (.8, 1.5)), dot, '#88b4d0', .7)
    f.marks(f.spread(11, 32, 86, (.7, 1.25)), flake, '#a4cce4', .9)
    f.marks(f.spread(18, 28, 94, (.6, 1.2)), dot, '#c0dcec', .75)


@flow('Rogue/Assassination', 1.26, 0.36, 0.9)
def _(b, f):  # poison that simmers: green vapor and bubbles
    b.mist('#040c04 #10280c #245018', .65, 60, 28, seed=5)
    f.line(wave(26, (5, 4, 0), (3, 7, 1)), wave(5, (2.4, 6, 0)), '#3c7818', .7)
    f.line(wave(34, (6, 3, 2), (3, 5, 0)), wave(2, (1, 5, 1)), '#589828', .55, gate(3, 1))
    f.marks(f.spread(17, 36, 90, (.5, 1.2)), bubble, '#80b838', .85)


@flow('Rogue/Combat', 1.26, 1.17, 0.3)
def _(b, f):  # quick cuts through sea wind
    for i in range(5):
        b.line(wave(26 + i * 12, (5, 2 + i % 2, i * 2)), 2, '#486474', .7, gate(3, i * 2.1, .1, .8))
    f.marks([(s, n, (24, -16, 8, -30, 14)[i % 5], k, v) for i, (s, n, _, k, v) in enumerate(f.spread(8, 38, 80, (.8, 1.35)))], lambda p, i: p.taper(2.2, (-22, -2), (0, 1.6), (22, 0)), '#b0bcc4', .85)
    f.marks(f.spread(16, 30, 84, (.4, .75), (-25, 25)), spark, '#d0a040', .9)


@flow('Rogue/Subtlety', 1.05, 0.54, 1.3)
def _(b, f):  # black smoke with threads of blood
    b.mist('#000000 #060305 #140a10', .95, 78, 46, seed=11)
    f.mist('#020102 #0c0508 #24101a', .85, 62, 40, True, seed=12)
    f.line(wave(36, (12, 3, 0), (5, 5, 2)), wave(1.8, (1.2, 4, 0)), '#8c0c18', .7, gate(3, 0))
    f.line(wave(56, (10, 2, 1), (6, 5, 0)), wave(1.5, (1, 5, 1)), '#6c0814', .65, gate(2, 2))


@flow('Druid/Balance', 1.26, 0.32, 0.5)
def _(b, f):  # stars that wander, joined to constellations
    b.mist('#040414 #10103c #20246c', .4, 80, 30, seed=21)
    q = f.spread(12, 30, 86, (.6, 1.15), (0, 0), (.7, 1))
    def join(p, i):
        if i % 4 != 3:
            s, n = q[i][:2]; t, m = q[i + 1][:2]
            p.path(.7 / p.k, (0, 0), ((t - s) / p.k, (m - n) / p.k))
    f.marks([v[:4] + (.75,) for v in q], join, '#5870a8', .8)
    f.marks(q, star, '#c0d0f0', .95)
    f.marks(f.spread(26, 24, 92, (.5, .95)), dot, '#a0a8e0', .8)
    f.marks(f.spread(3, 58, 74, (1.1, 1.3), (-30, 10)), lambda p, i: p.poly(*[(math.cos(t) * 5, math.sin(t) * 5) for t in np.linspace(.9, 5.4, 14)], *[(1.6 + math.cos(t) * 4, math.sin(t) * 4) for t in np.linspace(5.2, 1.1, 14)]), '#d8d0a0', .85)


@flow('Druid/Feral', 1.26, 0.81, 0.7)
def _(b, f):  # the shadow of a prowling cat, and strands of its fur in the wind
    b.mist('#040302 #140c06 #2c1a0c', .9, 72, 38, seed=31)
    f.mist('#080502 #1c1008 #3c220e', .5, 56, 30, True, seed=32)
    for c, a, n, lo, hi in (('#6c3c10', .8, 9, 30, 70), ('#c47c24', .8, 7, 34, 78)):
        f.marks(f.spread(n, lo, hi, (.85, 1.3), (-7, 9), (.7, 1)), strands, c, a)


@flow('Druid/Restoration', 1.26, 0.36, 1.1)
def _(b, f):  # the Emerald Dream: green mist and leaves
    b.mist('#02140c #083820 #187048', .6, 76, 34, seed=41)
    f.line(wave(40, (13, 2, 0), (5, 5, 1)), wave(2, (1, 3, 0)), '#289068', .55, gate(2, 1))
    f.marks(f.spread(10, 30, 84, (.75, 1.25), (-45, 45), (.75, 1)), leaf, '#48b070', .9)
    f.marks(f.spread(16, 26, 90, (.6, 1.2)), dot, '#90dca8', .65)


@flow('Hunter/Beastmastery', 1.26, 0.41, 0.3)
def _(b, f):  # a trail of paws around the bar
    b.mist('#0a0602 #281a0c #4c3418', .5, 70, 24, seed=51)
    f.marks([(i * W / 12, 42 + (9 if i % 2 else -9), -78, 1.15 + .1 * (i % 3), .95) for i in range(12)], paw, '#a87840', .9)


@flow('Hunter/Marksmanship', 1.26, 1.17, 0.2)
def _(b, f):  # arrows on a straight wind
    for i in range(7):
        b.line(wave(24 + i * 10, (1.8, 1 + i % 2, i)), 2, '#5c7064', .7, gate(2 + i % 3, i * 1.3, .1, .8))
    f.marks([(s, n, r, k, 1) for (s, n, r, k, _) in f.spread(5, 34, 76, (1.1, 1.4), (-4, 4))], arrow, '#a8b49c', .9)
    f.marks(f.spread(11, 30, 90, (.7, 1.2), (-3, 3)), lambda p, i: p.taper(1.8, (-20, 0), (0, 0), (20, 0)), '#809488', .75)


@flow('Hunter/Survival', 1.26, 0.45, 0.9)
def _(b, f):  # autumn leaves over the forest floor
    b.mist('#060804 #1a2010 #343c1c', .5, 74, 24, seed=61)
    q = f.spread(14, 28, 88, (.75, 1.2), (0, 360), (.75, 1))
    for j, c in enumerate(('#b0581c', '#8c3014', '#a88428')):
        f.marks(q[j::3], oak, c, .9)


@flow('Paladin/Holy', 1.26, 0.27, 0.4)
def _(b, f):  # a slow river of light
    b.line(wave(38, (9, 2, 0), (4, 3, 1)), wave(20, (7, 3, 0)), '#7c5818', .55)
    f.line(wave(40, (10, 2, 0), (3, 5, 1)), wave(4.4, (2.4, 3, 1)), '#c89838', .7)
    f.line(wave(50, (9, 3, 2), (3, 4, 1)), wave(2.4, (1.4, 4, 0)), '#e0c478', .65, gate(2, 0))
    f.line(wave(33, (7, 3, 4), (3, 5, 1)), wave(2, (1, 4, 2)), '#a87c2c', .7, gate(2, 3))
    f.marks(f.spread(12, 30, 86, (.45, .95), (0, 0)), star, '#f0dca0', .85)


@flow('Paladin/Protection', 1.26, 0.23, 0.3)
def _(b, f):  # a wall of golden shields
    h = 9 * math.sqrt(3)
    n = 38
    b.marks([(i * W / n, 34 + (h / 2 if i % 2 else 0), 0, .97, .8) for i in range(n)], hexa, '#806020', .7, grow=1)
    f.marks([(i * W / n, 34 + (h / 2 if i % 2 else 0) + h * j, 0, .97, a) for j in (0, 1) for i in range(n) for a in [max(0, .5 + .6 * math.sin(i * TAU * 3 / n + j * 1.5))] if a > .15], hexa, '#c8a048', .85, grow=1)


@flow('Paladin/Retribution', 1.26, 0.72, 0.7)
def _(b, f):  # golden sparks struck by the hammer, over a low red haze
    b.mist('#140302 #481008 #842810', .8, 60, 28, seed=151)
    f.marks([(s, n, r, k, v) for s, n, r, k, v in f.spread(22, 28, 94, (.7, 1.6), (16, 44))], spark, '#dca840', .95)
    f.marks(f.spread(18, 26, 86, (.6, 1.2)), dot, '#e8c470', .8)


@flow('Priest/Discipline', 1.26, 0.27, 0.4)
def _(b, f):  # a string of prayer beads in silver, with an amethyst now and then
    b.line(wave(44, (6, 2, 0)), 28, '#2c2450', .5)
    y = wave(46, (8, 2, 0), (3, 5, 1))
    f.line(wave(46, (-8, 2, 0), (3, 4, 2)), wave(2.4, (1, 5, 0)), '#8468c4', .75)
    f.line(y, 1.3, '#8c90a8', .8)
    q = [(i * W / 44, float(y(np.array(i * W / 44))), 0, 2.9 if i % 11 else 5, 1) for i in range(44)]
    for part, c, d in ((lambda i: i % 11, '#9ca0b8', '#e0e4f0'), (lambda i: i % 11 == 0, '#6c44b0', '#c8a8f0')):
        z = [v for i, v in enumerate(q) if part(i)]
        f.marks(z, dot, c, .95, grow=1)
        f.marks([(s - k * .3, n + k * .3, 0, k * .36, v) for s, n, _, k, v in z], dot, d, .9, grow=1)


@flow('Priest/Holy', 1.26, 0.32, 0.8)
def _(b, f):  # white feathers on warm light
    b.line(wave(40, (11, 2, 0), (4, 3, 2)), wave(18, (6, 3, 0)), '#7c6028', .5)
    f.line(wave(38, (12, 2, 0), (4, 4, 2)), wave(2.6, (1.4, 3, 0)), '#d0ac60', .65, gate(2, 0, -.7, .4))
    f.marks([(s, n, (26, -18, 8, -34, 40, -6)[i % 6], k, v) for i, (s, n, _, k, v) in enumerate(f.spread(9, 34, 82, (.95, 1.3), (0, 0), (.8, 1)))], feather, '#dcd8c8', .9)
    f.marks(f.spread(12, 28, 88, (.6, 1.1)), dot, '#e0c890', .75)


@flow('Priest/Shadow', 1.05, 0.63, 1.8)
def _(b, f):  # arms of the void
    b.mist('#040108 #10061c #281040', .85, 74, 40, seed=71)
    b.marks([(i * W / 8 + 20, 38 + 5 * (i % 2), 6 * (i % 3), 1.35, 1) for i in range(8)], coil, '#1c0c30', .9)
    f.marks([(i * W / 9, 36 + 9 * (i % 3), -8 + 9 * (i % 3), .95 + .12 * (i % 2), .9) for i in range(9)], coil, '#582c8c', .85)


@flow('Shaman/Elemental', 1.26, 0.99, 0.3)
def _(b, f):  # chain lightning
    b.mist('#04060e #101a34 #20345c', .5, 72, 26, seed=81)
    bolt(b, '#2c4c98', .7, 2.6, 3, 40)
    bolt(f, '#5c94e0', .9, 2.4, 5, 46)
    bolt(f, '#a8ccf4', .75, 1.2, 5, 46)
    f.marks(f.spread(12, 30, 86, (.4, .75), (0, 360)), spark, '#88b8f0', .8)


@flow('Shaman/Enhancement', 1.26, 1.08, 0.7)
def _(b, f):  # curls of the wind
    for i in range(4):
        b.line(wave(28 + i * 14, (6, 2 + i % 2, i * 1.6), (2, 4, i)), 1.8, '#38606c', .6, gate(2, i * 1.9, 0, .8))
    f.marks([(i * W / 6 + 24, 44 + 12 * (i % 3), -6 + 5 * (i % 2), .95 + .2 * (i % 2), .95) for i in range(6)], curl, '#88b0b8', .9)
    f.marks(f.spread(8, 30, 84, (.8, 1.2), (-6, 6)), lambda p, i: p.taper(1.6, (-15, -2), (0, 2), (15, -1)), '#a89468', .75)


@flow('Shaman/Restoration', 1.26, 0.5, 0.4)
def _(b, f):  # tides with drops above them
    n = N
    for r, c0, h, k, p, a in ((b, '#0c3c50', 38, 5, 0, .75), (b, '#10586c', 28, 5, 2, .75)):
        y = h + 7 * np.sin(TAU * k * X / W + p) + 3 * np.sin(TAU * 2 * k * X / W + 2 * p + 1)
        r.ink(smoothstep(y + 1.5, y - 1.5, n) * a * smoothstep(0, 40, n), c0)
    for h, k, p, c, w in ((42, 5, 0, '#48a0b4', 2.4), (30, 5, 2, '#78c4cc', 2), (54, 5, -1.4, '#2c7c94', 1.6)):
        f.line(wave(h, (7, k, p), (3, 2 * k, 2 * p + 1)), wave(w, (.8, k, p + 1)), c, .85)
    f.marks(f.spread(11, 60, 90, (.55, 1), (-12, 12)), drop, '#80c8d4', .85)


@flow('Warlock/Affliction', 1.1, 0.45, 1.3)
def _(b, f):  # dark purple smoke, and the threads of drained souls that wind through it
    b.mist('#030105 #100618 #28103c', .9, 76, 42, seed=91)
    f.mist('#06020a #180a24 #381854', .6, 60, 38, True, seed=92)
    for i in range(3):
        f.line(wave(38 + 9 * i, (9, 2 + i, i * 2), (5, 5, i), (2, 9, i * 3)), wave(2.6, (1.6, 3 + i, i)), ('#7c44ac', '#5c3088', '#9464c0')[i], .75, gate(2 + i % 2, i * 2.2 + 1, 0, .8))
    f.marks(f.spread(9, 34, 82, (1.2, 2)), dot, '#a47cd0', .7, soft=.5)


@flow('Warlock/Demonology', 1.05, 0.68, 1.3)
def _(b, f):  # fel fire
    b.mist('#061402 #184408 #347810', .85, 52, 36, seed=161)
    b.licks(18, 38, 1.4, '#347810', .75, 13, lean=13)
    f.licks(15, 34, 1, '#7cbc24', .75, 14, lean=13)
    f.marks(f.spread(18, 34, 96, (.6, 1.2)), dot, '#a0d838', .8)


@flow('Warlock/Destruction', 1.1, 0.54, 1.2)
def _(b, f):  # black smoke of a burning world, with cinders and ash
    b.mist('#050202 #180806 #40140a', .9, 74, 44, seed=101)
    f.mist('#1c0402 #6c1406 #a8300a', .4, 44, 22, True, seed=102)
    f.marks(f.spread(18, 28, 92, (.6, 1.25)), chip, '#c84c10', .9)
    f.marks(f.spread(16, 30, 96, (.6, 1.1)), chip, '#2c2422', .9)
    f.marks(f.spread(14, 26, 90, (.6, 1)), dot, '#f08c30', .85)


@flow('Warrior/Arms', 1.26, 0.41, 0.5)
def _(b, f):  # dust of the battlefield, sparks from steel
    b.mist('#080604 #241c12 #483a26', .6, 72, 28, seed=111)
    f.marks([(s, n, r, k, v) for s, n, r, k, v in f.spread(12, 30, 84, (.7, 1.5), (-30, 30))], spark, '#b4b0a4', .9)
    f.marks(f.spread(16, 24, 80, (.6, 1.2)), dot, '#8c7450', .7)


@flow('Warrior/Fury', 1.26, 0.72, 0.9)
def _(b, f):  # red haze of rage
    b.mist('#080101 #2c0606 #5c100c', .7, 66, 32, seed=121)
    f.marks(f.spread(8, 34, 80, (.9, 1.5), (-14, 26), (.7, 1)), lambda p, i: (p.taper(3, (-20, -5), (0, 3), (20, 0)), p.taper(1.6, (-12, -9), (2, -3), (16, -5))), '#a01c14', .85)
    f.marks(f.spread(14, 28, 84, (.7, 1.3)), dot, '#c83c20', .7)


@flow('Warrior/Protection', 1.26, 0.27, 0.4)
def _(b, f):  # stones that circle like a shield of earth
    b.mist('#060504 #241c14 #4c3c28', .6, 76, 28, seed=131)
    q = f.spread(22, 26, 80, (1, 2.2), (0, 360), (.8, 1))
    f.marks(q, chip, '#2c261e', .95)
    f.marks([(s - .7, n + .9, r, k * .76, v) for s, n, r, k, v in q], chip, '#9c8058', .9)


def picture(key):
    b, f = Row(key + 'b'), Row(key + 'f')
    F[key][0](b, f)
    b, f = b.done(), f.done()
    f[..., 3] = 1 - (1 - f[..., 3]) ** 1.6  # the designs stand out from the light
    return np.concatenate([b, f])


def save(path, a):
    a = np.round(np.asarray(a) * 255).astype(np.uint8)
    b = BytesIO()
    Image.fromarray(a).save(b, 'TGA', compression='tga_rle', orientation=-1)
    build.write(Path(path), b.getvalue())


def glow():
    """BarGlow.tga: the white light behind the edges of the action bars, colored by Smoke.lua. Seamless sideways, its reach comes and goes."""
    w, h = 512, 64
    y, x = np.mgrid[:h, :w] + .5
    d = (1 - 8 / 44) - y / h  # from the edge of the bar outward, .82 at the end
    reach = .47 + .06 * np.sin(TAU * 3 * x / w) + .035 * np.sin(TAU * 7 * x / w + 1) + .02 * np.sin(TAU * 13 * x / w + 2)
    a = np.exp(-(np.maximum(d, 0) / reach) ** 1.7) * smoothstep(.82, .5, d) * smoothstep(-8 / 44, -.06, d)
    save('PythonUI/Media/Shared/BarGlow.tga', np.dstack([np.ones((h, w, 3)), a]))


def one(key):
    save(f'PythonUI/Media/{key}/BarSmoke.tga', picture(key))
    id, name = key.upper().replace('/', '_'), f'PythonUI/Media/{key}/MinimapSmoke.tga'
    git = lambda f: subprocess.check_output(['git', 'show', f'{BASE}:{f}'])
    old = float(re.search(rf'"{key.split("/")[1].upper()}".*?smoke = ([\d.]+)', git(f'PythonUI/Themes/{key.split("/")[0]}.lua').decode(), re.S)[1])
    a = np.asarray(Image.open(BytesIO(git(name))).convert('RGBA'), np.float32) / 255
    save(name, np.dstack([a[..., :3], np.minimum(1, a[..., 3] * max(old / F[key][1], .4))]))
    return key


if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(6) as p:
        a = sys.argv[1:] or glow()
        print(len(list(p.map(one, a or list(F)))), 'currents')
