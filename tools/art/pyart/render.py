"""Relief renderer: shape -> distance field -> beveled height -> painted light."""
import zlib
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

LIGHT = np.array([-.48, -.62, .62])
LIGHT /= np.linalg.norm(LIGHT)


def rgb(h):
    h = h.lstrip('#')
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], np.float32)


class Mat:
    """ramp: shadow, body, light, highlight. tex: see Canvas.texture."""

    def __init__(self, ramp, tex='smooth', amt=.5, spec=.5, scale=1, alpha=1, emit=0):
        self.ramp = np.array([rgb(c) for c in ramp.split()])
        self.tex, self.amt, self.spec, self.scale, self.alpha, self.emit = tex, amt, spec, scale, alpha, emit


class Canvas:
    def __init__(self, w, h, ss=3, seed='x', soft=None, wrap=None):
        self.wrap = wrap  # (x, y) period in px: textures repeat, so tiles join without a seam
        self.soft = soft  # (start, range): bend shapes inside the canvas instead of clipping them
        self.w, self.h, self.ss = w, h, ss
        self.W, self.H = w * ss, h * ss
        self.rgb = np.zeros((self.H, self.W, 3), np.float32)
        self.a = np.zeros((self.H, self.W), np.float32)
        self.seed, self.cache = zlib.crc32(seed.encode()), {}

    def noise(self, sx, sy, k=0, oct=3):
        key = ('n', sx, sy, k, oct)
        if key not in self.cache:
            rng = np.random.default_rng([self.seed, k, int(sx * 10), int(sy * 10)])
            out = np.zeros((self.H, self.W), np.float32)
            amp = tot = 1.0
            tot = 0
            for o in range(oct):
                cx, cy = max(1, sx * self.ss / 2 ** o), max(1, sy * self.ss / 2 ** o)
                g = rng.random((int(self.H / cy) + 4, int(self.W / cx) + 4), np.float32)
                ny, nx = g.shape[0] - 1, g.shape[1] - 1
                if self.wrap:
                    nx, ny = (max(1, round(q * self.ss / c)) for q, c in zip(self.wrap, (cx, cy)))
                    cx, cy = self.wrap[0] * self.ss / nx, self.wrap[1] * self.ss / ny
                    g = rng.random((ny, nx), np.float32)
                yy = np.arange(self.H, dtype=np.float32) / cy + 1
                xx = np.arange(self.W, dtype=np.float32) / cx + 1
                iy, ix = yy.astype(int), xx.astype(int)
                fy, fx = yy - iy, xx - ix
                fy, fx = (fy * fy * (3 - 2 * fy))[:, None], (fx * fx * (3 - 2 * fx))[None]
                if self.wrap:
                    iy, jy, ix, jx = iy % ny, (iy + 1) % ny, ix % nx, (ix + 1) % nx
                else:
                    jy, jx = iy + 1, ix + 1
                a = g[iy][:, ix] * (1 - fx) + g[iy][:, jx] * fx
                b = g[jy][:, ix] * (1 - fx) + g[jy][:, jx] * fx
                out += amp * (a * (1 - fy) + b * fy)
                tot += amp
                amp *= .5
            out = out / tot * 2 - 1
            self.cache[key] = out / max(1e-6, np.abs(out).max())
        return self.cache[key]

    def cells(self, size, k=0):
        key = ('c', size, k)
        if key not in self.cache:
            rng = np.random.default_rng([self.seed, k, 7])
            n = int(self.w * self.h / size ** 2) + 4
            p = rng.random((n, 2)) * [self.W, self.H]
            val = rng.random(n)
            if self.wrap:
                px, py = (q * self.ss for q in self.wrap)
                n = max(3, int(self.wrap[0] * self.wrap[1] / size ** 2))
                one, val = rng.random((n, 2)) * [px, py], rng.random(n)
                reps = [(i, j) for i in range(-1, int(self.W / px) + 2) for j in range(-1, int(self.H / py) + 2)]
                p, val = np.vstack([one + [i * px, j * py] for i, j in reps]), np.tile(val, len(reps))
            step = 2
            y, x = np.mgrid[0:self.H:step, 0:self.W:step]
            d, i = cKDTree(p).query(np.c_[x.ravel(), y.ravel()], k=2)
            up = lambda v: np.repeat(np.repeat(v.reshape(x.shape), step, 0), step, 1)[:self.H, :self.W].astype(np.float32)
            self.cache[key] = (up(val[i[:, 0]]) * 2 - 1, up(np.clip((d[:, 1] - d[:, 0]) / self.ss / 2, 0, 1)))
        return self.cache[key]

    def texture(self, m):
        """Return (bump, value) fields in -1..1."""
        key = ('t', m.tex, m.scale)
        if key not in self.cache:
            self.cache[key] = self.paint_texture(m)
        return self.cache[key]

    def paint_texture(self, m):
        s, n = m.scale, self.noise
        if m.tex == 'hammer':
            b = n(9 * s, 9 * s, 1, 2)
            return b * 1.3, n(26, 22, 2) * .7 + n(3, 3, 3, 1) * .2
        if m.tex == 'brushed':
            b = n(40 * s, 1.6 * s, 4, 2)
            return b * .25, b * .55 + n(30, 26, 5) * .5
        if m.tex == 'stone':
            v, e = self.cells(26 * s)
            return n(7 * s, 7 * s, 6, 4) * 1.2, v * .3 + n(5, 5, 7, 3) * .5 - (1 - e) * .9
        if m.tex == 'grain':
            b = n(3.2 * s, 34 * s, 8, 3)
            return b * .9, b * .7 + n(20, 30, 9) * .3
        if m.tex == 'fur':
            b = n(1.5 * s, 5.5 * s, 10, 2) * .6 + n(6 * s, 9 * s, 18, 2) * .5
            return b * .8, b * .75
        if m.tex == 'cloth':
            b = n(9 * s, 44 * s, 11, 2)
            return b * 1.6, b * .5 + n(2, 2, 12, 1) * .15
        if m.tex == 'leather':
            v, e = self.cells(5 * s, 3)
            return e * .5 + n(5, 5, 13, 2) * .4, n(22, 22, 14) * .7 - (1 - e) * .25
        if m.tex == 'crystal':
            v, e = self.cells(17 * s, 4)
            return v * .2, v * .75 + (1 - e) * .5
        if m.tex == 'smoke':
            b = n(26 * s, 20 * s, 15, 4)
            return b, b
        return n(30, 30, 16, 2) * .15, n(24, 20, 17) * .35

    def fit(self, p):
        p = np.asarray(p, float)
        if self.soft:
            s, k = self.soft
            a = np.abs(p)
            p = np.where(a > s, np.sign(p) * (s + k * np.tanh((a - s) / k)), p)
        return p

    def region(self, shape, pad):
        """Pixel rows and columns that hold the shape, with a margin. None if it is off the canvas."""
        p = (self.fit(np.vstack(shape.polys)) + np.array([self.w, self.h]) / 2) * self.ss
        (x0, y0), (x1, y1) = np.floor(p.min(0)).astype(int) - pad, np.ceil(p.max(0)).astype(int) + pad + 1
        box = slice(max(0, y0), min(self.H, y1)), slice(max(0, x0), min(self.W, x1))
        return box if box[0].start < box[0].stop and box[1].start < box[1].stop else None

    def raster(self, shape, box=None):
        ys, xs = box or (slice(0, self.H), slice(0, self.W))
        im = Image.new('L', (xs.stop - xs.start, ys.stop - ys.start))
        d = ImageDraw.Draw(im)
        o = np.array([self.w, self.h]) / 2
        for ps, v in ((shape.polys, 255), (shape.holes, 0)):
            for p in ps:
                d.polygon([tuple(q) for q in (self.fit(p) + o) * self.ss - [xs.start, ys.start]], fill=v)
        return np.asarray(im) > 127

    def lines(self, paths, width, box):
        ys, xs = box
        im = Image.new('L', (xs.stop - xs.start, ys.stop - ys.start))
        d = ImageDraw.Draw(im)
        o = np.array([self.w, self.h]) / 2
        for p in paths:
            q = [tuple(v) for v in (self.fit(p) + o) * self.ss - [xs.start, ys.start]]
            d.line(q, fill=255, width=max(1, round(width * self.ss)), joint='curve')
        return ndi.gaussian_filter(np.asarray(im, np.float32) / 255, self.ss * .45)

    def add(self, shape, mat, bevel=6, outline=1.3, shadow=.55, engrave=(), ewidth=1.6, raise_=1.0, fade=None):
        """bevel: width of the rounded edge. engrave: polylines cut into the surface."""
        ss, pad = self.ss, 14 * self.ss
        box = self.region(shape, pad)
        if not box:
            return self
        m = self.raster(shape, box)
        if not m.any():
            return self
        if shadow:
            sh = ndi.gaussian_filter(ndi.shift(m.astype(np.float32), (3.2 * ss, 2.2 * ss), order=0), 3 * ss) * shadow * (1 if fade is None else fade[box])
            self.rgb[box] *= (1 - sh * (self.a[box] > 0))[..., None]
        d = ndi.distance_transform_edt(np.pad(m, 1))[1:-1, 1:-1].astype(np.float32) / ss
        t = np.clip(d / bevel, 0, 1)
        h = np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)) * bevel * .8 * raise_
        bump, val = (v[box] for v in self.texture(mat))
        h = h + bump * mat.amt * 1.1
        g = 0
        if len(engrave):
            g = self.lines(engrave, ewidth, box)
            h = h - g * 1.8
        h = ndi.gaussian_filter(h, ss * .55)
        gy, gx = np.gradient(h, 1 / ss)
        nz = 1 / np.sqrt(gx ** 2 + gy ** 2 + 1)
        diff = np.clip((-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) * nz, 0, 1)
        half = LIGHT + np.array([0, 0, 1])
        half /= np.linalg.norm(half)
        spec = np.clip((-gx * half[0] - gy * half[1] + half[2]) * nz, 0, 1) ** 26 * mat.spec
        y = np.linspace(.07, -.09, m.shape[0], dtype=np.float32)[:, None]
        v = .04 + diff * .72 + val * mat.amt * .24 + y - g * .28
        if mat.emit:
            v = v * (1 - mat.emit) + mat.emit * (.45 + .5 * np.clip(d / max(1, d.max()), 0, 1) + val * .15)
        # Soft steps between ramp colors give the brush-laid look.
        v = np.clip(v, 0, 1) * 3
        i = np.minimum(v.astype(int), 2)
        f = v - i
        f = np.clip((f - .5) * 1.35 + .5, 0, 1)[..., None]
        col = mat.ramp[i] * (1 - f) + mat.ramp[i + 1] * f
        col = col + spec[..., None] * (mat.ramp[3] * .6 + .4)
        if outline:
            k = np.clip(d / outline, 0, 1)[..., None] * .82 + .18
            col = col * k
        al = m.astype(np.float32) * mat.alpha
        if mat.tex == 'smoke':
            al *= np.clip(d / (bevel * 1.6), 0, 1) * np.clip(.62 + val * .75, 0, 1)
        if fade is not None:
            al *= fade[box]
        al3 = al[..., None]
        self.rgb[box] = np.clip(col, 0, 1) * al3 + self.rgb[box] * (1 - al3)
        self.a[box] = al + self.a[box] * (1 - al)
        return self

    def glow(self, shape, color, radius=8, strength=.8, behind=True):
        box = self.region(shape, int(radius * self.ss * 2) + 2)
        if not box:
            return self
        m = ndi.gaussian_filter(self.raster(shape, box).astype(np.float32), radius * self.ss / 2) * strength
        m = np.clip(m, 0, 1)
        c = rgb(color)
        if behind:
            k = m * (1 - self.a[box])
            self.rgb[box] += c * k[..., None]
            self.a[box] += k
        else:
            self.rgb[box] = 1 - (1 - self.rgb[box]) * (1 - c * (m * self.a[box])[..., None])
        return self

    def coords(self):
        y, x = np.mgrid[0:self.H, 0:self.W].astype(np.float32)
        return (x + .5) / self.ss - self.w / 2, (y + .5) / self.ss - self.h / 2

    def finish(self):
        """Straight-alpha float RGBA at texture size."""
        s = self.ss
        ds = lambda a: a.reshape(self.h, s, self.w, s, -1).mean((1, 3))
        a, c = ds(self.a)[..., 0], ds(self.rgb)
        return np.dstack([c / np.maximum(a, 1e-4)[..., None], a]).clip(0, 1)


def over(top, bottom):
    ta, ba = top[..., 3:], bottom[..., 3:]
    a = ta + ba * (1 - ta)
    c = (top[..., :3] * ta + bottom[..., :3] * ba * (1 - ta)) / np.maximum(a, 1e-4)
    return np.dstack([c, a])


def to_image(a):
    return Image.fromarray((a.clip(0, 1) * 255 + .5).astype(np.uint8), 'RGBA')
