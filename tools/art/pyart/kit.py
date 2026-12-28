"""All textures for a theme, in groups that can be rendered at the same time."""
import zlib
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from .render import Canvas, over, rgb
from .shapes import Shape, T, poly
from .theme import HALF, Pen, render_border
from .wrap import SmokeOnly, Surface, crown, flanks, portrait, render_caps, ring_smoke, sigils, strip_smoke

SIZES = dict(buttonBorder=(128, 128), buttonBackdrop=(128, 128), buttonHover=(128, 128), buttonPressed=(128, 128),
             buttonGlow=(128, 128), barPlate=(512, 128), minimapRing=(512, 512), minimapOrnament=(512, 512),
             windowPanel=(256, 256), windowHeader=(512, 64),
             barBack=(1024, 512), barFront=(1024, 512), barSmoke=(512, 256), barCaps=(512, 256), minimapSmoke=(256, 256),
             minimapCrown=(512, 512), minimapFlanks=(512, 256), minimapSigils=(256, 256), portraitRing=(256, 256),
             frameBorder=(256, 256))
GLOW = 1.25  # the proc glow is shown this much larger than the frame
KEYS = tuple(SIZES)


def lum(c):
    c = np.asarray(c, float)
    c = np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
    return c[..., 0] * .2126 + c[..., 1] * .7152 + c[..., 2] * .0722


def ground(th):
    """Dark, slightly tinted center color for panels."""
    c = rgb(th.colors['primary']) * .5 + rgb(th.colors['secondary']) * .5
    c = c / max(c.max(), .01)
    return c * .085 + .022


def square(n=128):
    y, x = np.mgrid[0:n, 0:n] + .5 - n / 2
    return x, y, np.maximum(abs(x), abs(y))


def flat(color, alpha):
    return np.dstack([np.broadcast_to(np.asarray(color, float), alpha.shape + (3,)), alpha])


def backdrop(th):
    x, y, m = square()
    n = Canvas(128, 128, 1, th.id).texture(th.base)[1]
    a = np.clip(HALF + 3.5 - m, 0, 1) * .92
    c = ground(th) * (1.5 + n[..., None] * .5) * (1.25 - m / 55.5 * .6)[..., None]
    return np.dstack([c.clip(0, 1), a])


def hover(th, border):
    x, y, m = square()
    inner = np.clip(HALF - m, 0, HALF)
    a = np.where(m < HALF, np.exp(-inner / 7) * .75 + .1, 0)
    rim = border[..., 3] * .5
    return flat(rgb(th.glow), np.maximum(a, rim) * np.clip(64 - m, 0, 1))


def pressed(th, border):
    x, y, m = square()
    d = np.clip(HALF - m, 0, HALF)
    shade = np.where(m < HALF, .22 + .55 * np.exp(-d / 9) + .12 * (y < 0) * np.exp(-(y + HALF) / 10), 0)
    s = flat(rgb(th.colors['secondary']) * .06, shade.clip(0, .85))
    line = np.where(m < HALF, np.exp(-((d - 1.6) / 1.5) ** 2), 0) * .95
    c = rgb(th.glow)
    hot = flat(c, np.maximum(line, border[..., 3] * .38))
    return over(hot, s)


def glow(th, border):
    x, y, m = square()
    n, half = round(128 / GLOW / 2) * 2, HALF / GLOW
    b = np.asarray(Image.fromarray(border[..., 3].astype(np.float32)).resize((n, n), Image.LANCZOS))
    b = np.pad(b, (128 - n) // 2 + 24)
    g = np.clip(ndi.gaussian_filter(b, 5) * 1.15 + ndi.gaussian_filter(b, 1.6) * .3, 0, 1)[24:-24, 24:-24]
    g *= np.clip((64 - m) / 7, 0, 1) ** .8 * np.where(m < half, np.exp(-np.clip(half - m, 0, half) / 5), 1)
    core = np.clip(g - .6, 0, 1)[..., None] * .8
    c = rgb(th.glow)
    return np.dstack([np.clip(c + (1 - c) * core, 0, 1), g])


def rect(w, h):
    return [(-w, -h), (w, -h), (w, h), (-w, h)]


def plate(th, w, h, margin, inset, scale, rimw, lead=None, hollow=False):
    """Nine-slice panel, or only its frame. Edges are constant along their stretch direction."""
    ss, W, H = 3, w / 2 - inset, h / 2 - inset
    c = Canvas(w, h, ss, th.id + 'p')
    c.add(Shape([rect(W, H)]), th.base, bevel=3, outline=1)
    c.add(Shape([rect(W, H)], [rect(W - rimw, H - rimw)]), lead or th.lead, bevel=rimw * .55, shadow=.5)
    c.add(Shape([rect(W - rimw + 1, H - rimw + 1)], [rect(W - rimw - 2.5, H - rimw - 2.5)]), th.trim, bevel=1.6, shadow=.6)
    a = c.finish()
    m = margin
    mid = slice(m, w - m), slice(m, h - m)
    for s in (slice(0, m), slice(h - m, h)):
        a[s, mid[0]] = np.median(a[s, mid[0]], 1, keepdims=True)
    for s in (slice(0, m), slice(w - m, w)):
        a[mid[1], s] = np.median(a[mid[1], s], 0, keepdims=True)
    # Calm dark center.
    e = inset + rimw + 2.5
    yy, xx = np.mgrid[0:h, 0:w] + .5
    d = np.minimum(np.minimum(xx, w - xx), np.minimum(yy, h - yy)) - e
    inside = d > 0
    n = ndi.gaussian_filter(Canvas(w, h, 1, th.id).noise(46, 40, 30, 3), 2)
    ramp = np.clip((xx - m) / 12, 0, 1) * np.clip((w - m - xx) / 12, 0, 1) * np.clip((yy - m) / 12, 0, 1) * np.clip((h - m - yy) / 12, 0, 1)
    col = ground(th) * (1 + n * .3 * ramp - .45 * np.exp(-np.clip(d, 0, None) / 5))[..., None]
    a[inside] = np.dstack([col.clip(0, 1), np.full((h, w), .93)])[inside]
    if hollow:  # a soft shadow along the inner edge
        a[..., 3] = np.where(inside, .6 * np.exp(-np.clip(d, 0, None) / 4), a[..., 3])
        a[..., :3] = np.where(inside[..., None], 0, a[..., :3])
    # Ornament lives only in the four corner cells.
    cell = np.zeros((h, w), bool)
    for ys in (slice(0, m), slice(h - m, h)):
        for xs in (slice(0, m), slice(w - m, w)):
            cell[ys, xs] = True
    k = rimw * .4
    for shrink in (1, .92, .84, .77, .7, .64, .58, .52):  # largest size that fits its cell
        o = Canvas(w, h, ss, th.id + 'c')
        for sx, sy, r in ((1, -1, 45), (1, 1, 135), (-1, 1, 225), (-1, -1, 315)):
            th.corner(Pen(o, T(sx * (W - k), sy * (H - k), r, scale * shrink)))
        o = o.finish()
        if o[..., 3][~cell].max() < .05:
            break
    else:
        raise ValueError(f'{th.id}: corner does not fit the {m} px margin')
    o[..., 3] *= cell
    return over(o, a)


def emblem(th, size):
    c = Canvas(192, 192, 3, th.id + 'e')
    th.emblem(Pen(c, T(0, 72, 0, 1.75)))
    a = c.finish()
    ys, xs = np.where(a[..., 3] > .05)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    k = size / max(a.shape[:2])
    p = a.copy()
    p[..., :3] *= p[..., 3:]
    p = ndi.zoom(p, (k, k, 1), order=1) if k > .9 else np.dstack(
        [np.asarray(Image.fromarray(p[..., i].astype(np.float32)).resize((round(a.shape[1] * k), round(a.shape[0] * k)), Image.LANCZOS)) for i in range(4)])
    p = p.clip(0, 1)
    p[..., :3] /= np.maximum(p[..., 3:], 1e-3)
    return p.clip(0, 1)


def header(th):
    w, h = 512, 64
    c = Canvas(w, h, 4, th.id + 'h')
    out = poly((-238, -20), (226, -20), (246, 0), (226, 20), (-238, 20))
    inn = poly((-238, -14), (223, -14), (237, 0), (223, 14), (-238, 14))
    c.add(Shape(out.polys, inn.polys), th.lead, bevel=3.4)
    a = c.finish()
    g = Canvas(w, h, 2)
    m = g.raster(inn).reshape(h, 2, w, 2).mean((1, 3))
    y, x = np.mgrid[0:h, 0:w] + .5
    n = ndi.gaussian_filter(Canvas(w, h, 1, th.id).noise(60, 18, 31, 3), 2)
    col = ground(th) * (1.15 + n * .25 - .4 * np.exp(-(y - 18).clip(0) / 5))[..., None]
    a = over(a, np.dstack([col.clip(0, 1), m * .95]))
    o = Canvas(w, h, 4, th.id + 'hc')
    th.corner(Pen(o, T(224, 0, 90, .95)))
    a = over(o.finish(), a)
    e = emblem(th, 60)
    eh, ew = e.shape[:2]
    y0, x0 = (h - eh) // 2, 32 - ew // 2
    halo = np.zeros((h, w))
    halo[y0:y0 + eh, x0:x0 + ew] = e[..., 3]
    layer = np.zeros((h, w, 4))
    layer[y0:y0 + eh, x0:x0 + ew] = e
    dark = flat((0, 0, 0), np.clip(ndi.gaussian_filter(halo, 2.4) * 1.1, 0, .8))
    return over(layer, over(dark, a))


def bleed(a):
    """Spread edge colors 6 px into transparent pixels; clear the rest."""
    al = (a[..., 3] * 255 + .5).astype(int)
    d, i = ndi.distance_transform_edt(al == 0, return_indices=True)
    a = a.copy()
    a[..., :3] = np.where((d < 6)[..., None], a[..., :3][i[0], i[1]], 0)
    a[..., 3] = al / 255
    return a


GROUPS = ('bar', 'ring', 'crown', 'portrait', 'small', 'smoke', 'caps', 'signs')  # slowest first


def shared():
    """White light for all themes, colored in the game. Premultiplying is not needed: color is constant."""
    out = {}
    y, x = np.mgrid[0:64, 0:64] + .5 - 32
    dx, dy = abs(x) - 12, abs(y) - 12  # the outline lies 20 px inside the edge
    n = np.where((dx > 0) & (dy > 0), np.hypot(dx, dy), np.maximum(dx, dy))
    inside = np.clip(1 + n / 6, 0, 1)  # fades to nothing 6 px inside, without a crease along the outline
    a = np.exp(-(n.clip(0) / 7.5) ** 1.5) * inside ** 2 * (3 - 2 * inside) * np.clip((20 - n) / 6, 0, 1)
    out['Glow'] = flat((1, 1, 1), a * .7)
    y, x = (np.mgrid[0:256, 0:256] + .5 - 128) / 128
    r, t = np.hypot(x, y), np.arctan2(x, -y)
    rays = .75 + .25 * np.sin(t * 9 + np.sin(t * 4) * 2) * np.sin(t * 5 + 1)
    a = np.clip((r - .5) / .09, 0, 1) * np.exp(-(np.clip(r - .57, 0, None) / .17) ** 1.5) * rays * np.clip((1 - r) / .1, 0, 1)
    out['Halo'] = flat((1, 1, 1), a * .8)
    g, a = np.random.default_rng(12), np.zeros((256, 256))
    for _ in range(46):  # drifting sparks, a few of them stars
        q, k, s = g.uniform(0, 2 * np.pi), g.uniform(.64, .94), g.uniform(.9, 2.3)
        dx, dy = (x - k * np.sin(q)) * 128, (y + k * np.cos(q)) * 128
        a = np.maximum(a, g.uniform(.5, 1) * np.exp(-(dx ** 2 + dy ** 2) / (2 * s * s)))
        a = np.maximum(a, .35 * np.exp(-(dx ** 2 + dy ** 2) / (2 * (s * 2.6) ** 2)))
        if s > 1.9:
            a = np.maximum(a, .8 * (np.exp(-abs(dx) / 5 - dy ** 2 / 1.2) + np.exp(-abs(dy) / 5 - dx ** 2 / 1.2)) * (np.hypot(dx, dy) < 14))
    out['Sparks'] = flat((1, 1, 1), a.clip(0, 1) * np.clip((r - .575) / .03, 0, 1))
    g, a = np.random.default_rng(5), np.zeros((256, 256))
    for i in range(13):  # a few faint motes for the small portrait
        q, k, s = (i + g.uniform(-.35, .35)) * 2 * np.pi / 13, g.uniform(.64, .86), g.uniform(.9, 1.5)
        a = np.maximum(a, g.uniform(.2, .42) * np.exp(-(((x - k * np.sin(q)) * 128) ** 2 + ((y + k * np.cos(q)) * 128) ** 2) / (2 * s * s)))
    out['Motes'] = flat((1, 1, 1), a)
    return out


def render_group(th, w, group):
    """w: the theme's Wrap recipe from themes/wraps.py."""
    if group == 'small':
        b = render_border(th, w.rail)
        d = dict(buttonBorder=b, buttonBackdrop=backdrop(th), buttonHover=hover(th, b), buttonPressed=pressed(th, b),
                 buttonGlow=glow(th, b), barPlate=plate(th, 512, 128, 32, 16, .78, 9, w.rail),
                 windowPanel=plate(th, 256, 256, 48, 27, 1.25, 8), windowHeader=header(th),
                 frameBorder=plate(th, 256, 256, 48, 27, 1.25, 8, w.rail, True))
    elif group == 'smoke':
        s, seed = SmokeOnly('bar'), zlib.crc32(th.id.encode()) % 100000
        w.wrap(s)
        d = dict(barSmoke=strip_smoke(s.fogs, seed), minimapSmoke=ring_smoke(s.fogs, seed))
    elif group == 'caps':
        d = dict(barCaps=render_caps(w.cap, th.id), minimapFlanks=flanks(w.cap, th.id))
    elif group == 'crown':
        d = dict(minimapCrown=crown(th, w))
    elif group == 'portrait':
        d = dict(portraitRing=portrait(th, w))
    elif group == 'signs':
        d = dict(minimapSigils=sigils(th))
    else:
        s = Surface(th, group)
        w.wrap(s)
        if group == 'ring':
            w.crest(s)
            d = dict(zip(('minimapRing', 'minimapOrnament'), s.finish()))
        else:
            d = dict(zip(('barBack', 'barFront'), s.finish()))
    return {k: v if k == 'barSmoke' else bleed(v) for k, v in d.items()}