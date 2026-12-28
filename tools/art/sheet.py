"""Preview sheets from the built TGA files: sheet.py OUTDIR"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from build import ROOT, WORKERS, cap, folder
from pyart.kit import KEYS
from pyart.render import rgb
from pyart.wrap import BAR, CAP_EDGE, HH, HW, P, PITCH
from themes import load
from themes.wraps import WRAPS

ALL = load()
W, H = 330, 560


def comp(im, a, x, y, size=None, add=False, flt=Image.BILINEAR):
    if size:
        a = a.resize(size, flt)
    if not add:
        im.paste(a, (x, y), a)
        return
    b = im.crop((x, y, x + a.width, y + a.height))
    s, d = np.asarray(a, float) / 255, np.asarray(b, float) / 255
    im.paste(Image.fromarray((np.clip(d + s[..., :3] * s[..., 3:], 0, 1) * 255).astype(np.uint8)), (x, y))


def nine(a, m, w, h, k=1.0):
    """Nine-slice with margins drawn at k times their texture size."""
    n = round(m * k)
    out = Image.new('RGBA', (w, h))
    X, Y = (0, m, a.width - m, a.width), (0, m, a.height - m, a.height)
    U, V = (0, n, w - n, w), (0, n, h - n, h)
    for i in range(3):
        for j in range(3):
            c = a.crop((X[i], Y[j], X[i + 1], Y[j + 1])).resize((U[i + 1] - U[i], V[j + 1] - V[j]), Image.BILINEAR)
            out.paste(c, (U[i], V[j]))
    return out


def tile(i, k=1.0):
    t = ALL[i]
    A = {q: Image.open(ROOT / folder(t) / f'{cap(q)}.tga').convert('RGBA') for q in KEYS}
    s = lambda v: max(1, round(v * k))
    y, x = np.mgrid[0:s(H), 0:s(W)] / k
    v = .5 + .5 * np.sin(x / 37 + np.sin(y / 29)) * np.cos(y / 41)
    bg = np.stack([52 + 34 * v, 66 + 38 * v, 44 + 22 * v], 2)
    im = Image.fromarray(bg.astype(np.uint8))
    d = ImageDraw.Draw(im)
    c, r = s(165), 184 * 300 / 512
    d.ellipse([c - s(r) - 1, s(152) - s(r) - 1, c + s(r) + 1, s(152) + s(r) + 1], fill=(96, 122, 74))
    comp(im, A['minimapRing'], s(15), s(2), (s(300), s(300)))
    comp(im, A['minimapOrnament'], s(15), s(2), (s(300), s(300)))
    comp(im, nine(A['barPlate'], 32, s(322), s(92), .75 * k), s(4), s(304))
    for n in range(4):
        x0, y0, z = 20 + n * 75, 316, 66
        o = z * 20 / 88
        full, pos = (s(z * 128 / 88),) * 2, (s(x0 - o), s(y0 - o))
        comp(im, A['buttonBackdrop'], *pos, full)
        g = np.mgrid[0:s(z), 0:s(z)] / s(z)
        icon = np.stack([90 + 90 * g[0], 70 + 60 * g[1], 110 - 40 * g[0]], 2)
        im.paste(Image.fromarray(icon.astype(np.uint8)), (s(x0), s(y0)))
        comp(im, A['buttonBorder'], *pos, full)
        if n:
            comp(im, A[('', 'buttonHover', 'buttonPressed', 'buttonGlow')[n]], *pos, full, add=n != 2)
    comp(im, nine(A['windowPanel'], 48, s(290), s(150), .8 * k), s(20), s(406))
    comp(im, A['windowHeader'], s(33), s(398), (s(264), s(33)))
    f = ImageFont.load_default(max(7, s(13)))
    tx = tuple(int(q * 255) for q in rgb(t.colors['text']))
    for n, q in enumerate(('Stat one  120', 'Stat two  95', 'Stat three  40')):
        d.text((s(62), s(448 + n * 21)), f'{n + 1}. {q}', fill=tx, font=f)
    return i, im


def cvd(im, m):
    a = np.asarray(im, float) / 255
    a = np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4) @ np.array(m).T
    a = a.clip(0, 1)
    return Image.fromarray((np.where(a <= .0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - .055) * 255).astype(np.uint8))


CVD = {  # Machado et al. 2009, full severity
    'protan': [[.152286, 1.052583, -.204868], [.114503, .786281, .099216], [-.003882, -.048116, 1.051998]],
    'deutan': [[.367322, .860646, -.227968], [.280085, .672501, .047413], [-.011820, .042940, .968881]],
    'tritan': [[1.255528, -.076749, -.178779], [-.078411, .930809, .147602], [.004733, .691367, .303900]]}


def strip(a, n):
    """The main bar for n buttons in one row, put together like PythonUI/Skins/BarWrap.lua does."""
    if a.size != BAR:
        a = a.resize(BAR, Image.BILINEAR)
    x0, x1, y0, y1 = BAR[0] / 2 - P / 2, BAR[0] / 2 + P / 2, BAR[1] / 2 - PITCH / 2, BAR[1] / 2 + PITCH / 2
    count = max(1, round((n - 2) / 5))
    step = (n - 2) * PITCH / count
    out = Image.new('RGBA', (round(2 * x0 + (n - 2) * PITCH), round(2 * y0)))
    columns = [((0, x0), 0, x0)] + [((x0, x1), x0 + i * step, step) for i in range(count)] + [((x1, BAR[0]), x0 + count * step, x0)]
    for sy, dy in (((0, y0), 0), ((y1, BAR[1]), y0)):
        top, bottom = round(dy), round(dy + sy[1] - sy[0])
        for sx, dx, w in columns:
            left, right = round(dx), round(dx + w)
            out.paste(a.resize((right - left, bottom - top), Image.BILINEAR, (sx[0], sy[0], sx[1], sy[1])), (left, top))
    return out


def bar_tile(i, n=12):
    t = ALL[i]
    A = {q: Image.open(ROOT / folder(t) / f'{cap(q)}.tga').convert('RGBA') for q in KEYS}
    w, h = round(BAR[0] + (n - 7) * PITCH) + 30, 690
    y, x = np.mgrid[0:h, 0:w]
    v = .5 + .5 * np.sin(x / 57 + np.sin(y / 49)) * np.cos(y / 61)
    im = Image.fromarray(np.stack([72 + 40 * v, 84 + 42 * v, 62 + 28 * v], 2).astype(np.uint8))
    ox, oy = 15, 345
    ex, ey = ox + BAR[0] / 2 - HW, oy + BAR[1] / 2 - HH
    s, z = round(52 * PITCH / 47), round(35.75 * PITCH / 47)

    def button(x, y, b):
        comp(im, A['buttonBackdrop'], x, y, (s, s))
        g = np.mgrid[0:z, 0:z] / z
        icon = np.stack([60 + 90 * g[0] + 12 * (b % 5), 50 + 60 * g[1] + 9 * (b % 4), 100 - 40 * g[0]], 2)
        im.paste(Image.fromarray(icon.astype(np.uint8)), (x + (s - z) // 2, y + (s - z) // 2))
        comp(im, A['buttonBorder'], x, y, (s, s))
    comp(im, strip(A['barBack'], n), ox, oy)
    for b in range(n):
        button(round(ex + (b + .5) * PITCH - s / 2), round(ey + PITCH / 2 - s / 2), b)
    comp(im, strip(A['barFront'], n), ox, oy)
    cy = round(ey + PITCH / 2 - 128)
    comp(im, A['barCaps'].crop((0, 0, 256, 256)), round(ex - CAP_EDGE), cy)
    comp(im, A['barCaps'].crop((256, 0, 512, 256)), round(ex + n * PITCH - 256 + CAP_EDGE), cy)
    smoky = WRAPS[t.id].smoky
    m = strip(A['barMotion'], n)
    m.putalpha(m.getchannel('A').point(lambda v: round(v * (.55 if smoky else .3))))  # middle of the movement
    comp(im, m, ox, oy, add=not smoky)
    for q in ('minimapRing', 'minimapOrnament'):
        comp(im, A[q], 30, 0, (430, 430), flt=Image.LANCZOS)
    comp(im, nine(A['barPlate'], 32, 460, 150), 850, 130)
    for b, q in enumerate(('', 'buttonHover', 'buttonPressed', 'buttonGlow')):
        x0 = 873 + round(b * PITCH)
        button(x0, 148, b)
        if q:
            comp(im, A[q], x0, 148, (s, s), add=b != 2)
    return im.resize((w // 2, h // 2), Image.LANCZOS)


def job(a):
    return a[1], tile(*a) if a[1] else (a[0], bar_tile(a[0]))


if __name__ == '__main__':
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    # Real sizes at 1080p: 198-unit minimap, 45-unit buttons, 1080 / 768 pixels per unit, times UI scale.
    real = {u: 198 * 1080 / 768 * u / (300 * 368 / 512) for u in (.64, .8, 1)}
    spec = [i for i, t in enumerate(ALL) if t.key != 'DEFAULT']
    dflt = [i for i, t in enumerate(ALL) if t.key == 'DEFAULT']
    with ProcessPoolExecutor(WORKERS) as p:
        got = list(p.map(job, [(i, k) for k in (0, 1.0) for i in range(len(ALL))] + [(i, k) for k in real.values() for i in spec]))
    T = {(k, r[0]): r[1] for k, r in got}

    def sheet(ids, k, name, label, rows=3):
        w, h = T[k, ids[0]].size
        cols = -(-len(ids) // rows)
        im = Image.new('RGB', (cols * (w + 6), rows * (h + 22)), (24, 24, 26))
        d = ImageDraw.Draw(im)
        for n, i in enumerate(ids):
            x, y = n // rows * (w + 6), n % rows * (h + 22)
            im.paste(T[k, i], (x, y + 20))
            if label:
                d.text((x + 4, y + 2), f'{ALL[i].token.title()} - {ALL[i].name}', fill='white', font=ImageFont.load_default(14))
        im.save(out / name)
        return im
    sheet(spec, 0, 'C_bars.png', True, 9)
    sheet(dflt, 0, 'C_bars_defaults.png', True, 3)
    a = sheet(spec, 1.0, 'B_labels.png', True)
    n = sheet(spec, 1.0, 'B_nolabels.png', False)
    sheet(dflt, 1.0, 'B_defaults.png', True, 2)
    for u, k in real.items():
        sheet(spec, k, f'B_1080p_scale{u}.png', False)
    q = n.resize((n.width // 2, n.height // 2), Image.LANCZOS)
    v = Image.new('RGB', (q.width * 2, q.height * 2))
    for j, z in enumerate([cvd(q, m) for m in CVD.values()] + [q.convert('L').convert('RGB')]):
        v.paste(z, (j % 2 * q.width, j // 2 * q.height))
    v.save(out / 'B_colorblind.png')
    print('done')
