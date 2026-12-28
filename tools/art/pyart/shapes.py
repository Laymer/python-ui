"""2D shapes. Units are texture pixels, origin at the texture center, y down.
Local motif space: origin at the base, -y points outward (up)."""
import math
import numpy as np


class Shape:
    """Union of polygons, minus holes."""

    def __init__(self, polys, holes=()):
        self.polys = [np.asarray(p, float) for p in polys]
        self.holes = [np.asarray(p, float) for p in holes]

    def __add__(self, o):
        return Shape(self.polys + o.polys, self.holes + o.holes)

    def tf(self, t):
        f = lambda p: p @ t[:, :2].T + t[:, 2]
        return Shape([f(p) for p in self.polys], [f(p) for p in self.holes])

    def flip(self):
        return self.tf(np.array([[-1.0, 0, 0], [0, 1, 0]]))

    def sym(self):
        return self + self.flip()


def T(x=0, y=0, rot=0, s=1, sx=1, sy=1):
    a = math.radians(rot)
    c, n = math.cos(a) * s, math.sin(a) * s
    return np.array([[c * sx, -n * sy, x], [n * sx, c * sy, y]], float)


def at(ang, r, s=1, rot=0, flip=False):
    """Clock angle (0 = top, clockwise) and radius; local -y points outward."""
    a = math.radians(ang)
    return T(math.sin(a) * r, -math.cos(a) * r, ang + rot, s, -1 if flip else 1)


def mul(a, b):
    m = np.empty((2, 3))
    m[:, :2] = a[:, :2] @ b[:, :2]
    m[:, 2] = a[:, :2] @ b[:, 2] + a[:, 2]
    return m


def polar(ang, r):
    a = math.radians(ang)
    return (math.sin(a) * r, -math.cos(a) * r)


def poly(*pts):
    return Shape([pts])


def spline(pts, closed=False, n=14):
    p = np.asarray(pts, float)
    if closed:
        q = np.vstack([p[-1], p, p[0], p[1]])
    else:
        q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    t = np.linspace(0, 1, n, endpoint=False)[:, None]
    out = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2
                         + (3 * b - a - 3 * c + d) * t ** 3))
    if not closed:
        out.append(p[-1:])
    return np.vstack(out)


def blob(*pts):
    return Shape([spline(pts, True)])


def circle(x, y, r, ry=None, n=72):
    a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    return Shape([np.c_[x + r * np.cos(a), y + (ry or r) * np.sin(a)]])


def band(r0, r1, a0=0, a1=360, n=220):
    """Ring or arc. r0 and r1 may be functions of the clock angle in degrees."""
    a = np.linspace(a0, a1, n)
    f = lambda r: np.array([r(x) if callable(r) else r for x in a])
    g = lambda r: np.c_[np.sin(np.radians(a)) * r, -np.cos(np.radians(a)) * r]
    outer, inner = g(f(r1)), g(f(r0))
    if a1 - a0 >= 360:
        return Shape([outer], [inner])
    return Shape([np.vstack([outer, inner[::-1]])])


def taper(pts, widths, smooth=True, n=14):
    """Stroke of varying width along a curve: horns, vines, legs, tentacles."""
    p = spline(pts, n=n) if smooth else np.asarray(pts, float)
    d = np.gradient(p, axis=0)
    d /= np.maximum(np.hypot(*d.T), 1e-6)[:, None]
    nrm = np.c_[-d[:, 1], d[:, 0]]
    w = np.interp(np.linspace(0, 1, len(p)), np.linspace(0, 1, len(widths)), widths)[:, None] / 2
    quads = [np.array([p[i] + nrm[i] * w[i], p[i + 1] + nrm[i + 1] * w[i + 1],
                       p[i + 1] - nrm[i + 1] * w[i + 1], p[i] - nrm[i] * w[i]])
             for i in range(len(p) - 1)]
    caps = [circle(*p[i], w[i, 0], n=20).polys[0] for i in range(0, len(p), 2) if w[i, 0] > .4]
    return Shape(quads + caps)


def star(n, r0, r1, phase=0):
    a = np.radians(phase + np.arange(2 * n) * 180 / n)
    r = np.where(np.arange(2 * n) % 2, r0, r1)
    return Shape([np.c_[np.sin(a) * r, -np.cos(a) * r]])


# --- motifs, base at the origin, pointing up -------------------------------

def leaf(l, w, bend=0):
    return Shape([np.vstack([spline([(0, 0), (-w * .5, -l * .35), (-w * .32 + bend * .6, -l * .72), (bend, -l)]),
                             spline([(bend, -l), (w * .32 + bend * .6, -l * .72), (w * .5, -l * .35), (0, 0)])])])


def feather(l, w, bend=0):
    left = [(0, 0), (-w * .42, -l * .2), (-w * .5, -l * .45), (-w * .38, -l * .47), (-w * .42 + bend * .5, -l * .72),
            (-w * .28 + bend * .5, -l * .73), (bend, -l)]
    right = [(w * .3 + bend * .6, -l * .8), (w * .5 + bend * .3, -l * .5), (w * .36, -l * .48), (w * .4, -l * .2)]
    return Shape([left + right])


def blade(l, w, tip=.25):
    return poly((-w / 2, 0), (-w / 2, -l * (1 - tip)), (0, -l), (w / 2, -l * (1 - tip)), (w / 2, 0))


def crystal(l, w, skew=.15):
    return poly((-w * .32, 0), (-w * .5, -l * .62), (w * skew, -l), (w * .5, -l * .55), (w * .34, 0))


def flame(l, w, bend=0):
    return Shape([np.vstack([spline([(-w * .35, 0), (-w * .55, -l * .28), (-w * .2 + bend * .2, -l * .62), (bend, -l)]),
                             spline([(bend, -l), (w * .12 + bend * .5, -l * .66), (w * .5, -l * .36), (w * .35, 0)])])])


def gem(w, h):
    return poly((0, -h / 2), (w / 2, 0), (0, h / 2), (-w / 2, 0))


def crescent(r, cut, off, ang=0):
    """Moon as one polygon; the open side faces the clock angle."""
    a = np.linspace(0, 2 * np.pi, 160, endpoint=False)
    p = np.c_[np.cos(a) * r, np.sin(a) * r]
    d = p - np.array([off, 0])
    m = np.hypot(*d.T)
    inside = m < cut
    # Replace the bitten part of the outline with the cutter's inner arc.
    q = p[np.roll(np.arange(160), -int(np.argmax(~inside & np.roll(inside, 1))))]
    keep = q[np.hypot(*(q - [off, 0]).T) >= cut]
    s, e = keep[-1], keep[0]
    b0, b1 = math.atan2(s[1], s[0] - off), math.atan2(e[1], e[0] - off)
    while b1 > b0:
        b1 -= 2 * math.pi
    if abs(b1 - b0) > 2 * math.pi:
        b1 += 2 * math.pi
    b = np.linspace(b0, b1, 60)
    arc = np.c_[off + np.cos(b) * cut, np.sin(b) * cut]
    if arc[30, 0] > off:
        b = np.linspace(b0, b1 + 2 * math.pi, 60)
        arc = np.c_[off + np.cos(b) * cut, np.sin(b) * cut]
    return Shape([np.vstack([keep, arc])]).tf(T(rot=ang - 90))
