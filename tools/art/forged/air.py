"""Soft smoke and fog around bars, frames and the minimap. The colors and what floats in it are those of the way home
(Skins/Homeward.lua), so that all effects of a specialization belong together."""
import re
from functools import lru_cache
import numpy as np
from scipy import ndimage as ndi
from build import ROOT
from pyart.wrap import fbm

sm = lambda t: (lambda q: q * q * (3 - 2 * q))(np.clip(t, 0, 1))


@lru_cache(None)
def looks():
    text, out, token = (ROOT / 'Skins/Homeward.lua').read_text('utf-8'), {}, None
    for line in text[text.index('local LOOKS'):text.index('Home.LOOKS')].splitlines():
        head = re.match(r'\t([A-Z]+) = \{ first', line); own = re.match(r'\t\t([A-Z]+) = \{ "(\w+)", air = "(\w+)", \{ ([^}]*) \}, \{ ([^}]*) \}, weather = "(\w+)", color = \{ ([^}]*) \}', line)
        if head: token = head[1]
        if own: c = lambda i: np.array([float(x) for x in own[i].split(',')], np.float32); out[f'{token}_{own[1]}'] = own[3], c(4), c(5), own[6], c(7)
    assert len(out) == 27, len(out); return out


def cloud(x, y, seed, wrap, curl, long):
    """Smoke, 0 to 1: noise that is pushed about by other noise, stretched along the edge. curl: how much it turns"""
    a, b = fbm(x, y, 58, 58, seed, wrap), fbm(x, y, 58, 58, seed + 1, wrap); n = fbm(x + a * curl, y + b * curl, 74 * long, 46, seed + 2, wrap, 5)
    fine = 1 - np.abs(fbm(x + a * curl * 1.4, y + b * curl * 1.4, 64 * long, 30, seed + 3, wrap, 4)) * 2.4
    return np.clip(.46 + .62 * n, 0, 1), np.clip(fine, 0, 1)


def points(w, h, seed, kind):
    """Snow, embers, motes and fine rain in a strip that repeats along its length"""
    g = np.random.default_rng(seed); o = np.zeros((h, w), np.float32); n = {'Snow': 46, 'Embers': 22, 'Rain': 26, 'Dust': 24}[kind]; y, x = np.mgrid[:h, :w].astype(np.float32)
    for _ in range(n):
        cx, cy, r, k = g.uniform(0, w), 24 + (h - 40) * g.beta(2.4, 1.6), g.uniform(.8, 2.1 if kind == 'Snow' else 1.6), g.uniform(.35, 1); dx = (x - cx + w / 2) % w - w / 2; dy = y - cy
        o = np.maximum(o, k * (np.exp(-(((dx + dy * .16) / .8) ** 2 + (dy / 6) ** 2)) * .6 if kind == 'Rain' else np.exp(-(dx * dx + dy * dy) / (r * r)) + (.22 * np.exp(-(dx * dx + dy * dy) / (r * r * 9)) if kind == 'Embers' else 0)))
    return np.clip(o, 0, 1)


def pictures(look, colors, seed, old):
    base, jewel = (np.array(colors[i], np.float32) for i in (1, 3)); own = looks().get(look)
    kind, first, second, weather, spark = own or ('Fog', base / base.max() * .5, base / base.max() * .34, 'Dust', jewel)
    curl, long, k = (30, 1.0, 1.) if kind == 'Smoke' else (13, 1.7, .86); w, h = 512, 128; y, x = np.mgrid[:h, :w].astype(np.float32) + .5; far = y + 0; rows = []
    for row in (0, 1):
        body, wisp = cloud(x, y, seed * 7 + row * 40, (w, 4096), curl, long); up = 20 + 34 * np.clip(fbm(x, x * 0, 90, 90, seed + row, (w, 4096)) * .5 + .5, 0, 1)
        shape = sm((far - up) / 42) * sm((122 - far) / 16)
        if row == 0: alpha, c = shape * (.16 + .74 * body) * k * .82, second + (first - second) * body[..., None]
        else:
            p = points(w, h, seed, weather) * sm((far - 14) / 20) * sm((112 - far) / 14); a = shape * np.clip(wisp - .38, 0, 1) * .62 * k
            alpha = np.maximum(a, p * .9); c = np.where((p * .9 > a)[..., None], spark, first * 1.12 + .03)
        rows.append(np.dstack([np.clip(c, 0, 1), alpha]))
    out = dict(BarSmoke=np.concatenate(rows).astype(np.float32))
    if old is not None:  # as far from the middle as before
        y, x = np.mgrid[:256, :256] - 127.5; r = np.hypot(x, y); a = old[..., 3]; ring = np.bincount(r.astype(int).ravel(), a.ravel()) / np.maximum(np.bincount(r.astype(int).ravel()), 1)
        ring = ndi.gaussian_filter1d(ring, 5); top = np.argmax(ring[:128]); shape = np.exp(-((r - top) / (17 if top else 60)) ** 2) * sm((126 - r) / 12)
        body, wisp = cloud(x + 200, y + 200, seed * 7 + 90, None, curl, 1.); alpha = shape * np.clip(.1 + .62 * body + .3 * np.clip(wisp - .4, 0, 1), 0, 1) * k * .85
        out['MinimapSmoke'] = np.dstack([second + (first - second) * body[..., None], alpha]).astype(np.float32)
    return out
