"""Art for the resources of the classes and the rings around the need and greed buttons: Media/Resources.

resources.py [--out DIR]      DIR defaults to the repository's PythonUI folder.

Power_<theme>   relief on the player's bar of mana, rage or energy, light and shade only, so the bar keeps its color
Point_<theme>   a combo point (rogues, druids) or a soul shard (warlocks): full on the left, empty on the right
Totems          rings around the totems of a shaman: fire, earth, water, air, in the order of the game's slots
RollNeed/Greed  rings of light in the outline of the dice and of the coin
"""
import argparse
import time
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from build import ROOT, WORKERS, light, tga, themes_by_id, write
from pyart.growth import *
from pyart.kit import bleed, flat
from pyart.render import Canvas, over, rgb
from pyart.shapes import Shape, T, crescent, spline
from pyart.theme import Pen

FOLDER = Path('Media/Resources')
POINT, CELL = (128, 64), 64      # 64 px are 32 units of the game's combo point, which are 24 apart
POWER = (512, 32)                # over a bar of 124 x 10 units
TOTEMS, OPEN, TOTEM_UNITS = (512, 128), 11, 44  # each cell shows 44 units, the icon has a radius of 11
ROLL, ROLL_UNITS = (128, 128), 48
STRENGTH = .5                    # of the relief on the bar
NEUTRAL = Mat('#000000 #4a4a4a #b4b4b4 #ffffff', amt=.15, spec=.7)
POINT_CLASSES = ('ROGUE', 'DRUID', 'WARLOCK')

# --- combo points and shards: origin in the middle, about 48 px tall ----------------
STEELY = Mat('#1c2026 #7c8894 #c8d2da #ffffff', 'brushed', .4, 1)
BRASSY = Mat('#2a1704 #9a6718 #e4ad40 #fff0ac', 'hammer', .4, .9)
IVORY = Mat('#4a3a24 #b09a70 #ecdcb2 #fffdec', 'grain', .3, .6)
GRIP = Mat('#1c0305 #7a141e #c23a34 #f8a090', 'cloth', .5, .3)
VENOMY = emit('#3f9a0a', '#a4f02c', '#f4ffd0')
BLOODY = Mat('#4a0004 #b8060e #ff2c28 #ffd0c8', amt=.15, spec=1)
YELLOWY = emit('#c09a18', '#fff468')
MOON = emit('#8fa6e0', '#f2f7ff')
CLAWGLOW = emit('#b43a04', '#ff8a2c', '#ffe0b0')
PETAL = Mat('#8a3860 #e08cb0 #ffc8dc #ffffff', amt=.3, spec=.5)
GREEN = Mat('#0c2a06 #3c7c1c #86cc44 #e4ffb0', 'grain', .3, .5)


def fang(p, mats):
    p(poly((-14, -14), (-15, -22), (15, -22), (14, -14)), mats[1], 4)
    p(taper([(0, -18), (0, 0), (-4, 22)], [25, 18, 1]), mats[0], 8)
    p(taper([(0, -13), (0, 0), (-3, 15)], [8, 8, 1]), mats[2], 3, shadow=0)


def sword_point(p, mats):
    p(poly((-9, 7), (-9, -14), (0, -26), (9, -14), (9, 7)), mats[0], 7, eng=[[(0, -18), (0, 6)]], ewidth=2)
    p(poly((-18, 14), (-18, 6), (18, 6), (18, 14)), mats[1], 4)
    p(poly((-4.5, 25), (-4.5, 13), (4.5, 13), (4.5, 25)), mats[2], 3)


def drop(p, mats):
    s = Shape([np.vstack([spline([(0, -25), (6, -12), (16, 3), (13, 17), (0, 23)]), spline([(0, 23), (-13, 17), (-16, 3), (-6, -12), (0, -25)])])])
    p(s, mats[0], 13)
    p(blob((-9, 5), (-6, -4), (-3, 0), (-6, 9)), mats[2], 2, shadow=0, outline=0)


def dagger_point(p, mats):
    p(poly((-7, 5), (-8, -10), (0, -26), (8, -10), (7, 5)), mats[0], 6, eng=[[(0, -18), (0, 4)]], ewidth=2)
    p(taper([(-16, 3), (-6, 9), (6, 9), (16, 3)], [3, 9, 9, 3]), mats[1], 4)
    p(circle(0, 18, 6), mats[2], 5)


def claw(p, mats):
    p(taper([(-7, 17), (-10, 0), (-2, -14), (13, -25)], [21, 19, 12, 1]), mats[0], 8, eng=[spline([(-10, 10), (-10, -2), (-1, -13)])])
    p(blob((-17, 14), (-14, 24), (0, 24), (5, 15), (-6, 10)), mats[1], 5)


def moon(p, mats):
    p(crescent(23, 18, 11, 60), mats[0], 7)
    p(star(4, 2.6, 9).tf(T(8, -7)), mats[2], 3, shadow=0)


def leaf_point(p, mats):
    p(leaf(48, 32).tf(T(0, 24)), mats[0], 7, eng=[[(0, 20), (0, -14)], [(0, 8), (-9, -2)], [(0, 8), (9, -2)]])
    p(circle(0, 2, 6), mats[1], 4)


def shard_point(p, mats):
    p(poly((1, -26), (13, -8), (9, 14), (-1, 25), (-10, 12), (-12, -6)), mats[0], 6,
      eng=[[(1, -25), (-1, -4), (-1, 24)], [(-12, -6), (-1, -4), (13, -8)]], ewidth=1.6)
    p(poly((-3, -13), (-7, -3), (-6, 7), (-3, 1)), mats[2], 1.5, shadow=0, outline=0)


SPARKLE = Mat('#ffffff #ffffff #ffffff #ffffff', spec=0, alpha=.75)
crystal_ = lambda a, b, c: Mat(f'{a} {b} {c} #ffffff', amt=.3, spec=1)
POINTS = {
    'ROGUE_ASSASSINATION': (fang, (IVORY, Mat('#04140f #1d5a48 #4fa883 #c0ffdc', 'stone', .4, .6), VENOMY)),
    'ROGUE_COMBAT': (sword_point, (STEELY, BRASSY, GRIP)),
    'ROGUE_SUBTLETY': (drop, (BLOODY, None, SPARKLE)),
    'ROGUE_DEFAULT': (dagger_point, (STEELY, BRASSY, YELLOWY)),
    'DRUID_BALANCE': (moon, (MOON, None, YELLOWY)),
    'DRUID_FERAL': (claw, (IVORY, CLAWGLOW, None)),
    'DRUID_RESTORATION': (leaf_point, (GREEN, PETAL, None)),
    'DRUID_DEFAULT': (claw, (IVORY, GREEN, None)),
    'WARLOCK_AFFLICTION': (shard_point, (crystal_('#2a0a4a', '#7a30c0', '#cf86ff'), None, SPARKLE)),
    'WARLOCK_DEMONOLOGY': (shard_point, (crystal_('#0c3004', '#36a010', '#8cff4a'), None, SPARKLE)),
    'WARLOCK_DESTRUCTION': (shard_point, (crystal_('#4a0c02', '#d0400a', '#ff9a3c'), None, SPARKLE)),
    'WARLOCK_DEFAULT': (shard_point, (crystal_('#22205a', '#5f5fc8', '#a8a9ff'), None, SPARKLE)),
}


def point(tid):
    fn, mats = POINTS[tid]
    c = Canvas(CELL, CELL, 6, tid + 'q')
    fn(Pen(c, T(s=1.0)), mats)
    a = c.finish()
    solid = np.pad(a[..., 3], 8)
    halo = ndi.gaussian_filter(solid, 2.6)[8:-8, 8:-8]
    glow = light(themes_by_id()[tid])
    edge = np.clip(ndi.gaussian_filter(solid, 1.1)[8:-8, 8:-8] * 2.4, 0, 1)  # a dark line that sets it off from anything behind it
    full = over(a, over(flat((.02, .02, .03), edge * .9), flat(glow, np.clip(halo * 1.3, 0, 1) * .75)))
    gray = (a[..., :3] * (.3, .59, .11)).sum(-1, keepdims=True)
    dim = gray * .22 + a[..., :3] * .07 + np.asarray(glow) * .05
    empty = over(np.dstack([dim, a[..., 3] * .92]), flat((.01, .01, .015), edge * .8))
    out = np.concatenate([full, empty], 1)
    y, x = np.mgrid[0:CELL, 0:CELL * 2] + .5
    x = x % CELL
    out[..., 3] *= np.clip(np.minimum(np.minimum(x, CELL - x), np.minimum(y, CELL - y)) / 3 - .2, 0, 1)
    return out


# --- relief on the power bar: a canvas of 512 x 40 px, origin in the middle -----------
def row(fn, step, start=None, sway=0):
    """The same part again and again. fn: pen, index"""
    def f(p):
        for i, x in enumerate(np.arange(-256 + (step / 2 if start is None else start), 262, step)):
            fn(p.to(T(x, sway * (1 if i % 2 else -1))), i)
    return f


N = NEUTRAL
line = lambda pts, w=4, smooth=True: taper(pts, [w] * len(pts), smooth=smooth)
gash = lambda x, l=40, w=9: taper([(x + l * .3, -l * .5), (x + 2, 0), (x - l * .3, l * .5)], [1, w, 1])


def both(*fns):
    return lambda p: [f(p) for f in fns] and None


chevron = lambda p, i: p(poly((-13, -21), (3, -21), (19, 0), (3, 21), (-13, 21), (3, 0)), N, 4)
lying = lambda p, i: p.to(T(-34, 0, 90))(blade(66, 14, .2), N, 5, eng=[[(0, -4), (0, -48)]])(poly((-13, 3), (-13, -4), (13, -4), (13, 3)), N, 3)
flames = lambda p, i: p.to(T(0, 22, (-9, 6, 12)[i % 3]))(flame((40, 30, 36)[i % 3], 22, (7, -6, 4)[i % 3]), N, 5)
stars = lambda p, i: p(star(4, 3.5, (15, 9)[i % 2]), N, 4)
vines = lambda p, i: p.to(T(0, 0, 55 if i % 2 else 125))(leaf(25, 15), N, 4, eng=[[(0, -2), (0, -20)]])


def diamond(p, i):
    s, h = gem(26, 30), gem(13, 15)
    p(Shape(s.polys, h.polys), N, 4)


def paws(p, i):
    q = p.to(T(0, 13 if i % 2 else 9, 78, .62))
    q(blob((0, -2), (-15, -6), (-14, -19), (0, -25), (14, -19), (15, -6)), N, 5)
    for x, y in ((-18, -29), (-6.5, -38), (6.5, -38), (18, -29)):
        q(circle(x, y, 5.4, 7), N, 4)


def arrow(p, i):
    p(line([(-34, 0), (22, 0)], 4, False), N, 2)(poly((16, -10), (36, 0), (16, 10), (22, 0)), N, 4)
    p(poly((-40, -11), (-26, -2), (-14, -2), (-28, -11)) + poly((-40, 11), (-26, 2), (-14, 2), (-28, 11)), N, 3)


def drips(p, i):
    l = (30, 17, 24, 13)[i % 4]
    p(taper([(0, -24), (0, -20 + l * .5), (0, -20 + l)], [15, 7, 9]), N, 4)(circle(0, -20 + l, 5.5), N, 5)


def plumes(p, i):
    p.to(T(-24, 3, 82))(feather(54, 20, 4), N, 5, eng=[[(0, 0), (0, -46)]])


def curls(p, i):
    k = 1 if i % 2 else -1
    p(taper([(-30, 21 * k), (-14, 4 * k), (6, -8 * k), (17, 3 * k), (8, 10 * k), (2, 4 * k)], [14, 11, 8, 6, 4, 1]), N, 5)


def waves(p, i):
    p(taper([(-32, 12), (-16, 6), (-4, -12), (12, -12), (15, 0), (5, 1)], [3, 8, 11, 8, 5, 1]), N, 5)
    p(taper([(-10, 17), (8, 11), (32, 13)], [1, 7, 3]), N, 4)


def zigzag(p, i):
    p(line([(-20, 12), (0, -10), (20, 12)], 6, False), N, 3)(circle(0, 10, 4.5), N, 4)


def forks(p, i):
    k = 1 if i % 2 else -1
    p(taper([(-36, -4 * k), (-14, 11 * k), (-8, -9 * k), (16, 7 * k), (20, -7 * k), (40, 2 * k)], [8, 7, 7, 6, 5, 2], smooth=False), N, 3)
    p(taper([(-8, -9 * k), (4, -19 * k)], [5, 1], smooth=False), N, 2)


def crystals(p, i):
    k = 1 if i % 2 else -1
    for x, a, l in ((-13, -24, 26), (0, 3, 36), (12, 26, 24)):
        p.to(T(x, 22 * k, a * k + (0 if k > 0 else 180)))(crystal(l, 13), N, 4, eng=[[(0, 0), (1, -l * .8)]])


def runes(p, i):
    q = [[(-7, -13), (7, -3), (-7, 9)], [(0, -14), (0, 13), (9, 3)], [(-8, 11), (0, -13), (8, 11)], [(8, -12), (-7, 0), (8, 12)]][i % 4]
    p(line(q, 4.5, False), N, 2)(circle(18, 0, 3), N, 3)


def links(p, i):
    a = circle(0, 0, 17, 10) if i % 2 else circle(0, 0, 17, 4.5)
    p(Shape(a.polys, circle(0, 0, 10, 4.5).polys if i % 2 else ()), N, 3)


def moons(p, i):
    if i % 2:
        return stars(p, 1)
    p(crescent(15, 12, 7, 60), N, 4)


def cracks(p, i):
    k = 1 if i % 2 else -1
    p(taper([(-6, -24 * k), (4, -8 * k), (-7, 3 * k), (3, 24 * k)], [10, 8, 6, 1], smooth=False), N, 3)
    p(taper([(4, -8 * k), (22, -2 * k)], [6, 1], smooth=False), N, 2)(taper([(-7, 3 * k), (-22, 10 * k)], [5, 1], smooth=False), N, 2)


def tentacles(p, i):
    k = 1 if i % 2 else -1
    p(taper([(-22, 25 * k), (-12, 4 * k), (4, 3 * k), (10, -10 * k), (22, -12 * k)], [19, 14, 9, 6, 1]), N, 5)
    p(circle(-13, 10 * k, 2.6) + circle(-5, 4 * k, 2), N, 2)


rays = lambda p, i: p(poly((-20, 24), (-4, 24), (22, -24), (10, -24)), N, 5)(poly((8, 24), (13, 24), (32, -24), (29, -24)), N, 2)
shields = lambda p, i: shield(p.to(T(0, 19)), N, N, N, 30, 37)
crosses = lambda p, i: p(poly((-4, -16), (4, -16), (4, -4), (15, -4), (15, 4), (4, 4), (4, 16), (-4, 16), (-4, 4), (-15, 4), (-15, -4), (-4, -4)), N, 4)
teeth = lambda p, i: p(taper([(0, 24), (2, 6), (8, -10)], [22, 15, 1]), N, 6)(taper([(16, -25), (15, -12), (11, 3)], [16, 10, 1]), N, 5)
slash3 = lambda p, i: p(gash(-14, 42), N, 4)(gash(0, 48, 11), N, 4)(gash(14, 42), N, 4)
horns = lambda p, i: p(taper([(-22, 14), (-4, 16), (12, 4), (17, -16)], [17, 14, 9, 1]), N, 6, eng=[[(-10, 8), (-8, 22)], [(2, 4), (8, 17)]])
stem = lambda p: p(taper([(x, 6 * math.sin(x / 21)) for x in range(-262, 264, 10)], [5] * 53), N, 2)
smear = lambda p, i: p(taper([(-40, 9), (-14, -8), (12, 5), (42, -7)], [1, 14, 10, 1]), N, 5)(circle(30, 12, 3.6) + circle(-26, -13, 3), N, 3)
rings = lambda p, i: p(Shape(circle(0, 0, 14).polys, circle(0, 0, 8.5).polys), N, 3)(circle(0, 0, 4), N, 3)

RELIEF = {
    'WARRIOR_ARMS': row(lying, 92, 46), 'WARRIOR_FURY': row(slash3, 74), 'WARRIOR_PROTECTION': row(shields, 46), 'WARRIOR_DEFAULT': row(chevron, 40),
    'PALADIN_HOLY': row(rays, 58), 'PALADIN_PROTECTION': both(row(shields, 92), row(crosses, 92, 92)), 'PALADIN_RETRIBUTION': row(flames, 32), 'PALADIN_DEFAULT': row(crosses, 52),
    'HUNTER_BEASTMASTERY': row(paws, 54, sway=4), 'HUNTER_MARKSMANSHIP': row(arrow, 94, 46), 'HUNTER_SURVIVAL': row(teeth, 38), 'HUNTER_DEFAULT': row(plumes, 64),
    'ROGUE_ASSASSINATION': row(drips, 27), 'ROGUE_COMBAT': row(lambda p, i: lying(p.to(T(rot=(14, -14)[i % 2], s=.9)), i), 74, 40), 'ROGUE_SUBTLETY': row(smear, 86),
    'ROGUE_DEFAULT': row(lambda p, i: p(gash(0, 46, 12), N, 4), 42),
    'PRIEST_DISCIPLINE': row(diamond, 38), 'PRIEST_HOLY': both(row(rays, 104, 26), row(rings, 104, 82)), 'PRIEST_SHADOW': row(tentacles, 42), 'PRIEST_DEFAULT': row(rings, 46),
    'SHAMAN_ELEMENTAL': row(forks, 78), 'SHAMAN_ENHANCEMENT': row(zigzag, 40, 20), 'SHAMAN_RESTORATION': row(waves, 58), 'SHAMAN_DEFAULT': row(curls, 48),
    'MAGE_ARCANE': both(row(runes, 72, 24), row(stars, 72, 56)), 'MAGE_FIRE': row(lambda p, i: flames(p.to(T(s=1.12, sx=(1, -1)[i % 2])), i), 25), 'MAGE_FROST': row(crystals, 44), 'MAGE_DEFAULT': row(lambda p, i: p(star(4, 5.5, (22, 14)[i % 2]), N, 5), 30),
    'WARLOCK_AFFLICTION': row(links, 27), 'WARLOCK_DEMONOLOGY': row(horns, 50), 'WARLOCK_DESTRUCTION': row(cracks, 46), 'WARLOCK_DEFAULT': row(runes, 44),
    'DRUID_BALANCE': row(moons, 36), 'DRUID_FERAL': row(lambda p, i: slash3(p.to(T(rot=90 if i % 2 else 0, s=.85 if i % 2 else 1)), i) if not i % 2 else paws(p, i), 60), 'DRUID_RESTORATION': both(stem, row(vines, 27)), 'DRUID_DEFAULT': row(vines, 34),
}


def power(tid):
    """Light and shade of a relief: white where it catches the light, a little of the theme's glow in it, black in its shadow."""
    w, h = POWER[0], 40
    c = Canvas(w, h, 4, tid + 'r')
    RELIEF[tid](Pen(c))
    a = c.finish()
    lum = (a[..., :3] * (.3, .59, .11)).sum(-1)
    up = np.clip((lum - .42) / .5, 0, 1) * a[..., 3]
    down = np.clip((.42 - lum) / .42, 0, 1) * a[..., 3]
    shade = np.clip(down * .8 + ndi.gaussian_filter(np.pad(a[..., 3], 6, mode='edge'), 1.8)[6:-6, 6:-6] * (1 - a[..., 3]) * .55, 0, 1)
    glow = np.asarray(light(themes_by_id()[tid])) * .45 + .55
    alpha = np.clip(up + shade, 1e-4, 1)
    out = np.dstack([glow * (up / np.maximum(up + shade, 1e-4))[..., None], alpha * STRENGTH])
    p = np.dstack([out[..., :3] * out[..., 3:], out[..., 3]])
    p = np.dstack([np.asarray(Image.fromarray(p[..., i].astype(np.float32)).resize(POWER, Image.LANCZOS)) for i in range(4)]).clip(0, 1)
    p[..., :3] /= np.maximum(p[..., 3:], 1e-3)
    return p.clip(0, 1)


# --- totems ---------------------------------------------------------------------------
def totem_ring(kind):
    c = Canvas(128, 128, 4, kind)
    p = Pen(c)
    k = 128 / TOTEM_UNITS
    r = OPEN * k
    mats = dict(fire=(Mat('#1a0604 #5e1c0e #b04a1c #ffb870', 'hammer', .7, .6), FLAMEMAT, EMBER),
                earth=(Mat('#16110a #54432c #917850 #d8c69a', 'stone', .9, .3), Mat('#0c2208 #35701c #74b83c #d2f890', 'grain', .5, .3), GREEN),
                water=(Mat('#04202e #125a78 #3aa4c8 #c6f6ff', 'smooth', .5, .9), Mat('#0a3a66 #1c78c0 #6cc6ff #ffffff', amt=.3, spec=1), PEARL),
                air=(Mat('#2a323c #74889a #bccede #ffffff', 'brushed', .5, .9), Mat('#5a7080 #a8c2d4 #e6f4ff #ffffff', amt=.3, spec=.8), STORM))[kind]
    p(band(r - 1, r + 13), mats[0], 6)
    if kind == 'fire':
        for a in (-62, -31, 0, 31, 62):
            p.to(T(*polar(a, r + 6), a * .55))(flame(24 - abs(a) * .12, 14, a * .06), mats[1], 4)
        p(circle(0, r + 6, 6), mats[2], 5)
    elif kind == 'earth':
        for a in (-58, -29, 0, 29, 58):
            p.to(T(*polar(a, r + 5), a))(poly((-9, 3), (-7, -9), (3, -13), (9, -5), (8, 3)), mats[0], 4)
        for a in (150, 180, 210):
            p.to(T(*polar(a, r + 5), a + 18))(leaf(17, 11), mats[1], 3, eng=[[(0, -2), (0, -13)]])
    elif kind == 'water':
        for a in (-60, -20, 20, 60):
            q = p.to(T(*polar(a, r + 7), a))
            q(taper([(-13, 3), (-5, -5), (3, -12), (10, -7), (6, -3)], [7, 9, 7, 5, 1]), mats[1], 4)
        p(circle(0, r + 6, 6), mats[2], 5)
    else:
        for i, a in enumerate((-66, -40, 40, 66)):
            q = p.to(T(*polar(a, r + 5), a + (34 if a < 0 else -34)))
            q(feather(26, 12), mats[1], 4, eng=[[(0, 0), (0, -21)]])
        p.to(T(0, -r - 7))(gem(15, 17), mats[2], 4)
        p(circle(0, r + 6, 6), mats[2], 5)
    a = bleed(c.finish())
    y, x = np.mgrid[0:128, 0:128] + .5 - 64
    a[..., 3] *= np.clip(np.hypot(x, y) - r + 1, 0, 1)
    return a


# --- the ring around a roll button: outline of the game's picture, in units from the middle of the button -----
OUTLINE = {
    'RollNeed': [(-13, 6), (-13, -5), (-7, -10), (-1, -12), (9, -12), (12.5, -11), (14, -8), (14, 3), (12.5, 4.5), (7, 9), (3, 10.3), (-7, 10), (-11, 8.2)],
    'RollGreed': [(12.4 * math.cos(t), .4 + 9.9 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 60, endpoint=False)],
}


def roll_ring(name):
    c, k = Canvas(ROLL[0], ROLL[1], 4), ROLL[0] / ROLL_UNITS
    inside = c.raster(Shape([spline([(x * k, y * k) for x, y in OUTLINE[name]], closed=True)]))
    d = ndi.distance_transform_edt(~inside) - ndi.distance_transform_edt(inside)
    d = ndi.gaussian_filter(d, 6).reshape(ROLL[1], 4, ROLL[0], 4).mean((1, 3)) / 4 / k  # units outside of the picture
    rim = np.clip((d + .3) / .5, 0, 1) * np.clip((2.7 - d) / .8, 0, 1)
    glow = np.where(d > 0, .8 * np.exp(-(np.clip(d - 1.6, 0, None) / 3.6) ** 1.3), 0)
    return flat((1, 1, 1), np.maximum(rim, glow) * np.clip((9.6 - d) / 3, 0, 1))


JOBS = {f'Power_{i}': (power, i) for i in RELIEF} | {f'Point_{i}': (point, i) for i in POINTS} | {
    'Totems': (lambda _: np.concatenate([totem_ring(k) for k in ('fire', 'earth', 'water', 'air')], 1), None),
    'RollNeed': (roll_ring, 'RollNeed'), 'RollGreed': (roll_ring, 'RollGreed')}
size_of = lambda name: POWER if name.startswith('Power') else POINT if name.startswith('Point') else TOTEMS if name == 'Totems' else ROLL


def job(a):
    name, out = a
    fn, arg = JOBS[name]
    a = fn(arg)
    write(out / FOLDER / f'{name}.tga', tga(a if name.startswith('Roll') else bleed(a), 0 if name.startswith('Roll') else 8))


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', type=Path, default=ROOT)
    o, t0 = ap.parse_args(), time.time()
    (o.out / FOLDER).mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(WORKERS) as pool:
        list(pool.map(job, [(n, o.out) for n in JOBS]))
    print(f'{len(JOBS)} textures in {time.time() - t0:.0f}s')
