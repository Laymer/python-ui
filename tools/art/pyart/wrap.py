"""Art that wraps around an outline: the action bar or the minimap ring.

A recipe draws on a Surface with rails, strands, growths, fog and drips. The same recipe
runs once on the bar and once on the ring, so both look like one set.

Bar layout, in texture pixels (PX per interface unit), origin at the center:
the bar is 7 x 2 button pitches. The middle 5 x 1 pitches repeat, everything is periodic
with that size. The game cuts the texture into corners, edges and a repeating middle.
"""
import math
import numpy as np
from scipy import ndimage as ndi
from .render import Canvas, over, rgb
from .shapes import T, Shape, taper, at, polar
from .theme import Pen, cut_opening

PX = 2.2
PITCH = 47 * PX
P, Q = 5 * PITCH, PITCH          # periods of the repeating middle
HW, HH = 3.5 * PITCH, PITCH      # half size of the bar
BAR = (1024, 512)
CAPS = (512, 256)
CAP_EDGE = 236                   # x of the bar's end inside a cap cell
RING0 = 190                      # radius that counts as the outline of the minimap
ICON = 9                         # front art may reach this far into the bar
SMOKE_OUT, SMOKE_IN = 50, 8      # units a smoke strip reaches out of and into the bar
TAU = 2 * math.pi


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def fbm(x, y, sx, sy, seed, wrap=None, oct=4):
    """Value noise at any coordinates, about -1..1. wrap: period of x and y."""
    out = np.zeros(np.broadcast(x, y).shape, np.float32)
    amp, tot = 1.0, 0.0
    for o in range(oct):
        cx, cy = sx / 2 ** o, sy / 2 ** o
        nx, ny = 256, 256
        if wrap:
            nx, ny = max(1, round(wrap[0] / cx)), max(1, round(wrap[1] / cy))
            cx, cy = wrap[0] / nx, wrap[1] / ny
        g = np.random.default_rng([seed, o]).random((ny, nx), np.float32)
        u, v = x / cx, y / cy
        i, j = np.floor(u).astype(int), np.floor(v).astype(int)
        f, h = u - i, v - j
        f, h = f * f * (3 - 2 * f), h * h * (3 - 2 * h)
        i0, i1, j0, j1 = i % nx, (i + 1) % nx, j % ny, (j + 1) % ny
        out += amp * ((g[j0, i0] * (1 - f) + g[j0, i1] * f) * (1 - h) + (g[j1, i0] * (1 - f) + g[j1, i1] * f) * h)
        tot += amp
        amp *= .5
    return (out / tot - .5) * 2.6


class SmokeOnly:
    """Stands in for a Surface: keeps a recipe's smoke and ignores everything that is drawn."""

    def __init__(self, kind=None):
        self.kind, self.bar, self.fogs = kind, kind == 'bar', []

    def fog(self, ramp, **kw):
        Surface.fog(self, ramp, **kw)

    def __getattr__(self, _):
        return Nothing()


class Nothing:
    def __getattr__(self, _):
        return self

    def __call__(self, *a, **kw):
        return self

    def __iter__(self):
        return iter(())


class Surface:
    r0 = RING0
    size, P, Q, HW, HH = BAR, P, Q, HW, HH  # of the rectangle, if it is one

    def __init__(self, th, kind, ss=2):
        self.th, self.kind, self.bar = th, kind, kind in ('bar', 'window')
        w, h = self.size if self.bar else (512, 512)
        kw = dict(wrap=(self.P, self.Q)) if self.bar else dict(soft=(226, 28))
        self.back, self.front = (Canvas(w, h, ss, th.id + kind + k, **kw) for k in 'bf')
        self.w, self.h = w, h
        self.fogs = []
        if kind == 'bar':  # solid ground behind the buttons
            n = self.field(self.back)[0]
            a = np.clip(1 - n, 0, 1)
            tone = 1 + self.back.noise(30, 24, 30, 3)[..., None] * .35
            self.back.a = (a * .97).astype(np.float32)
            c = th.base.ramp[1] / max(.01, th.base.ramp[1].max()) * .075 + .02
            self.back.rgb = (c * tone * self.back.a[..., None]).astype(np.float32)

    # --- outline -----------------------------------------------------------
    def freq(self, f):
        """Waves per repeat on the bar -> (top and bottom, sides, ring)."""
        return max(1, round(f)), max(1, round(f / 5 if self.kind == 'bar' else f)), max(1, round(f * 2.4))

    def wave(self, f, phase=0):
        ft, fs, fr = self.freq(f)
        if self.bar:
            return lambda x, y, side: math.sin(TAU * (fs * y / self.Q if side else ft * x / self.P) + phase)
        return lambda a, _y, _s: math.sin(math.radians(a) * fr + phase)

    def loop(self, off, step=6):
        """Closed outline; off(x, y, side) is the distance outward."""
        if not self.bar:
            return np.array([polar(a, self.r0 + off(a, 0, 0)) for a in np.arange(0, 360, step / 3.6)])
        xs, ys = np.linspace(-self.HW, self.HW, int(2 * self.HW / step)), np.linspace(-self.HH, self.HH, int(2 * self.HH / step))
        pts = []

        def corner(cx, cy, a0, n0, n1):
            for t in np.linspace(0, 1, 9)[1:-1]:
                n = n0 + (n1 - n0) * t
                a = math.radians(a0 + 90 * t)
                k = n if n > 0 else n * 1.414 * max(math.cos(math.radians(90 * t - 45)), .7)
                pts.append((cx + math.sin(a) * k, cy - math.cos(a) * k) if n > 0 else (cx + np.sign(cx) * n, cy + np.sign(cy) * n))
        o = off
        pts += [(x, -self.HH - o(x, -self.HH, 0)) for x in xs]
        corner(self.HW, -self.HH, 0, o(self.HW, -self.HH, 0), o(self.HW, -self.HH, 1))
        pts += [(self.HW + o(self.HW, y, 1), y) for y in ys]
        corner(self.HW, self.HH, 90, o(self.HW, self.HH, 1), o(self.HW, self.HH, 0))
        pts += [(x, self.HH + o(x, self.HH, 0)) for x in xs[::-1]]
        corner(-self.HW, self.HH, 180, o(-self.HW, self.HH, 0), o(-self.HW, self.HH, 1))
        pts += [(-self.HW - o(-self.HW, y, 1), y) for y in ys[::-1]]
        corner(-self.HW, -self.HH, 270, o(-self.HW, -self.HH, 1), o(-self.HW, -self.HH, 0))
        return np.array(pts)

    def field(self, cv, coarse=False):
        """Distance outward from the outline, and the angle along it, per pixel."""
        x, y = cv.coords()
        if coarse:  # one sample per texture pixel
            y, x = np.mgrid[0:self.h, 0:self.w].astype(np.float32) + .5
            x, y = x - self.w / 2, y - self.h / 2
        if not self.bar:
            return np.hypot(x, y) - self.r0, np.arctan2(x, -y), x, y
        dx, dy = abs(x) - self.HW, abs(y) - self.HH
        n = np.where((dx > 0) & (dy > 0), np.hypot(dx, dy), np.maximum(dx, dy))
        return n, np.where(dx > dy, y / self.Q, x / self.P) * TAU, x, y

    # --- parts -------------------------------------------------------------
    def rail(self, mat, lo=-6, hi=15, wob=0, f=9, layer='back', bevel=9, seed=0, **kw):
        a, b, c = self.wave(f, seed), self.wave(f * 1.7 + 1, seed * 2.3 + 1), self.wave(f * 2.6 + 2, seed + 4)
        out = self.loop(lambda *q: hi + wob * (a(*q) * .5 + b(*q) * .35 + c(*q) * .25), 3)
        inn = self.loop(lambda *q: lo, 3)
        getattr(self, layer).add(Shape([out], [inn]), mat, bevel=bevel, **kw)

    def strand(self, mat, width, n=4, amp=7, f=4, phase=0, layer='front', bevel=None, over=False, vary=.18, **kw):
        w = self.wave(f, phase)
        q = self.loop(lambda *a: n + amp * w(*a), 5)
        q = np.vstack([q, q[:1]])
        ws = width * (1 + vary * np.sin(np.arange(len(q)) * .9 + phase))
        cv = getattr(self, layer)
        fade = None
        if over:
            _, th, x, y = self.field(cv)
            ft, fs, fr = self.freq(f)
            k = np.where(abs(x) - self.HW > abs(y) - self.HH, fs, ft) if self.bar else fr
            fade = smoothstep(-.1, .3, np.cos(th * k + phase))
        cv.add(taper(q, ws, smooth=False), mat, bevel=bevel or width * .5, fade=fade, **kw)

    def braid(self, a, b, width, n=4, amp=7, f=4, phase=0, **kw):
        self.strand(a, width, n, amp, f, phase, **kw)
        self.strand(b, width * .9, n, amp, f, phase + math.pi, **kw)
        self.strand(a, width, n, amp, f, phase, over=True, **kw)

    def spots(self, gap, seed=1, jitter=.3, n=0, top=1, bottom=1, side=1, corner=1, ring=None):
        """Yield (transform, rng, size) for repeating places along the outline."""
        if not self.bar:
            cnt = max(1, round(TAU * self.r0 / gap))
            for i in range(cnt):
                g = np.random.default_rng([seed, i])
                a = (i + g.uniform(-jitter, jitter)) * 360 / cnt
                s = ring((a + 180) % 360 - 180) if ring else 1
                if s > .05:
                    yield at(a, self.r0 + n), g, s
            return
        cnt = max(1, round(self.P / gap))
        for edge, s in ((0, top), (1, bottom)):
            for i in range(cnt) if s > .05 else ():
                x0 = ((i + .5 + np.random.default_rng([seed, edge, i]).uniform(-jitter, jitter)) / cnt - .5) * self.P
                for k in (-1, 0, 1):
                    if abs(x0 + k * self.P) < self.HW - 2:
                        g = np.random.default_rng([seed, edge, i, 9])
                        yield T(x0 + k * self.P, (self.HH + n) * (1 if edge else -1), 180 * edge), g, s
        cnt = max(1, round(self.Q / gap))
        for edge in (0, 1):
            for i in range(cnt) if side > .05 else ():
                y0 = ((i + .5 + np.random.default_rng([seed, 2 + edge, i]).uniform(-jitter, jitter)) / cnt - .5) * self.Q
                for k in (-1, 0, 1):
                    if abs(y0 + k * self.Q) < self.HH - 2:
                        g = np.random.default_rng([seed, 2 + edge, i, 9])
                        yield T((self.HW + n) * (1 if edge else -1), y0 + k * self.Q, 90 if edge else 270), g, side
        if corner > .05:
            for i, (sx, sy, r) in enumerate(((1, -1, 45), (1, 1, 135), (-1, 1, 225), (-1, -1, 315))):
                s = corner * (top if sy < 0 else bottom)
                if s > .05:
                    yield T(sx * (self.HW + n * .7), sy * (self.HH + n * .7), r), np.random.default_rng([seed, 8, i]), s

    def grow(self, fn, gap, layer='back', spin=10, size=(.8, 1.15), scale=1, **kw):
        """fn(pen, rng) draws one part with its base at the origin, pointing outward."""
        cv = getattr(self, layer)
        for m, g, s in self.spots(gap, **kw):
            p = Pen(cv, m).to(T(0, 0, g.uniform(-spin, spin), s * scale * g.uniform(*size), sx=g.choice([-1, 1])))
            fn(p, g)

    def drips(self, mat, gap=46, length=(14, 46), width=7, n=10, seed=5, layer='front', point=False, top=True):
        """Liquid running down from the outline."""
        def one(cv, x, y, g, k=1):
            l, w = g.uniform(*length) * k, width * g.uniform(.7, 1.2)
            cv.add(taper([(x, y - 5), (x + g.uniform(-1, 1), y + l * .5), (x, y + l)], [w * 1.25, w * .7, .8] if point else [w * (1.25 if k == 1 else .7), w * .5, w * .95]), mat, bevel=w * .5, shadow=.35, outline=.9)
        cv = getattr(self, layer)
        if not self.bar:
            for m, g, s in self.spots(gap, seed=seed, ring=lambda a: abs(a) > 78):
                one(cv, m[0, 2] * (RING0 + n) / RING0, m[1, 2] * (RING0 + n) / RING0, g)
            return
        for m, g, s in self.spots(gap, seed=seed, top=0, side=0, corner=0):
            one(cv, m[0, 2], self.HH + n, g)
        for m, g, s in self.spots(gap * .8, seed=seed + 1, bottom=0, side=0, corner=0) if top else ():
            one(cv, m[0, 2], -self.HH - n, g, .34)

    def fog(self, ramp, reach=40, dens=1.0, turb=.6, cell=46, layer='back', alpha=.96):
        """Smoke, mist or flame around the outline. ramp: dark to light. It moves in the game,
        so it is not painted here but rendered on its own by strip_smoke and ring_smoke.
        layer: 'back' is the body, 'mist' the wisps in front of it."""
        self.fogs.append(dict(ramp=ramp, reach=reach, dens=dens, turb=turb, cell=cell, layer=layer, alpha=alpha))

    def halo(self, color, reach=26, strength=.5, layer='back'):
        """Soft light behind everything drawn so far."""
        cv = getattr(self, layer)
        n, _, x, y = self.field(cv)
        m = np.exp(-(np.clip(n, 0, None) / reach) ** 2) * strength * smoothstep(-30, -8, n)
        k = (m * (1 - cv.a)).astype(np.float32)
        cv.rgb += rgb(color) * k[..., None]
        cv.a += k

    # --- output ------------------------------------------------------------
    def clear_icons(self, cv, a, depth):
        y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]] + .5
        n = np.maximum(abs(x - self.w / 2) - self.HW, abs(y - self.h / 2) - self.HH)
        a[..., 3] *= np.clip(n + depth, 0, 1)
        return a

    def finish(self):
        b, f = self.back.finish(), self.front.finish()
        if self.bar:
            return b, self.clear_icons(self.front, f, ICON)
        return cut_opening(b), cut_opening(f)


class Window(Surface):
    """Around a window of the game, 2 pixels per unit. The outline lies OUT pixels inside the texture. Corners of
    EDGE + OUT pixels, between them a middle that repeats. PythonUI/Skins/Windows.lua cuts it into these pieces."""
    size, OUT, IN = (512, 512), 80, 8
    P = Q = 256
    HW = HH = 256 - OUT

    def __init__(self, th):
        super().__init__(th, 'window')

    def freq(self, f):
        return (max(1, round(f / 2)),) * 3

    def rail(self, mat, lo=-6, hi=15, wob=0, f=9, **kw):
        super().rail(mat, lo - 2, hi - (2 if hi > 10 else 0), wob * .8, f, **kw)

    def strand(self, mat, width, n=4, amp=7, f=4, phase=0, **kw):
        super().strand(mat, width * 1.05, n, amp * .9, f, phase, **kw)

    def grow(self, fn, gap, layer='back', scale=1, corner=1, **kw):
        kw['bottom'] = max(kw.get('bottom', 1), .8)
        super().grow(fn, gap * 1.7, layer, scale=scale * .85, corner=corner * 1.15, **kw)

    def drips(self, mat, gap=46, length=(14, 46), width=7, n=10, **kw):
        super().drips(mat, gap * 1.7, (length[0] * .7, length[1] * .7), width * .85, n, **kw)

    def halo(self, color, reach=26, strength=.5, layer='back'):
        super().halo(color, reach * .6, strength * .3, layer)

    def finish(self):
        a = over(self.front.finish(), self.back.finish())
        y, x = np.mgrid[0:512, 0:512] + .5 - 256
        n = np.maximum(abs(x) - self.HW, abs(y) - self.HH)
        a[..., 3] *= np.clip(n + self.IN, 0, 1) * np.clip((self.OUT - n) / 10, 0, 1)
        a[..., :3] *= .82  # a window is large, its frame must not outshine what is inside
        return a


def window(th, w):
    s = Window(th)
    w.wrap(s)
    return s.finish()


class Slot(Window):
    """Around one gear slot or tab, drawn twice as large as it is saved. Slots stand in columns, so the ornaments
    are flat above and below, where the next slot begins, and large to both sides and at the corners."""
    OUT, IN = 108, 9
    HW = HH = 256 - OUT
    P = Q = 2 * HW
    NEAR = 44  # how far above and below

    def grow(self, fn, gap, layer='back', scale=1, corner=1, spin=10, **kw):
        kw.update(top=.6, bottom=.6, side=1.25)
        Surface.grow(self, fn, gap * 1.35, layer, scale=scale, corner=max(corner, .8) * 1.15, spin=spin, **kw)

    def rail(self, mat, lo=-6, hi=15, wob=0, f=9, **kw):
        Surface.rail(self, mat, lo - 3, hi + (4 if hi > 10 else 0), wob, f, **kw)

    def drips(self, mat, gap=46, length=(14, 46), width=7, n=10, **kw):
        Surface.drips(self, mat, gap * 1.4, (length[0] * .5, length[1] * .5), width, n, **kw)

    def finish(self):
        a = over(self.front.finish(), self.back.finish())
        y, x = np.mgrid[0:512, 0:512] + .5 - 256
        u, v = abs(x) - self.HW, abs(y) - self.HH
        n = np.maximum(u, v)
        a[..., 3] *= np.clip(n + self.IN, 0, 1) * np.clip((self.OUT - n) / 10, 0, 1) * np.clip((self.NEAR - v) / 6, 0, 1)
        return a


def slot(th, w):
    s = Slot(th)
    w.wrap(s)
    a = s.finish()
    c = Canvas(512, 512, 2, th.id + 'sc')
    for sx, sy, r in ((1, -1, 45), (1, 1, 135), (-1, 1, 225), (-1, -1, 315)):
        th.corner(Pen(c, T(sx * (s.HW + 2), sy * (s.HH + 2), r, 1.75)))
    c = c.finish()
    y, x = np.mgrid[0:512, 0:512] + .5 - 256
    # The corners may cover the very corner of the icon, nothing else of it.
    c[..., 3] *= np.clip(np.maximum(abs(x), abs(y)) - s.HW + 26, 0, 1) * np.clip((s.HH + s.NEAR - abs(y)) / 6, 0, 1) * np.clip((254 - abs(x)) / 10, 0, 1)
    a = over(c, a)
    a[..., :3] *= .9  # many of them stand side by side
    return half(a)


def medallion(th, w, ground, emblem):
    """The crest of a window: the ring of the portrait, smaller, with the emblem of the theme inside."""
    s = Halo(th, 'medal', 138, 1.6, 104, 1.2, 180)
    s.railed = True
    w.wrap(s)
    r = Halo(th, 'medalrail', 138, 1, 104)
    r.railed = True
    Surface.rail(r, w.rail, -26, 12, 3, 7, bevel=12)
    y, x = np.mgrid[0:512, 0:512] + .5 - 256
    d = np.hypot(x, y)
    disc = np.dstack([ground * (1.5 - d / 150).clip(.4, 2)[..., None], np.clip(116 - d, 0, 1)]).clip(0, 1)
    a, (h, v) = np.zeros((512, 512, 4)), emblem.shape[:2]
    a[256 - h // 2:256 - h // 2 + h, 256 - v // 2:256 - v // 2 + v] = emblem
    return half(over(a, over(over(r.finish(), s.finish()), disc)))


class Halo(Surface):
    """Only the parts that grow out of the outline, larger, around a circle of radius r0."""

    def __init__(self, th, name, r0, k, opening, gap=1.0, floor=180):
        super().__init__(th, name)
        self.railed = False
        self.r0, self.k, self.opening, self.gap, self.floor = r0, k, opening, gap, floor

    def grow(self, fn, gap, layer='back', scale=1, ring=None, n=0, **kw):
        # Every side gets its share, also where the ring itself leaves room.
        f = lambda a: 0 if abs(a) > self.floor else max(.6, ring(a) if ring else 1)
        super().grow(fn, gap * self.gap, layer, scale=scale * self.k, ring=f, n=min(n, 8), **kw)

    def _none(self, *a, **kw):
        pass
    strand = braid = drips = halo = fog = _none

    def rail(self, mat, *a, **kw):
        """One slim outer rail that carries the parts."""
        if not self.railed:
            self.railed = True
            super().rail(mat, 17, 28, 2.5, 8, bevel=6)

    def finish(self):
        a = over(self.front.finish(), self.back.finish())
        y, x = np.mgrid[0:512, 0:512] + .5 - 256
        r = np.hypot(x, y)
        a[..., 3] *= np.clip(r - self.opening, 0, 1) * np.clip((254 - r) / 10, 0, 1)
        return a


def half(a):
    """Half the size, with premultiplied colors."""
    p = np.dstack([a[..., :3] * a[..., 3:], a[..., 3:]])
    p = p.reshape(a.shape[0] // 2, 2, a.shape[1] // 2, 2, 4).mean((1, 3))
    p[..., :3] /= np.maximum(p[..., 3:], 1e-4)
    return p.clip(0, 1)


def crown(th, w):
    """Outer art of the minimap. Shown 1.32 times as large as the ring, so the ring ends at 194."""
    s = Halo(th, 'crown', 182, 1.5, 176, 1.3, 158)
    w.wrap(s)
    return s.finish()


def portrait(th, w, rail=(-14, 12)):
    """Around the player portrait: 512 pixels are 136 units, the round frame ends at 36 units."""
    s = Halo(th, 'portrait', 138, 1.55, 118, 1.35, 180)
    s.railed = True
    w.wrap(s)
    base = s.finish()
    r = Halo(th, 'portraitrail', 138, 1, 118)
    r.railed = True
    Surface.rail(r, w.rail, *rail, 3, 7, bevel=9)
    a = over(r.finish(), base)
    c = Canvas(512, 512, 2, th.id + 'pe')
    th.emblem(Pen(c, at(-38, 146, 1.35)))
    th.emblem(Pen(c, at(-128, 146, 1.0)))
    return half(over(c.finish(), a))


def flanks(draw, seed, ss=3):
    """The end pieces of the bar, whole, for both sides of the minimap."""
    out = []
    for side in (0, 1):
        c = Canvas(256, 256, ss, seed + 'f' + str(side))
        draw(Pen(c, T(42, 0, 0, .92)), side)
        a = c.finish()
        e = np.mgrid[0:256, 0:256] + .5
        a[..., 3] *= np.clip(np.minimum.reduce([e[0], 256 - e[0], e[1], 256 - e[1]]) / 6, 0, 1)
        out.append(a[:, ::-1] if side else a)
    return np.concatenate(out, 1)


def sigils(th):
    """A circle of glowing signs that turns behind the ring."""
    m = np.zeros((512, 512), np.float32)
    for i in range(10):
        c = Canvas(512, 512, 1, th.id + 's')
        th.emblem(Pen(c, at(i * 36, 204, .62)))
        m = np.maximum(m, c.finish()[..., 3])
    y, x = np.mgrid[0:512, 0:512] + .5 - 256
    r, a = np.hypot(x, y), np.arctan2(x, -y)
    dash = .5 + .5 * np.sin(a * 60)
    lines = np.exp(-((r - 199) / 1.6) ** 2) + np.exp(-((r - 247) / 1.4) ** 2) * dash + np.exp(-((r - 242) / 1) ** 2) * .6
    shape = np.clip(m * .8 + lines, 0, 1)
    glow = ndi.gaussian_filter(shape, 6) * .8 + ndi.gaussian_filter(shape, 2) * .5
    al = np.clip(shape * .8 + glow, 0, 1) * np.clip((254 - r) / 4, 0, 1) * np.clip(r - 180, 0, 1)
    c = rgb(th.glow)
    core = np.clip(shape - .4, 0, 1)[..., None] * .5
    return half(np.dstack([np.broadcast_to(c, al.shape + (3,)) * (1 - core) + core, al]))


def two_smokes(fogs, kind='smoke'):
    """Body and wisps. Themes without a body get a darker, thinner one in the color of the wisps."""
    get = {f['layer']: f for f in fogs}
    wisps = get['mist']
    body = get.get('back')
    if not body:
        dark = ' '.join('#' + ''.join(f'{int(v * 255 * (.5 if kind == 'smoke' else .8)):02x}' for v in rgb(c)) for c in wisps['ramp'].split())
        body = dict(wisps, ramp=dark, dens=.85, turb=1.2, alpha=.75)
    return dict(body, alpha=min(.95, body['alpha'])), dict(wisps, alpha=min(.92, max(.62, wisps['alpha'] * 1.35)))


def smoke(f, s, n, seed, period, limit, wisps):
    """RGBA smoke. s: position along the outline in pixels, repeats after period. n: distance outward."""
    c, wrap, y = f['cell'], (period, 1024), n + 512
    warp = fbm(s, y, c * 1.6, c * 1.4, seed, wrap, 2), fbm(s, y, c * 1.6, c * 1.4, seed + 1, wrap, 2)
    u, v = s + warp[0] * c * .45 - n * .35, y + warp[1] * c * .45
    big = fbm(u, v, c * 1.1, c * .9, seed + 2, wrap, 5)
    column = fbm(s, y * 0 + 7, c * 1.9, 99, seed + 3, wrap, 2)  # where the smoke stands higher
    reach = np.maximum(f['reach'] * (1.5 if wisps else 1.3) * (1 + .4 * column), 10)
    prof = np.exp(-(np.clip(n, 0, None) / reach) ** 1.5)
    if wisps:  # soft curling threads
        thread = np.exp(-(fbm(u, v, c * 1.9, c * 1.1, seed + 4, wrap, 3) / .2) ** 2)
        d = prof * (.2 + .6 * thread + .75 * np.clip(big + .1, 0, 1))
    else:
        d = prof * (.62 + .22 * f['dens'] + big * .75)
    edge, near = smoothstep(limit, limit * .45, n), (n > 8) & (n < 60)
    for gain in np.arange(1, 2.6, .1):  # every theme gets enough smoke to see it move
        a = smoothstep(.06, .92, d * gain) * edge * f['alpha']
        if a[near].mean() > (.27 if wisps else .36):
            break
    ramp = np.array([rgb(k) for k in f['ramp'].split()])
    g = np.gradient(ndi.gaussian_filter(big, 4))
    shade = np.clip(.4 + (g[0] * .9 + g[1] * .4) * c * .13 + big * .28 + (.12 if wisps else 0), 0, 1) * (len(ramp) - 1)
    i = np.minimum(shade.astype(int), len(ramp) - 2)
    t = (shade - i)[..., None]
    return np.dstack([ramp[i] * (1 - t) + ramp[i + 1] * t, a])


def effect(kind, f, s, n, seed, period, limit, wisps):
    """The other shapes: flame, mist, rays, bolt, wave, wind. Arguments as for smoke, which is the default."""
    if kind == 'smoke' or kind == 'bolt' and not wisps:
        a = smoke(f, s, n, seed, period, limit, wisps)
        a[..., 3] *= .55 if kind == 'bolt' else 1
        return a
    c, wrap, y, reach = f['cell'], (period, 1024), n + 512, f['reach'] * 1.25
    line = lambda size, k, oct=2: fbm(s, y * 0 + 7, size, 99, seed + k, wrap, oct)  # changes along the edge only
    big, out = fbm(s, y, c, c * .8, seed + 2, wrap, 4), np.clip(n, 0, None)
    if kind == 'flame':  # tongues that end in a point, hot at the root
        w = c * (.5 if wisps else .85)
        bent = s + fbm(s, y, c * 1.3, c, seed, wrap, 2) * out * .5
        h = fbm(bent, y * 0 + 7, w, 99, seed + 3, wrap, 2)
        v = 1 - out / (reach * (1.0 if wisps else 1.35) * (.22 + .95 * np.clip(h * .95 + .35, 0, 1)))
        d, t = smoothstep(0, .5, v) * (.75 + .5 * big), np.clip(v * 1.05 + big * .15, 0, 1)
        # Tongues stand apart and start at different heights, so their roots never form a line.
        d *= smoothstep(-.45, .2, h) * smoothstep(-6 + 10 * h, 24 + 16 * line(c * .7, 12), n + 10 * big)
    elif kind == 'mist':  # round puffs with gaps, never a strip along the edge
        bank = fbm(s, y, c * (1.1 if wisps else 1.6), c * .9, seed + 4, wrap, 3)
        far = reach * (.95 + .5 * line(c * 1.2, 11))
        d = np.exp(-(out / np.maximum(far, 8)) ** 2) * smoothstep(-.25, .75, bank + .25 * big + (0 if wisps else .2))
        d *= smoothstep(-6, 16 + 16 * line(c * .9, 12), n)
        t = np.clip(.45 + bank * .4 + big * .15, 0, 1)
    elif kind == 'rays':  # shafts of light, straight out
        shaft = np.clip(fbm(s - n * .12, y * 0 + 7, c * (.4 if wisps else 1.1), 99, seed + 5, wrap, 2) * 1.25 + .1, 0, 1) ** 1.5
        d = shaft * np.exp(-(out / (reach * (1 + .6 * line(c * 1.7, 6)))) ** 1.15) * (1.15 if wisps else .7)
        t = .25 + .75 * shaft
    elif kind == 'bolt':  # thin jagged arcs that come and go along the edge
        d = 0 * n
        for i, base in enumerate((.12, .42, .8)):
            path = reach * (base + .42 * line(c * 1.1, 20 + i, 5))
            on = smoothstep(-.15, .25, line(c * 2.6, 30 + i))
            d = np.maximum(d, on * (1 - .2 * i) * (np.exp(-((n - path) / 1.7) ** 2) + .4 * np.exp(-abs(n - path) / 6)))
        t = np.clip(d * 1.1, 0, 1)
    elif kind == 'wave':  # crests that roll along, one behind the other
        k, d = max(2, round(period / (c * 2.1))), 0 * n
        for i in range(4):
            crest = reach * (.08 + .27 * i) + reach * .15 * np.sin(TAU * k * s / period + i * 1.9 + line(c * 3, 8) * 1.4)
            back = np.where(n < crest, np.exp(-(crest - n) / 9) * .5, 0)
            d = np.maximum(d, (1 - .21 * i) * np.maximum(np.exp(-((n - crest) / 2.6) ** 2), back))
        d, t = d * (.85 if wisps else .5), np.clip(d * 1.05, 0, 1)
    else:  # wind: ribbons that curl away from the edge
        curl = 34 * line(c * 1.5, 9) + .35 * out * line(c * 2.2, 13)
        streak = np.clip(fbm(s, y + curl, c * 2, c * (.22 if wisps else .5), seed + 7, wrap, 2) * 1.8 + (0 if wisps else .15), 0, 1)
        streak *= smoothstep(-.4, .2, line(c * 1.4, 14))
        d, t = streak * np.exp(-(out / (reach * .9)) ** 1.6), .35 + .65 * streak
    ramp = np.array([rgb(k) for k in f['ramp'].split()])
    a = np.clip(d, 0, 1) * smoothstep(limit, limit * .5, n) * np.clip(f['alpha'] * 1.25, .6, .95)
    t = np.clip(t, 0, 1) * (len(ramp) - 1)
    i = np.minimum(t.astype(int), len(ramp) - 2)
    return np.dstack([ramp[i] * (1 - (t - i)[..., None]) + ramp[i + 1] * (t - i)[..., None], a])


def strip_smoke(fogs, seed, kind='smoke'):
    """Two rows of 128 pixels, outside up: body and wisps. Repeats sideways after five buttons."""
    w, h, rows = 512, 128, []
    k = (SMOKE_OUT + SMOKE_IN) * PX / (h - 12)
    for row, f in enumerate(two_smokes(fogs, kind)):
        y, x = np.mgrid[0:h, -w:2 * w].astype(np.float32) + .5  # neighbors for a seamless shading
        n = SMOKE_OUT * PX - (y - 6) * k
        a = effect(kind, f, x * P / w, n, seed + 40 * row, P, SMOKE_OUT * PX, row == 1)[:, w:2 * w]
        a[..., 3] *= smoothstep(-SMOKE_IN * PX, 5 * PX, n[:, w:2 * w]) * smoothstep(6, 16, y[:, w:2 * w])  # no visible inner edge
        rows.append(a)
    return np.concatenate(rows)


def ring_smoke(fogs, seed, kind='smoke', size=256):
    """Smoke around the minimap. It turns in the game, so it looks the same in all directions."""
    z = size * 2
    y, x = (np.mgrid[0:z, 0:z] + .5 - z / 2) * 512 / z
    r = np.hypot(x, y)
    turn = TAU * RING0
    s = (np.arctan2(x, -y) % TAU) * RING0
    out = np.zeros((z, z, 4))
    for row, f in enumerate(two_smokes(fogs, kind)):
        a = effect(kind, dict(f, reach=min(f['reach'], 44)), s, r - RING0, seed + 40 * row, turn, 58, row == 1)
        k = a[..., 3:]
        al = k + out[..., 3:] * (1 - k)
        out = np.dstack([(a[..., :3] * k + out[..., :3] * out[..., 3:] * (1 - k)) / np.maximum(al, 1e-4), al])
    out[..., 3] *= smoothstep(184, 194, r)
    p = np.dstack([out[..., :3] * out[..., 3:], out[..., 3:]]).reshape(size, 2, size, 2, 4).mean((1, 3))
    p[..., :3] /= np.maximum(p[..., 3:], 1e-4)
    return p.clip(0, 1)


def render_caps(draw, seed, ss=3):
    """Two end pieces, left and right. draw(pen, side): origin at the bar's end, -x points away from the bar."""
    out = []
    for side in (0, 1):
        c = Canvas(256, 256, ss, seed + 'c' + str(side))
        draw(Pen(c, T(CAP_EDGE - 128, 0)), side)
        a = c.finish()
        a[:, CAP_EDGE + ICON:, 3] = 0
        e = np.mgrid[0:256, 0:256] + .5
        a[..., 3] *= np.clip(np.minimum.reduce([e[0], 256 - e[0], e[1]]) / 6, 0, 1)
        out.append(a[:, ::-1] if side else a)
    return np.concatenate(out, 1)
