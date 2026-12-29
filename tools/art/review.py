"""Offline inspection matrix. Usage: review.py OUTDIR [THEME_ID ...]"""
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont

from build import WORKERS, light
import controller
import hud
import scene
from themes import load


def column(images):
    sheet = Image.new('RGB', (max(p.width for p in images), sum(p.height for p in images)), '#171c24')
    y = 0
    for p in images:
        sheet.paste(p, ((sheet.width - p.width) // 2, y))
        y += p.height
    return sheet


def focus(A, theme, out):
    """Assemble close-ups in addition to the native-resolution HUD renders."""
    color = light(theme)
    pair = scene.ground(1220, 400)
    for i in range(2):
        hud.portrait(pair, A, color, 90 + 610 * i, 102, with_dragon=bool(i), Z=2, rage=theme.token == 'WARRIOR')
    scene.image(pair).save(out / 'portrait.png')
    maps = scene.ground(1440, 720)
    for i in range(2):
        scene.minimap(maps, A, 104 + 720 * i, 104, 512, 9, color, crown=bool(i))
    scene.image(maps).save(out / 'minimap.png')
    windows = scene.ground(1630, 820)
    for i in range(3):
        hud.window(windows, A, theme, 25 + i * 540, 20, page=i, Z=2)
    hud.window(windows, A, theme, 565, 710, minimized=True, Z=2)
    scene.image(windows).save(out / 'windows.png')

    slots = scene.ground(960, 200)
    states = ('empty', None, 'buttonHover', 'buttonPressed', 'checked', 'buttonGlow')
    for i, state in enumerate(states):
        scene.button(slots, A, 80 + i * 160, 84, 5, 128 / 45, state, binding=True)
    p = scene.image(slots)
    d = ImageDraw.Draw(p)
    for i, label in enumerate(('Empty', 'Normal', 'Hover', 'Pressed', 'Checked', 'Proc')):
        d.text((80 + 160 * i, 176), label, anchor='mm', fill='white', font=ImageFont.load_default(18))
    p.save(out / 'buttons.png')
    column([controller.scene(theme.id, None), controller.scene(theme.id)]).save(out / 'controller.png')

    # A detached bar uses a nine-slice plate with its own aura, outside the main wrap.
    def main(rows, height):
        joined, (a,) = scene.bars(A, scene.STACK[:rows], [2], (1850, height), (307, height - 115), 2.2)
        assert joined == rows
        return a

    assert scene.layout([(0, 0, 562, 45), (0, 135, 374, 45)], [2], style=A['style'])[0] == 1
    detached = main(1, 625)
    z = 2.2
    x, y = 307, 625 - 115 - 180 * z
    hud.aura(detached, A, color, x - 3 * z, y - 3 * z, 380 * z, 51 * z, .62, Z=z)
    hud.nine(detached, A['barPlate'], 32, x - 8 * z, y - 8 * z, 390 * z, 61 * z, .5 * z)
    for i in range(8):
        scene.button(detached, A, x + (i * 47 + 22.5) * z, y + 22.5 * z, i, z)
    column([scene.image(main(1, 330)), scene.image(main(3, 510)), scene.image(detached)]).save(out / 'bars.png')
    _, (v,) = scene.bars(A, [(0, 0, 1, 12, 1)], [2], (330, 1470), (115, 1353), 2.2)
    scene.image(v).save(out / 'vertical.png')


def review(job):
    tid, root = job
    out = root / tid
    out.mkdir(parents=True, exist_ok=True)
    i = next(i for i, t in enumerate(load()) if t.id == tid)
    focus(scene.art(i), load()[i], out)
    for height in (1080, 1440, 2160):
        for scale in (.64, .8, 1):
            p = hud.hud(tid, size=(height * 16 // 9, height), ui_scale=scale, with_dragon=False)
            p.save(out / f'{height}p-{scale}.png')
    hud.hud(tid, opened=True).save(out / 'open-dragon.png')
    scene.animate((tid, out))
    (out / f'{tid}.gif').replace(out / 'motion.gif')
    return tid


if __name__ == '__main__':
    ids = sys.argv[2:] or [t.id for t in load(['warrior']) if t.key != 'DEFAULT']
    with ProcessPoolExecutor(min(3, WORKERS)) as pool:
        for tid in pool.map(review, [(tid, Path(sys.argv[1])) for tid in ids]):
            print(tid, 'done')
