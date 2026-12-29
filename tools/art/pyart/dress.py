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
INNER, MID, OUTER = 60, 71, 83  # the body lies around the portrait like a ring
EYE = (189, 33)
HORN = (160, 38)      # the curled horn
CLAWS = ((107, 48), (115, 47), (122, 44))
TAIL = ((104, 163), (126, 159), (150, 147), (172, 140), (188, 151), (184, 166), (164, 173), (138, 172))
RIBS = (((56, 40), (30, 60), (14, 88), (9, 114)), ((57, 42), (37, 68), (25, 98), (23, 131)), ((59, 45), (45, 74), (33, 108), (42, 160)))
MEMBRANE = ((56, 40), (30, 58), (13, 88), (9, 114), (19, 106), (23, 130), (32, 116), (42, 158), (34, 110), (41, 80), (54, 54))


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

    def ring(self, a, r=MID, s=1.0, rot=0, flip=False):
        """On the body at a clock angle; -y points away from the portrait."""
        x, y = polar(a, r)
        return self.at(FACE[0] + x, FACE[1] + y, a + rot, s, flip)

    def head(self, x=0, y=0, rot=0, s=1.0, flip=False):
        """On top of the skull: x towards the snout, -y up."""
        return self.at(178, 23, 17).to(T(x, y, rot, s, -1 if flip else 1))

    # --- parts -------------------------------------------------------------
    def spine(self, fn, angs, r=OUTER - 3, s=.5, rot=0):
        """Smaller where the wing lies next to the body, so that the wing stays in sight."""
        for a in angs:
            fn(self.ring(a, r, s * (.66 if 200 < a < 302 else 1), rot), self.g)

    def bands(self, mat, angs, w=7, slant=7, trim=None, eng=()):
        for a in angs:
            q = [polar(a - slant, INNER), polar(a - slant * .1, MID), polar(a + slant, OUTER)]
            pen = self.at(*FACE)
            pen(taper(q, [w * .8, w, w * .8]), mat, w * .4)
            if trim:
                pen(taper(q, [w * .22, w * .3, w * .22]), trim, 1.2, shadow=.4)

    def plates(self, mat, trim, angs, k=1.0, rivet=None):
        """Overlapping armour on the back, each with a rim and a ridge."""
        for a in angs:
            q = self.ring(a, MID, .92 * k)
            s = lambda f: blob((-11 * f, 9 * f), (-12 * f, -4 * f), (-7 * f, -13 * f), (0, -19 * f), (7 * f, -13 * f), (12 * f, -4 * f), (11 * f, 9 * f), (0, 12 * f))
            q(s(1), trim, 3)
            q(s(.78), mat, 5, eng=[[(0, -13), (0, 8)]], shadow=.3)
            if rivet:
                q(circle(0, -2, 3), rivet, 2.5, shadow=.4)

    def eye(self, color, r=2.8, trail=0):
        q = self.at(*EYE, 12)
        hexed = '#%02x%02x%02x' % tuple(int(v * 255) for v in color.ramp[1])
        q.glow(circle(0, 0, r + 2), hexed, 7, 1)
        if trail:
            q(taper([(2, 0), (-trail * .4, -3), (-trail, -10)], [4, 3, .6]), color, 1.5, shadow=0, outline=0)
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
        for i, (x, y) in enumerate(CLAWS):
            self.at(x, y)(taper([(-3, -10), (-.5, -4), (0, 1.5)], [5.5, 4.4, .6]), mat, 2, shadow=0, outline=.8)
        for x, y in ((135, 149), (142, 147), (149, 142)):
            self.at(x, y)(taper([(-2, -7), (0, 1)], [4.4, .6]), mat, 1.6, shadow=0, outline=.8)

    def drips(self, mat, pts, l=11, w=3):
        for x, y in pts:
            k = l * self.g.uniform(.7, 1.3)
            self.at(x, y)(taper([(0, -3), (.5, k * .6), (0, k)], [w, w * .55, w * 1.15]), mat, w * .5, shadow=0, outline=.6)

    def hornrings(self, mat):
        for a in (225, 262, 300):
            x, y = polar(a, 9.5)
            self.at(HORN[0] + 3 + x, HORN[1] - 2 + y, a)(poly((-2, -5.5), (2, -5.5), (2, 5.5), (-2, 5.5)), mat, 1.6)

    def tail(self, mat, w=5, n=5, trim=None):
        """Bands around the loop of the tail."""
        for x, y, r in ((143, 152, 62), (155, 146, 68), (167, 143, 82), (179, 146, 116))[:n]:
            q = self.at(x, y, r)
            q(taper([(-9, 1), (0, -1), (9, 1)], [w * .7, w, w * .7]), mat, w * .4)
            if trim:
                q(taper([(-8, 1), (0, -1), (8, 1)], [w * .25] * 3), trim, 1, shadow=.3)

    def pendant(self, k=.56, x=162, y=184):
        """The sign of the spec, held in the loop of the tail."""
        self.th.emblem(self.at(x, y, 0, k))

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
        q = self.head(4, 3)
        q(poly((-21, 9), (-20, -5), (-9, -12), (6, -9), (21, 0), (27, 8), (15, 5), (7, 1), (-4, 3), (-8, 11)), trim, 3)
        q(poly((-18, 5), (-17, -3), (-8, -9), (5, -6), (18, 1), (6, -1), (-6, 0), (-10, 6)), mat, 3.4, eng=[[(-16, -2), (4, -3)]], shadow=.3)
        if gem_:
            q(gem(8, 10).tf(T(-9, -4, 20)), trim, 2)(gem(5, 7).tf(T(-9, -4, 20)), gem_, 2.5, shadow=0)

    def horns(self, mat, l=34, w=10, bend=1.0, eng=True):
        """A second pair of horns that sweep back."""
        for dx, k in ((-6, .8), (-13, 1)):
            q = [(dx, 0), (dx - l * .35 * k, -l * .3 * k), (dx - l * .62 * k * bend, -l * .78 * k), (dx - l * .3 * k * bend, -l * 1.12 * k)]
            self.head()(taper(q, [w * k, w * .85 * k, w * .5 * k, .8]), mat, w * .4,
                        eng=[[(dx - l * f * k - 5, -l * f * k * .85), (dx - l * f * k + 4, -l * f * k * .85 - 4)] for f in (.2, .34, .48)] if eng else ())

    def antlers(self, mat, l=36):
        for dx, k in ((2, .78), (-9, 1)):
            q = [(dx, 0), (dx - l * .22 * k, -l * .4 * k), (dx - l * .5 * k, -l * .7 * k), (dx - l * .42 * k, -l * 1.1 * k)]
            pen = self.head()
            pen(taper(q, [6 * k, 5 * k, 4 * k, .8]), mat, 2.4)
            for (x0, y0), (x1, y1) in (((-.22, -.4), (.05, -.78)), ((-.42, -.6), (-.12, -.98)), ((-.5, -.7), (-.85, -.86))):
                pen(taper([(dx + l * x0 * k, l * y0 * k), (dx + l * (x0 + x1) / 2 * k, l * ((y0 + y1) / 2) * k), (dx + l * x1 * k, l * y1 * k)], [4 * k, 3 * k, .6]), mat, 1.8, shadow=.3)

    # --- result ------------------------------------------------------------
    def finish(self):
        a = self.cv.finish()
        # Our parts cast a shadow on the dragon, but not on the game behind it.
        m = Canvas(SIZE, SIZE, 1)
        k = OFFSET - SIZE / 2
        q = [polar(b, MID) for b in range(180, 380, 12)]
        body = taper([(x + FACE[0], y + FACE[1]) for x, y in q], [20, 22, 22, 18])
        solid = m.raster((body + poly(*MEMBRANE) + taper(TAIL, [6, 14, 16, 8]) + poly((160, 14), (190, 24), (210, 40), (185, 47), (156, 44))).tf(T(k, k)))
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
