"""Takes the hardness out of a finished picture: fine contrast and glints are turned down, while the outline and the
average color of every part stay. for_file knows how much each kind of picture of the addon takes."""
import numpy as np
from PIL import Image

STRETCH = dict(BarPlate=32, WindowPanel=48, FrameBorder=48)  # the game stretches these between corners of this size


def direct(a, s):
    r = int(3 * s + 1)
    k = np.exp(-np.arange(-r, r + 1) ** 2 / (2 * s * s)).astype(np.float32)
    k /= k.sum()
    for ax in (0, 1):
        p = np.pad(a, [(r, r) if i == ax else (0, 0) for i in range(3)], mode='edge')
        n = a.shape[ax]
        a = np.zeros_like(a)
        for j, w in enumerate(k):
            a += w * (p[j:j + n] if ax == 0 else p[:, j:j + n])
    return a


def blur(a, s):
    a = np.asarray(a, np.float32)
    h, w, c = a.shape
    if s < 2.5 or h % 4 or w % 4:
        return direct(a, s)
    f = 4 if s > 5 else 2
    b = direct(a.reshape(h // f, f, w // f, f, c).mean((1, 3)), s / f)  # a wide blur needs no fine pixels
    return np.dstack([np.asarray(Image.fromarray(b[..., i], 'F').resize((w, h), Image.BILINEAR)) for i in range(c)])


def soften(im, keep=.52, s=1.5, glint=.55, color=1):
    a = np.asarray(im.convert('RGBA')).astype(np.float32) / 255
    A, c = a[..., 3:], a[..., :3]
    if color != 1:
        y = c @ np.array([.2126, .7152, .0722], np.float32)
        c = np.clip(y[..., None] + (c - y[..., None]) * color, 0, 1)
    pre = lambda q: np.dstack([q * A, A])
    low = lambda b: b[..., :3] / np.maximum(b[..., 3:], 1e-3)
    P = pre(c)
    l, w = low(blur(P, s)), low(blur(P, s * 3.2))
    d = c - l
    out = l + d * np.where(d > 0, keep * .85, keep)  # fine lines and grain
    m = (out - w).max(-1, keepdims=True)
    out -= np.maximum(m - .16, 0) * glint  # glints far above their surroundings
    out += low(blur(P, s * 4)) - low(blur(pre(out), s * 4))  # the color of every part stays
    out = np.clip(out, 0, 1)
    out *= (c * A).sum((0, 1)) / np.maximum((out * A).sum((0, 1)), 1e-6)
    alpha = A * .55 + np.minimum(blur(A, .55), A) * .45  # a little softer edge, never larger
    a = np.dstack([np.where(A > 0, out, a[..., :3]), alpha])
    return Image.fromarray(np.uint8(np.clip(a, 0, 1) * 255 + .5), 'RGBA')


def even(im, g):
    """A picture that the game stretches between its corners: every stretched line keeps one color."""
    a = np.asarray(im).astype(np.float32).copy()
    h, w = a.shape[:2]
    for q, n in ((a[:g], w), (a[h - g:], w), (a[:, :g].transpose(1, 0, 2), h), (a[:, w - g:].transpose(1, 0, 2), h)):
        m = q[:, g:n - g].mean(1, keepdims=True)
        x = np.arange(n)[None, :, None]
        out = np.clip(np.maximum(g - x, x - (n - g - 1)) / 8, 0, 1)
        q[:] = m * (1 - out) + q * out  # joins the corner softly
    return Image.fromarray(np.uint8(a + .5), 'RGBA')


def for_file(name, im):
    if name in ('ButtonBorder', 'PadButton', 'ButtonHover', 'ButtonPressed'):  # thin, and seen all day: they stay apart
        return soften(im, .8, .8, .2, 1.18)
    if name in ('BarBack', 'BarFront', 'PadWrap'):  # shown larger than drawn
        return soften(im, .45, 2, .6)
    if name in STRETCH:
        return even(soften(im), STRETCH[name])
    return soften(im, .66, .9, .35) if min(im.size) <= 128 else soften(im)
