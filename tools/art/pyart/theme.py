"""Theme definition: one object per class/spec, filled by themes/<class>.py."""
from dataclasses import dataclass, field
from typing import Callable
import numpy as np
from .render import Mat, Canvas
from .shapes import Shape, T, mul


class Pen:
    """Draws motif-local shapes through a transform."""

    def __init__(self, cv, m=None):
        self.cv, self.m = cv, T() if m is None else m

    def __call__(self, shape, mat, bevel=5, eng=(), **kw):
        k = np.sqrt(abs(np.linalg.det(self.m[:, :2])))
        e = [np.asarray(l, float) @ self.m[:, :2].T + self.m[:, 2] for l in eng]
        self.cv.add(shape.tf(self.m), mat, bevel=max(1.2, bevel * k), engrave=e, **kw)
        return self

    def glow(self, shape, color, radius=8, strength=.8, behind=True):
        self.cv.glow(shape.tf(self.m), color, radius, strength, behind)
        return self

    def to(self, m):
        return Pen(self.cv, mul(self.m, m))


@dataclass
class Theme:
    token: str
    key: str
    name: str
    colors: dict          # primary secondary accent text: hex
    base: Mat             # class material
    lead: Mat             # spec material
    trim: Mat
    acc: Mat              # class accent
    glow: str
    edge: Callable        # t in px along a side -> rim width 0..8
    corner: Callable      # (pen) origin at the icon corner, -y points out
    emblem: Callable      # (pen) about 60 px tall, base at the origin
    ring: Callable        # (ring_canvas, ornament_canvas)
    cut: float = 50       # half length of a straight side
    extra: dict = field(default_factory=dict)

    @property
    def id(self):
        return f'{self.token}_{self.key}'


def frame(edge, cut=50, half=44, scale=1, n=360):
    pts = []
    for q in range(4):
        r = T(rot=90 * q)
        t = np.linspace(-cut, cut, n)
        s = np.c_[t, [-(half + max(1.5, min(8, edge(x)))) for x in t]] * scale
        pts.append(s @ r[:, :2].T)
    h = half * scale
    return Shape([np.vstack(pts)], [[(-h, -h), (h, -h), (h, h), (-h, h)]])


def corners(cv, th, half=44, scale=1, which=(0, 1, 2, 3)):
    for q in which:
        m = T(rot=90 * q)
        p = m[:, :2] @ np.array([half, -half]) * scale
        th.corner(Pen(cv, T(p[0], p[1], 90 * q + 45, scale)))


OPEN = 184.0


def cut_opening(a):
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    r = np.hypot(x + .5 - w / 2, y + .5 - h / 2)
    a[..., 3] *= np.clip(r - OPEN - .5, 0, 1)
    return a


def render_ring(th, ss=2):
    r, o = (Canvas(512, 512, ss, th.id + k, soft=(224, 29)) for k in ('', 'o'))
    th.ring(r, o)
    return cut_opening(r.finish()), cut_opening(o.finish())


def render_border(th, ss=5):
    c = Canvas(128, 128, ss, th.id + 'b')
    c.add(frame(th.edge, th.cut), th.lead, bevel=4, outline=1)
    corners(c, th)
    a = c.finish()
    a[20:108, 20:108, 3] = 0
    return a
