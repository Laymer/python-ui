"""The 2.0 frames of creatures and characters of the game: for each type a ring around the portrait with a figure on top, and
a side piece. monsters.py writes them into the addon. Every ring: 512 pixels, opening R, figure in a box of 100 around (0, -134)."""
import math
import sys
from pathlib import Path
import numpy as np
sys.path.append(str(Path(__file__).parent / 'sources/2.0/distinct'))
sys.path.append(str(Path(__file__).parent / 'sources/2.0/clean'))
from kit import *
from scipy import ndimage as ndi
from pyart.render import Canvas, to_image
from pyart.theme import Pen
from pyart.wrap import flanks

R = 88
E = {}


def enemy(key):
    def d(f):
        E[key] = f()
        return f
    return d


def arc(a0, a1, r0, r1=None, n=9):
    """Points along the ring, from radius r0 to r1."""
    r1 = r0 if r1 is None else r1
    return [polar(a0 + (a1 - a0) * i / (n - 1), r0 + (r1 - r0) * i / (n - 1)) for i in range(n)]


def every(p, angles, r, f):
    for i, a in enumerate(angles):
        f(p.to(T(*polar(a, R + r), a)), i)


def lock(p, l, w, b, m):
    """A lock of fur with three tips."""
    L = lambda x0, x1, x2, k: spline([(x0, 6), (x1 + b * .4, -l * k * .5), (x2 + b, -l * k)], n=8)
    q = np.vstack([L(-w * .5, -w * .5, -w * .34, .72), L(-w * .12, -w * .18, -w * .34, .72)[::-1][:5], L(-w * .2, -w * .16, 0, 1)[5:], L(w * .2, w * .22, 0, 1)[::-1][:9], L(w * .16, w * .2, w * .36, .66)[5:], L(w * .5, w * .5, w * .36, .66)[::-1]])
    p(Shape([q]), m, w * .24, eng=[spline([(-w * .22, 4), (-w * .24 + b * .3, -l * .3), (-w * .3 + b * .8, -l * .6)]), spline([(0, 3), (b * .4, -l * .45), (b * .9, -l * .85)]), spline([(w * .22, 4), (w * .26 + b * .3, -l * .28), (w * .32 + b * .8, -l * .54)])], ewidth=1, outline=.6)


def horn(p, pts, w, m, rings=7, b=None):
    """A long horn along a curve, with ridges near its root."""
    c = spline(pts, n=16)
    n = len(c)
    t = np.linspace(0, 1, n)
    W = w * (1 - t ** 1.7) + .8
    N = np.gradient(c, axis=0)
    N = np.c_[-N[:, 1], N[:, 0]] / np.maximum(np.hypot(*N.T), 1e-6)[:, None]
    lines = [np.array([c[i] - N[i] * W[i] * .5, c[min(i + 1, n - 1)], c[i] + N[i] * W[i] * .5]) for i in np.linspace(2, n * .62, rings).astype(int)]
    p(taper([tuple(v) for v in c], list(W), smooth=False), m, b or w * .42, eng=lines, ewidth=1.5)


def drape(p, l, w, m, b=0):
    """Torn cloth, hanging to -y."""
    p(poly((-w * .5, 4), (-w * .54 + b * .4, -l * .5), (-w * .44 + b, -l * .86), (-w * .2 + b, -l * .76), (b, -l), (w * .22 + b, -l * .8), (w * .42 + b, -l * .92), (w * .5 + b * .4, -l * .5), (w * .5, 4)), m, 5,
      eng=[spline([(-w * .2, 0), (-w * .22 + b * .4, -l * .4), (-w * .12 + b, -l * .7)]), spline([(w * .2, 0), (w * .2 + b * .4, -l * .4), (w * .2 + b, -l * .7)])], ewidth=1.5)


def heart(p, rim, light, col, w=34, h=42):
    """The stone at the foot of the ring."""
    jew(p.to(T(0, R + 26)), 0, 0, w, h, rim, light, col)


def rivet(p, r, m):
    p(circle(0, 0, r), m, r * .6)


@enemy('HUMANOID')
def _():
    IRO = Mat('#07080b #262b34 #5a6472 #c8d4e4', 'hammer', .6, .9)
    STE = Mat('#0c1016 #4a5666 #a2b2c4 #ffffff', 'brushed', .5, 1)
    RED = Mat('#1c0306 #6c0e16 #b8242a #ff8c74', 'cloth', .8, .3)
    LEA = Mat('#0c0503 #3c2012 #744426 #c08c58', 'leather', .8, .4)
    BRS = Mat('#1a0e02 #74500f #cc9c38 #fff0b0', 'hammer', .5, 1)
    RUB = emit('#7c0408', '#f02820', '#ffc0a8')

    def helm(p):
        both(p, lambda q: horn(q, [(22, -8), (44, -14), (56, -34), (46, -56)], 17, STE, 5))
        p(blob((0, -44), (-24, -36), (-33, -10), (-30, 20), (-17, 38), (0, 46), (17, 38), (30, 20), (33, -10), (24, -36)), IRO, 13)
        both(p, lambda q: (q(poly((3, 0), (28, -7), (25, 7), (5, 12)), DK, 3, shadow=0), q(poly((8, 3), (23, -2), (21, 4), (9, 8)), RUB, 1.6, shadow=0, outline=0), [ln(q, [(8 + i * 6, 20 + i * -1), (7 + i * 5, 32 - i * 2)], 2.4, DK, 1, shadow=0, outline=0) for i in range(3)]))
        p(poly((-4, -52), (4, -52), (6, 8), (3, 40), (-3, 40), (-6, 8)), BRS, 4)
        p(taper([(-32, -8), (0, -17), (32, -8)], [7, 8, 7]), BRS, 3)

    def ring(c):
        both(c, lambda q: every(q, (142, 160), 14, lambda z, i: drape(z, (60, 50)[i], 30, RED, (5, -4)[i])))
        both(c, lambda q: swd(q.to(T(*polar(137, R + 44), 27)), 132, 19, STE, BRS, LEA, gw=1.3))
        c(band(R, R + 28), IRO, 11)(band(R + 20, R + 26), STE, 2.6, shadow=.4)
        every(c, range(36, 340, 48), 14, lambda z, i: (z(poly((-13, -17), (13, -17), (15, 0), (13, 15), (-13, 15), (-15, 0)), LEA, 5, eng=[[(-9, -12), (-9, 11)], [(9, -12), (9, 11)]]), rivet(z, 5, BRS)))
        c(band(R, R + 7), BRS, 3.4, shadow=.5)
        heart(c, BRS, RUB, '#ff2020')

    def side(p):
        links(p, [(0, -88), (0, -50)], 13, STE)
        p.to(T(0, -40, 180))(poly((-34, 0), (-36, -60), (-30, -104), (-14, -88), (0, -118), (14, -88), (30, -104), (36, -60), (34, 0)), RED, 6, eng=[[(-18, -6), (-20, -80)], [(18, -6), (20, -80)]])
        p(pil(80, 11, 0, -40), BRS, 4)
        helm(p.to(T(0, 8, 0, .56)))
    return ring, helm, side


@enemy('BEAST')
def _():
    F1 = Mat('#080403 #2c1a10 #5c4028 #b48a5c', 'fur', 1.2, .2)
    F2 = Mat('#120a05 #4a301c #8a6440 #e0b884', 'fur', 1.1, .25)
    F3 = Mat('#040303 #18120f #3a2c24 #806a58', 'fur', 1.2, .15)
    BON = Mat('#2a2014 #8c7c5c #d8c8a0 #fffbe8', 'grain', .5, .7)
    HID = Mat('#0c0503 #3c2012 #744426 #c08c58', 'leather', .8, .4)
    AMB = emit('#b85c08', '#ffac28', '#fff0b0')
    PNK = Mat('#180c0a #4c2c28 #8c5c50 #d0a090', 'cloth', .4, .2)

    def head(p):
        """A wolf, snarling."""
        for x, y, a, l, w, m in ((30, 8, 112, 34, 22, F3), (27, 20, 136, 32, 20, F1), (18, 30, 158, 28, 18, F3), (31, -8, 88, 26, 20, F1)):
            both(p, lambda q: lock(q.to(T(x, y, a)), l, w, 3, m))
        both(p, lambda q: (q(blob((8, -26), (17, -48), (29, -62), (37, -42), (36, -16), (22, -12)), F3, 7), q(blob((17, -28), (23, -42), (29, -50), (32, -36), (28, -20)), PNK, 3, shadow=0, outline=.5)))
        p(blob((0, -36), (-20, -32), (-36, -10), (-34, 10), (-19, 24), (0, 30), (19, 24), (34, 10), (36, -10), (20, -32)), F1, 14)
        p(poly((0, -36), (-9, -30), (-15, -14), (-8, 6), (0, 12), (8, 6), (15, -14), (9, -30)), F3, 5, shadow=.15, outline=0)
        both(p, lambda q: (q(taper([(6, -8), (18, -17), (33, -18)], [5, 9, 2]), F3, 4, shadow=.4), q(blob((9, -4), (17, -12), (29, -13), (26, -3), (15, 1)), DK, 3, shadow=0), q(blob((13, -4), (19, -10), (26, -10), (23, -4), (17, -1)), AMB, 1.6, shadow=0, outline=0)))
        p(poly((-15, 24), (15, 24), (12, 44), (0, 50), (-12, 44)), F3, 5)
        p(poly((-14, 20), (14, 20), (10, 38), (0, 43), (-10, 38)), DK, 3, shadow=0)
        p(blob((-10, -2), (10, -2), (18, 14), (17, 26), (7, 24), (0, 21), (-7, 24), (-17, 26), (-18, 14)), F2, 9, eng=[spline([(-14, 16), (-8, 13), (-6, 6)]), spline([(14, 16), (8, 13), (6, 6)])])
        both(p, lambda q: (q(taper([(12, 23), (12, 31), (9, 41)], [7, 5, .8]), BON, 2.4, shadow=.4), q(taper([(8, 42), (8, 36), (7, 30)], [5, 4, .8]), BON, 2, shadow=.4)))
        p(blob((-9, 0), (0, -4), (9, 0), (5, 9), (0, 12), (-5, 9)), DK, 5, shadow=.3)

    def ring(c):
        every(c, range(20, 344, 9), 16, lambda z, i: lock(z.to(T(0, 0, (9, -7, 3)[i % 3])), (41, 31, 36)[i % 3], 25, (6, -5)[i % 2], (F3, F1, F3)[i % 3]))
        every(c, range(25, 340, 9), 10, lambda z, i: lock(z.to(T(0, 0, (-8, 7)[i % 2])), (29, 24)[i % 2], 21, (4, -4)[i % 2], (F1, F2, F1)[i % 3]))
        both(c, lambda q: horn(q, arc(166, 100, R + 32, R + 64), 26, BON, 5))
        c(band(R, R + 21), HID, 9)
        every(c, range(32, 340, 16), 13, lambda z, i: ln(z, [(-5, -5), (5, 5)], 3.4, BON, 1.4))
        c(band(R, R + 6), BON, 3, shadow=.5)
        both(c, lambda q: q.to(T(*polar(164, R + 28), 164))(pil(34, 17, 0, 0, 5), HID, 5, eng=[[(-9, -6), (-9, 6)], [(0, -6), (0, 6)], [(9, -6), (9, 6)]]))
        heart(c, BON, AMB, '#ff9c18')

    def side(p):
        cv(p, [(0, -92), (3, -60), (0, -34)], [6, 6, 6], HID, 2.6)
        for x, a, l in ((-22, 16, 74), (22, -16, 74), (0, 0, 92)):
            p.to(T(x * .5, -26, 180 + a)).to(T(0, 0))(taper([(0, 6), (5, -l * .4), (2, -l * .75), (-9, -l)], [22, 19, 11, 1]), BON, 8)
        p(pil(48, 18, 0, -30, 7), HID, 5)
        jew(p, 0, -30, 14, 18, BON, AMB, '#ff9c18')
    return ring, head, side


@enemy('UNDEAD')
def _():
    BON = Mat('#1c1c16 #6c6c58 #bcbca0 #f8fae8', 'grain', .8, .5)
    STO = Mat('#05080a #1c262c #41545c #90acb4', 'stone', 1, .4)
    ROT = Mat('#030607 #0e1a1e #24383e #5c8086', 'cloth', 1, .25)
    CHN = Mat('#06080a #2c343a #66747c #ccdce4', 'hammer', .6, .8)
    SPI = emit('#0c7c84', '#40ecdc', '#e8fffc')

    def head(p):
        both(p, lambda q: horn(q, [(24, -26), (44, -36), (50, -54)], 11, STO, 3))
        p(blob((0, -46), (-29, -38), (-39, -10), (-30, 12), (-17, 18), (0, 20), (17, 18), (30, 12), (39, -10), (29, -38)), BON, 15, eng=[spline([(9, -42), (4, -31), (12, -24), (7, -15)])], ewidth=1.8)
        p(poly((-19, 12), (19, 12), (15, 40), (8, 45), (-8, 45), (-15, 40)), BON, 6)
        both(p, lambda q: (q(blob((6, -5), (13, -14), (27, -12), (28, 2), (18, 9), (8, 5)), DK, 5, shadow=0), q(circle(18, -2, 5.4), SPI, 3, shadow=0, outline=0)))
        p(poly((-5, 14), (0, 3), (5, 14)), DK, 2, shadow=0)
        p(taper([(-15, 26), (0, 28), (15, 26)], [2, 3, 2]), DK, 1, shadow=0, outline=0)
        for x in (-10, -5, 0, 5, 10):
            ln(p, [(x, 19), (x, 38)], 1.6, DK, 1, shadow=0, outline=0)

    def ring(c):
        both(c, lambda q: every(q, (118, 136, 154), 14, lambda z, i: drape(z, (44, 58, 48)[i], 30, ROT, (4, -5, 3)[i])))
        both(c, lambda q: [horn(q, arc(a, a + d, R + 26, R + e), 15, BON, 0) for a, d, e in ((92, -44, 58), (76, -38, 50), (60, -32, 43))])
        c(band(R, R + 28), STO, 11, eng=[[polar(a, R + 9), polar(a + 3, R + 17), polar(a - 1, R + 27)] for a in (34, 70, 128, 152, 205, 236, 285, 322)], ewidth=2)
        every(c, range(48, 330, 29), 17, lambda z, i: (ln(z, [(0, -6), (0, 6)], 3, SPI, 1, shadow=.2), ln(z, [(-4, -1), (4, 1)], 2.6, SPI, 1, shadow=0)) if i % 2 else None)
        c(band(R, R + 7), BON, 3.4, shadow=.5)
        both(c, lambda q: links(q, [polar(128, R + 34), polar(152, R + 50), polar(176, R + 40)], 12, CHN))
        heart(c, BON, SPI, '#30d8cc')

    def side(p):
        links(p, [(0, -92), (0, -52)], 13, CHN)
        p(hole(circle(0, -44, 13), circle(0, -44, 7)), CHN, 4)
        p(poly((-29, -26), (0, -40), (29, -26), (33, 44), (0, 60), (-33, 44)), CHN, 6)
        p(poly((-21, -18), (0, -28), (21, -18), (24, 38), (0, 49), (-24, 38)), DK, 4, shadow=0)
        flm(p.to(T(0, 34)), 52, 27, 4, (emit('#084c54', '#188c90'), SPI, emit('#a8fff4', '#ffffff')))
        for x in (-10, 10):
            ln(p, [(x, -28), (x * 1.2, 50)], 4.4, CHN, 2)
        drp(p, 0, 78, .7, SPI, '#30d8cc')
    return ring, head, side


@enemy('DEMON')
def _():
    BAS = Mat('#040304 #181216 #3a2c34 #7c6470', 'stone', 1, .4)
    HRN = Mat('#080304 #30161a #6c3a34 #d09c80', 'grain', .9, .6)
    SKN = Mat('#140304 #541014 #a02c24 #ff906c', 'leather', .8, .6)
    IRN = Mat('#08070a #2c2830 #645c6c #d4c8dc', 'hammer', .6, .9)
    FEL = emit('#2c7c04', '#84e818', '#f0ffb0')
    FL3 = (emit('#1c5404', '#3c9c0c'), emit('#5cc414', '#a4f02c'), emit('#e0ff90', '#ffffe0'))

    def head(p):
        both(p, lambda q: horn(q, [(20, -22), (44, -26), (58, -44), (50, -66)], 20, HRN, 6))
        p(blob((0, -36), (-22, -34), (-34, -14), (-27, 10), (-20, 30), (0, 48), (20, 30), (27, 10), (34, -14), (22, -34)), SKN, 13, eng=[spline([(-9, -32), (-5, -16)]), spline([(9, -32), (5, -16)])])
        both(p, lambda q: (q(poly((2, -6), (30, -22), (28, -8), (10, 4)), BAS, 4), q(poly((7, 1), (26, -9), (23, 3), (11, 8)), FEL, 2, shadow=0, outline=.6), q(taper([(8, 38), (12, 28), (9, 18)], [6, 5, .8]), WHB, 2, shadow=.4)))
        p(poly((-5, 14), (0, 6), (5, 14), (0, 18)), DK, 2, shadow=0)
        p(taper([(-17, 26), (0, 31), (17, 26)], [2, 4, 2]), DK, 1, shadow=0, outline=0)
    WHB = Mat('#3c3424 #a89c78 #ece0bc #ffffff', 'smooth', .2, .8)

    def ring(c):
        both(c, lambda q: every(q, (172, 160, 148, 136, 124), 16, lambda z, i: flm(z, (40, 46, 42, 34, 26)[i], 24, (0, 4, -5, 4, -3)[i], FL3)))
        both(c, lambda q: horn(q, arc(118, 40, R + 30, R + 62), 32, HRN, 9))
        c(band(R, R + 29), BAS, 12)
        for a in (30, 62, 95, 127, 150, 210, 233, 265, 298, 330):
            ln(c, [polar(a - 6, R + 24), polar(a - 1, R + 17), polar(a - 3, R + 13), polar(a + 5, R + 9)], [1.6, 4.6, 4, 1.4], FEL, 1.2, shadow=.2)
        c(band(R, R + 7), IRN, 3.4, shadow=.5)
        both(c, lambda q: q.to(T(*polar(117, R + 28), 117))(pil(42, 21, 0, 0, 5), IRN, 6, eng=[[(-12, -8), (-12, 8)], [(12, -8), (12, 8)]]))
        heart(c, IRN, FEL, '#7cf020')

    def side(p):
        links(p, [(0, -92), (0, -44)], 13, IRN)
        both(p, lambda q: horn(q, [(12, -30), (36, -26), (46, -2), (32, 22)], 17, HRN, 4))
        p(blob((-26, -34), (26, -34), (31, -6), (20, 26), (0, 38), (-20, 26), (-31, -6)), IRN, 9)
        p(gem(30, 44).tf(T(0, -2)), BAS, 4)
        jew(p, 0, -2, 22, 34, BAS, FEL, '#7cf020')
        for x, l, b in ((-13, 28, -4), (13, 28, 4), (0, 44, 0)):
            flm(p.to(T(x, 32, 180)), l, 19, b, FL3)
    return ring, head, side


@enemy('DRAGONKIN')
def _():
    SCA = Mat('#180304 #6c1410 #b83c20 #ffb070', 'leather', .6, .9)
    SCB = Mat('#0e0203 #44100c #842618 #e88050', 'leather', .7, .7)
    MEM = Mat('#120304 #4c1210 #8c2c1c #e08450', 'leather', .5, .4)
    HRN = Mat('#140c06 #58402a #a8875c #fff0cc', 'grain', .8, .7)
    GLD = Mat('#1c0e02 #7c5010 #d8a038 #fff4b4', 'hammer', .5, 1)
    EMB = emit('#a83004', '#ff9018', '#fff0a0')

    def eye(p):
        for x, y, a, l in ((0, -26, 0, 34), (17, -22, 24, 30), (-17, -22, -24, 30), (33, -12, 48, 25), (-33, -12, -48, 25)):
            horn(p.to(T(x, y, a)), [(0, 6), (2 if a >= 0 else -2, -l * .5), (0, -l)], 14, HRN, 3)
        p(Shape([np.vstack([spline([(-54, 6), (-26, -24), (0, -32), (26, -24), (54, 6)]), spline([(54, 6), (28, 32), (0, 40), (-28, 32), (-54, 6)])])]), SCA, 11, eng=[spline([(-44, 2), (-22, -17), (0, -23), (22, -17), (44, 2)]), spline([(-40, 14), (-20, 28), (0, 33), (20, 28), (40, 14)])], ewidth=2)
        p(Shape([np.vstack([spline([(-37, 5), (-18, -12), (0, -16), (18, -12), (37, 5)]), spline([(37, 5), (18, 22), (0, 26), (-18, 22), (-37, 5)])])]), EMB, 9, shadow=.4)
        p(lens(40, 11, 25), DK, 3, shadow=0)
        p(circle(-10, -4, 3.6), WH, 1, shadow=0, outline=0)

    def wing(q):
        """A folded wing along the side of the ring."""
        J = polar(96, R + 22)
        tips = [polar(44, R + 66), polar(66, R + 78), polar(88, R + 80), polar(110, R + 72)]
        mids = [polar(55, R + 56), polar(77, R + 63), polar(99, R + 61)]
        sag = lambda i: spline([tips[i], mids[i], tips[i + 1]], n=10)
        q(Shape([np.vstack([spline([polar(60, R + 12), polar(48, R + 40), tips[0]], n=10), sag(0), sag(1), sag(2), spline([tips[3], polar(118, R + 44), polar(124, R + 14)], n=10)])]), MEM, 6)
        for t in tips:
            horn(q, [J, ((J[0] + t[0]) / 2 + 3, (J[1] + t[1]) / 2 - 4), t], 11, HRN, 0)

    def ring(c):
        both(c, wing)
        every(c, range(21, 345, 18), 14, lambda z, i: z(blob((-19, 8), (-20, -8), (-10, -20), (0, -26), (10, -20), (20, -8), (19, 8)), (SCA, SCB)[i % 2], 7, eng=[[(0, 4), (0, -18)]]))
        every(c, range(30, 340, 18), 6, lambda z, i: z(blob((-17, 6), (-17, -6), (0, -19), (17, -6), (17, 6)), (SCB, SCA)[i % 2], 6))
        c(band(R, R + 7), GLD, 3.4, shadow=.5)
        both(c, lambda q: every(q, (166, 150), 26, lambda z, i: horn(z, [(0, 6), (5, -(26, 20)[i] * .6), (-4, -(38, 30)[i])], 15, HRN, 2)))
        heart(c, GLD, EMB, '#ff8018')

    def side(p):
        links(p, [(0, -92), (0, -56)], 13, GLD)
        for y, k in ((36, .62), (14, .8), (-10, 1), (-34, 1.1)):
            p.to(T(0, y, 180, k))(blob((-27, 6), (-28, -14), (-13, -32), (0, -42), (13, -32), (28, -14), (27, 6)), (SCA, SCB)[int(y) % 4 == 2], 8, eng=[[(0, 0), (0, -30)]])
        p(pil(58, 13, 0, -42), GLD, 5)
        jew(p, 0, -12, 22, 28, GLD, EMB, '#ff8018')
    return ring, eye, side


@enemy('ELEMENTAL')
def _():
    ROC = Mat('#05060a #1c2230 #44506a #98a8cc', 'stone', 1.1, .45)
    RO2 = Mat('#04050a #141828 #303a58 #7484b0', 'stone', 1.2, .35)
    CRY = Mat('#082048 #1c64b0 #64b8f4 #f4ffff', 'smooth', .3, 1)
    STM = (emit('#2068d8', '#58b4ff'), emit('#c8f0ff', '#ffffff'))
    CORE = emit('#1850c0', '#48b0ff', '#f0ffff')

    def rock(p, w, h, seed, m):
        g = np.random.default_rng(seed)
        q = [(math.sin(t) * w * g.uniform(.84, 1.08), -math.cos(t) * h * g.uniform(.84, 1.08)) for t in np.linspace(0, 2 * math.pi, 9)[:-1]]
        p(poly(*q), m, min(w, h) * .55, eng=[[(-w * .5, -h * .1), (0, -h * .3), (w * .3, h * .2)]], ewidth=1.8)

    def shard(p, l, w):
        p(poly((-w * .5, 4), (-w * .5, -l * .62), (-w * .08, -l), (w * .5, -l * .56), (w * .5, 4)), CRY, w * .4, eng=[[(-w * .08, -l * .96), (w * .06, -l * .5), (0, 0)]], ewidth=1.5)

    def crown(p):
        for x, y, a, l, w in ((-34, 26, -40, 48, 18), (34, 26, 40, 48, 18), (-20, 20, -20, 66, 21), (20, 20, 20, 66, 21), (0, 18, 0, 82, 26)):
            shard(p.to(T(x, y, a)), l, w)
        both(p, lambda q: rock(q.to(T(33, 30)), 19, 14, 5, ROC))
        orb(p, 0, 24, 23, ROC, CORE, '#4098ff', .7, .4)

    def ring(c):
        both(c, lambda q: every(q, (62, 90, 118), 20, lambda z, i: [shard(z.to(T(x, 0, a)), l * (.9, 1.1, .9)[i], 15) for x, a, l in ((-9, -20, 32), (9, 20, 32), (0, 0, 46))]))
        for i, a in enumerate(range(14, 360, 23)):
            rock(c.to(T(*polar(a, R + 17), a)), 23, (18, 15, 20)[i % 3], i + 3, (ROC, RO2)[i % 2])
        for a in (28, 100, 146, 190, 236, 308):
            bolt_(c, [polar(a, R + 27), polar(a + 6, R + 15), polar(a + 11, R + 21), polar(a + 18, R + 9), polar(a + 24, R + 17)], 6, STM, '#4098ff')
        c(band(R, R + 7), CRY, 3.4, shadow=.5)
        heart(c, ROC, CORE, '#4098ff')

    def side(p):
        for a, l, w in ((-24, 62, 19), (24, 62, 19), (0, 84, 25)):
            shard(p.to(T(0, -22, 180 + a)), l, w)
        for a, l, w in ((-28, 36, 15), (28, 36, 15), (0, 54, 19)):
            shard(p.to(T(0, -22, a)), l, w)
        rock(p.to(T(0, -20)), 31, 19, 9, ROC)
        orb(p, 0, -20, 13, ROC, CORE, '#4098ff', .7, .4)
    return ring, crown, side


@enemy('GIANT')
def _():
    STO = Mat('#0a0a08 #3a3a32 #7a7868 #d0ccb4', 'stone', 1.1, .35)
    ST2 = Mat('#070807 #2a2c26 #5c5e50 #a8ac94', 'stone', 1.2, .3)
    MOS = Mat('#071004 #244410 #54842c #b4dc6c', 'fur', .8, .25)
    BRZ_ = Mat('#120a04 #5c3c18 #a87c38 #f4d490', 'hammer', .6, .9)
    RUN = emit('#6c8c10', '#c8ec48', '#fcffd0')

    def block(p, w, h, m, seed):
        g = np.random.default_rng(seed)
        j = lambda: g.uniform(-2.4, 2.4)
        p(poly((-w * .5 + 4, h * .5 + j()), (-w * .5 + j(), h * .5 - 5), (-w * .5 + j(), -h * .5 + 6), (-w * .5 + 6, -h * .5 + j()), (w * .5 - 6, -h * .5 + j()), (w * .5 + j(), -h * .5 + 6), (w * .5 + j(), h * .5 - 5), (w * .5 - 4, h * .5 + j())), m, 7,
          eng=[[(-w * .3, -h * .2), (-w * .05, -h * .02), (-w * .12, h * .3)]] if seed % 2 else (), ewidth=1.8)

    def face(p):
        p(blob((0, -46), (-31, -40), (-44, -14), (-40, 14), (-28, 38), (0, 46), (28, 38), (40, 14), (44, -14), (31, -40)), STO, 15, eng=[spline([(18, -38), (24, -26), (17, -20)]), spline([(-34, 18), (-26, 24), (-28, 32)])], ewidth=2)
        p(poly((-38, -14), (-20, -22), (0, -15), (20, -22), (38, -14), (34, -2), (10, -4), (0, 1), (-10, -4), (-34, -2)), ST2, 7)
        both(p, lambda q: (q(poly((8, 0), (30, -2), (27, 8), (11, 9)), DK, 3, shadow=0), q(poly((13, 2.5), (26, 1), (24, 5.6), (14, 6.6)), RUN, 1.4, shadow=0, outline=0)))
        p(poly((-8, 1), (8, 1), (12, 21), (-12, 21)), STO, 6)
        p(poly((-20, 29), (20, 29), (16, 36), (-16, 36)), DK, 2, shadow=0)
        both(p, lambda q: [q(circle(x, y, r, r * .7), MOS, 4) for x, y, r in ((34, -30, 12), (22, -41, 13), (8, -46, 12))])

    def ring(c):
        for i, a in enumerate(range(18, 360, 27)):
            block(c.to(T(*polar(a, R + 20), a)), (54, 48, 52)[i % 3], (38, 46, 34)[i % 3], (STO, ST2)[i % 2], i + 1)
        for i, a in enumerate((45, 99, 153, 207, 261, 315)):
            z = c.to(T(*polar(a, R + 21), a))
            [ln(z, L, 3.4, RUN, 1.2, shadow=.2) for L in (([(-5, 8), (-5, -8), (5, -2), (-5, 3)], ), ([(0, -9), (6, 0), (0, 9), (-6, 0), (0, -9)], ), ([(-5, -8), (5, 0), (-5, 8)], ))[i % 3]]
        both(c, lambda q: every(q, (34, 72, 80, 118, 126), 40, lambda z, i: z(circle(0, 0, (13, 15, 11, 14, 11)[i], (7, 8, 6, 8, 6)[i]), MOS, 4)))
        both(c, lambda q: every(q, (140, 149), 34, lambda z, i: cv(z, [(0, -4), (3, -18), (-2, -(34, 26)[i])], [7, 6, 1], MOS, 2.6)))
        c(band(R, R + 7), BRZ_, 3.4, shadow=.5)
        heart(c, BRZ_, RUN, '#c0e840')

    def side(p):
        cv(p, [(0, -92), (-3, -70), (0, -46)], [8, 8, 8], BRZ_, 3)
        p(poly((-27, -44), (-14, -54), (16, -52), (29, -40), (32, 30), (18, 56), (-12, 60), (-30, 34)), STO, 11)
        for L in ([(-10, 34), (-10, -26), (12, -8), (-10, 10)], [(12, 10), (12, 36)]):
            ln(p, L, 6, RUN, 2, shadow=.3)
        for x, y, r in ((-20, -46, 13), (-4, -52, 14), (14, -48, 12)):
            p(circle(x, y, r, r * .6), MOS, 4)
    return ring, face, side


@enemy('MECHANICAL')
def _():
    COP = Mat('#160803 #6c3014 #c06c34 #ffd0a0', 'brushed', .6, 1)
    BRA = Mat('#1a0e02 #74500f #cc9c38 #fff0b0', 'hammer', .5, 1)
    STE = Mat('#080a0e #303844 #707e90 #e4f0fc', 'brushed', .6, 1)
    LIT = emit('#0c7490', '#40d8f0', '#ecffff')

    def cog(p, r, n, m, k=.8):
        q = []
        for i in range(n):
            for a, f in ((-.33, k), (-.21, 1), (.21, 1), (.33, k)):
                q.append(polar(360 * (i + a) / n, r * f))
        p(Shape([np.array(q)], circle(0, 0, r * .42).polys), m, r * .13)

    def eye(p):
        p(circle(0, 0, 30), STE, 3)
        cog(p, 50, 12, BRA)
        p(hole(circle(0, 0, 33), circle(0, 0, 23)), COP, 5)
        for a in range(0, 360, 60):
            rivet(p.to(T(*polar(a, 28))), 2.8, STE)
        p(circle(0, 0, 23), DK, 4, shadow=0)
        p(circle(0, 0, 19), LIT, 11, shadow=.2)
        p(circle(0, 0, 7), DK, 3, shadow=0)
        p(circle(-7, -8, 3.4), WH, 1, shadow=0, outline=0)

    def ring(c):
        both(c, lambda q: (cog(q.to(T(*polar(112, R + 34), 8)), 36, 10, STE), q.to(T(*polar(112, R + 34)))(circle(0, 0, 11), BRA, 4), cog(q.to(T(*polar(146, R + 32), 4)), 27, 9, COP), q.to(T(*polar(146, R + 32)))(circle(0, 0, 8), STE, 3)))
        both(c, lambda q: (cv(q, arc(30, 84, R + 38), [15] * 9, COP, 6), every(q, (32, 56, 82), 38, lambda z, i: z(pil(13, 22, 0, 0, 3), BRA, 4))))
        q = [polar(360 * (i + a) / 36, R + 22 + f) for i in range(36) for a, f in ((-.3, 0), (-.2, 9), (.2, 9), (.3, 0))]
        c(Shape([np.array(q)], circle(0, 0, R).polys), STE, 7)
        c(band(R, R + 21), COP, 8)
        every(c, range(15, 360, 30), 14, lambda z, i: rivet(z, 4.4, BRA))
        c(band(R, R + 7), BRA, 3.4, shadow=.5)
        heart(c, BRA, LIT, '#40d0f0')

    def side(p):
        ln(p, [(0, -92), (0, 0)], 11, STE, 4)
        p(pil(26, 13, 0, -70, 3), BRA, 4)
        cog(p.to(T(0, -14, 6)), 46, 12, BRA)
        p(hole(circle(0, -14, 27), circle(0, -14, 17)), COP, 5)
        p(circle(0, -14, 15), LIT, 9, shadow=.2)
        cog(p.to(T(0, 52, 10)), 25, 9, STE)
        p(circle(0, 52, 9), COP, 3)
    return ring, eye, side


@enemy('NEUTRAL')
def _():
    WOO = Mat('#0c0603 #40260f #84552a #dca868', 'grain', 1, .4)
    GLD = Mat('#1c1002 #80580f #dcaa38 #fff4b8', 'hammer', .5, 1)
    ROP = Mat('#1c1206 #6a4c22 #b08c50 #ecd8a0', 'cloth', .8, .25)
    GRN = Mat('#04140c #10482c #2c8450 #a0ecb0', 'cloth', .7, .35)
    LEF = Mat('#1c1402 #745c10 #c8a430 #fff0a0', 'leather', .4, .8)
    AMB = emit('#a86008', '#ffc040', '#fff4c0')

    def coin(p, r=44):
        p(circle(0, 0, r), GLD, r * .16)
        p(hole(circle(0, 0, r * .8), circle(0, 0, r * .7)), GLD, 2.4, shadow=.6)
        q = p.to(T(s=r / 44))
        q(pil(5, 42, 0, 2), GLD, 2.4, shadow=.6)  # a pair of scales
        both(q, lambda z: (cv(z, [(0, -16), (12, -19), (23, -14)], [5, 4, 3.4], GLD, 1.8), ln(z, [(22, -13), (14, 6)], 1.8, GLD, 1), ln(z, [(22, -13), (29, 6)], 1.8, GLD, 1), z(poly((10, 6), (32, 6), (27, 14), (15, 14)), GLD, 2.6, shadow=.6)))
        q(circle(0, -21, 5), GLD, 2.4)
        q(pil(24, 6, 0, 22), GLD, 2.4)

    def ring(c):
        both(c, lambda q: every(q, (140, 157), 14, lambda z, i: drape(z, (46, 54)[i], 30, GRN, (4, -3)[i])))
        both(c, lambda q: [q.to(T(*polar(a, R + 26), a + t))(leaf(l, 17), LEF, 4, eng=[[(0, -2), (0, -l * .8)]]) for i, a in enumerate(range(28, 116, 13)) for t, l in ((-62, 32), (34, 28))])
        c(band(R, R + 27), WOO, 11, eng=[arc(a, a + 34, R + 15 + a % 7, n=6) for a in range(10, 360, 45)], ewidth=1.6)
        every(c, range(40, 340, 40), 14, lambda z, i: [z(taper([(x - 3, 15), (x, 0), (x + 3, -16)], [6.4, 6.8, 6.4]), ROP, 2.6) for x in (-7, 0, 7)])
        c(band(R, R + 7), GLD, 3.4, shadow=.5)
        both(c, lambda q: every(q, (152, 128), 22, lambda z, i: (rivet(z, 11, GLD), z(gem(9, 12), GLD, 2, shadow=.6))))
        heart(c, GLD, AMB, '#ffb840')

    def side(p):
        cv(p, [(0, -92), (2, -74), (0, -58)], [6, 6, 6], ROP, 2.6)
        p(hole(circle(0, -52, 13), circle(0, -52, 7)), GLD, 4)
        p(poly((-20, -42), (20, -42), (29, -26), (-29, -26)), GLD, 6)
        p(poly((-25, -26), (25, -26), (29, 32), (-29, 32)), DK, 4)
        flm(p.to(T(0, 28)), 46, 25, 3, (emit('#a84c04', '#e8881c'), AMB, emit('#fff0b0', '#ffffff')))
        for x in (-25, 0, 25):
            ln(p, [(x, -27), (x * 1.12, 33)], 5, GLD, 2)
        p(poly((-33, 32), (33, 32), (24, 46), (-24, 46)), GLD, 6)
        rivet(p.to(T(0, 53)), 7, GLD)
    return ring, coin, side


@enemy('CRITTER')
def _():
    BAR = Mat('#0c0703 #3c2612 #7c5630 #ccA070', 'grain', 1.1, .3)
    LF1 = Mat('#0a2404 #2c6c18 #68b838 #e0ff98', 'leather', .4, .5)
    LF2 = Mat('#143004 #4c8c14 #9cd83c #f8ffb8', 'leather', .4, .5)
    NUT = Mat('#1c0c02 #7c4414 #c88438 #ffe0a0', 'smooth', .3, .9)
    PET = Mat('#4c3c44 #c0a0b0 #f4e0ec #ffffff', 'smooth', .2, .5)
    HON = emit('#c88808', '#ffd040', '#fff8c0')

    def acorn(p):
        both(p, lambda q: (q.to(T(4, 22, 74))(leaf(52, 26), LF1, 6, eng=[[(0, -2), (0, -42)]]), q.to(T(4, 26, 108))(leaf(40, 20), LF2, 5, eng=[[(0, -2), (0, -32)]])))
        p(Shape([np.vstack([spline([(-23, -6), (-22, 18), (0, 42)]), spline([(0, 42), (22, 18), (23, -6)])])]), NUT, 13)
        p(blob((0, -34), (-24, -26), (-31, -8), (-18, 0), (0, 2), (18, 0), (31, -8), (24, -26)), BAR, 9, eng=[spline([(-26, -13), (0, -6), (26, -13)]), spline([(-20, -23), (0, -17), (20, -23)])], ewidth=1.8)
        cv(p, [(0, -30), (2, -42), (9, -49)], [8, 7, 6], BAR, 3)

    def bloom(p, r=11):
        for a in range(0, 360, 72):
            p.to(T(rot=a))(circle(0, -r * .7, r * .5, r * .62), PET, 3)
        p(circle(0, 0, r * .42), HON, 3)

    def ring(c):
        both(c, lambda q: every(q, (38, 54, 70, 88, 106, 124, 142, 158), 20, lambda z, i: z.to(T(0, 0, (38, -34)[i % 2]))(leaf((32, 36)[i % 2], 18), (LF1, LF2)[i % 2], 5, eng=[[(0, -2), (0, -27)]])))
        for o, m, w in ((0, BAR, 12), (180, BAR, 10)):
            L = [polar(a, R + 13 + 6 * math.sin(math.radians(a * 6 + o))) for a in range(0, 361, 6)]
            c(taper(L, [w] * len(L), smooth=False), m, 5)
        c(band(R, R + 6), BAR, 3, shadow=.5)
        both(c, lambda q: every(q, (80, 132), 20, lambda z, i: bloom(z, (14, 12)[i])))
        bloom(c.to(T(0, R + 22)), 19)

    def side(p):
        cv(p, [(0, -90), (4, -60), (0, -30)], [6, 7, 7], BAR, 3)
        both(p, lambda q: (q.to(T(0, -44, 62))(leaf(44, 22), LF1, 5, eng=[[(0, -2), (0, -36)]]), q.to(T(0, -26, 118))(leaf(40, 20), LF2, 5, eng=[[(0, -2), (0, -32)]])))
        acorn(p.to(T(0, 26, 0, .8)))
    return ring, acorn, side


@enemy('DEFAULT')
def _():
    BLK = Mat('#050608 #1a1d24 #40464f #8c98a8', 'hammer', .8, .6)
    STE = Mat('#0a0c10 #3c4450 #8896a8 #f4faff', 'brushed', .5, 1)
    SLA = Mat('#07080c #242832 #545c6c #b4c0d4', 'stone', .9, .5)
    ICE = emit('#4c5c74', '#a8bcd8', '#ffffff')

    def star_(p):
        for a, l, w in ((45, 34, 17), (135, 30, 16), (225, 30, 16), (315, 34, 17)):
            p.to(T(rot=a))(poly((-w * .5, 0), (0, -l), (w * .5, 0)), BLK, 5)
        for a, l in ((0, 52), (90, 44), (180, 48), (270, 44)):
            q = p.to(T(rot=a))
            q(poly((-12, 0), (0, -l), (0, 0)), STE, 4)
            q(poly((12, 0), (0, -l), (0, 0)), SLA, 4)
        p(circle(0, 0, 17), STE, 6)
        jew(p, 0, 0, 20, 24, BLK, ICE, '#a0b8e0')

    def ring(c):
        both(c, lambda q: [horn(q, arc(a, a + d, R + 24, R + e), w, SLA, 0) for a, d, e, w in ((160, -66, 50, 24), (96, -56, 48, 22))])
        c(band(R, R + 28), BLK, 11)(band(R + 20, R + 26), STE, 2.6, shadow=.4)
        every(c, range(30, 340, 30), 13, lambda z, i: z(gem(11, 15), STE, 3.4))
        c(band(R, R + 7), STE, 3.4, shadow=.5)
        heart(c, STE, ICE, '#a0b8e0')

    def side(p):
        links(p, [(0, -92), (0, -44)], 13, STE)
        star_(p.to(T(0, 4, 0, .92)))
    return ring, star_, side


# --- pictures -------------------------------------------------------------------
RING = 1.324  # style.ring: the picture is that much larger than 136 units, with the same opening


def compact(a):
    """For small frames: 288 of the 512 pixels on 256, and everything outside the ring is pressed toward it (distinct/render.py)."""
    cut, end = 112, 133
    y, x = (np.mgrid[:256, :256] + .5 - 128) * 288 / 256
    r = np.hypot(x, y)
    t = np.clip((r - cut) / (end - cut), 0, 1)
    k = np.where(r < cut, r, cut + (r - cut) * (1 + t * 1.9)) / np.maximum(r, 1e-6)
    p = np.array(a, float)
    p[..., :3] *= p[..., 3:]
    o = np.stack([ndi.map_coordinates(ndi.gaussian_filter(p[..., i], .5), [y * k + 255.5, x * k + 255.5], order=1) for i in range(4)], -1)
    o *= (np.clip((end + 1.5 - r) / 4, 0, 1) * np.clip((r - 87.7) / 1.4, 0, 1))[..., None]
    o[..., :3] /= np.maximum(o[..., 3:], 1e-4)
    return o.clip(0, 1)


def picture(key, part):
    """A finished picture, 0 to 1."""
    from bold import finish
    from put import opening
    ring, figure, side = E[key]
    if part == 'minimapFlanks':
        a = flanks(lambda p, _: side(p.to(T(-58, 0, 0, 1.12))), key)
    else:
        c = Canvas(512, 512, 3, key + 'P')
        p = Pen(c, T())
        ring(p)
        if part == 'portraitRing':
            figure(p.to(T(0, -134, 0, .92)))
        a = c.finish()
        a = compact(a) if part == 'portraitSmall' else a
    a = finish(to_image(a), part[0].upper() + part[1:], key)
    return (opening(a) if part == 'portraitRing' else a) / np.float32(255)


# --- corners of the frames ------------------------------------------------------
def _corners():
    IRO = Mat('#07080b #262b34 #5a6472 #c8d4e4', 'hammer', .6, .9)
    BRS = Mat('#1a0e02 #74500f #cc9c38 #fff0b0', 'hammer', .5, 1)
    LEA = Mat('#0c0503 #3c2012 #744426 #c08c58', 'leather', .8, .4)
    BON = Mat('#2a2014 #8c7c5c #d8c8a0 #fffbe8', 'grain', .5, .7)
    STO = Mat('#05080a #1c262c #41545c #90acb4', 'stone', 1, .4)
    BAS = Mat('#040304 #181216 #3a2c34 #7c6470', 'stone', 1, .4)
    SCA = Mat('#180304 #6c1410 #b83c20 #ffb070', 'leather', .6, .9)
    ROC = Mat('#05060a #1c2230 #44506a #98a8cc', 'stone', 1.1, .45)
    CRY = Mat('#082048 #1c64b0 #64b8f4 #f4ffff', 'smooth', .3, 1)
    FEL, RUB, SPI, AMB = emit('#2c7c04', '#84e818', '#f0ffb0'), emit('#7c0408', '#f02820', '#ffc0a8'), emit('#0c7c84', '#40ecdc', '#e8fffc'), emit('#a83004', '#ff9018', '#fff0a0')
    plate = lambda m, r=8, w=30: lambda p: p(pil(w, w, 0, -2, r), m, 6)

    def with_gem(base, rim, light):
        def f(p):
            base(p)
            p(gem(17, 21).tf(T(0, -2)), rim, 3.4)
            p(gem(10, 13).tf(T(0, -2)), light, 3, shadow=.2)
        return f

    def studded(base, m):
        def f(p):
            base(p)
            p(circle(0, -2, 7), m, 4)
        return f
    return dict(HUMANOID=with_gem(plate(LEA), BRS, RUB), BEAST=studded(plate(LEA, 13), BON), UNDEAD=with_gem(plate(STO, 6), BON, SPI), DEMON=with_gem(plate(BAS, 6), IRO, FEL),
                DRAGONKIN=with_gem(plate(SCA, 12), BRS, AMB), ELEMENTAL=with_gem(plate(ROC, 9), ROC, CRY), DEFAULT=studded(plate(IRO, 7), IRO))


CORNERS = _corners()
