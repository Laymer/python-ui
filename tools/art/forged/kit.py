"""Carves frames: a height map and a material for every point, then light from the upper left. Origin in the middle of
the picture, y down, in units of the interface. Drawn twice as large and made smaller at the end."""
import colorsys
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from pyart.wrap import fbm
from motif import motif

SS = 2
BODY, METAL, HOLE, JEWEL, LEAF, ICE, TWIG, SNOW = 1, 3, 4, 6, 7, 8, 9, 10
sm = lambda t: (lambda q: q * q * (3 - 2 * q))(np.clip(t, 0, 1))
dome = lambda d, w: np.sqrt(np.clip(w * w - d * d, 0, None))


class Forge:
    def __init__(s, w, h, z, look, seed, tile=None, joint=46.6):
        """tile: (width, height) of the part that repeats in the middle: its noise repeats, too."""
        s.w, s.h, s.z, s.Z, s.look, s.seed, s.tile, s.joint = w, h, z, z * SS, look, seed, tile, joint
        s.kind, s.base, s.metal, s.jewel = look[:4]
        H, W = h * SS, w * SS
        s.Y, s.X = (np.mgrid[:H, :W] + .5).astype(np.float32) / s.Z
        s.X -= W / s.Z / 2; s.Y -= H / s.Z / 2
        zero = lambda k=0.: np.full((H, W), k, np.float32)
        s.a, s.m, s.tone, s.u, s.v, s.ink = zero(), np.zeros((H, W), np.int8), zero(1), zero(), zero(), zero()
        s.up = np.zeros((H, W), bool)
        s.xn = s.X
        s.n0, s.n1, s.n2, s.fine = (s.noise(s.xn, s.Y, c, c, i) for i, c in enumerate((137, 23, 4.6, 1.75)))
        s.rough = {'wood': .8, 'iron': .5}.get(s.kind, 1.)

    def noise(s, x, y, a, b, k, wrap=None):
        return fbm(x, y, a, b, s.seed * 31 + k, wrap or s.tile, 5) * .62

    def box(s, x0, y0, x1, y1, pad=1):
        W, H = s.X.shape[1], s.X.shape[0]
        at = lambda v, n: int(np.clip(v * s.Z + n / 2, 0, n))
        return slice(at(y0 - pad, H), at(y1 + pad, H) + 1), slice(at(x0 - pad, W), at(x1 + pad, W) + 1)

    def put(s, q, hh, on, mat):
        a, b = s.a[q], s.m[q]
        k = on & (hh > a)
        a[k] = hh[k]; b[k] = mat
        return k

    # --- stone, wood, iron ---------------------------------------------------------------------------------
    def _body(s, q, d, u, v, up, tall, joint, rough):
        on = d > 0
        hh = tall * sm(d / 3) ** .7 + rough * (s.n0[q] * 1.5 + s.n1[q] * .7 + s.n2[q] * .3 + s.fine[q] * .26)
        if s.kind != 'wood' and joint:
            i = np.floor(u / joint); f = np.abs(u / joint - i - .5); j = (.5 - f) * joint
            n = round(s.tile[0] / joint) if s.tile else 997
            r = np.sin((i % n) * 12.9898 + s.seed) * 43758.5453; r -= np.floor(r)
            hh = hh + (r - .5) * 1.2 - 2.6 * np.exp(-((j + .35 * s.n2[q]) / .62) ** 2) - .8 * np.exp(-(j / 2) ** 2)
        else:
            r = .5
        k = s.put(q, hh, on, BODY)
        for a, b in ((s.u, u), (s.v, v), (s.tone, .84 + .32 * r)): a[q] = np.where(k, b, a[q])
        s.up[q] = np.where(k, up, s.up[q])

    def body(s, x0, y0, x1, y1, tall=6, rad=4, rough=1., joint=None, up=None):
        q = s.box(x0, y0, x1, y1, 6)
        X, Y = s.X[q], s.Y[q]; rough = rough * s.rough
        dx, dy = np.abs(X - (x0 + x1) / 2) - (x1 - x0) / 2 + rad, np.abs(Y - (y0 + y1) / 2) - (y1 - y0) / 2 + rad
        d = rad - np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) - np.minimum(np.maximum(dx, dy), 0) + rough * (1.1 * s.n1[q] + .5 * s.n2[q])
        up = y1 - y0 > x1 - x0 if up is None else up
        s._body(q, d, Y if up else s.xn[q], X if up else Y, up, tall, s.joint if joint is None else joint, rough)

    def frame(s, x0, y0, x1, y1, wide, tall=6, rough=1., joint=None):
        """A band around a rectangle: x0 ... y1 is its inner edge."""
        q = s.box(x0 - wide, y0 - wide, x1 + wide, y1 + wide, 4); X, Y = s.X[q], s.Y[q]
        dx, dy = np.maximum(x0 - X, X - x1), np.maximum(y0 - Y, Y - y1)
        o = np.maximum(dx, dy); up = dx > dy; rough = rough * s.rough
        d = np.minimum(o, wide - o) + rough * (.8 * s.n1[q] + .4 * s.n2[q]) * sm(o / 3)
        s._body(q, np.where(o > 0, d, -1), np.where(up, Y, s.xn[q]), np.where(up, X, Y), up, tall, s.joint if joint is None else joint, rough)

    def ring(s, x, y, r0, r1, tall=6, rough=1., n=20):
        q = s.box(x - r1, y - r1, x + r1, y + r1, 4); X, Y = s.X[q] - x, s.Y[q] - y; r = np.hypot(X, Y); rough = rough * s.rough
        d = np.minimum(r - r0, r1 - r) + rough * (.9 * s.n1[q] + .4 * s.n2[q]); long = 6.2832 * (r0 + r1) / 2
        s._body(q, d, (np.arctan2(X, -Y) / 6.2832 + .5) * long, r, False, tall, long / n if n else 0, rough)

    # --- metal ---------------------------------------------------------------------------------------------
    def rod(s, q, d, wide, at): s.put(q, at + dome(d, wide) + s.n2[q] * .2 + s.n1[q] * .3, np.abs(d) < wide, METAL)

    def rail(s, x0, y0, x1, y1, wide=2., at=6., rad=3):
        q = s.box(x0, y0, x1, y1, 6)
        dx, dy = np.abs(s.X[q] - (x0 + x1) / 2) - (x1 - x0) / 2 + rad, np.abs(s.Y[q] - (y0 + y1) / 2) - (y1 - y0) / 2 + rad
        s.rod(q, np.abs(np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - rad), wide, at)

    def bar(s, x0, y0, x1, y1, wide=1.6, at=6.):
        q = s.box(min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1), wide + 1); L = max((x1 - x0) ** 2 + (y1 - y0) ** 2, 1e-6)
        k = np.clip(((s.X[q] - x0) * (x1 - x0) + (s.Y[q] - y0) * (y1 - y0)) / L, 0, 1)
        s.rod(q, np.hypot(s.X[q] - x0 - k * (x1 - x0), s.Y[q] - y0 - k * (y1 - y0)), wide, at)

    def hoop(s, x, y, r, wide=2., at=6.): q = s.box(x - r, y - r, x + r, y + r, 5); s.rod(q, np.hypot(s.X[q] - x, s.Y[q] - y) - r, wide, at)

    def stud(s, x, y, r, at=5., mat=METAL):
        q = s.box(x - r, y - r, x + r, y + r); d = np.hypot(s.X[q] - x, s.Y[q] - y)
        s.put(q, at + .8 * dome(d, r) + s.n2[q] * .2, d < r, mat)

    def rope(s, x, y, r, wide, at, n):
        q = s.box(x - r, y - r, x + r, y + r, 6); X, Y = s.X[q] - x, s.Y[q] - y; R = np.hypot(X, Y) - r
        s.put(q, at + dome(R, wide) * (.5 + .62 * np.abs(np.sin(np.arctan2(Y, X) * n / 2 + R / wide)) ** .55), np.abs(R) < wide, METAL)

    def beads(s, x, y, r, size, at, n):
        q = s.box(x - r, y - r, x + r, y + r, 6); X, Y = s.X[q] - x, s.Y[q] - y; t = np.arctan2(Y, X) / 6.2832 * n
        d = np.hypot((t - np.round(t)) / n * 6.2832 * r, np.hypot(X, Y) - r); s.put(q, at + dome(d, size) * 1.1, d < size, METAL)

    def plate(s, x, y, sx, sy, a=15.):
        q = s.box(x - a, y - a, x + a, y + a, 3); u, v = (s.X[q] - x) * sx, (s.Y[q] - y) * sy
        d = np.minimum(np.minimum(u + 5, v + 5), np.minimum(a - (u + v) * .72, np.minimum(a - u, a - v))) - np.clip(4 - np.hypot(u - a * .62, v - a * .62), 0, None)
        s.put(q, 6.6 + 1.9 * sm(d / 1.8) + s.n1[q] * .7 + s.n2[q] * .3 - np.exp(-((d - 3.1) / .5) ** 2), d > 0, METAL)
        for i, j in ((0, 0), (a * .66, -.6), (-.6, a * .66)): s.stud(x + sx * i, y + sy * j, 1.8, 7.7)

    def strap(s, x, y, r0, r1, t, wide):
        q = s.box(x - r1, y - r1, x + r1, y + r1, 6); X, Y = s.X[q] - x, s.Y[q] - y
        a, b = X * np.sin(t) - Y * np.cos(t), X * np.cos(t) + Y * np.sin(t); d = np.minimum(wide - np.abs(b), np.minimum(a - r0, r1 - a))
        s.put(q, 7.6 + 1.3 * sm(d / 1.1) + s.n1[q] * .6 + s.n2[q] * .35, d > 0, METAL)
        for k in (r0 + 4, r1 - 4): s.stud(x + np.sin(t) * k, y - np.cos(t) * k, 1.6, 8.6)

    def gem(s, x, y, r, at=6.):
        s.hoop(x, y, r + 1.5, 1.9, at)
        for t in np.arange(4) * 1.5708 + .785: s.stud(x + np.sin(t) * (r + 1.5), y - np.cos(t) * (r + 1.5), 1.6, at + 1.2)
        q = s.box(x - r, y - r, x + r, y + r); X, Y = s.X[q] - x, s.Y[q] - y; f = np.round(np.arctan2(Y, X) / .7854) * .7854
        s.put(q, at + 1.2 + np.minimum(2.6, (r - X * np.cos(f) - Y * np.sin(f)) * .95), np.hypot(X, Y) < r, JEWEL)

    # --- patterns ------------------------------------------------------------------------------------------
    def relief(s, q, on, edge, m, low=3.2, tall=4.6):
        g = m > .05; hh = np.where(g, low + .3 + m * tall + s.n2[q] * .2, low + 1.4 * (1 - sm(edge / 1.6)) + s.n1[q] * .5 + s.n2[q] * .3 + s.fine[q] * .2)
        s.a[q] = np.where(on, hh, s.a[q]); s.m[q] = np.where(on, np.where(g, METAL, BODY), s.m[q]); s.tone[q] = np.where(on, .62, s.tone[q])

    def frieze(s, x0, y0, x1, y1, kind, cell, side=False, flip=1):
        """A sunken band with a pattern. It runs outward from the middle in both directions, side: from top to bottom."""
        q = s.box(x0, y0, x1, y1); X, Y = s.X[q], s.Y[q]; on = (X > x0) & (X < x1) & (Y > y0) & (Y < y1)
        if side: along, across, half = Y, (X - (x0 + x1) / 2) * flip, (x1 - x0) / 2
        else: along, across, half = s.xn[q] if s.tile else -np.abs(X), Y - (y0 + y1) / 2, (y1 - y0) / 2
        s.relief(q, on, half - np.abs(across), motif(kind, along / cell - .5, across / half / .88) * (np.abs(across) < half * .93))

    def ringfrieze(s, x, y, r0, r1, kind, n, free):
        q = s.box(x - r1, y - r1, x + r1, y + r1); X, Y = s.X[q] - x, s.Y[q] - y; R = np.hypot(X, Y); half = (r1 - r0) / 2; c = R - r0 - half
        u = (np.arctan2(X, -Y) % (np.pi / 2) - free) / (np.pi / 2 - 2 * free); on = (np.abs(c) < half) & (u > 0) & (u < 1)
        s.relief(q, on, half - np.abs(c), motif(kind, u * n - .5, -c / half / .88) * (np.abs(c) < half * .93))

    def medal(s, x, y, r, kind, at=6.):
        """A coin with one part of the pattern"""
        q = s.box(x - r, y - r, x + r, y + r); X, Y = (s.X[q] - x) / r, (s.Y[q] - y) / r; R = np.hypot(X, Y)
        s.relief(q, R < 1, (1 - R) * r, motif(kind, X / 3.24 / .74, Y / .74) * (R < .9), at, 4.); s.hoop(x, y, r, 1.7, at + 1.6)

    def carve(s, x, y, size, kind, wide=.9):
        G = (((0, -1, 0, 1), (0, -1, .55, -.45), (.55, -.45, 0, 0)), ((-.45, 1, 0, -1), (0, -1, .45, 1), (-.22, .1, .22, .1)), ((0, -1, 0, 1), (0, -.3, .5, -.9), (0, .3, -.5, -.3)), ((-.4, -1, .4, 0), (.4, 0, -.4, 1)),
             ((0, -1, 0, 1), (-.5, -.5, .5, .5)), ((-.4, 1, -.4, -1), (-.4, -1, .4, 1), (.4, 1, .4, -1)), ((0, -1, .5, 0), (.5, 0, 0, 1), (0, 1, -.5, 0), (-.5, 0, 0, -1)), ((0, -1, 0, 1), (0, -.2, .5, .3), (0, -.2, -.5, .3)))[kind % 8]
        q = s.box(x - size, y - size, x + size, y + size, 2); u, v = (s.X[q] - x) / size, (s.Y[q] - y) / size; d = np.full(u.shape, 9., np.float32)
        for a, b, c, e in G:
            k = np.clip(((u - a) * (c - a) + (v - b) * (e - b)) / ((c - a) ** 2 + (e - b) ** 2), 0, 1); d = np.minimum(d, np.hypot(u - a - k * (c - a), v - b - k * (e - b)) * size)
        g = np.clip(1 - d / wide, 0, 1); on = s.m[q] > 0; s.a[q] -= 2.6 * sm(g * 1.4) * on; s.ink[q] = np.maximum(s.ink[q], sm(g * 1.6) * on)

    def pillar(s, x, y0, y1, w, tile=None):
        """Base, fluted shaft, capital with a jewel. Between the ends it is the same everywhere: that part may repeat."""
        s.body(x - w / 2, y0 + 8, x + w / 2, y1 - 6, 8.5, 3, .5, joint=0, up=True)
        q = s.box(x - w / 2, y0 + 20, x + w / 2, y1 - 18, 0); X, Y = s.X[q] - x, s.Y[q]; ends = np.clip(np.minimum(Y - y0 - 20, y1 - 18 - Y) / 3, 0, 1)
        for o in (-w * .24, 0, w * .24): s.a[q] -= 1.7 * np.exp(-((X - o) / .95) ** 2) * sm(ends)
        for a, b, g in ((y0 + 5, y0 + 11, 4.5), (y0 + 10, y0 + 17, 2.4), (y1 - 15, y1 - 8, 2.4), (y1 - 9, y1 + 2, 4.8)): s.body(x - w / 2 - g, a, x + w / 2 + g, b, 11, 2, .35, joint=0)
        for a in (y0 + 18.6, y1 - 16.6): s.bar(x - w / 2 + .5, a, x + w / 2 - .5, a, 1.5, 8.8)
        s.gem(x, y0 + 1.5, 4.6, 8.6)

    # --- what grows on it ---------------------------------------------------------------------------------
    def leaf(s, x, y, a, ln):
        q = s.box(x - ln, y - ln, x + ln, y + ln); X, Y = s.X[q] - x, s.Y[q] - y; u, v = (X * np.cos(a) + Y * np.sin(a)) / ln, (-X * np.sin(a) + Y * np.cos(a)) / ln
        w = .36 * np.sin(np.pi * np.clip(u, 0, 1) ** .75) * (1 + .12 * np.sin(u * 34)); on = (u > 0) & (u < 1) & (np.abs(v) < w)
        s.put(q, 9.6 + 1.5 * np.sqrt(np.clip(1 - (v / np.maximum(w, .01)) ** 2, 0, 1)) - .7 * np.exp(-(v / .035) ** 2) - .25 * (np.abs(np.sin((u - np.abs(v) * .8) * 24)) < .25) + np.sin(x * 3.1 + y) * .8, on, LEAF)

    def vine(s, pts, rng, ln, thorn):
        P = np.array(pts, float); L = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]; t = np.arange(0, L[-1], .8); x, y = np.interp(t, L, P[:, 0]), np.interp(t, L, P[:, 1])
        f = rng.uniform(0, 6); dx, dy = np.gradient(x), np.gradient(y); k = np.maximum(np.hypot(dx, dy), 1e-3); o = 1.9 * np.sin(t * .16 + f) + 1.1 * np.sin(t * .37 + f * 2)
        x, y = x - dy / k * o, y + dx / k * o; thin = np.clip((L[-1] - t) / 30, .35, 1)
        for i in range(len(t)): s.stud(x[i], y[i], 1.35 * thin[i], 8.6, TWIG)
        n = 4.6
        while n < L[-1] - 1:
            i = int(n / .8); s.leaf(x[i], y[i], np.arctan2(dy[i], dx[i]) + rng.choice((-1, 1)) * rng.uniform(.6, 1.5), ln * rng.uniform(.65, 1.15) * thin[i] * (.62 if thorn else 1)); n += rng.uniform(2.6, 6.4)

    def icicles(s, x0, x1, y, rng, big=1.):
        x = x0
        while x < x1:
            ln, r = rng.uniform(4, 17) * big * (.5 + .5 * rng.random()), rng.uniform(1.3, 2.5); b = y(x) if callable(y) else y; q = s.box(x - r, b - 3, x + r, b + ln)
            v = np.clip((s.Y[q] - b + 3) / (ln + 3), 0, 1); w = r * (1 - v) ** .75 * (1 + .1 * np.sin(s.Y[q] * 2.1)); d = np.abs(s.X[q] - x)
            s.put(q, 5 + 1.6 * dome(d, w), (d < w) & (s.Y[q] > b - 3) & (v < 1), ICE); x += rng.uniform(1.8, 6)

    def snow(s, x0, x1, y, high=5.):
        q = s.box(x0, y - high - 3, x1, y + 4); X = s.xn[q] if s.tile else s.X[q]; w = 6.2832 / (s.tile[0] if s.tile else 235)
        top = high * (.55 + .28 * np.sin(X * w * 4 + s.seed) + .17 * np.sin(X * w * 11 + 2)) * sm((np.minimum(s.X[q] - x0, x1 - s.X[q])) / 8)
        low = 1.4 * (1 + np.sin(X * w * 7 + 1)) * sm((np.minimum(s.X[q] - x0, x1 - s.X[q])) / 6); d = np.minimum(s.Y[q] - y + top, y + low - s.Y[q])
        s.put(q, 12 + 2.6 * sm(d / 3) + s.n2[q] * .2, d > 0, SNOW)

    # --- light --------------------------------------------------------------------------------------------
    def lights(s, h=None):
        return lights(s.a if h is None else h, s.Z)

    def shade(s, vine=(.2, .4, .2), shadow=.5):
        """The finished picture: 0 to 1, color not multiplied by opacity."""
        m, n0, n1, n2, fine = s.m, s.n0, s.n1, s.n2, s.fine
        nx, ny, diff, spec, occ, edge = s.lights(); E = lambda a: a[..., None]
        base, metal, jewel = (np.array(c, np.float32) for c in (s.base, s.metal, s.jewel)); metal = metal * .80
        sky = tint(base); amb = E(.42 + .3 * np.clip(-ny, 0, 1)) * sky * 1.25; tone = E(s.tone)
        if s.kind == 'wood':
            long, n = s.tile or (900, 900)
            def look(a, b, k):
                f = lambda side: s.noise(s.u, s.v, 85 / a, 85 / b, k, (long if not side else n, 235)) if s.tile else s.noise(s.u, s.v, 85 / a, 85 / b, k)
                return np.where(s.up, f(True), f(False)) if s.tile and s.up.any() else f(False)
            warp, g1, g2 = look(1.1, 3, 11), look(.55, 11, 12), look(2.2, 42, 13); grain = np.abs(((s.v * .16 + warp * 2.1 + n0 * 1.2) % 1) - .5) * 2
            t = .6 + .62 * sm(grain) * .55 + .42 * g1 + .2 * g2 - .42 * np.clip(g2 * 2.6 - .35, 0, 1) * (.4 + .6 * sm(grain))
            col = (base * E(np.clip(t, .12, 1.6)) * 1.36 + base * E(g1 + .2) * .12) * (1 - E(getattr(s, 'dark', np.zeros_like(n0)))); sp = .16 * spec ** 12
        elif s.kind == 'iron':
            col = base * E(.86 + .3 * n0 + .3 * n1 + .3 * n2 + .22 * fine) * 1.3 * tone; rust = E(np.clip(n0 * 1.7 + n1 + n2 * .5 - .45 + occ * .8, 0, 1)) * .4
            col = col * (1 - rust) + (np.array((.31, .155, .085)) * .5 + base * .5) * (1 + .6 * E(n2)) * rust; sp = .62 * spec ** 20 * (1 - rust[..., 0])
        else:
            crack = np.clip(1 - np.abs(n0 + n1 * .35) * 30, 0, 1) * np.clip(n1 * 3 + .3, 0, 1)
            col = base * E(.88 + .42 * n0 + .34 * n1 + .38 * n2 + .34 * fine) * 1.18 * tone * (1 - .62 * E(crack))
            worn = E(np.clip(n0 * 2 + n2 * .6 - .45 + occ * 1.3, 0, 1)) * .3; col = col * (1 - worn) + col * (base / max(base.max(), .05)) * .9 * worn; sp = .12 * spec ** 9 * (1 + fine)
        body = col * (E(diff) * SUN * 1.35 + amb) * E(1 - occ) ** 1.3 + E(sp) * SUN + E(edge) * base * .9
        env = mirror(ny, n1); dirt = E(np.clip(occ * 2.2 + n0 * .7 + n2 * .25 - .02, 0, .88))
        met = metal * (E(env) * 1.05 + E(diff) * .62 * SUN) + E(spec) ** 26 * SUN * (.55 + metal * .6) + E(edge) * (metal * .8 + .12)
        met = met * (1 - dirt) + met * (np.array((.42, .36, .32)) * .5 + base * .5) * dirt
        lit = (E(diff) * SUN * 1.25 + amb) * E(1 - occ); green = np.array(vine, np.float32) * E(1 + .55 * n0 + .45 * n1) * lit * 1.3 + E(spec) ** 16 * .1
        gem = jewel * E(.30 + .75 * np.clip(ny * .9 + .35, 0, 1) + .35 * diff) * E(1 + .5 * n1) + E(spec) ** 30 * .55
        ice = np.array((.56, .70, .84)) * E(.45 + .55 * diff + .35 * np.clip(nx, 0, 1)) + E(spec) ** 18 * .55
        white = np.array((.80, .87, .96)) * E(.52 + .55 * diff) * E(1 - occ * .4)
        out = np.zeros((*m.shape, 3), np.float32)
        for k, c in ((BODY, body), (METAL, met), (JEWEL, gem), (LEAF, green), (TWIG, np.array((.24, .16, .1)) * lit * 1.2), (ICE, ice), (SNOW, white)): out = np.where(E(m == k), c, out)
        i = E(s.ink); out = out * (1 - .86 * i) + jewel * i * E(np.clip(.74 + .4 * n0 + .35 * n2, .25, 1.05))
        out = np.where(E(m == HOLE), base * .10 + .012, out)
        return finish(out, (m > 0).astype(np.float32), s.w, s.h, s.Z, shadow)


SUN = np.array((1.12, 1.0, .84), np.float32)


def tint(base):
    c = np.asarray(base, np.float32); return .5 * np.array((.42, .47, .55)) + .5 * c / max(c.mean(), .02) * .48


def lights(h, Z):
    h = ndi.gaussian_filter(h, .17 * Z); gy, gx = np.gradient(h * Z * .62); nz = 1 / np.sqrt(gx * gx + gy * gy + 1); nx, ny = -gx * nz, -gy * nz
    diff = np.clip(nx * -.46 + ny * -.66 + nz * .60, 0, 1); spec = np.clip(nx * -.27 + ny * -.39 + nz * .88, 0, 1)
    occ = np.clip((ndi.gaussian_filter(h, 1.6 * Z) - h) * .16 + (ndi.gaussian_filter(h, 5 * Z) - h) * .05, 0, .8)
    return nx, ny, diff, spec, occ, np.clip((h - ndi.gaussian_filter(h, 1.1 * Z)) * .55, 0, 1)


def mirror(ny, n1):  # what metal mirrors: bright above, dark at the horizon
    return .30 + .62 * sm(.5 - ny * 1.25) * (.55 + .45 * np.cos(np.clip(ny, -1, 1) * 5.2 + n1 * .7)) + .12 * n1


def finish(rgb, on, w, h, Z, shadow):
    """Rolls off the brightest parts, adds a soft shadow below and makes the picture smaller."""
    x = np.maximum(rgb, 0); x = x / (1 + (x / .96) ** 4) ** .25
    under = ndi.shift(ndi.gaussian_filter(on, 1.7 * Z), (1.5 * Z, .8 * Z), order=1) * shadow if shadow else 0 * on
    alpha = on + (1 - on) * under; p = np.dstack([x * on[..., None], alpha])
    p = p.reshape(h, SS, w, SS, 4).mean((1, 3)); a = p[..., 3:]
    return np.concatenate([p[..., :3] / np.maximum(a, 1e-4), a], 2).astype(np.float32)


def over(*pictures):
    """The first picture at the bottom"""
    a, *rest = pictures; rgb, al = a[..., :3] * a[..., 3:], a[..., 3:]
    for b in rest: rgb, al = b[..., :3] * b[..., 3:] + rgb * (1 - b[..., 3:]), b[..., 3:] + al * (1 - b[..., 3:])
    return np.concatenate([rgb / np.maximum(al, 1e-4), al], 2)


def recast(a, look, z, seed=3, lift=9., keep=.40, jewel=None):
    """An older flat picture as a cast figure: its outline and lines become a shape, its colors move toward the metal
    of the look. Opacity stays exactly as it was. z: pixels of a unit. keep: how much of its own color stays; what has
    the color of the jewel keeps more of it."""
    k = 2; h, w = a.shape[:2]; b = np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), 'RGBA').resize((w * k, h * k), Image.LANCZOS), np.float32) / 255
    Z = z * k; al, lum = b[..., 3], b[..., :3].max(2); metal, base = np.array(look[2], np.float32), np.array(look[1], np.float32)
    d = ndi.distance_transform_edt(al > .5) / Z; wide = ndi.gaussian_filter(lum * al, 3.5 * Z) / np.maximum(ndi.gaussian_filter(al, 3.5 * Z), .05)
    y, x = np.mgrid[:h * k, :w * k] / Z; n1, n2 = fbm(x, y, 23, 23, seed) * .62, fbm(x, y, 4.6, 4.6, seed + 1) * .62
    hh = 5 + lift * (1 - np.exp(-d / 6.5)) + (ndi.gaussian_filter(lum, .35 * Z) - wide) * 5.5 + n2 * .25; hh = np.where(al > .3, hh, 0)
    nx, ny, diff, spec, occ, edge = lights(hh, Z); E = lambda v: v[..., None]; L = E(lum)
    hue = b[..., :3] / np.maximum(L, .05); own = hue * np.maximum(L, .30)
    if jewel is not None:
        hsv = np.asarray(Image.fromarray((b[..., :3].clip(0, 1) * 255).astype(np.uint8)).convert('HSV'), np.float32) / 255
        near = sm((.12 - np.abs((hsv[..., 0] - colorsys.rgb_to_hsv(*jewel)[0] + .5) % 1 - .5)) / .06) * sm((hsv[..., 1] - .25) / .3); keep = keep + (.86 - keep) * E(near)
    c = metal * .9 * (1 - keep) + keep * own; c = c * (.72 + .28 * base / max(base.max(), .05))
    o = (E(mirror(ny, n1)) + E(diff) * .72 * SUN) * c * (.60 + .66 * L) + E(spec) ** 22 * SUN * .5 * (.35 + metal) + E(edge) * c * .5
    o *= 1 - E(np.clip(occ * 1.4, 0, .75)); sat = b[..., :3].max(2) - b[..., :3].min(2); hot = E(np.clip((lum - .76) * 4, 0, 1) * np.clip((sat - .45) * 4, 0, 1))
    o = o * (1 - .65 * hot) + b[..., :3] * .7 * hot; o = np.maximum(o, 0); o = o / (1 + (o / .96) ** 4) ** .25
    p = np.dstack([o * E(al), al]).reshape(h, k, w, k, 4).mean((1, 3))
    return np.concatenate([(p[..., :3] / np.maximum(p[..., 3:], 1e-3)).clip(0, 1), a[..., 3:]], 2).astype(np.float32)
