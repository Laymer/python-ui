"""White marks for the quest tracker and the guide on the minimap, colored in the game. The dark edge stays dark."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = 8  # drawn so much larger


def picture(w, h, layers):
    """layers: (points of a polygon in pixels of the picture, brightness). A dark edge lies around the first ones."""
    im = np.zeros((h * N, w * N, 2), np.float32)
    for points, light, edge in layers:
        m = Image.new('L', (w * N, h * N))
        d, p = ImageDraw.Draw(m), [(x * N, y * N) for x, y in points]
        d.polygon(p, fill=255)
        if edge:
            d.line(p + p[:2], fill=255, width=round(2 * edge * N), joint='curve')
        a = np.asarray(m, np.float32) / 255
        im[..., 0] = im[..., 0] * (1 - a) + a * light
        im[..., 1] = np.maximum(im[..., 1], a)
    c, a = (np.asarray(Image.fromarray(q).resize((w, h), Image.BOX)) for q in (im[..., 0], im[..., 1]))
    v = np.where(a > 0, c / np.maximum(a, 1e-6), 1)  # the color of the edge pixels is not darkened by what is not there
    return np.dstack([v, v, v, a]).clip(0, 1)


def circle(x, y, r):
    t = np.linspace(0, 2 * np.pi, 120, endpoint=False)
    return list(zip(x + r * np.cos(t), y + r * np.sin(t)))


def shared():
    out, c = {}, 64
    # 12 units on the map: an arrow with a hollow back, up
    k = 128 / 12
    p = [(c, c - 4.2 * k), (c + 4.4 * k, c + 1.6 * k), (c + 4 * k, c + 3.6 * k), (c, c - .6 * k), (c - 4 * k, c + 3.6 * k), (c - 4.4 * k, c + 1.6 * k)]
    out['QuestChevron'] = picture(128, 128, [(p, .04, .8 * k), (p, 1, 0)])
    # 32 units: a round plate with a small tip, up
    k = 128 / 32
    tip = [(c, c - 13 * k), (c + 6.4 * k, c - 4 * k), (c - 6.4 * k, c - 4 * k)]
    rim, inner = circle(c, c, 7.6 * k), circle(c, c, 6 * k)
    out['QuestNumber'] = picture(128, 128, [(tip, .04, 1.2 * k), (rim, .04, 1.2 * k), (tip, 1, 0), (rim, 1, 0), (inner, .06, 0)])
    # 40 units: four corners that point to the middle
    k, parts = 128 / 40, []
    for a in np.radians([45, 135, 225, 315]):
        f = lambda r, w: (c + (r * np.sin(a) + w * np.cos(a)) * k, c + (-r * np.cos(a) + w * np.sin(a)) * k)
        parts.append([f(8.5, 0), f(15.5, 3.6), f(15.5, -3.6)])
    out['QuestMark'] = picture(128, 128, [(p, .04, 1.1 * k) for p in parts] + [(p, 1, 0) for p in parts])
    # The world map: a stop of the route, a dot of the way that is done, the gate of a dungeon, the ground of a name
    k = 128 / 32
    out['MapStop'] = picture(128, 128, [(circle(c, c, 13 * k), .04, 1.4 * k), (circle(c, c, 13 * k), 1, 0), (circle(c, c, 10.2 * k), .06, 0)])
    k = 64 / 12
    out['MapDot'] = picture(64, 64, [(circle(32, 32, 4.8 * k), .04, 0), (circle(32, 32, 3.4 * k), 1, 0)])
    k = 128 / 32

    def gate(r, low):
        t = np.linspace(np.pi, 2 * np.pi, 40)
        return list(zip(c + r * k * np.cos(t), c - 1.5 * k + r * k * np.sin(t))) + [(c + r * k, c + low * k), (c - r * k, c + low * k)]
    bars = [([(c + (x - .55) * k, c - 7 * k), (c + (x + .55) * k, c - 7 * k), (c + (x + .55) * k, c + 10 * k), (c + (x - .55) * k, c + 10 * k)], .62, 0) for x in (-2.6, 0, 2.6)]
    out['MapGate'] = picture(128, 128, [(gate(10, 11), .04, 1.3 * k), (gate(10, 11), 1, 0), (gate(6.4, 11), .05, 0)] + bars)
    m = Image.new('L', (256, 256))
    ImageDraw.Draw(m).rounded_rectangle([4, 4, 251, 251], 56, fill=255)
    a = np.asarray(m.resize((64, 64), Image.BOX), np.float32) / 255
    out['MapPlate'] = np.dstack([np.ones((64, 64, 3)), a])
    # Four small signs: shield, bag, skull, arrow
    def sign(x, y, layers):
        k, x, y = 64 / 16, x * 64 + 32, y * 64 + 32
        return [([(x + a * k, y + b * k) for a, b in p], light, edge * k) for p, light, edge in layers]
    oval = lambda x, y, r: circle(x, y, r)
    shield = [(-4.8, -5), (0, -6.6), (4.8, -5), (4.5, .8), (2.6, 4), (0, 6.2), (-2.6, 4), (-4.5, .8)]
    sack = [(-5.2, -2), (-4.2, -3), (4.2, -3), (5.2, -2), (5.6, 4.6), (4.6, 5.8), (-4.6, 5.8), (-5.6, 4.6)]
    strap = [(-3.3, -2.6), (-3.3, -4.6), (-2, -6.4), (2, -6.4), (3.3, -4.6), (3.3, -2.6), (1.7, -2.6), (1.7, -4), (1, -4.8), (-1, -4.8), (-1.7, -4), (-1.7, -2.6)]
    jaw = [(-3, 1), (3, 1), (2.7, 6), (-2.7, 6)]
    up = [(0, -6.6), (6, -.2), (2.5, -.2), (2.5, 5.8), (-2.5, 5.8), (-2.5, -.2), (-6, -.2)]
    slit = lambda x: [(x - .35, 3.6), (x + .35, 3.6), (x + .35, 6), (x - .35, 6)]
    out['MapSigns'] = picture(128, 128,
        sign(0, 0, [(shield, .04, .9), (shield, 1, 0)])
        + sign(1, 0, [(strap, .04, .8), (sack, .04, .9), (strap, 1, 0), (sack, 1, 0), ([(-5.2, .2), (5.2, .2), (5.2, .9), (-5.2, .9)], .3, 0)])
        + sign(0, 1, [(oval(0, -1.2, 5.4), .04, .9), (jaw, .04, .9), (oval(0, -1.2, 5.4), 1, 0), (jaw, 1, 0), (oval(-2.2, -.9, 1.5), .05, 0), (oval(2.2, -.9, 1.5), .05, 0), (slit(-1), .1, 0), (slit(1), .1, 0)])
        + sign(1, 1, [(up, .04, 1), (up, 1, 0)]))
    # The bar above the minimap: a magnifier, and a page of the calendar with its band
    box = lambda x, y, X, Y: [(x, y), (X, y), (X, Y), (x, Y)]
    grip = [(1.4, 2.8), (2.8, 1.4), (6.6, 5.2), (5.2, 6.6)]
    page = [(-6, -4.6), (-5.4, -5.2), (5.4, -5.2), (6, -4.6), (6, 5.8), (5.4, 6.4), (-5.4, 6.4), (-6, 5.8)]
    band = [(-6, -4.6), (-5.4, -5.2), (5.4, -5.2), (6, -4.6), (6, -2.2), (-6, -2.2)]
    rings = [box(x - .7, -6.8, x + .7, -4) for x in (-3, 3)]
    out['MapBar'] = picture(128, 128,
        sign(0, 0, [(oval(-1.6, -1.6, 4.7), .04, .9), (grip, .04, .9), (grip, 1, 0), (oval(-1.6, -1.6, 4.7), 1, 0), (oval(-1.6, -1.6, 3), .1, 0)])
        + sign(1, 0, [(page, .04, .9), (page, 1, 0)])
        + sign(0, 1, [(p, .04, .6) for p in rings] + [(band, 1, 0), (box(-6, -2.2, 6, -1.7), .2, 0)] + [(p, 1, 0) for p in rings]))
    # Raid frames: a ring for the whole frame, cut into nine, and a round sign for each kind of debuff
    m = [Image.new('L', (512, 512)) for _ in range(2)]
    for image, reach in zip(m, (8, 22)):
        ImageDraw.Draw(image).rounded_rectangle([reach, reach, 511 - reach, 511 - reach], 60 - reach // 2, outline=255, width=76 if reach == 8 else 48)
    whole, light = (np.asarray(i.resize((128, 128), Image.BOX), np.float32) / 255 for i in m)
    out['RaidRing'] = np.dstack([light, light, light, whole])
    star = [((5 if i % 2 == 0 else 1.8) * np.sin(i * np.pi / 4), -(5 if i % 2 == 0 else 1.8) * np.cos(i * np.pi / 4)) for i in range(8)]
    dark = {
        (0, 0): [(star, .05, 0)],
        (1, 0): [([(-4, -3.7), (4, -3.7), (0, 4.8)], .05, 0)],
        (0, 1): [(oval(a, b, 1.9), .05, 0) for a, b in ((0, -2.6), (-2.5, 1.7), (2.5, 1.7))],
        (1, 1): [(oval(0, 1.6, 2.8), .05, 0), ([(-2.5, .6), (0, -5), (2.5, .6)], .05, 0)],
    }
    out['RaidSigns'] = picture(128, 128, sum((sign(x, y, [(oval(0, 0, 7), .04, .7), (oval(0, 0, 6.7), 1, 0)] + p) for (x, y), p in dark.items()), []))
    # A bar with round ends, lit from above
    y, x = np.mgrid[0:32, 0:128] + .5
    r = np.hypot(np.maximum(np.maximum(16 - x, x - 112), 0), y - 16)
    v = np.interp(y, [0, 6, 14, 32], [1, 1, .86, .5])
    out['QuestBar'] = np.dstack([v, v, v, np.clip(15.5 - r, 0, 1)])
    # The dark ground with a soft edge, cut into nine
    m = Image.new('L', (128, 128))
    ImageDraw.Draw(m).rounded_rectangle([12, 12, 115, 115], 14, fill=255)
    a = np.asarray(m.filter(ImageFilter.GaussianBlur(5)), np.float32) / 255
    out['QuestGround'] = np.dstack([np.ones((128, 128, 3)), a])
    return out
