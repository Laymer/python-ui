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
