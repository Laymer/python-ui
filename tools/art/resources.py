"""Art for the resources of the classes and the rings around the need and greed buttons: Media/Resources.

resources.py [--out DIR]      DIR defaults to the repository's PythonUI folder.

Power_<theme>   relief on the player's bar of mana, rage or energy, light and shade only, so the bar keeps its color
Point_<theme>   a combo point (rogues, druids) or a soul shard (warlocks): full on the left, empty on the right
Cast_<theme>    the fill of the own cast bar
Area_<theme>    the edge of the quest area on the minimap: the game lays it along the outline, the same all the way
Fill_<theme>    the ground of that area, which repeats
AreaNone        nothing, where the area is hidden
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
import sys
sys.path.append(str(Path(__file__).parent / 'sources/2.0/clean'))
from soften import soften
from bold import bold

FOLDER = Path('Media/Resources')
POINT, CELL = (256, 128), 128    # full on the left, empty on the right; each 26 units on the screen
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


def kingslayer(p, mats):
    p(poly((-7, 6), (-9, -6), (-4, -14), (0, -27), (4, -14), (9, -6), (7, 6)), mats[0], 6, eng=[[(0, -20), (0, 4)]], ewidth=2.4)
    p(taper([(0, -17), (0, -4), (0, 3)], [2, 5, 3]), mats[2], 2, shadow=0)
    p(taper([(-17, 1), (-7, 9), (7, 9), (17, 1)], [2, 8, 8, 2]), mats[1], 4)(poly((-3.5, 20), (-3.5, 11), (3.5, 11), (3.5, 20)), mats[1], 3)
    p(circle(0, 21, 5), mats[2], 4)


def coin(p, mats):
    p(circle(0, 0, 23), mats[0], 5)(Shape(circle(0, 0, 21).polys, circle(0, 0, 16.5).polys), mats[1], 3)
    p(blob((0, -10), (-9, -6), (-8, 3), (-4, 5), (-4, 10), (4, 10), (4, 5), (8, 3), (9, -6)), mats[1], 4)
    p(circle(-3.6, -2, 2.6) + circle(3.6, -2, 2.6), mats[2], 1, shadow=0)


def ashamane(p, mats):
    p(taper([(-9, 20), (-12, 2), (-5, -13), (13, -26)], [15, 15, 10, 1]), mats[0], 7)
    p(taper([(-4, 14), (-6, 2), (0, -10), (11, -23)], [3, 5, 4, 1]), mats[1], 2, shadow=0)
    p(blob((-19, 13), (-18, 24), (2, 25), (3, 14), (-8, 10)), mats[2], 5)


def soul(p, mats):
    p(taper([(0, 0), (3, 12), (-3, 20), (4, 27)], [28, 21, 12, 1]), mats[0], 7)(circle(0, -8, 15.5), mats[0], 8)
    p(circle(-6, -9, 4.2, 5) + circle(6, -9, 4.2, 5) + circle(0, 2, 3, 4.4), mats[1], 1, shadow=0)
    p(circle(-6, -9, 1.8) + circle(6, -9, 1.8), mats[2], 1, shadow=0, outline=0)


def felfire(p, mats):
    p.to(T(0, 24))(flame(50, 36, 6), mats[0], 8)
    p.to(T(1, 22))(flame(32, 20, -4), mats[1], 5, shadow=0)(flame(17, 9, 2), mats[2], 3, shadow=0)


def emberstone(p, mats):
    p(poly((-3, -25), (12, -19), (21, -3), (16, 15), (2, 24), (-14, 18), (-21, 2), (-15, -16)), mats[0], 7)
    for q, w in (([(-3, -22), (2, -8), (-5, 2), (3, 21)], 5), ([(-5, 2), (-18, 5)], 4), ([(2, -8), (17, -4)], 4)):
        p(taper(q, [w * .6, w, w * .5] if len(q) == 3 else [w, w * .4] if len(q) == 2 else [w * .5, w, w, w * .4], smooth=False), mats[1], 2, shadow=0)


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
    'ROGUE_ASSASSINATION': (kingslayer, (Mat('#04140f #1d5a48 #4fa883 #c0ffdc', 'brushed', .4, .7), BRASSY, VENOMY)),
    'ROGUE_COMBAT': (coin, (BRASSY, Mat('#5a360c #c08a28 #f0c860 #fff4c0', amt=.2, spec=.8), Mat('#1c0c02 #2a1404 #3a1e08 #4a2a10', spec=0))),
    'ROGUE_SUBTLETY': (drop, (BLOODY, None, SPARKLE)),
    'ROGUE_DEFAULT': (dagger_point, (STEELY, BRASSY, YELLOWY)),
    'DRUID_BALANCE': (moon, (Mat('#16244c #6c80bc #b8c8ec #f4f8ff', 'stone', .5, .6), None, MOON)),
    'DRUID_FERAL': (ashamane, (IVORY, CLAWGLOW, Mat('#08080c #1c1c24 #3c3c48 #7c7c8c', 'grain', .6, .3))),
    'DRUID_RESTORATION': (leaf_point, (Mat('#04281c #0f6c48 #38b078 #c0ffdc', 'grain', .3, .6), emit('#3cb07c', '#c0ffe0'), None)),
    'DRUID_DEFAULT': (claw, (IVORY, GREEN, None)),
    'WARLOCK_AFFLICTION': (soul, (Mat('#1c0838 #5a2494 #9c58dc #e4c0ff', amt=.3, spec=.5), Mat('#08020e #0c0414 #12061c #1a0a28', spec=0), emit('#b060f0', '#f0d0ff'))),
    'WARLOCK_DEMONOLOGY': (felfire, (Mat('#0c3004 #2c8a0c #60d028 #c8ff90', amt=.2, spec=.4), emit('#7ce030', '#c8ff70'), emit('#d8ff90', '#ffffe0'))),
    'WARLOCK_DESTRUCTION': (emberstone, (Mat('#100a08 #30221c #5c463a #a08878', 'stone', .8, .4), emit('#e04c08', '#ffc048'))),
    'WARLOCK_DEFAULT': (shard_point, (crystal_('#22205a', '#5f5fc8', '#a8a9ff'), None, SPARKLE)),
}


SYMBOL = dict(WARLOCK_DESTRUCTION=.98, DRUID_DEFAULT=.92, DRUID_FERAL=.92)  # sizes that differ from the others


def socket(tid):
    """Soul shards: a round socket with a metal rim. Full: lit rim, bright symbol. Empty: dark."""
    fn, mats = POINTS[tid]
    glow = np.asarray(light(themes_by_id()[tid]))
    k = CELL / 64
    hexed = lambda c: '#' + ''.join(f'{round(255 * v):02x}' for v in np.clip(c, 0, 1))
    metal = Mat(f'{hexed(glow * .12)} {hexed(glow * .62 + .05)} {hexed(glow * .96 + .04)} #ffffff', 'brushed', .25, .8)
    c = Canvas(CELL, CELL, 4, tid + 'rim')
    Pen(c)(band(23.4 * k, 29 * k), metal, 3 * k)
    rim = c.finish()
    c = Canvas(CELL, CELL, 4, tid + 'q')
    fn(Pen(c, T(s=k * SYMBOL.get(tid, .92))), mats)
    a = c.finish()
    a[..., :3] = np.clip(a[..., :3] * 1.18, 0, 1)
    y, x = np.mgrid[0:CELL, 0:CELL] + .5 - CELL / 2
    r = np.hypot(x, y) / k
    disc = lambda e: np.clip((e - r) * k, 0, 1)
    ground = flat((.015, .015, .02), disc(30.6))  # a dark line around the rim
    pit = flat(glow * .2, disc(24) * np.clip(1 - r / 26, 0, 1) ** .7)  # the color of the point, deep in the socket
    edge = np.clip(ndi.gaussian_filter(a[..., 3], 1.1 * k) * 2.6, 0, 1) * disc(29)
    full = over(a, over(flat((.01, .01, .015), edge), over(rim, over(pit, ground))))
    gray = lambda b: (b[..., :3] * (.3, .59, .11)).sum(-1, keepdims=True)
    dull = np.dstack([(gray(rim) * .5 + glow * .1).clip(0, 1), rim[..., 3]])
    faint = np.dstack([(gray(a) * .15 + glow * .05).clip(0, 1), a[..., 3]])
    return np.concatenate([full, over(faint, over(dull, ground))], 1)


def point(tid):
    """Combo points: the shape itself, with a dark line and a clean thin one in the color of the theme around it. Empty: dark, with a dull line."""
    if tid.startswith('WARLOCK'):
        return socket(tid)
    fn, mats = POINTS[tid]
    glow, k = np.asarray(light(themes_by_id()[tid])), CELL / 64
    c = Canvas(CELL, CELL, 4, tid + 'q')
    fn(Pen(c, T(s=k * SYMBOL.get(tid, .98))), mats)
    a = c.finish()
    a[..., :3] = np.clip(a[..., :3] * 1.22 + .02, 0, 1)
    d = ndi.gaussian_filter(ndi.distance_transform_edt(a[..., 3] < .5), .8) / k  # how far outside of the shape
    within = lambda r: np.clip((r - d) * k + .5, 0, 1)
    dark, line = flat((.01, .01, .015), within(5.2)), lambda c: flat(np.clip(c, 0, 1), within(3.6))
    inner = flat((.01, .01, .015), within(1.5))
    full = over(a, over(inner, over(line(glow * .85 + .25), dark)))
    gray = (a[..., :3] * (.3, .59, .11)).sum(-1, keepdims=True)
    faint = np.dstack([(gray * .1 + glow * .03).clip(0, 1), a[..., 3]])
    empty = over(faint, over(inner, over(line(glow * .42 + .06), dark)))
    return np.concatenate([full, empty], 1)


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

def axes(p, i):
    k = 1 if i % 2 else -1
    q = p.to(T(0, 0, 90 * k + 90))
    q(line([(0, -26), (0, 26)], 5, False), N, 3)
    for m in (1, -1):
        p.to(T(sx=m))(poly((3, -8), (12, -13), (17, -15), (20, 0), (17, 15), (12, 13), (3, 8)), N, 5)


def coins(p, i):
    if i % 3 == 2:
        return stars(p, 1)
    p(circle(0, (4, -4)[i % 2], 15), N, 4)(Shape(circle(0, (4, -4)[i % 2], 12).polys, circle(0, (4, -4)[i % 2], 9).polys), N, 2)


def scales(p, i):
    for y in (22, 0, -22):
        x = 0 if y else 12
        p.to(T(x, y))(poly((-12, -10), (12, -10), (12, 2), (0, 15), (-12, 2)), N, 5, eng=[[(0, -8), (0, 10)]])


def souls(p, i):
    k = 1 if i % 2 else -1
    p(taper([(-34, 8 * k), (-16, -6 * k), (0, 4 * k), (12, 0)], [1, 6, 11, 18]), N, 5)(circle(9, -3, 2.8) + circle(16, -3, 2.8), N, 1)


def ropes(p, i):
    p(taper([(-15, 17), (-6, 4), (6, -4), (15, -17)], [7, 14, 14, 7]), N, 5, eng=[[(-9, 12), (9, -12)]])


def pinions(p, i):
    diamond(p, i) if i % 2 else p.to(T(-20, 2, 82))(feather(46, 17, 3), N, 5, eng=[[(0, 0), (0, -40)]])


def bolts(p, i):
    p(poly((-6, -19), (9, -19), (2, -4), (13, -4), (-9, 20), (-2, 2), (-13, 2)), N, 4)


RELIEF = {
    'WARRIOR_ARMS': row(lying, 92, 46), 'WARRIOR_FURY': row(axes, 66), 'WARRIOR_PROTECTION': row(scales, 24), 'WARRIOR_DEFAULT': row(chevron, 40),
    'PALADIN_HOLY': row(rays, 58), 'PALADIN_PROTECTION': both(row(shields, 92), row(crosses, 92, 92)), 'PALADIN_RETRIBUTION': row(flames, 32), 'PALADIN_DEFAULT': row(crosses, 52),
    'HUNTER_BEASTMASTERY': both(row(axes, 104, 26), row(rings, 104, 78)), 'HUNTER_MARKSMANSHIP': row(arrow, 94, 46), 'HUNTER_SURVIVAL': row(ropes, 25), 'HUNTER_DEFAULT': row(plumes, 64),
    'ROGUE_ASSASSINATION': row(drips, 27), 'ROGUE_COMBAT': row(coins, 38), 'ROGUE_SUBTLETY': row(smear, 86),
    'ROGUE_DEFAULT': row(lambda p, i: p(gash(0, 46, 12), N, 4), 42),
    'PRIEST_DISCIPLINE': row(pinions, 48), 'PRIEST_HOLY': both(row(rays, 104, 26), row(rings, 104, 82)), 'PRIEST_SHADOW': row(tentacles, 42), 'PRIEST_DEFAULT': row(rings, 46),
    'SHAMAN_ELEMENTAL': row(forks, 78), 'SHAMAN_ENHANCEMENT': row(bolts, 44), 'SHAMAN_RESTORATION': row(waves, 58), 'SHAMAN_DEFAULT': row(curls, 48),
    'MAGE_ARCANE': both(row(runes, 72, 24), row(stars, 72, 56)), 'MAGE_FIRE': row(lambda p, i: flames(p.to(T(s=1.12, sx=(1, -1)[i % 2])), i), 25), 'MAGE_FROST': row(crystals, 44), 'MAGE_DEFAULT': row(lambda p, i: p(star(4, 5.5, (22, 14)[i % 2]), N, 5), 30),
    'WARLOCK_AFFLICTION': row(souls, 62), 'WARLOCK_DEMONOLOGY': row(horns, 50), 'WARLOCK_DESTRUCTION': row(cracks, 46), 'WARLOCK_DEFAULT': row(runes, 44),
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


# --- the fill of the own cast bar: a material for each specialization, soft enough for a name in front of it --------
CAST = (512, 32)


def noise(seed, fx, fy, octaves=4, warp=None):
    """0..1, repeats in x. fx, fy: how many waves fit into the picture"""
    r = np.random.default_rng(seed)
    y, x = np.mgrid[0:CAST[1], 0:CAST[0]].astype(float)
    if warp is not None:
        x, y = x + warp[0], y + warp[1]
    out, total = 0, 0
    for o in range(octaves):
        nx, ny = max(2, int(fx * 2 ** o)), max(2, int(fy * 2 ** o) + 2)
        g = r.random((ny, nx))
        out = out + ndi.map_coordinates(g, [y / CAST[1] * (ny - 1.001), x / CAST[0] * nx], order=3, mode='grid-wrap') * .55 ** o
        total += .55 ** o
    out /= total
    return np.clip((out - out.min()) / np.ptp(out), 0, 1)


def facets(seed, n):
    r = np.random.default_rng(seed)
    pts = np.c_[r.random(n) * CAST[0], r.random(n) * CAST[1] * 1.4 - 6]
    y, x = np.mgrid[0:CAST[1], 0:CAST[0]] + .5
    dx = abs(x[..., None] - pts[:, 0])
    d = np.hypot(np.minimum(dx, CAST[0] - dx), (y[..., None] - pts[:, 1]) * 1.2)
    i = d.argsort(-1)[..., :2]
    a, b = (np.take_along_axis(d, i[..., k:k + 1], -1)[..., 0] for k in (0, 1))
    return r.random(n)[i[..., 0]], np.clip((b - a) / 5, 0, 1)


def matter(kind, seed):
    """0 dark to 1 bright"""
    y, x = np.mgrid[0:CAST[1], 0:CAST[0]] / np.array([CAST[1], CAST[0]])[:, None, None]
    n = lambda k, *a, **b: noise(seed + k, *a, **b)
    w = lambda s, f=6: ((n(8, f, 2) - .5) * s * 2, (n(9, f, 2) - .5) * s)
    tau = 2 * np.pi
    if kind == 'liquid':
        f = n(0, 10, 2, 3, w(34))
        return np.clip(.28 + .55 * f + .35 * np.clip(1 - abs(f - .62) * 14, 0, 1), 0, 1)
    if kind == 'fire':
        return np.clip(n(0, 22, 1, 4, w(16, 10)) * .95 + .55 * (y - .5) + .12, 0, 1)
    if kind == 'ice':
        v, e = facets(seed, 110)
        return np.clip(.3 + .45 * v + .3 * (1 - e) + .12 * (1 - y), 0, 1)
    if kind == 'stone':
        v, e = facets(seed, 60)
        return np.clip(.14 + .2 * v * n(0, 30, 3) + .8 * np.clip(1 - ndi.gaussian_filter(e, .8), 0, 1) ** 1.5, 0, 1)
    if kind == 'metal':
        return np.clip(.42 + .3 * (n(0, 7, 22, 2) - .5) + .3 * np.sin(tau * (x * 3 + y * .12)) ** 8 + .2 * (n(1, 14, 2) - .5), 0, 1)
    if kind == 'light':
        b = sum(np.sin(tau * (x * k + p) + y * 2.6) ** 2 * a for k, p, a in ((5, .1, .5), (8, .4, .3), (13, .7, .2)))
        return np.clip(.3 + .62 * b * (.7 + .5 * n(0, 8, 2)), 0, 1)
    if kind == 'stream':
        f = 0
        for k, p in ((3, 0), (4, .37), (5, .71)):
            c = .5 + .34 * np.sin(tau * (x * k + p))
            f = f + np.exp(-((y - c) / .1) ** 2) * .6
        return np.clip(.24 + f + .25 * (n(0, 12, 2) - .5), 0, 1)
    if kind == 'smoke':
        return np.clip(.08 + .8 * n(0, 9, 2, 5, w(40)) ** 1.5, 0, 1)
    if kind == 'storm':
        f = .15 + .45 * n(0, 10, 2, 4, w(26))
        c = .5 + .6 * (n(3, 26, 2, 3)[16:17] - .5)
        return np.clip(f + np.exp(-(abs(y - c) / .045)) * .8 + np.exp(-(abs(y - c) / .2)) * .22, 0, 1)
    if kind == 'night':
        f = .12 + .4 * n(0, 6, 2, 4, w(30))
        r = np.random.default_rng(seed)
        for px, py, s in zip(r.random(34) * CAST[0], r.random(34) * 26 + 3, r.random(34)):
            f = f + np.exp(-np.hypot(x * CAST[0] - px, y * CAST[1] - py) / (.7 + s)) * (.5 + s * .5)
        return np.clip(f, 0, 1)
    if kind == 'wood':
        return np.clip(.3 + .5 * n(0, 5, 14, 3, w(18)), 0, 1)
    return np.clip(.25 + .55 * n(0, 60, 3, 2, (y * 70, 0 * y)), 0, 1)  # fur


FILLS = {
    'WARRIOR_ARMS': ('metal', '#1c1838', '#6c68a8', '#ccc8f4'), 'WARRIOR_FURY': ('liquid', '#2c0404', '#a01410', '#ff6848'), 'WARRIOR_PROTECTION': ('stone', '#18181c', '#5c3418', '#ff9c38'),
    'PALADIN_HOLY': ('light', '#6c4410', '#d8a040', '#fff0c0'), 'PALADIN_PROTECTION': ('metal', '#0c2050', '#2c64b4', '#a8dcff'), 'PALADIN_RETRIBUTION': ('fire', '#5c1c04', '#dc7c14', '#ffe48c'),
    'HUNTER_BEASTMASTERY': ('wood', '#301c08', '#94601c', '#f0b850'), 'HUNTER_MARKSMANSHIP': ('stream', '#0c2c30', '#2c8490', '#b0f4ff'), 'HUNTER_SURVIVAL': ('wood', '#1c2408', '#5c6c1c', '#c0dc40'),
    'ROGUE_ASSASSINATION': ('liquid', '#0c2408', '#3c8c14', '#b0f040'), 'ROGUE_COMBAT': ('metal', '#40240a', '#b07c24', '#ffe08c'), 'ROGUE_SUBTLETY': ('smoke', '#0c0608', '#6c1014', '#f04838'),
    'PRIEST_DISCIPLINE': ('light', '#40386c', '#9c94c8', '#f4f0ff'), 'PRIEST_HOLY': ('light', '#7c5414', '#e0b458', '#fff8dc'), 'PRIEST_SHADOW': ('smoke', '#14082c', '#5c2494', '#d078ff'),
    'SHAMAN_ELEMENTAL': ('storm', '#0c1c40', '#3464ac', '#d4f0ff'), 'SHAMAN_ENHANCEMENT': ('fire', '#082440', '#1c7cbc', '#a4ecff'), 'SHAMAN_RESTORATION': ('liquid', '#042c3c', '#148c9c', '#90f4ec'),
    'MAGE_ARCANE': ('stream', '#241050', '#6c30b8', '#e8a4ff'), 'MAGE_FIRE': ('fire', '#4c0c04', '#dc4c0c', '#ffd458'), 'MAGE_FROST': ('ice', '#103058', '#3c88c4', '#d8f4ff'),
    'WARLOCK_AFFLICTION': ('smoke', '#0c0418', '#44187c', '#a45cec'), 'WARLOCK_DEMONOLOGY': ('fire', '#0c2404', '#38a00c', '#ccff70'), 'WARLOCK_DESTRUCTION': ('stone', '#1c0c08', '#8c2c08', '#ffb040'),
    'DRUID_BALANCE': ('night', '#0c1438', '#3c50a0', '#e0e8ff'), 'DRUID_FERAL': ('fur', '#18120c', '#8c4c10', '#f09c30'), 'DRUID_RESTORATION': ('wood', '#04281c', '#188058', '#90f0b8'),
}


def cast(tid):
    kind, *colors = FILLS[tid]
    v = ndi.gaussian_filter(matter(kind, sum(map(ord, tid))), .7, mode=('nearest', 'wrap'))[..., None]
    lo, mid, hi = (np.array(rgb(c)) for c in colors)
    a = np.where(v < .5, lo + (mid - lo) * v * 2, mid + (hi - mid) * (v - .5) * 1.7)
    y = ((np.arange(CAST[1]) + .5) / CAST[1])[:, None, None]
    a = a * (.72 + .42 * np.sin(np.pi * np.clip(y * .92 + .1, 0, 1))) + .1 * np.exp(-((y - .2) / .1) ** 2) * hi  # round, lit from above
    return np.dstack([a.clip(0, 1), np.ones(CAST[::-1])])


# --- quest area on the minimap -----------------------------------------------------------
AREA, FILL = (16, 64), (64, 64)


def area_edge(tid):
    """From the outline inwards: a dark rim, a clear line, a dark rim, then the color runs out. No glow."""
    mid, hi = (np.array(rgb(c)) for c in FILLS[tid][2:])
    line = mid * .45 + hi * .55
    line = line * max(1, .92 / line.max())
    y = (np.arange(AREA[1]) + .5) / AREA[1]
    at = lambda *stops: np.interp(y, *zip(*stops))
    bright = at((.1, 0), (.15, 1), (.4, 1), (.46, 0))[:, None]
    alpha = at((0, 0), (.05, .85), (.5, .9), (.58, .5), (1, 0))
    under = mid * at((0, .08), (.5, .1), (.6, .8), (1, .9))[:, None]
    a = np.dstack([(under * (1 - bright) + line * bright)[:, None], alpha[:, None, None]])
    return np.repeat(a, AREA[0], 1).clip(0, 1)


def area_fill(tid):
    kind, _, mid, hi = FILLS[tid]
    v = ndi.gaussian_filter(matter(kind, sum(map(ord, tid))), .9)
    v = v[:, :v.shape[0]]
    v = np.block([[v, v[:, ::-1]], [v[::-1], v[::-1, ::-1]]])  # mirrored, so that it repeats without a seam
    v = np.asarray(Image.fromarray(np.float32(v)).resize(FILL, Image.BOX)).clip(0, 1)[..., None]
    mid, hi = np.array(rgb(mid)), np.array(rgb(hi))
    return np.dstack([mid * (.8 + .2 * v) + (hi - mid) * .45 * v, .3 + .16 * v]).clip(0, 1)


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
    a = c.finish()
    a = bleed(over(a, flat((.01, .01, .015), np.clip(ndi.gaussian_filter(a[..., 3], 1.6) * 2.8, 0, 1))))  # a dark line sets it off from the ground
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


JOBS = {f'Cast_{i}': (cast, i) for i in FILLS} | {f'Area_{i}': (area_edge, i) for i in FILLS} | {f'Fill_{i}': (area_fill, i) for i in FILLS} | {f'Power_{i}': (power, i) for i in RELIEF} | {f'Point_{i}': (point, i) for i in POINTS} | {
    'AreaNone': (lambda _: np.zeros((*FILL, 4)), None),
    'Totems': (lambda _: np.concatenate([totem_ring(k) for k in ('fire', 'earth', 'water', 'air')], 1), None),
    'RollNeed': (roll_ring, 'RollNeed'), 'RollGreed': (roll_ring, 'RollGreed')}
size_of = lambda name: CAST if name.startswith('Cast') else AREA if name.startswith('Area_') else FILL if name.startswith(('Fill_', 'AreaNone')) else POWER if name.startswith('Power') else POINT if name.startswith('Point') else TOTEMS if name == 'Totems' else ROLL


def job(a):
    name, out = a
    fn, arg = JOBS[name]
    a = fn(arg)
    if not name.startswith(('Cast', 'Area', 'Fill')):  # drawn soft already
        a = np.asarray(soften(Image.fromarray(np.uint8(a.clip(0, 1) * 255 + .5), 'RGBA'), .88, .8, .9), np.float32) / 255
        a = bold(a).astype(float)  # sharp, with the colors of the other 2.0 art
    write(out / FOLDER / f'{name}.tga', tga(a if name.startswith(('Roll', 'Cast', 'Area', 'Fill')) else bleed(a), 0 if name.startswith('Roll') else 8))


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', type=Path, default=ROOT)
    ap.add_argument('names', nargs='*', help='only these pictures')
    o, t0 = ap.parse_args(), time.time()
    (o.out / FOLDER).mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(WORKERS) as pool:
        list(pool.map(job, [(n, o.out) for n in o.names or JOBS]))
    print(f'{len(JOBS)} textures in {time.time() - t0:.0f}s')
