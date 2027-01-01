"""The landscapes of the book "Your Legend": one for every zone, dungeon and specialization, no two the same.

    python scenes.py OUT [NAME ...]     writes OUT/<Name>.blp (1024 x 512, DXT1); see also cards.py
"""
import os
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
sys.path[:0] = [str(Path(__file__).resolve().parent), str(Path(__file__).resolve().parents[1])]
import numpy as np
from scipy import ndimage as ndi
import marks
from PIL import Image, ImageDraw
from land import fractal, land
from weather import blp

W, H = 1024, 512
# name: landscape, tint, brightness, what stands in front (arch: masonry, cave: rock, none)
ZONES = {
    'ElwynnForest': ('forest', '#fff8e0', 1.05), 'DunMorogh': ('snow', '#f0f6ff', .95), 'Teldrassil': ('grove', '#f0c8f0', 1.5), 'ZephrasIsle': ('coast', '#e0fff4', 1.0), 'Durotar': ('desert', '#ffb088', .95),
    'Mulgore': ('gold', '#e8ffd0', 1.0), 'TirisfalGlades': ('dusk', '#a8c0a0', .75), 'Westfall': ('plains', '#fff0c0', 1.05), 'LochModan': ('coast', '#d8e8d8', .9), 'Darkshore': ('coast', '#8c98c8', .62),
    'TheBarrens': ('plains', '#ffd8a0', .95), 'SilverpineForest': ('night', '#b0d0c8', 1.45), 'RedridgeMountains': ('gold', '#ffc0a0', .9), 'StonetalonMountains': ('desert', '#d8e0b0', .8), 'Duskwood': ('night', '#b8b4e8', 1.5),
    'Ashenvale': ('arcane', '#c8d8ff', .95), 'Wetlands': ('grove', '#d8ffc8', 1.05), 'HillsbradFoothills': ('forest', '#f0f0c8', .9), 'ThousandNeedles': ('desert', '#ffd0b0', 1.02), 'AlteracMountains': ('snow', '#c8d8f0', .78),
    'ArathiHighlands': ('gold', '#f8f0c0', .82), 'Desolace': ('desert', '#b8b0b8', .72), 'StranglethornVale': ('forest', '#c0ffb0', .85), 'DustwallowMarsh': ('grove', '#d0d8a0', .85), 'Badlands': ('desert', '#ff9c70', .85),
    'SwampOfSorrows': ('grove', '#b0c890', .75), 'Feralas': ('forest', '#a8f0a0', 1.0), 'TheHinterlands': ('gold', '#c8e8b0', .9), 'Tanaris': ('desert', '#fff4c8', 1.12), 'SearingGorge': ('fire', '#ffc8a0', 1.0),
    'Azshara': ('gold', '#ffb080', 1.0), 'Felwood': ('fel', '#e0ffb0', 1.05), 'UnGoroCrater': ('forest', '#ffe8a0', .95), 'BlastedLands': ('desert', '#ff7058', .7), 'BurningSteppes': ('fire', '#ff9c80', 1.15),
    'WesternPlaguelands': ('dusk', '#e8d088', .8), 'EasternPlaguelands': ('fel', '#ffb070', .95), 'Winterspring': ('snow', '#d8d0ff', 1.0), 'Silithus': ('desert', '#e8c0e0', .78), 'Riverglades': ('coast', '#f0ffc8', 1.05),
}
DUNGEONS = {
    'D33': ('night', '#a8b0d8', 1.4, 'arch'), 'D34': ('fire', '#b0b8c8', 1.3, 'arch'), 'D36': ('coast', '#c8a878', .6, 'cave'), 'D43': ('grove', '#b0ffb8', 1.3, 'cave'), 'D47': ('dusk', '#e0b8a0', .85, 'cave'),
    'D48': ('coast', '#6890c8', .7, 'arch'), 'D70': ('desert', '#e8b880', .7, 'arch'), 'D90': ('fel', '#c8ffa8', 1.25, 'arch'), 'D109': ('grove', '#a0e0a0', 1.2, 'arch'), 'D129': ('night', '#e0c0b0', 1.5, 'cave'),
    'D189': ('dusk', '#ff9890', .9, 'arch'), 'D209': ('desert', '#ffe0a0', .95, 'arch'), 'D229': ('fire', '#ff8868', 1.25, 'arch'), 'D230': ('fire', '#ffb078', 1.4, 'arch'), 'D249': ('fire', '#d0a0a0', 1.3, 'cave'),
    'D289': ('night', '#90e0c0', 1.45, 'arch'), 'D309': ('forest', '#a8d898', .65, 'arch'), 'D329': ('fire', '#ffc090', 1.5, 'arch'), 'D349': ('arcane', '#d8b0ff', 1.1, 'cave'), 'D389': ('fire', '#ffa060', 1.35, 'cave'),
    'D409': ('fire', '#ffd080', 1.7, 'cave'), 'D429': ('arcane', '#c0e8c8', .95, 'arch'), 'D469': ('dusk', '#ff8080', .75, 'arch'), 'D509': ('desert', '#d8b0a0', .8, 'arch'), 'D531': ('desert', '#a890d8', .62, 'cave'),
    'D533': ('snow', '#90b8b0', .6, 'arch'), 'Deep': ('night', '#c0c0d0', 1.35, 'cave'),
}
PATHS = {
    'WarriorArms': ('plains', '#f0b0a0', .85), 'WarriorFury': ('fire', '#ff9080', 1.2), 'WarriorProtection': ('snow', '#b0c8e8', .85), 'PaladinHoly': ('gold', '#fff0c0', 1.15), 'PaladinProtection': ('coast', '#b8d0ff', .95), 'PaladinRetribution': ('dusk', '#ffb0a0', 1.0),
    'HunterBeastmastery': ('plains', '#e8c890', .8), 'HunterMarksmanship': ('coast', '#b0e8f0', .85), 'HunterSurvival': ('forest', '#d8d890', .75), 'RogueAssassination': ('fel', '#b8f0b0', .8), 'RogueCombat': ('coast', '#ffd8a0', .8), 'RogueSubtlety': ('night', '#d8a0a8', 1.05),
    'PriestDiscipline': ('snow', '#dcd0ff', .95), 'PriestHoly': ('gold', '#fffff0', 1.2), 'PriestShadow': ('arcane', '#9078e8', .7), 'ShamanElemental': ('coast', '#7098e0', .65), 'ShamanEnhancement': ('desert', '#ffa878', .8), 'ShamanRestoration': ('coast', '#90f0e8', .9),
    'MageArcane': ('arcane', '#f0b8ff', 1.0), 'MageFire': ('fire', '#ffc060', 1.5), 'MageFrost': ('snow', '#b0dcff', 1.0), 'WarlockAffliction': ('night', '#d090e8', 1.1), 'WarlockDemonology': ('fel', '#b8ff80', 1.2), 'WarlockDestruction': ('fire', '#ff7050', 1.35),
    'DruidBalance': ('night', '#a8c0ff', 1.8), 'DruidFeral': ('dusk', '#ffc080', .85), 'DruidRestoration': ('grove', '#b0ffc0', 1.45),
}
OTHERS = {'Battle': ('plains', '#e0a090', .75), 'Treasure': ('coast', '#ffcf80', .85), 'Start': ('dusk', '#ffd8b0', 1.0)}
ALL = {**ZONES, **DUNGEONS, **PATHS, **OTHERS}
# what stands there (marks.py)
MARKS = dict(ElwynnForest='castle', DunMorogh='forge', Teldrassil='tree', ZephrasIsle='lighthouse', Durotar='totem', Mulgore='tents', TirisfalGlades='graves', Westfall='windmill', LochModan='bridge', Darkshore='ruins', TheBarrens='bones', SilverpineForest='castle', RedridgeMountains='bridge', StonetalonMountains='spires', Duskwood='graves', Ashenvale='tree', Wetlands='tower', HillsbradFoothills='farm', ThousandNeedles='spires', AlteracMountains='castle', ArathiHighlands='tower', Desolace='bones', StranglethornVale='pyramid', DustwallowMarsh='dead', Badlands='obelisk', SwampOfSorrows='pyramid', Feralas='ruins', TheHinterlands='pyramid', Tanaris='dome', SearingGorge='forge', Azshara='ruins', Felwood='mushrooms', UnGoroCrater='crystals', BlastedLands='portal', BurningSteppes='volcano', WesternPlaguelands='farm', EasternPlaguelands='mushrooms', Winterspring='tree', Silithus='obelisk', Riverglades='dock', D33='castle', D34='tower', D36='dock', D43='mushrooms', D47='totem', D48='ruins', D70='dome', D90='forge', D109='pyramid', D129='bones', D189='castle', D209='pyramid', D229='tower', D230='forge', D249='bones', D289='graves', D309='pyramid', D329='castle', D349='crystals', D389='totem', D409='volcano', D429='dome', D469='tower', D509='obelisk', D531='spires', D533='pyramid', Deep='dead', WarriorArms='tents', WarriorFury='volcano', WarriorProtection='bridge', PaladinHoly='dome', PaladinProtection='castle', PaladinRetribution='tower', HunterBeastmastery='bones', HunterMarksmanship='lighthouse', HunterSurvival='farm', RogueAssassination='dead', RogueCombat='dock', RogueSubtlety='castle', PriestDiscipline='obelisk', PriestHoly='castle', PriestShadow='spires', ShamanElemental='totem', ShamanEnhancement='forge', ShamanRestoration='totem', MageArcane='tower', MageFire='portal', MageFrost='crystals', WarlockAffliction='graves', WarlockDemonology='portal', WarlockDestruction='castle', DruidBalance='dome', DruidFeral='tree', DruidRestoration='tree', Battle='castle', Treasure='dock', Start='farm')
SOFT = ('tree', 'volcano', 'bones', 'tents', 'spires')  # neither stone nor boards
BOARDS = ('windmill', 'farm', 'dock', 'totem')
rgb = lambda s: np.array([int(s[i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32)
sm = lambda t: (lambda q: q * q * (3 - 2 * q))(np.clip(t, 0, 1))


def rock(edge, a, seed, bricks):
    """Dark stone around an opening, lit from there. edge: how far inside the stone, in pixels"""
    n = fractal(seed + 40, 7, .6, 6)[:H, :W]; fine = fractal(seed + 41, 6, .7, 40)[:H, :W]; y, x = np.mgrid[:H, :W]; h = n * 60 + fine * 16
    if bricks:
        row = np.floor(y / 46); u = (x + (row % 2) * 43) % 86; v = y % 46; joint = np.minimum(np.minimum(u, 86 - u), np.minimum(v, 46 - v)); tone = np.sin(row * 12.99 + np.floor((x + (row % 2) * 43) / 86) * 78.2) * .5
        h = h * .5 + 9 * sm(joint / 5) + tone * 4
    else: h = ndi.gaussian_filter(h, 2.2) + 14 * np.abs(((n * 5) % 1) - .5)
    gy, gx = np.gradient(ndi.gaussian_filter(h, 1.2)); cy, cx = (H * .5 - y), (W * .5 - x); r = np.maximum(np.hypot(cx, cy), 1)
    light = np.clip(.62 - (gx * cx + gy * cy) / r * .5, .1, 1.4) * (np.exp(-np.clip(edge, 0, None) / 150) * 1.0 + .16)
    glow = ndi.gaussian_filter(a, (60, 60, 0)); glow = glow / max(glow.max(), .01); stone = np.array((.42, .39, .37)) * .5 + glow * .55
    k = sm(edge / 3)[..., None]; shadow = np.exp(-np.clip(-edge, 0, None) / 26)[..., None] * .5
    return a * (1 - shadow) * (1 - k) + stone * light[..., None] * (.75 + .5 * fine[..., None]) * k


def finish(a):
    """Clear air and a little grain, nothing else: the land itself is the picture"""
    grain = fractal(911, 7, .85, 90)[:H, :W] - .5; lum = a.mean(2, keepdims=True); a = lum + (a - lum) * 1.10
    return a * (1 + .10 * grain)[..., None]


def path(a, x0, y0, seed):
    """A trodden way from the reader to what stands there"""
    y, x = np.mgrid[:H, :W].astype(np.float32); t = np.clip((y - y0) / (H - y0), 0, 1); r = np.random.default_rng(seed + 9); side = r.choice((-1, 1))
    mid = x0 + (W * .5 - x0) * t ** 1.5 + side * 70 * np.sin(t * np.pi * 1.35) * (.35 + t); wide = 5 + 62 * t ** 1.3; n = fractal(seed + 77, 6, .6, 26)[:H, :W] - .5
    m = sm((wide - np.abs(x - mid) + n * (8 + 46 * t)) / (4 + 16 * t)) * sm((y - y0 - 2) / 8); near = a[int(H * .7):].mean((0, 1)); c = (a * .45 + near * .75 + .05) * np.array((1.12, 1.0, .84)) * (1 + .5 * n)[..., None]
    return a * (1 - .62 * m[..., None]) + c * .62 * m[..., None]


def landmark(a, name, seed, inside):
    """Puts it into the middle distance, in the colors of the place, a little into the haze"""
    k = 3; r = np.random.default_rng(seed); size = {'volcano': .46, 'tree': .58, 'castle': .52, 'spires': .66, 'tents': .56, 'graves': .60, 'windmill': .60, 'bones': .60, 'totem': .60, 'ruins': .58, 'pyramid': .58}.get(MARKS[name], .54) * (.78 if inside else 1.) * H; x0 = W * (.5 + (r.uniform(-.06, .06) if inside else r.choice((-1, 1)) * r.uniform(.10, .19))); y0 = H * (.68 if inside else .67)
    im = Image.new('L', (W * k, H * k), 0); warm = Image.new('L', im.size, 0); on = Image.new('L', im.size, 0); d, dw, do = (ImageDraw.Draw(i) for i in (im, warm, on)); flip = r.choice((-1, 1)) if MARKS[name] not in ('windmill',) else 1
    for pts, tone in getattr(marks, MARKS[name])(seed):
        p = [((x0 + x * size * flip) * k, (y0 + y * size) * k) for x, y in pts]; do.polygon(p, fill=255); d.polygon(p, fill=int(min(tone, 1) * 255)); dw.polygon(p, fill=255 if tone == 2 else 0)
        d.line(p + p[:1], fill=int(min(tone, 1) * 110), width=3)
    im, warm, on = (np.asarray(i.resize((W, H), Image.BOX), np.float32) / 255 for i in (im, warm, on)); y, x = np.mgrid[:H, :W]
    sky, ground = a[int(H * .1):int(H * .36), 200:-200].mean((0, 1)), a[int(H * .62):int(H * .8), 200:-200].mean((0, 1)); base = ground * .75 + .10 * sky + .03; n = fractal(seed + 60, 6, .6, 20)[:H, :W]
    c = (base * .22 + (base * 1.35 + sky * .55 + .05) * im[..., None]) * (.8 + .4 * n)[..., None]; c = c * .86 + sky * .14
    # courses of stone, or boards, and light from above on every edge
    if MARKS[name] not in SOFT:
        tall = 9. if MARKS[name] not in BOARDS else 6.; row = np.floor((y + n * 3) / tall); v = (y + n * 3) % tall; u = (x + (row % 2) * tall) % (tall * 2); joint = np.minimum(v, tall - v) if MARKS[name] in BOARDS else np.minimum(np.minimum(v, tall - v), np.minimum(u, tall * 2 - u))
        c = c * (.72 + .28 * sm(joint / 1.6))[..., None] * (1 + .16 * np.sin(row * 12.99 + (0 if MARKS[name] in BOARDS else np.floor((x + (row % 2) * tall) / (tall * 2)) * 78.2)))[..., None]
    lit = ndi.gaussian_filter(im * on, 1.1); edge = lit - np.roll(lit, (3, 3), (0, 1)); c = c * (1 + np.clip(edge * 1.3, -.45, .7))[..., None]; low = sm((y0 - y) / 26)[..., None]; c = c * (.62 + .38 * low); c = c * (1 - warm[..., None]) + np.array((1., .74, .34)) * warm[..., None] * (1.05 if a.mean() < .3 else .8)
    a = path(a, x0, y0, seed) if not inside and ALL[name][0] in ('night', 'forest', 'plains', 'gold', 'dusk', 'snow', 'desert', 'fel') else a
    foot = np.exp(-((x - x0) / size / .75) ** 2 - ((y - y0 - 4) / 12.) ** 2)[..., None]; a = a * (1 - .45 * foot); on = on[..., None]; a = a * (1 - on) + c * on
    return a + ndi.gaussian_filter(warm, 9)[..., None] * np.array((.5, .3, .1)) * .55


def meadow(a, seed, kind):
    """Grass, ferns or stones close by, dark against the land"""
    k = 2; r = np.random.default_rng(seed + 5); im = Image.new('L', (W * k, H * k), 0); d = ImageDraw.Draw(im); stony = kind in ('desert', 'fire', 'snow')
    for _ in range(46 if stony else 620):
        x = r.uniform(-20, W + 20); far = abs(x / W - .5) * 2; b = H + 6 - r.uniform(0, 34) * far
        if stony:
            w, h = r.uniform(14, 62), r.uniform(8, 34) * (.3 + far); p = [(x - w, b + 10), (x - w * .8, b - h * .5), (x - w * .2, b - h), (x + w * .5, b - h * .8), (x + w, b + 10)]
        else: h, l = r.uniform(18, 64) * (.35 + .9 * far ** 1.5), r.uniform(-16, 16); p = [(x - 2, b + 8), (x + l * .4 - 1, b - h * .6), (x + l, b - h), (x + l * .4 + 1.6, b - h * .55), (x + 2.6, b + 8)]
        d.polygon([(u * k, v * k) for u, v in p], fill=255)
    m = np.asarray(im.resize((W, H), Image.BOX), np.float32)[..., None] / 255; c = a[int(H * .7):, :].mean((0, 1)) * .30; return a * (1 - m * .92) + c * m * .92


def paint(name):
    kind, tint, bright, *front = ALL[name]; seed = zlib.crc32(name.encode()) % 900 + 3
    a, _ = land(kind, W, H, seed); a = a * rgb(tint) * bright; y, x = np.mgrid[:H, :W].astype(np.float32); u, v = (x - W / 2) / H, (y - H / 2) / H
    patch = fractal(seed + 70, 5, .55, 5)[:H, :W]; a = a * (1 + .5 * (patch - .5) * sm((v + .02) / .2))[..., None]
    a = landmark(a, name, seed, bool(front)); a = meadow(a, seed, kind) if not front else a
    if front:
        n = fractal(seed + 30, 6, .55, 5)[:H, :W] - .5; r = np.random.default_rng(seed)
        if front[0] == 'arch':
            half = r.uniform(.56, .70); top = r.uniform(-.12, -.02); d = np.where(v < top, np.hypot(u / half, (v - top) / (.36 + half * .1)) - 1, np.abs(u) / half - 1) * half * H; edge = d + n * 12
            a = rock(edge, a, seed, True); band = sm((22 - np.abs(d - 26)) / 3) * (d > 2); wedge = np.abs(((np.arctan2(v - top, u) * 9) % 1) - .5) * 2; a = a * (1 + .75 * band[..., None] * (v < top)[..., None] * (.5 + .5 * sm(wedge * 8 - .5))[..., None])
        else:
            spikes = fractal(seed + 31, 4, .6, 16)[int(seed) % 300, :W] ** 3; lim = .33 - .24 * spikes - .05; floor = .33 + .12 * fractal(seed + 32, 5, .5, 5)[5, :W]
            edge = np.maximum(np.maximum(-v - lim[None], v - floor[None]), np.abs(u) - r.uniform(.72, .84) + n * .45) * H + n * 14; a = rock(edge, a, seed, False)
    a = finish(np.clip(a, 0, 1.2)); a = a / (1 + (a / .95) ** 5) ** .2; dim = 1 - .30 * np.clip(np.hypot(u * .9, v * 1.2) - .42, 0, 1)[..., None]
    return (a * dim).clip(0, 1).astype(np.float32)


def job(a): name, out = a; p = paint(name); (Path(out) / f'{name}.blp').write_bytes(blp(np.dstack([p, np.ones((H, W))]), False)); return name


if __name__ == '__main__':
    out, *only = sys.argv[1:]; Path(out).mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(int(os.environ.get('WORKERS', 6))) as p:
        for n in p.map(job, [(n, out) for n in only or ALL]): print(n, flush=True)
