"""The controller bars of the game with the art of a theme: four groups, the lower one in use.

controller.py OUTDIR [THEME_ID ...]    places everything as PythonUI/Skins/Gamepad.lua does
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from build import WORKERS
from hud import Z, aura, font, shared, tint
from pyart import pad
from pyart.render import rgb
from scene import ability, art, ground, image, paint
from themes import load

# Blizzard_GamepadActionBars: places of the groups, size at rest and in use
GROUPS = [(0, -58), (-195, 0), (195, 0), (0, 58)]
REST, USED = (208, 68), pad.BAR
SMOKE, INSET, OUTSET = .42, 7, 1     # Gamepad.lua
EMPTY = {(1, 2), (1, 6), (2, 3)}     # group, button


def edging(im, A, th, cx, cy, size):
    w, h = size[0] * Z, size[1] * Z
    kx, ky = size[0] / pad.BAR[0], size[1] / pad.BAR[1]
    W, H = pad.COVER[0] * kx * Z, pad.COVER[1] * ky * Z
    p = np.array(rgb(th.colors['primary']))
    paint(im, tint(shared('PadGround'), .03 + .05 * p), cx - W / 2, cy - H / 2, W, H, alpha=.92)
    i = INSET * Z
    aura(im, A, None, cx - w / 2 + i, cy - h / 2 + i, w - 2 * i, h - 2 * i, SMOKE)
    paint(im, A['padWrap'], cx - W / 2, cy - H / 2, W, H)


def buttons(im, A, cx, cy, size, n):
    kx, ky = size[0] / pad.BAR[0], size[1] / pad.BAR[1]
    for b, (x, y) in enumerate(pad.SQUARES + pad.CIRCLES):
        round_ = b > 3
        s = (38 if round_ else 40) * kx * Z
        px, py = cx + x * kx * Z, cy + y * ky * Z
        icon = ability(n * 8 + b).copy()
        q = np.mgrid[0:128, 0:128] / 127
        empty = (n, b) in EMPTY
        if round_:
            icon *= (np.hypot(q[0] - .5, q[1] - .5) < .47)[..., None]
        else:
            icon *= (np.maximum(abs(q[0] - .5), abs(q[1] - .5)) < .45)[..., None]
        if not empty:
            paint(im, icon.astype(np.float32), px - s / 2, py - s / 2, s, s)
        f = s + 2 * OUTSET * Z
        a = A['padButton'][:, :128] if round_ else A['buttonBorder']
        paint(im, a, px - f / 2, py - f / 2, f, f, alpha=.55 if empty else 1)
        if size == USED and b in (1, 5):  # a proc on each shape
            f = s + 12 * Z
            glow = A['padButton'][:, 128:] if round_ else A['buttonGlow']
            paint(im, glow, px - f / 2, py - f / 2, f, f)


def scene(tid, active=3):
    i = next(i for i, t in enumerate(load()) if t.id == tid)
    A, th = art(i), load()[i]
    im = ground(960, 420)
    todo = [(480 + x * Z, 205 + y * Z, USED if n == active else REST) for n, (x, y) in enumerate(GROUPS)]
    for g in todo:  # all of it lies below all buttons
        edging(im, A, th, *g)
    for n, g in enumerate(todo):
        buttons(im, A, *g, n)
    p = image(im)
    ImageDraw.Draw(p).text((14, 10), th.name, fill=(255, 255, 255), font=font('GameFontNormalLarge'))
    return p


def job(a):
    tid, out = a
    scene(tid).save(out / f'{tid}.png')


if __name__ == '__main__':
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    ids = sys.argv[2:] or [t.id for t in load() if t.key != 'DEFAULT']
    with ProcessPoolExecutor(WORKERS) as p:
        list(p.map(job, [(i, out) for i in ids]))
