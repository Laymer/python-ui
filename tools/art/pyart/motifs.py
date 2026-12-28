"""Multi-part motifs. Each takes a Pen; base at the origin, up is -y."""
import math
from .shapes import *
from .render import Mat

DARK = Mat('#050506 #0d0d10 #1a1a20 #33333c', spec=.2)


def emit(c1, c2, c3='#ffffff'):
    return Mat(f'{c1} {c2} {c2} {c3}', emit=.9, spec=.2, amt=.3)


def rim(cv, mat, trim, r1=208, inner=3.5, eng=()):
    p = cv.add(band(180, r1), mat, bevel=11, engrave=eng)
    cv.add(band(180, 184 + inner + 2.5), trim, bevel=3.2, shadow=.4)
    return p


def ticks(n, r0, r1, a0=0, a1=360):
    return [[polar(a0 + (a1 - a0) * i / n, r0), polar(a0 + (a1 - a0) * i / n, r1)] for i in range(n)]


def studs(cv, angs, r, size, mat):
    for a in angs:
        cv.add(circle(*polar(a, r), size), mat, bevel=size * .8, shadow=.5)


def skull(p, bone, eye, horns=None):
    if horns:
        s = taper([(-15, -40), (-34, -52), (-44, -44), (-46, -64)], [15, 12, 8, 1])
        p(s.sym(), horns, 6)
    p(blob((0, -62), (-20, -58), (-27, -40), (-22, -26), (-13, -20), (-12, -4), (0, 0), (12, -4), (13, -20), (22, -26), (27, -40), (20, -58)), bone, 11,
      eng=[[(-6, -9), (-6, -1)], [(0, -9), (0, 0)], [(6, -9), (6, -1)]])
    p(blob((-5, -34), (-14, -40), (-21, -35), (-17, -26), (-8, -26)).sym(), DARK, 3, shadow=0)
    p(poly((0, -27), (-4.5, -17), (4.5, -17)), DARK, 2, shadow=0)
    p(circle(-13, -32, 3.6).sym(), eye, 3, shadow=0, outline=0)


def paw(p, fur, claw):
    p(blob((0, -2), (-16, -6), (-17, -20), (-7, -29), (0, -31), (7, -29), (17, -20), (16, -6)), fur, 9)
    for x, y, a in ((-19, -29, -28), (-7.5, -40, -9), (7.5, -40, 9), (19, -29, 28)):
        q = p.to(T(x, y, a))
        q(blade(17, 6.5, .9).tf(T(0, -7)), claw, 3)
        q(circle(0, 0, 7.4, 9.5), fur, 6)


def wolf(p, fur, light, eye, nose=DARK):
    p(poly((-9, -46), (-25, -76), (-31, -52), (-41, -36), (-34, -34), (-38, -22), (-27, -21), (-25, -9), (-13, -8), (0, 4),
           (13, -8), (25, -9), (27, -21), (38, -22), (34, -34), (41, -36), (31, -52), (25, -76), (9, -46)), fur, 9)
    p(poly((-14, -49), (-24, -66), (-27, -50)).sym(), DARK, 3, shadow=0)
    p(poly((0, -46), (-9, -34), (-9, -14), (0, 0), (9, -14), (9, -34)), light, 7, eng=[[(0, -44), (0, -16)]])
    p(poly((-9, -31), (-22, -37), (-19, -29)).sym(), eye, 2, shadow=0)
    p(blob((0, -4), (-6, -10), (0, -13), (6, -10)), nose, 3, shadow=0)


def cat(p, fur, light, eye):
    p(blob((0, 0), (-16, -4), (-29, -17), (-30, -34), (-27, -58), (-13, -48), (0, -50), (13, -48), (27, -58), (30, -34), (29, -17), (16, -4)), fur, 10,
      eng=[[(-4, -47), (-3, -37)], [(4, -47), (3, -37)], [(-27, -22), (-17, -20)], [(27, -22), (17, -20)]])
    p(blob((0, -2), (-12, -6), (-11, -16), (0, -22), (11, -16), (12, -6)), light, 5, eng=[[(0, -14), (0, -7)]])
    p(poly((-7, -25), (-13, -32), (-22, -31), (-15, -24)).sym(), eye, 2, shadow=0)
    p(poly((-5, -18), (5, -18), (0, -12)), DARK, 2, shadow=0)
    p(poly((-9, -6), (-7, 6), (-4, -5)).sym(), light, 2)


def bear(p, fur, light, eye):
    p(circle(-25, -50, 11).sym(), fur, 6)
    p(circle(-25, -50, 5).sym(), DARK, 3, shadow=0)
    p(blob((0, 2), (-19, -2), (-32, -20), (-30, -42), (-14, -56), (0, -57), (14, -56), (30, -42), (32, -20), (19, -2)), fur, 13)
    p(blob((0, 2), (-15, -4), (-15, -20), (0, -27), (15, -20), (15, -4)), light, 8, eng=[[(0, -12), (0, -5)], [(-8, -3), (0, -6), (8, -3)]])
    p(circle(-13, -31, 3.4).sym(), eye, 2, shadow=0)
    p(blob((-7, -20), (0, -23), (7, -20), (0, -12)), DARK, 3, shadow=0)


def shield(p, mat, trim, boss=None, w=52, h=66, kite=False):
    if kite:
        s = lambda k: Shape([np.vstack([spline([(0, -h * k), (-w * .3 * k, -h * .98 * k), (-w * .5 * k, -h * .78 * k), (-w * .36 * k, -h * .34 * k), (0, 0)]),
                                        spline([(0, 0), (w * .36 * k, -h * .34 * k), (w * .5 * k, -h * .78 * k), (w * .3 * k, -h * .98 * k), (0, -h * k)])])]).tf(T(0, -h * (1 - k) * .5))
    else:
        s = lambda k: poly(*[(x * w * k, -h * .5 + (y + .5) * h * k) for x, y in ((-.5, -.95), (-.18, -1), (0, -.93), (.18, -1), (.5, -.95), (.5, -.35), (.3, -.1), (0, 0), (-.3, -.1), (-.5, -.35))])
    p(s(1), trim, 5)
    p(s(.76), mat, 9, eng=[[(0, -h * .85), (0, -h * .12)]])
    if boss:
        p(circle(0, -h * .55, w * .15), boss, 6)


def sword(p, steel, trim, grip, l=150, w=34, guard=96, blade_only=False):
    p(blade(l, w, .2), steel, 9, eng=[[(0, -8), (0, -l * .72)]], ewidth=3)


def hilt(p, steel, trim, grip, l=80, guard=110):
    p(poly((-8, 0), (-7, -l), (7, -l), (8, 0)), grip, 6, eng=[[(-8, -y), (8, -y - 7)] for y in range(8, int(l) - 6, 11)])
    p(poly((-guard / 2, 6), (-guard / 2 + 6, -12), (-14, -10), (0, -18), (14, -10), (guard / 2 - 6, -12), (guard / 2, 6), (0, 10)), trim, 7)
    p(circle(0, -l - 8, 15), trim, 10)


def axe(p, steel, wood, trim, l=170, s=1.0):
    p(poly((-6, 0), (-5, -l), (5, -l), (6, 0)), wood, 5, eng=[[(-6, -y), (6, -y - 5)] for y in range(12, int(l) - 40, 12)])
    p(Shape([np.vstack([spline([(4, -l + 34), (30, -l + 26), (52, -l + 62)]), spline([(52, -l + 62), (72, -l + 16), (54, -l - 42)]),
                        spline([(54, -l - 42), (30, -l - 4), (4, -l - 8)])])]), steel, 12, eng=[spline([(48, -l + 50), (61, -l + 14), (50, -l - 28)])])
    p(poly((-4, -l + 26), (-34, -l + 12), (-4, -l - 2)), steel, 7)
    p(poly((-9, -l + 36), (-9, -l - 14), (0, -l - 26), (9, -l - 14), (9, -l + 36)), trim, 6)


def chain(cv, pts, mat, size=9):
    q = spline(pts, n=24)
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
    for i, s in enumerate(np.arange(0, d[-1], size * 1.45)):
        x, y = np.interp(s, d, q[:, 0]), np.interp(s, d, q[:, 1])
        x2, y2 = np.interp(s + 2, d, q[:, 0]), np.interp(s + 2, d, q[:, 1])
        a = math.degrees(math.atan2(y2 - y, x2 - x))
        if i % 2:
            sh = circle(0, 0, size, size * .3)
        else:
            sh = circle(0, 0, size, size * .66)
            sh = Shape(sh.polys, circle(0, 0, size * .55, size * .27).polys)
        cv.add(sh.tf(T(x, y, a)), mat, bevel=size * .3, shadow=.5)


def wing(p, mats, l=150, n=9, a0=-10, a1=95, w=26, curve=.0):
    """Feathers fanned from the root; mats alternate from back to front."""
    for row, (k, off) in enumerate(((1, 0), (.68, 4), (.4, 6))):
        for i in range(n):
            f = i / (n - 1)
            a = a1 + (a0 - a1) * f + off
            ln = l * k * (.52 + .48 * math.sin(math.pi * (.22 + .62 * f)))
            p.to(T(0, 0, a))(feather(ln, w * (1 - row * .12), curve), mats[row % len(mats)], 6, eng=[[(0, -ln * .3), (curve * .5, -ln * .9)]], shadow=.45)


def eye(p, lid, iris, w=62, h=34):
    p(blob((-w / 2, 0), (-w * .2, -h * .5), (w * .2, -h * .5), (w / 2, 0), (w * .2, h * .5), (-w * .2, h * .5)).tf(T(0, -h / 2)), lid, 5)
    p(blob((-w * .36, 0), (-w * .14, -h * .32), (w * .14, -h * .32), (w * .36, 0), (w * .14, h * .32), (-w * .14, h * .32)).tf(T(0, -h / 2)), iris, 6, shadow=0)
    p(blob((0, -h * .3), (-3.5, 0), (0, h * .3), (3.5, 0)).tf(T(0, -h / 2)), DARK, 2, shadow=0)


def banner(p, cloth, trim, l=120, w=46):
    p(poly((-w / 2, 0), (-w * .46, -l * .9), (-w * .24, -l * .78), (-w * .1, -l), (w * .12, -l * .8), (w * .3, -l * .95), (w * .47, -l * .72), (w / 2, 0)), cloth, 6)
    p(poly((-w * .56, 5), (-w * .56, -9), (w * .56, -9), (w * .56, 5)), trim, 5)


def lightning(pts, w0=9, w1=2):
    return taper(pts, [w0, w0 * .8, w1], smooth=False)


def flower(p, petal, heart, r=13, n=5):
    for i in range(n):
        p.to(T(0, 0, 360 * i / n))(leaf(r, r * .85), petal, 4, shadow=.3)
    p(circle(0, 0, r * .28), heart, 3)


def smoke_plume(cv, pts, w, mat):
    cv.add(taper(pts, w), mat, bevel=max(w) * .4, outline=0, shadow=0)
