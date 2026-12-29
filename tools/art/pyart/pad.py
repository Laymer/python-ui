"""Art for the controller bars: an edging that follows the outline of the eight buttons, and round
button frames. Both are bent from the straight art of the same theme, so they always match it.

Measures are interface units of the enlarged group, origin at its center, y down. The game
draws the texture in proportion to the group (PythonUI/Skins/Gamepad.lua).
"""
import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from .render import Canvas, over
from .shapes import T
from .theme import HALF, Pen
from .wrap import HH, P, smoothstep

BAR = (266, 86)              # GamepadActionBar when it is enlarged
COVER = (320, 160)           # what the texture shows
SIZE = (512, 256)
# Blizzard_GamepadActionBars/ActionBarStyles.lua: square buttons left, round ones right
SQUARES = [(-119, 0), (-75, -23), (-75, 23), (-31, 0)]
CIRCLES = [(32, 0), (70, -23), (70, 23), (108, 0)]
SQUARE, CIRCLE = 20, 19      # half sizes
WAIST = 1, 20, 11            # x, half width and half height of the piece that joins both sides
GAP, ROUND = 5, 9            # from the buttons to the outline, and how round its inner corners are
ART = 4.0                    # pixels of the bar texture for one unit


def field(x, y):
    """Distance outward from the outline."""
    d = []
    for cx, cy in SQUARES:
        qx, qy = abs(x - cx) - SQUARE + 4, abs(y - cy) - SQUARE + 4
        d.append(np.hypot(qx.clip(0), qy.clip(0)) + np.minimum(np.maximum(qx, qy), 0) - 4)
    d += [np.hypot(x - cx, y - cy) - CIRCLE for cx, cy in CIRCLES]
    d.append(np.maximum(abs(x - WAIST[0]) - WAIST[1], abs(y) - WAIST[2]))
    return -ROUND * np.log(sum(np.exp(-v / ROUND) for v in d)) - GAP + 2


def outline(step=.5):
    """Points along the outline, clockwise from the left end, and the index of the right end."""
    grad = lambda p, e=.05: np.array([field(p[0] + e, p[1]) - field(p[0] - e, p[1]), field(p[0], p[1] + e) - field(p[0], p[1] - e)]) / (2 * e)
    x = np.linspace(-160, -120, 4001)
    p = np.array([x[np.argmin(abs(field(x, 0 * x)))], 0.])
    start, pts = p, [p]
    while len(pts) < 5000:
        g = grad(p)
        g /= np.hypot(*g)
        p = p + step * np.array([-g[1], g[0]])
        g = grad(p)
        p = p - field(*p) * g / (g @ g)
        if len(pts) > 20 and np.hypot(*(p - start)) < step:
            break
        pts.append(p)
    pts = np.array(pts)
    assert pts[len(pts) // 4, 1] < 0, 'not clockwise'
    return pts, int(np.argmax(pts[:, 0]))


def wrap(th, back, front):
    """back, front: the finished textures of the bar."""
    a = over(front, back)
    a[..., :3] *= a[..., 3:]
    ss, (w, h) = 3, SIZE
    y, x = np.mgrid[0:h * ss, 0:w * ss] + .5
    x, y = (x / ss / w - .5) * COVER[0], (y / ss / h - .5) * COVER[1]
    pts, right = outline()
    n, i = cKDTree(pts).query(np.stack([x, y], -1))
    d = field(x, y)
    d = np.where(d > 0, n, -n) * ART
    length = np.r_[0, np.hypot(*np.diff(pts, axis=0).T)].cumsum()
    top, total = length[right], length[-1]
    s = length[i]
    turns = max(1, round(top * ART / P))  # whole repeats, so that both halves are symmetric in length

    def read(u, v):
        return np.stack([ndi.map_coordinates(a[..., c], [v - .5, u - .5], order=1, mode='constant') for c in range(4)], -1)
    upper = read(512 + ((s / top * turns) % 1 - .5) * P, 256 - HH - d)
    lower = read(512 + (((total - s) / (total - top) * turns) % 1 - .5) * P, 256 + HH + d)
    k = smoothstep(-5, 5, y)[..., None]
    c = upper * (1 - k) + lower * k
    # The dark ground is a picture of its own in the game, so only the edging stays here.
    c *= smoothstep(-16, -7, d)[..., None]
    fade = np.minimum(COVER[0] / 2 - abs(x), COVER[1] / 2 - abs(y))
    c *= smoothstep(0, 5, fade)[..., None]
    c = c.reshape(h, ss, w, ss, 4).mean((1, 3))
    c[..., :3] /= np.maximum(c[..., 3:], 1e-3)
    # The corner piece of the theme marks both ends and the waist.
    o, z = Canvas(w, h, ss, th.id + 'pad'), w / COVER[0]
    ends = [(pts[0, 0], 0, -90, .62), (pts[right, 0], 0, 90, .62)]
    waist = pts[np.argmin(abs(pts[:right, 0])), 1]
    for px, py, r, k in ends + [(0, waist, 0, .5), (0, -waist, 180, .5)]:
        th.corner(Pen(o, T(px * z, py * z, r, k)))
    return over(o.finish(), c.clip(0, 1))


def ground():
    """The dark ground below the buttons, white here and colored in the game."""
    w, h = SIZE
    y, x = np.mgrid[0:h, 0:w] + .5
    d = field((x / w - .5) * COVER[0], (y / h - .5) * COVER[1])
    return np.dstack([np.ones((h, w, 3)), smoothstep(1.5, -1.5, d)])


def bend(a):
    """Square button art -> round: every square line around the center becomes a circle."""
    n = a.shape[0]
    y, x = (np.mgrid[0:n * 4, 0:n * 4] + .5) / 4 - n / 2
    k = np.hypot(x, y) / np.maximum(np.maximum(abs(x), abs(y)), 1e-3)
    p = a.copy()
    p[..., :3] *= p[..., 3:]
    q = np.stack([ndi.map_coordinates(p[..., c], [y * k + n / 2 - .5, x * k + n / 2 - .5], order=1, mode='constant') for c in range(4)], -1)
    q = q.reshape(n, 4, n, 4, 4).mean((1, 3))
    q[..., :3] /= np.maximum(q[..., 3:], 1e-3)
    return q


def buttons(border, glow):
    """Left: the round frame. Right: its proc glow."""
    b = bend(border)
    n = b.shape[0]
    y, x = np.mgrid[0:n, 0:n] + .5 - n / 2
    b[..., 3] *= np.clip(np.hypot(x, y) - HALF + .5, 0, 1)
    return np.hstack([b, bend(glow)])


def depth():
    """Soft light around a button, white here and colored in the game. Left square, right round.
    The button's frame ends at 1 / 1.3 of a half (PythonUI/Skins/Depth.lua)."""
    n = 256
    y, x = np.mgrid[0:n, 0:n] + .5 - n / 2
    half, edge = n / 2 / 1.3, 14
    qx, qy = abs(x) - half + edge, abs(y) - half + edge
    square = np.hypot(qx.clip(0), qy.clip(0)) + np.minimum(np.maximum(qx, qy), 0) - edge
    out = []
    for d in (square, np.hypot(x, y) - half):
        a = (1 - d / (n / 2 - half)).clip(0, 1) ** 2.5 * smoothstep(-9, -1, d)
        out.append(np.dstack([np.ones((n, n, 3)), a]))
    return np.hstack(out)
