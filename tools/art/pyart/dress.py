"""What a dragon around the player's portrait wears. The dragon itself belongs to another addon.

All positions are pixels of its 256 x 256 picture, which the game shows at 128 units: a coiled dragon,
head at the upper right, wing at the left, tail at the lower right. Our picture has the same scale and
starts OFFSET pixels further up and left, so that horns and flames have room.
"""
import math
import numpy as np
from scipy import ndimage as ndi
from .growth import *
from .render import Canvas, over
from .theme import Pen

SIZE, OFFSET = 256, 28
FACE = (134, 90)      # middle of the portrait
CLEAR = 58            # nothing of ours is closer to it
INNER, MID, OUTER = 60, 71, 83  # across the body: edge at the portrait, middle, back. See Dress.body
# How far the edges of the body really are from the middle of the portrait: clock angle, inner, outer.
BODY = np.array([(180, 56, 82), (200, 56, 85), (224, 57, 83), (240, 58, 84), (250, 58.5, 85), (260, 59.5, 86), (270, 59.5, 87), (290, 60, 86),
                 (312, 60, 84), (324, 60, 83), (336, 60, 81), (348, 59, 79), (356, 58, 76.5), (368, 57.5, 76), (392, 57, 75)], float)
WING, ARM = 292, 344  # between these angles wing and arm grow out of the body: no armour there
NECK = 371            # the head starts here
EYE = (189, 33)
HORN = (160, 38)      # the curled horn
CLAWS = ((107, 49), (114.5, 47), (119, 44))
TAIL = ((104, 163), (126, 159), (150, 147), (172, 140), (188, 151), (184, 166), (164, 173), (138, 172))
RIBS = (((56, 41), (40, 51), (25, 66), (14, 84), (8.5, 100), (8.5, 114)), ((56, 42), (38, 60), (24, 80), (18, 100), (19, 116), (23, 132)),
        ((58, 43), (44, 58), (35, 76), (31, 96), (33, 122), (42, 159)))
MEMBRANE = ((57, 41), (40, 51), (25, 66), (14, 84), (8, 100), (8, 115), (12, 111), (17, 113), (23, 132), (26, 126), (29, 127), (34, 140), (42, 159), (34, 122), (33, 98), (36, 76), (46, 58), (56, 49))
LOOP = ((130, 156, 4.5), (141, 151.5, 5.5), (152, 148.5, 6.5), (164, 146.5, 6.5), (175, 146.5, 6.5), (184, 150, 6))  # upper side of the tail: middle and half width
BROW = ((163, 27), (166, 19), (175, 19), (184, 23), (193, 27), (201, 32), (206, 37), (200, 36), (194, 31), (187, 28), (181, 30), (180, 38), (173, 37), (168, 32))  # the skull above the eye


GLOW_PAD = 56  # pixels of the dragon's picture around it that dragon_glow() covers


def dragon_glow(size=256):
    """White light in the shape of the dragon and the portrait: strongest at their edge, soft further out."""
    m, w = Canvas(size, size, 2), SIZE + 2 * GLOW_PAD
    shape = figure() + circle(*FACE, 70) + circle(FACE[0] - 46, FACE[1] + 58, 33)  # with the frame and the level
    solid = m.raster(shape.tf(T(GLOW_PAD - w / 2, GLOW_PAD - w / 2)).tf(T(0, 0, 0, size / w)))
    solid = np.asarray(solid, np.float32)
    k = solid.shape[0] // size
    d = ndi.distance_transform_edt(solid < .5) * w / size / k
    a = np.exp(-(d / 24) ** 1.4)
    if k > 1:
        a = a.reshape(size, k, size, k).mean((1, 3))
    y, x = np.mgrid[0:size, 0:size] + .5
    edge = np.minimum.reduce([x, y, size - x, size - y])
    # Not on name and bars, which are right of the portrait.
    px, py = x * w / size - GLOW_PAD, y * w / size - GLOW_PAD
    free = np.clip(np.maximum(np.maximum(47 - py, py - 140), 172 - px) / 8, 0, 1)
    return ndi.gaussian_filter(a, 2) * free * np.clip((edge - 1) / 14, 0, 1) * .8


def place(a, r=MID):
    """A place on the body. INNER, MID and OUTER are its real edges and middle at this angle."""
    a = a % 360 + (360 if a % 360 < 100 else 0)
    lo, hi = (np.interp(a, BODY[:, 0], BODY[:, i]) for i in (1, 2))
    r = hi + r - OUTER if r > OUTER else lo + (r - INNER) / (OUTER - INNER) * (hi - lo)
    x, y = polar(a, r)
    return FACE[0] + x, FACE[1] + y


def figure():
    """The outline of the dragon as simple shapes."""
    return taper([place(a) for a in range(180, 380, 10)], [20, 26, 27, 27, 23, 18]) + poly(*MEMBRANE) + taper(TAIL, [6, 14, 16, 8]) + poly((160, 14), (190, 24), (210, 40), (185, 47), (156, 44))


MARGIN = 3  # pixels around every picture that keep their color, so that no dark edge shows when it is scaled


def pack(a):
    """Colors and shadows in steps too small to see: the files get a fifth smaller."""
    a = a.copy()
    a[..., 3][a[..., 3] < .12] = 0
    a[..., :3] = np.round(a[..., :3] * 36) / 36
    a[..., 3] = np.round(a[..., 3] * 17) / 17
    shade = a[..., :3].max(-1) < .035
    a[..., :3][shade] = 0
    a[..., 3] = np.where(shade & (a[..., 3] < .9), np.round(a[..., 3] * 6) / 6, a[..., 3])
    d, i = ndi.distance_transform_edt(a[..., 3] == 0, return_indices=True)
    a[..., :3] = np.where((d < MARGIN)[..., None], a[..., :3][i[0], i[1]], 0)
    return a


class Dress:
    def __init__(self, th):
        self.th = th
        self.cv = Canvas(SIZE, SIZE, 3, th.id + 'dress')
        k = OFFSET - SIZE / 2
        self.p = Pen(self.cv, T(k, k))
        self.g = np.random.default_rng(sum(map(ord, th.id)))

    def at(self, x, y, rot=0, s=1.0, flip=False):
        return self.p.to(T(x, y, rot, s, -1 if flip else 1))

    def body(self, a, r=MID):
        return place(a, r)

    def seats(self, angs):
        """As many places as angs, spread evenly over the free body beside the wing and the free neck."""
        low = sum(1 for a in angs if a < (WING + ARM) / 2)
        return [*np.linspace(250, WING - 10, low), *np.linspace(ARM + 6, NECK - 5, len(angs) - low)]

    def patch(self, a, *q):
        """Points on the body as (degrees towards the head, 0 inner to 1 outer edge)."""
        return [self.body(a + da, INNER + f * (OUTER - INNER)) for da, f in q]

    def ring(self, a, r=MID, s=1.0, rot=0, flip=False):
        """On the body at a clock angle; -y points away from the portrait."""
        return self.at(*self.body(a, r), a + rot, s, flip)

    def head(self, x=0, y=0, rot=0, s=1.0, flip=False):
        """On top of the skull: x towards the snout, -y up."""
        return self.at(178, 23, 17).to(T(x, y, rot, s, -1 if flip else 1))

    # --- parts -------------------------------------------------------------
    def spine(self, fn, angs, r=OUTER - 3, s=.5, rot=0, sweep=16):
        """Along the back, leaning towards the tail like the dragon's own spikes. Smaller beside the wing and towards the head."""
        for a in angs:
            a = a + 360 if a < 100 else a
            if a > NECK or WING - 2 < a < 318:
                continue
            k = .6 if a < WING else np.interp(a, (318, 336, NECK), (.8, 1, .74))
            fn(self.ring(a, r, s * k, rot - sweep), self.g)

    def bands(self, mat, angs, w=7, slant=7, trim=None, eng=()):
        """Straps from edge to edge. They bend around the round body, wide slants wind around it."""
        for a in self.seats(angs):
            q = self.patch(a, (-slant, 0), (0, .5), (slant, 1)) if slant > 8 else self.patch(a, (1, .02), (-.8, .3), (-1, .6), (.6, .98))
            self.p(taper(q, [w * .8, w, w * .8]), mat, w * .4)
            if trim:
                self.p(taper(q, [w * .22, w * .3, w * .22]), trim, 1.2, shadow=.4)

    def plates(self, mat, trim, k=1.0, rivet=None):
        """Overlapping scales of armour that follow the body, each with a rim and a ridge."""
        for a in (244, 257, 270, 283, 348, 359, 370):
            w = .92 if a > ARM else 1.06
            scale = [(7, .3), (7.6, .68), (7, 1.06), (-1, 1.08), (-8, .95), (-11.5, .68), (-8, .42), (-1, .28)]
            s = lambda e: [(-1 + (da + 1) * e * w * k, .68 + (f - .68) * e) for da, f in scale]
            self.p(blob(*self.patch(a, *s(1))), trim, 2.6)
            self.p(blob(*self.patch(a, *s(.76))), mat, 4.4, eng=[self.patch(a, (5, .68), (-7, .68))], shadow=.3)
            if rivet:
                self.p(circle(*self.patch(a, (2, .68))[0], 2.5), rivet, 2, shadow=.4)

    def eye(self, color, r=2.8, trail=0):
        q = self.at(*EYE, 12, .8)
        hexed = '#%02x%02x%02x' % tuple(int(v * 255) for v in color.ramp[1])
        q.glow(circle(0, 0, r + 2), hexed, 7, 1)
        if trail:  # it streams back under the brow
            q(taper([(1, 0), (-trail * .25, 0), (-trail * .5, 1)], [3, 2, .6]), color, 1.4, shadow=0, outline=0)
        q(blob((-r * 1.7, -r * .5), (0, -r), (r * 1.7, r * .3), (0, r * .8)), color, 2, shadow=0, outline=.5)

    def membrane(self, mat, k=1.0):
        c = np.array(MEMBRANE, float)
        m = c.mean(0)
        self.p(Shape([(c - m) * k + m]), mat, 3, shadow=0, outline=0)

    def ribs(self, mat, w=3.4, which=(0, 1, 2)):
        for i in which:
            self.p(taper(RIBS[i], [w, w, w * .7, .6]), mat, w * .4, shadow=0, outline=.7)

    def tips(self, fn, s=.5):
        """Parts at the three ends of the wing, pointing down and out."""
        for i, rot in enumerate((192, 186, 172)):
            fn(self.at(*RIBS[i][-1], rot, s), self.g)

    def wingline(self, fn, n=6, s=.5, rot=-62):
        """Parts along the leading edge of the wing."""
        q = spline(RIBS[0], n=20)
        for t in np.linspace(.12, .9, n):
            x, y = q[int(t * (len(q) - 1))]
            fn(self.at(x, y, rot + (t - .5) * -40, s), self.g)

    def claws(self, mat):
        for (x, y), (dx, dy) in zip(CLAWS, ((-4, -8), (-2, -9), (1, -8))):
            self.at(x, y)(taper([(dx, dy), (dx * .3, dy * .4), (0, .8)], [4.6, 3.8, .6]), mat, 2, shadow=0, outline=.8)
        for x, y in ((135, 150), (142.5, 147), (148.5, 145)):
            self.at(x, y)(taper([(-1, -6.5), (0, .5)], [3.8, .6]), mat, 1.6, shadow=0, outline=.8)

    def drips(self, mat, pts, l=11, w=3):
        for x, y in pts:
            k = l * self.g.uniform(.7, 1.3)
            self.at(x, y)(taper([(0, -3), (.5, k * .6), (0, k)], [w, w * .55, w * 1.15]), mat, w * .5, shadow=0, outline=.6)

    def hornrings(self, mat):
        for a in (225, 262, 300):
            x, y = polar(a, 9.5)
            self.at(HORN[0] + 3 + x, HORN[1] - 2 + y, a)(poly((-2, -5.5), (2, -5.5), (2, 5.5), (-2, 5.5)), mat, 1.6)

    def tail(self, mat, w=5, n=4, trim=None):
        """Straps around the upper side of the tail, from edge to edge."""
        c = np.array(LOOP)
        for t_ in np.linspace(.3, .9, min(n, 3)):
            i = t_ * (len(c) - 1)
            x, y, h = (np.interp(i, range(len(c)), c[:, j]) for j in range(3))
            j = min(int(i), len(c) - 2)
            q = self.at(x, y, math.degrees(math.atan2(c[j + 1][1] - c[j][1], c[j + 1][0] - c[j][0])))
            m = [(.8, -h * 1.12), (-1, 0), (.8, h * 1.12)]
            q(taper(m, [w * .7, w * .85, w * .7]), mat, w * .36)
            if trim:
                q(taper(m, [w * .22] * 3), trim, 1, shadow=.3)

    def pendant(self, k=.56):
        """The sign of the spec, a charm that hangs from the tail."""
        for y in (174, 178):
            self.at(160, y)(Shape(circle(0, 0, 2.8, 3.4).polys, circle(0, 0, 1.2, 1.8).polys), self.th.trim, 1.2, shadow=.3)
        self.th.emblem(self.at(160, 180 + 46 * k, 0, k * .78))

    def halo(self, light, trim, r=17):
        """A ring of light over the head."""
        q = self.head(0, -20, -6)
        hexed = '#%02x%02x%02x' % tuple(int(v * 255) for v in light.ramp[1])
        e = lambda a, b: circle(0, 0, a, b)
        ring = Shape(e(r, r * .34).polys, e(r - 4, r * .34 - 2.6).polys)
        q.glow(ring, hexed, 9, .9)
        q(ring, trim, 1.6, outline=.8)

    def helm(self, mat, trim, gem_=None, crest=None):
        """A brow plate that leaves eye and jaw free."""
        if crest:
            crest(self)
        q = lambda e: poly(*[(182 + (x - 182) * e[0], 28 + (y - 28) * e[1]) for x, y in BROW])
        self.p(q((1, 1)), trim, 2.6)
        self.p(blob((167, 27), (168, 22), (175, 21.5), (184, 25), (190, 27), (184, 26.8), (178, 28.5), (176.5, 34), (172, 33)), mat, 2.6, eng=[[(169, 24), (182, 25.5)]], shadow=.3)
        if gem_:
            self.at(173.5, 26, 20)(gem(7, 9), trim, 2)(gem(4.4, 6.4), gem_, 2.2, shadow=0)

    def horns(self, mat, l=34, w=10, bend=1.0, eng=True):
        """A second pair of horns that sweep back."""
        for dx, k in ((-6, .8), (-13, 1)):
            q = [(dx, 0), (dx - l * .35 * k, -l * .3 * k), (dx - l * .62 * k * bend, -l * .78 * k), (dx - l * .3 * k * bend, -l * 1.12 * k)]
            self.head(0, 2, -26)(taper(q, [w * k, w * .85 * k, w * .5 * k, .8]), mat, w * .4,
                        eng=[[(dx - l * f * k - 5, -l * f * k * .85), (dx - l * f * k + 4, -l * f * k * .85 - 4)] for f in (.2, .34, .48)] if eng else ())

    def antlers(self, mat, l=36):
        for dx, k in ((2, .78), (-9, 1)):
            q = [(dx, 0), (dx - l * .22 * k, -l * .4 * k), (dx - l * .5 * k, -l * .7 * k), (dx - l * .42 * k, -l * 1.1 * k)]
            pen = self.head(0, 2, -16)
            pen(taper(q, [6 * k, 5 * k, 4 * k, .8]), mat, 2.4)
            for (x0, y0), (x1, y1) in (((-.22, -.4), (.05, -.78)), ((-.42, -.6), (-.12, -.98)), ((-.5, -.7), (-.85, -.86))):
                pen(taper([(dx + l * x0 * k, l * y0 * k), (dx + l * (x0 + x1) / 2 * k, l * ((y0 + y1) / 2) * k), (dx + l * x1 * k, l * y1 * k)], [4 * k, 3 * k, .6]), mat, 1.8, shadow=.3)

    # --- result ------------------------------------------------------------
    def finish(self):
        a = self.cv.finish()
        # Our parts cast a shadow on the dragon, but not on the game behind it.
        m = Canvas(SIZE, SIZE, 1)
        k = OFFSET - SIZE / 2
        solid = m.raster(figure().tf(T(k, k)))
        solid = ndi.gaussian_filter(solid.astype(np.float32), 1.5)
        shade = ndi.gaussian_filter(ndi.shift(a[..., 3], (2.2, 1.6), order=1), 2.4) * .8 * solid
        a = over(a, np.dstack([np.zeros((SIZE, SIZE, 3)), shade.clip(0, 1)]))
        y, x = np.mgrid[0:SIZE, 0:SIZE] + .5 - OFFSET
        r = np.hypot(x - FACE[0], y - FACE[1])
        e = np.minimum.reduce([x + OFFSET, y + OFFSET, SIZE - OFFSET - x, SIZE - OFFSET - y])
        # Name and bars start right of the portrait: only the space above and below them is ours.
        free = np.clip(np.maximum(np.maximum(47 - y, y - 140), 160 - x), 0, 1)
        claw = (x > 98) & (x < 127) & (y > 28) & (y < 52)  # the claw lies on the portrait's frame
        a[..., 3] *= np.maximum(np.clip(r - CLEAR, 0, 1), claw) * np.clip((e - 1) / 5, 0, 1) * free
        return pack(a)
