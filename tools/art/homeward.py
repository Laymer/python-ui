"""Art for the way home (Skins/Homeward.lua): the portal that closes over the screen while the hearthstone is
cast, the pieces it pulls in, and the wreath of its specialization around it.

homeward.py [--out DIR] [--sheet FILE] [NAME ...]      DIR defaults to the repository's PythonUI folder.

Media/Resources/Homeward_<theme>   four pieces side by side. Each stays within 0.34 of its cell: the addon turns them
Media/Shared/Fold<Kind>            the portal: its energy, the dark behind it and the sign of the hearth, all white
Media/Shared/Sign<Shape>           the frame of the portal, a wreath of that shape, white, the addon colors it
"""
import argparse
import math
import sys
import time
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from build import ROOT, WORKERS, tga, write
from pyart.growth import *
from pyart.kit import bleed, flat
from pyart.motifs import DARK, emit, skull
from pyart.render import Canvas
from pyart.shapes import *
from pyart.theme import Pen
sys.path.append(str(Path(__file__).parent / 'sources/2.0/clean'))
from soften import soften
from bold import bold

CELL, ROOM = 128, 43          # a piece has a radius of 50 units, which is ROOM pixels
OPEN, RIM = 512, 256

EMBER = emit('#b43a04', '#ff8a2c', '#ffe0a0')
SPARK = emit('#c8a040', '#fff0b0')
LIGHT = emit('#d8b048', '#fff6d0')
PALE = emit('#a8a0d0', '#ffffff')
VOID = emit('#4c1c98', '#b070f0')
FELL = emit('#3c9410', '#b4ff50')
TOXIC = Mat('#0c2404 #3c8c0c #94dc2c #f4ffc8', amt=.2, spec=1)
WATER = Mat('#04283c #1478a0 #64d0e8 #ffffff', amt=.2, spec=1)
RED = Mat('#2c0004 #980c14 #e8382c #ffd0c0', amt=.2, spec=1)
BRIGHT = Mat('#202830 #7c8a98 #ccd6e0 #ffffff', 'brushed', .4, 1)
COIN = Mat('#3c2004 #a87018 #f0c048 #fff8c8', 'hammer', .3, 1)
PAPER = Mat('#4c3818 #a88c54 #e4cc94 #fff8dc', 'cloth', .5, .2)
WHITE = Mat('#5c5868 #b0b0c4 #e8e8f4 #ffffff', 'cloth', .4, .5)
GILDED = Mat('#5c3808 #c8902c #f8d880 #ffffff', 'cloth', .4, .6)
RAVEN = Mat('#030306 #14141e #34344a #8484a8', 'cloth', .8, .6)
AUTUMN = Mat('#2c0c02 #9c3c08 #e08428 #ffdc98', 'grain', .5, .35)
FRESH = Mat('#082004 #2c7414 #6cc038 #e0ffa8', 'grain', .5, .4)
EMERALD = Mat('#022414 #0c7c48 #3cd48c #dcfff0', 'grain', .5, .5)
PETALS = Mat('#5c1c48 #c06498 #f4a8cc #ffffff', amt=.3, spec=.5)
ARCANE = Mat('#1c0848 #6430c0 #b48cf8 #ffffff', 'crystal', .6, 1)
FROST = Mat('#0c3058 #3c8cc8 #a8dcf8 #ffffff', 'crystal', .6, 1)
FELSTONE = Mat('#041404 #145c14 #4cc82c #e0ffa8', 'crystal', .7, 1)
STARRY = Mat('#3c1080 #8c4ce0 #c8a0ff #f4e8ff', amt=.1, spec=.6)
STORM = Mat('#1c48a8 #4488e8 #98ccff #eef8ff', amt=.1, spec=.6)
MOONLIGHT = Mat('#1c2858 #6478c0 #c0ccf8 #ffffff', amt=.2, spec=.9)


# --- the pieces: about 100 units high, drawn standing ---------------------------------------------------------------
def leaf_(mat, l=94, w=44, bend=10):
    def f(p): p.to(T(0, l / 2))(leaf(l, w, bend), mat, 7, eng=[[(0, -4), (bend * .4, -l * .5), (bend * .6, -l * .88)]] + [[(bend * .3, -l * k), (s * w * .34, -l * k - 13)] for k in (.28, .46, .62) for s in (-1, 1)], ewidth=2)
    return f


def feather_(mat, l=98, w=30, bend=12):
    def f(p): p.to(T(0, l / 2))(feather(l, w, bend), mat, 6, eng=[[(0, 0), (bend * .4, -l * .5), (bend * .8, -l * .92)]], ewidth=2)
    return f


def mote(mat, r=34, n=4):
    def f(p): p(star(n, r, r * .3), mat, 6, shadow=0)
    return f


def ember(mat=EMBER, r=26):
    def f(p): p(blob((0, -r), (r * .72, -r * .2), (r * .5, r * .8), (-r * .45, r * .9), (-r * .8, 0)), mat, 8, shadow=0)
    return f


def flame_(mats=(FLAMEMAT, EMBER), l=96, w=48):
    def f(p):
        p.to(T(0, l / 2))(flame(l, w, 8), mats[0], 7)
        p.to(T(1, l / 2 - 5))(flame(l * .58, w * .52, -4), mats[1], 4, shadow=0, outline=0)
    return f


def drop(mat, k=1.):
    def f(p):
        q = p.to(T(0, 4, 0, k))
        q(Shape([np.vstack([spline([(0, -48), (-15, -12), (-28, 14), (-19, 36), (0, 44)]), spline([(0, 44), (19, 36), (28, 14), (15, -12), (0, -48)])])]), mat, 13)
        q(blob((-13, 6), (-6, 0), (-7, 18), (-14, 20)), WHITE, 1, shadow=0, outline=0)
    return f


def bubble(mat, r=30):
    def f(p): p(circle(0, 0, r), mat, r * .7), p(blob((-r * .5, -r * .5), (-r * .1, -r * .66), (-r * .2, -r * .3), (-r * .52, -r * .16)), WHITE, 1, shadow=0, outline=0)
    return f


def arrow(p):
    p(taper([(0, 48), (0, -30)], [7, 7]), WOOD, 2)
    p(poly((-13, -24), (0, -50), (13, -24), (0, -31)), BRIGHT, 5)
    for s in (-1, 1): p(poly((0, 26), (s * 13, 34), (s * 13, 50), (0, 43)), CRIMSON, 3)


def head(p): p(poly((-24, 26), (0, -48), (24, 26), (0, 12)), BRIGHT, 9, eng=[[(0, -40), (0, 10)]], ewidth=2), p(taper([(0, 12), (0, 44)], [11, 9]), WOOD, 3)


def saber(p):
    p(taper([(4, 16), (8, -14), (-6, -50)], [15, 15, 1]), BRIGHT, 6)
    p(taper([(-15, 14), (4, 20), (20, 12)], [6, 8, 6]), COIN, 3), p(taper([(3, 22), (-2, 44)], [9, 8]), LEATHER, 3), p(circle(-3, 45, 5), COIN, 3)


def dagger(steel=BRIGHT, trim=GOLD):
    def f(p):
        p(poly((-10, 10), (-13, -18), (0, -50), (13, -18), (10, 10)), steel, 7, eng=[[(0, 6), (0, -38)]], ewidth=2)
        p(taper([(-23, 6), (0, 14), (23, 6)], [5, 10, 5]), trim, 4), p(taper([(0, 16), (0, 40)], [10, 9]), LEATHER, 3), p(circle(0, 43, 7), trim, 4)
    return f


def blade_(steel=BRIGHT, trim=GOLD):
    def f(p):
        p(poly((-9, 18), (-8, -36), (0, -50), (8, -36), (9, 18)), steel, 6, eng=[[(0, 16), (0, -36)]], ewidth=2)
        p(poly((-24, 14), (24, 14), (20, 23), (-20, 23)), trim, 4), p(taper([(0, 22), (0, 42)], [8, 8]), LEATHER, 3), p(circle(0, 45, 6), trim, 3)
    return f


def axe_(steel=BRIGHT):
    def f(p):
        p(taper([(0, 50), (0, -46)], [8, 7]), WOOD, 3)
        for s, k in ((1, 1), (-1, .8)): p(blob((s * 3, -38), (s * 26 * k, -48), (s * 38 * k, -22), (s * 28 * k, 4), (s * 14 * k, -10), (s * 3, -14)), steel, 7)
    return f


def hammer(p):
    p(taper([(0, 50), (0, -20)], [9, 8]), LEATHER, 3)
    p(poly((-32, -46), (32, -46), (37, -38), (37, -16), (32, -8), (-32, -8), (-37, -16), (-37, -38)), GOLD, 8, eng=[[(-20, -44), (-20, -10)], [(20, -44), (20, -10)]], ewidth=2.4)
    p.to(T(0, -27))(star(4, 13, 4), LIGHT, 2, shadow=0)


def splinter(mat, l=92, w=26):
    def f(p): p(poly((-w * .5, l * .3), (-w * .3, -l * .22), (w * .12, -l * .5), (w * .5, -l * .05), (w * .3, l * .38), (-w * .1, l * .5)), mat, 7, eng=[[(w * .1, -l * .44), (0, l * .42)]], ewidth=1.8)
    return f


def buckler(p):
    p(poly((0, -48), (36, -38), (38, 4), (22, 32), (0, 50), (-22, 32), (-38, 4), (-36, -38)), GOLD, 6)
    p(poly((0, -37), (27, -29), (28, 2), (16, 25), (0, 38), (-16, 25), (-28, 2), (-27, -29)), Mat('#0c1428 #28487c #5c88c8 #d0e4ff', 'brushed', .5, 1), 6), p(star(4, 20, 6), BRIGHT, 4)


def rivet(mat, r=24):
    def f(p): p(circle(0, 0, r), IRON, 6), p(circle(0, 0, r * .66), mat, r * .5)
    return f


def page(p): p(blob((-28, -44), (0, -48), (29, -42), (26, 0), (30, 42), (0, 48), (-30, 43), (-25, 0)), PAPER, 4, eng=[[(-17, y), (18, y - 2)] for y in (-28, -16, -4, 8, 20, 31)], ewidth=2.6)


def sun(p): [p.to(T(rot=i * 30))(poly((-7, -22), (0, -49 if i % 2 == 0 else -38), (7, -22)), GOLD, 4) for i in range(12)], p(circle(0, 0, 24), COIN, 12)


def ray(mat): return lambda p: p(taper([(0, -50), (0, 0), (0, 50)], [1, 13, 1]), mat, 4, shadow=0)


def coin(p): p(circle(0, 0, 38), COIN, 6), p(circle(0, 0, 28), COIN, 5), p.to(T(0, 0))(star(5, 17, 8), GOLD, 4)


def tooth(p): p(poly((-20, 34), (20, 34), (15, 20), (3, -50), (-13, 20)), BRIGHT, 8), p(poly((-26, 32), (26, 32), (26, 46), (-26, 46)), IRON, 4)


def claw(mat=BONE):
    def f(p): p(taper([(10, 40), (-4, 4), (14, -48)], [27, 21, 1]), mat, 8), p(poly((-7, 32), (25, 38), (23, 50), (-9, 45)), LEATHER, 4)
    return f


def raven(p):
    for s in (-1, 1): p(blob((0, -6), (s * 20, -24), (s * 50, -30), (s * 42, -13), (s * 34, -10), (s * 30, 3), (s * 22, 3), (s * 16, 13), (s * 5, 10)), RAVEN, 6, eng=[[(s * 10, -4), (s * 42, -22)], [(s * 10, 3), (s * 30, -6)]], ewidth=1.8)
    p(blob((0, -34), (8, -24), (9, 4), (4, 24), (12, 42), (-12, 42), (-4, 24), (-9, 4), (-8, -24)), RAVEN, 7), p(poly((-4, -31), (0, -46), (4, -31)), BONE, 2), p(circle(0, -25, 2.6), RED, 1, shadow=0)


def puff(mat, k=1.): return lambda p: [p.to(T(x * k, y * k))(circle(0, 0, r * k), mat, r * k * .8, shadow=0, outline=0) for x, y, r in ((-18, 8, 19), (15, 11, 17), (-3, -11, 22), (22, -10, 11), (0, 14, 17))]


def halo(mat, light): return lambda p: (p(Shape(circle(0, 0, 40).polys, circle(0, 0, 28).polys), mat, 5), p(star(4, 19, 6), light, 3, shadow=0))


def curl(mat, tip=None): return lambda p: p(taper([(-14, 48), (-22, 14), (6, -6), (20, -30), (2, -46), (-10, -32)], [22, 18, 14, 10, 6, 2]), mat, 7)


def orb(mat, slit): return lambda p: (p(blob((-46, 0), (-22, -24), (0, -29), (22, -24), (46, 0), (22, 24), (0, 29), (-22, 24)), VOIDSKIN, 6), p(circle(0, 0, 20), mat, 9, shadow=0), p(poly((0, -18), (6, 0), (0, 18), (-6, 0)), slit, 1, shadow=0))


def flash(mat): return lambda p: p(poly((10, -50), (-22, 6), (-3, 5), (-14, 50), (24, -10), (4, -8), (26, -50)), mat, 5, shadow=0)


def boulder(mat, crack=None):
    def f(p):
        p(poly((-38, 22), (-34, -14), (-10, -38), (20, -34), (39, -4), (32, 28), (2, 39)), mat, 14, eng=[[(-12, -32), (-2, -4), (-26, 18)], [(-2, -4), (20, 8), (18, 30)]], ewidth=2.4)
        if crack: [p(taper(l, [2, 5, 2]), crack, 1, shadow=0, outline=0) for l in ([(-13, -30), (-3, -4), (-24, 17)], [(-3, -4), (18, 8), (16, 29)])]
    return f


def gust(mat): return lambda p: [p.to(T(0, y, 0, k))(taper([(-46, 8), (-8, -6), (26, -4), (30, -20), (14, -22)], [2, 8, 9, 7, 2]), mat, 4) for y, k in ((-4, 1), (22, .7))]


def rune_(mat, stone): return lambda p: (p(poly((0, -48), (30, -16), (30, 16), (0, 48), (-30, 16), (-30, -16)), stone, 7), [p(taper(l, [6, 6]), mat, 2, shadow=0) for l in ([(0, -30), (0, 30)], [(0, -28), (15, -10)], [(15, -10), (-14, 12)])])


def flake(mat, r=48):
    def f(p):
        for i in range(6):
            q = p.to(T(rot=i * 60))
            q(taper([(0, 0), (0, -r)], [8, 4]), mat, 3)
            for s in (-1, 1): q(taper([(0, -r * .5), (s * r * .27, -r * .76)], [6, 2.5]), mat, 2.5)
        p(star(6, 13, 8), mat, 4)
    return f


def soul(p): skull(p.to(T(0, 10, 0, 1.25)), Mat('#1c1028 #5c4080 #a88cc8 #f0e0ff', 'grain', .5, .4), VOID)
def horn(mat): return lambda p: p(taper([(-20, 42), (-22, 4), (4, -26), (28, -42)], [28, 25, 15, 1]), mat, 9, eng=[[(-34, 26 - i * 15), (-6 + i * 5, 24 - i * 17)] for i in range(4)], ewidth=2.4)
def moon(p): p(crescent(44, 38, 18, 60), MOONLIGHT, 9)
def lily(p): [p.to(T(0, 14, a))(leaf(l, 27), m, 5) for a, l, m in ((-66, 48, KELP), (66, 48, KELP), (-34, 58, WATER), (34, 58, WATER), (0, 62, PEARL))]


SMOKY = Mat('#0c0c12 #2a2a36 #5c5c70 #a0a0b8', amt=.3, spec=.1)
HOLYFIRE = Mat('#a86c10 #f0b838 #fff0a0 #ffffff', 'cloth', .3, .5)
PIECES = {
    'WARRIOR_ARMS': (blade_(), splinter(BRIGHT), splinter(BRIGHT, 60, 20), ember()),
    'WARRIOR_FURY': (axe_(), drop(RED), ember(), splinter(Mat('#2c0404 #8c1414 #d84838 #ffc8b8', 'brushed', .5, 1), 74, 22)),
    'WARRIOR_PROTECTION': (buckler, splinter(Mat('#0c1428 #28487c #6c98d0 #e0f0ff', 'brushed', .5, 1), 80, 34), rivet(COIN), mote(SPARK, 26)),
    'PALADIN_HOLY': (feather_(GILDED), ray(LIGHT), feather_(WHITE, 72, 24), mote(LIGHT)),
    'PALADIN_PROTECTION': (page, sun, rivet(COIN, 22), mote(LIGHT, 26)),
    'PALADIN_RETRIBUTION': (hammer, blade_(BRIGHT, COIN), flame_((HOLYFIRE, LIGHT), 78, 38), ember(LIGHT, 22)),
    'HUNTER_BEASTMASTERY': (leaf_(FRESH), arrow, leaf_(DEADLEAF, 78, 38, -8), rivet(BRONZE, 20)),
    'HUNTER_MARKSMANSHIP': (arrow, head, feather_(CRIMSON, 74, 24), mote(BRIGHT, 24)),
    'HUNTER_SURVIVAL': (tooth, leaf_(AUTUMN, 84, 40), dagger(BRIGHT, BRONZE), leaf_(DEADLEAF, 62, 32, -7)),
    'ROGUE_ASSASSINATION': (dagger(BRIGHT, BRONZE), drop(TOXIC), bubble(TOXIC), bubble(TOXIC, 18)),
    'ROGUE_COMBAT': (coin, saber, coin, mote(SPARK, 28)),
    'ROGUE_SUBTLETY': (raven, feather_(RAVEN), puff(SMOKY), drop(RED, .55)),
    'PRIEST_DISCIPLINE': (halo(SILVER, PALE), feather_(WHITE), mote(ARCANE, 32), mote(PALE, 26)),
    'PRIEST_HOLY': (flame_((HOLYFIRE, LIGHT)), feather_(GILDED, 88, 28), mote(LIGHT, 40, 8), mote(LIGHT, 24)),
    'PRIEST_SHADOW': (curl(VOIDSKIN), orb(VOID, DARK), splinter(CRYSTAL, 84, 28), ember(VOID, 24)),
    'SHAMAN_ELEMENTAL': (flash(STORM), boulder(BASALT, STORM), flash(STORM), mote(STORM, 28)),
    'SHAMAN_ENHANCEMENT': (axe_(BRONZE), gust(Mat('#3c5c74 #88a8bc #d0e4ec #ffffff', 'cloth', .3, .4)), flame_(l=80, w=40), mote(STORM, 26)),
    'SHAMAN_RESTORATION': (drop(WATER), lily, bubble(WATER), bubble(WATER, 17)),
    'MAGE_ARCANE': (rune_(PALE, ARCANE), splinter(CRYSTAL, 88, 30), mote(STARRY, 36), mote(STARRY, 22)),
    'MAGE_FIRE': (flame_(), feather_(FLAMEMAT), ember(), ember(r=17)),
    'MAGE_FROST': (flake(FROST), splinter(ICE), flake(FROST, 34), splinter(ICE, 50, 18)),
    'WARLOCK_AFFLICTION': (soul, curl(Mat('#0c0418 #381864 #7844b0 #d0a8f0', 'cloth', .5, .5)), drop(Mat('#14042c #4c1c84 #a060e0 #f0d8ff', amt=.2, spec=1), .8), ember(VOID, 22)),
    'WARLOCK_DEMONOLOGY': (horn(OLDBONE), flame_((Mat('#042c04 #1c8010 #60d828 #e8ffb0', 'cloth', .5, .3), FELL)), splinter(FELSTONE, 84, 30), ember(FELL, 22)),
    'WARLOCK_DESTRUCTION': (boulder(BASALT, EMBER), flame_(l=84, w=44), boulder(STONE), ember()),
    'DRUID_BALANCE': (moon, feather_(MOONLIGHT), mote(MOONLIGHT, 44, 4), mote(MOONLIGHT, 25, 4)),
    'DRUID_FERAL': (leaf_(FRESH), leaf_(AUTUMN, 88, 42, -9), claw(), ember(EMBER, 20)),
    'DRUID_RESTORATION': (leaf_(EMERALD), leaf_(PETALS, 66, 42, 4), leaf_(EMERALD, 66, 34, -8), mote(EMERALD, 25)),
}

# --- the shapes, in units of -100 to 100 around the middle, wide enough there to grow over the whole screen --------
turned = lambda s, a, x=0, y=0: s.tf(T(x, y, a)).polys
slash = lambda x, a, l=94, w=30, y=0: turned(taper([(7, -l), (-1, -l * .5), (-4, 0), (-1, l * .5), (7, l)], [1, w * .74, w, w * .74, 1]), a, x, y)
rag = lambda n, r, d, seed: poly(*[(math.cos(t) * k, math.sin(t) * k) for t, k in zip(np.linspace(0, 2 * math.pi, n, endpoint=False), r + d * np.random.default_rng(seed).uniform(-1, 1, n))])
def crescent():
    a, b = np.linspace(-2.2, 2.2, 40), np.linspace(1.75, -1.75, 40)
    out = np.stack([-86 * np.cos(a), 86 * np.sin(a)], 1)
    x, y = out[-1]
    return [np.vstack([out, np.stack([18 - 62 * np.cos(b), y * np.sin(b) / np.sin(1.75)], 1)])]


OPENINGS = {
    'Cut': lambda: [slash(0, 38, 98, 34)],
    'Cross': lambda: [slash(0, 40, 96, 32), slash(0, -40, 96, 32)],
    'Shield': lambda: [poly((0, -88), (62, -68), (66, 6), (40, 56), (0, 90), (-40, 56), (-66, 6), (-62, -68)).polys],
    'Gate': lambda: [Shape([spline([(-46, 92), (-46, -20), (-34, -58), (0, -94), (34, -58), (46, -20), (46, 92)])]).polys],
    'Sun': lambda: [star(16, 92, 52).polys],
    'Star': lambda: [star(4, 96, 30).polys, star(4, 58, 30, 45).polys],
    'Arrow': lambda: [poly((0, -94), (56, 6), (22, -4), (22, 92), (0, 76), (-22, 92), (-22, -4), (-56, 6)).polys],
    'Iris': lambda: [circle(0, 0, 66).polys] + [turned(poly((-5, -60), (-3, -94), (3, -94), (5, -60)), a) for a in range(0, 360, 90)],
    'Jaw': lambda: [poly(*[(x, -44 if i % 2 else -10) for i, x in enumerate(range(-96, 97, 24))], *[(x, 44 if i % 2 else 10) for i, x in enumerate(range(96, -97, -24))]).polys],
    'Drop': lambda: [Shape([np.vstack([spline([(0, -94), (-26, -26), (-56, 24), (-40, 70), (0, 88)]), spline([(0, 88), (40, 70), (56, 24), (26, -26), (0, -94)])])]).polys],
    'Wings': lambda: [blob(*[(s * x, y) for x, y in ((0, -30), (24, -50), (60, -64), (96, -56), (80, -34), (72, -30), (66, -8), (54, -6), (46, 16), (32, 14), (16, 40))], (0, 60)).polys for s in (-1, 1)],
    'Eye': lambda: [blob((-96, 0), (-50, -36), (0, -50), (50, -36), (96, 0), (50, 36), (0, 50), (-50, 36)).polys],
    'Bolt': lambda: [poly((26, -96), (-50, 14), (-8, 10), (-30, 96), (54, -22), (12, -18), (60, -96)).polys],
    'Gust': lambda: [turned(taper([(-6, 0), (30, -26), (72, -12), (90, 34)], [44, 46, 26, 1]), a) for a in range(0, 360, 90)],
    'Diamond': lambda: [poly((0, -94), (54, 0), (0, 94), (-54, 0)).polys] + [turned(poly((0, -14), (11, 0), (0, 14), (-11, 0)), 0, x, y) for x, y in ((-64, -48), (64, -48), (-64, 48), (64, 48))],
    'Flame': lambda: [flame(180, 104, 14).tf(T(0, 90)).polys],
    'Flake': lambda: [turned(poly((-13, 0), (-9, -52), (-26, -70), (-7, -66), (0, -96), (7, -66), (26, -70), (9, -52), (13, 0)), a) for a in range(0, 360, 60)] + [star(6, 44, 34).polys],
    'Portal': lambda: [rag(26, 70, 17, 3).polys],
    'Crack': lambda: [poly((-14, -96), (4, -52), (-22, -26), (-6, -16), (-52, 10), (-94, 4), (-48, 26), (-18, 22), (-24, 56), (-2, 94), (6, 52), (26, 30), (18, 14), (54, 6), (94, -22), (46, -14), (22, -24), (34, -48), (10, -58)).polys],
    'Moon': lambda: [crescent()] + [turned(star(4, 20, 6), 0, 30, -6)],
    'Claws': lambda: [slash(-50, 24, 88, 26, 6), slash(0, 24, 98, 32), slash(50, 24, 88, 26, -6)],
    'Leaf': lambda: [leaf(188, 96, 10).tf(T(-4, 94)).polys],
}


def pieces(name):
    out = []
    for i, draw in enumerate(PIECES[name]):
        c = Canvas(CELL, CELL, 3, f'{name}{i}')
        draw(Pen(c, T(0, 0, 0, ROOM / 52)))
        a = np.asarray(c.finish(), np.float32)
        y, x = np.mgrid[:CELL, :CELL] - CELL / 2 + .5
        out.append(np.dstack([a[..., :3], a[..., 3] * np.clip(ROOM + 2 - np.hypot(x, y), 0, 1)]))
    return np.concatenate(out, 1)


SMALL = {'Iris', 'Moon', 'Flake', 'Sun', 'Portal', 'Star', 'Gust', 'Crack'}  # as wide as high: fewer of them, and larger


def distance(polys, size):
    """How far each pixel lies outside of the shapes, in units of the finished picture."""
    c = Canvas(size, size, 1)
    inside = np.zeros((size, size), bool)
    for q in polys: inside |= np.asarray(c.raster(Shape([q]))) > .5
    inside = ndi.gaussian_filter(inside.astype(np.float32), 3) > .5  # no hard corners
    d = ndi.distance_transform_edt(~inside) - ndi.distance_transform_edt(inside)
    return ndi.gaussian_filter(d.astype(np.float32), 1) * OPEN / size


def wreath(shapes, n, radius, high, size, lean=0):
    """The shape n times around the middle, its top to the outside. radius, high: as a part of the picture."""
    out = []
    for i in range(n):
        a = 2 * np.pi * (i + lean) / n
        c, s_ = np.cos(a), np.sin(a)
        for q in (q for polys in shapes for q in polys):
            q = np.asarray(q, float) * high * size / 190
            x, y = q[:, 0], q[:, 1] - radius * size
            out.append(np.stack([x * c - y * s_, x * s_ + y * c], 1))
    return distance(out, size)


def sign(name):
    """The frame of the portal: the shape of the specialization woven into a wreath of fine lines. Its middle
    is empty."""
    size = OPEN * 2
    r, _ = polar(size)
    width = np.ptp(np.concatenate([np.asarray(q, float) for polys in OPENINGS[name]() for q in polys])[:, 0]) / 190
    v = np.zeros_like(r)

    def lay(d, line, inner, fill):
        nonlocal v
        art = np.maximum(line * np.exp(-(d / .95) ** 2), inner * np.exp(-((d + 5) / .8) ** 2))
        art = np.maximum(art, np.where(d < 0, fill, 0))
        v = np.maximum(v * np.where(d < 0, .25, 1), art)

    n = int(np.clip(round(2 * np.pi * .345 / (max(width, .36) * .185)), 8, 14))
    lay(wreath(OPENINGS[name](), n, .33, .19 if name in SMALL else .235, size, .5), .3, 0, .08)  # behind, between the others
    lay(wreath(OPENINGS[name](), n, .335, .15 if name in SMALL else .175, size), .95, .5, .2)
    if name == 'Eye': lay(wreath([circle(0, 0, 30).polys], n, .335, .175, size), .95, .5, .45)
    return v * np.clip((.497 - r) / .03, 0, 1)


def runes():
    """The circles of the portal with small runes between them. They turn against the wreath."""
    r, u = polar()
    v = np.zeros_like(r)

    def ring(at, line, thick=.9):
        nonlocal v
        v = np.maximum(v, line * np.exp(-((r - at) * OPEN / thick) ** 2))

    for at, line, thick in ((.2, .95, 1.3), (.212, .45, .7), (.247, .4, .7), (.425, .28, .7)): ring(at, line, thick)
    n = 12
    k = n * 4  # small runes: strokes and dots between the two inner circles
    x = (u * k) % 1 - .5
    kind = np.floor(u * k).astype(int) % 4
    y = (r - .2295) * OPEN
    across = x * 2 * np.pi * .2295 / k * OPEN
    rune = np.where(kind == 0, np.hypot(across, y) - 1.6, np.where(kind == 2, np.abs(np.hypot(across, y) - 3.6), np.hypot(np.maximum(np.abs(y) - 4, 0), across + y * .45 * np.where(kind == 1, 1, -1))))
    v = np.maximum(v, .6 * np.exp(-(np.maximum(rune, 0) / .9) ** 2))
    dot = np.hypot((((u * n) % 1) - .5) * 2 * np.pi * .425 / n * OPEN, (r - .425) * OPEN)
    v = np.maximum(v, .7 * np.exp(-(np.maximum(dot - 1.6, 0) / .9) ** 2))
    return v * np.clip((.497 - r) / .03, 0, 1)


def hearth():
    """The sign of the hearth: one soft stroke that winds home into the middle, in a warm light."""
    r, u = polar()
    turns, far = 2.6, .3
    best = np.zeros_like(r)
    for k in range(-1, 4):
        t = (u + k + .25) / turns  # 0 in the middle, 1 at the end of the stroke
        at = far * np.clip(t, 0, 1) ** 1.15
        half = .017 * np.sin(np.pi * np.clip(t, 0, 1) ** .75) ** .7 + 1e-4
        d = np.abs(r - at) / half
        best = np.maximum(best, np.where((t > 0) & (t < 1), 1 / (1 + np.exp(np.minimum((d - 1) * 5, 50))), 0))
    glow = .5 * np.exp(-(r / .2) ** 2) * np.clip((.5 - r) / .2, 0, 1)
    return np.maximum(best * .85, 0) * .9 + glow * (1 - best * .5)


# --- the portal: energy that winds around a hole. The addon turns it and lets it flow into the middle --------------------
# threads around the hole, how far they wind, how wild they are, how much of it is mist
FOLDS = {'Flow': (9, .34, .5, .5), 'Wild': (12, .30, 1.1, .6), 'Hearth': None, 'Runes': None, 'Dark': None}
HOLE = {'Flow': .12, 'Wild': .12, 'Dark': .26}  # its radius, as a part of the picture


def polar(size=OPEN * 2):
    y, x = (np.mgrid[:size, :size] + .5) / size - .5
    return np.hypot(x, y), np.arctan2(y, x) / (2 * np.pi)


def wool(u, w, n, m, seed):
    """Smooth noise, -1 to 1. It goes on around the circle: n waves around, m for each unit outward."""
    grid = np.random.default_rng(seed).uniform(-1, 1, (n, 64))
    return ndi.map_coordinates(grid, [u * n, w * m + 20], order=3, mode='grid-wrap')


def energy(name):
    """Threads of light in a mist, wound around the hole, soft on all sides."""
    n, wind, wild, mist = FOLDS[name]
    r, u = polar()
    w = np.log(np.maximum(r, .01) / HOLE[name])
    u = u + wind * w
    u = u + wild * (.05 * wool(u, w, 5, 1.6, 1) + .022 * wool(u, w, 11, 3.4, 2))
    threads = sum(k * (1 - np.abs(wool(u, w, n * f, .9 * f ** .5, 3 + f))) ** p for k, f, p in ((.75, 1, 7), (.5, 2, 9), (.3, 4, 8)))
    fog = .5 + .5 * wool(u, w, n // 2, 1.1, 21)
    v = threads * (.35 + .65 * fog) + mist * fog ** 2 * .5
    return 1.35 * v * np.clip(w / .35, 0, 1) ** 1.5 * np.clip((.5 - r) / .22, 0, 1) ** 1.3


def fold(name):
    if name == 'Dark':  # what lies behind it all: a hole with a soft edge, and solid from there on over the whole screen
        r, _ = polar(RIM)
        t = np.clip((r / HOLE['Dark'] - 1) / .85, 0, 1)
        return flat((1, 1, 1), t * t * (3 - 2 * t))
    v = hearth() if name == 'Hearth' else runes() if name == 'Runes' else energy(name)
    v = np.asarray(v, np.float32).clip(0, 1).reshape(OPEN, 2, OPEN, 2).mean((1, 3))
    return flat((1, 1, 1), np.round(((v - .05) / .95).clip(0, 1) * (n := 60 if name == 'Hearth' else 24)) / n)


def job(a):
    name, out = a
    if name in FOLDS: return write(out / 'Media/Shared' / f'Fold{name}.tga', tga(fold(name), 0))
    if name in PIECES:
        a = np.asarray(soften(Image.fromarray(np.uint8(pieces(name).clip(0, 1) * 255 + .5), 'RGBA'), .88, .8, .9), np.float32) / 255
        write(out / 'Media/Resources' / f'Homeward_{name}.tga', tga(bleed(bold(a).astype(float))))
        return
    v = np.asarray(sign(name), np.float32).clip(0, 1).reshape(OPEN, 2, OPEN, 2).mean((1, 3))
    write(out / 'Media/Shared' / f'Sign{name}.tga', tga(flat((1, 1, 1), np.round(v * 11) / 11), 5))


def sheet(out, path):
    n = list(PIECES)
    o = Image.new('RGB', (3 * 530, 9 * 146 + 3 * 190), (52, 56, 62))
    t = ImageDraw.Draw(o)
    for i, k in enumerate(n):
        m = Image.open(out / 'Media/Resources' / f'Homeward_{k}.tga')
        o.paste(m, (i % 3 * 530, i // 3 * 146 + 14), m), t.text((i % 3 * 530 + 4, i // 3 * 146 + 2), k)
    for i, k in enumerate(OPENINGS):
        a = Image.new('RGB', (OPEN, OPEN), (8, 6, 4))
        for f, c in (('Sign', (255, 150, 60)),): a.paste(c, mask=Image.open(out / 'Media/Shared' / f'{f}{k}.tga').split()[3].resize((OPEN, OPEN)))
        o.paste(a.resize((180, 180)), (i % 8 * 190, 9 * 146 + i // 8 * 190)), t.text((i % 8 * 190 + 4, 9 * 146 + i // 8 * 190 + 3), k)
    o.save(path)


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', type=Path, default=ROOT)
    ap.add_argument('--sheet', type=Path)
    ap.add_argument('names', nargs='*', help='only these pictures')
    o, t0 = ap.parse_args(), time.time()
    names = o.names or [*PIECES, *OPENINGS, *FOLDS]
    with ProcessPoolExecutor(WORKERS) as pool:
        list(pool.map(job, [(n, o.out) for n in names]))
    if o.sheet: sheet(o.out, o.sheet)
    print(f'{len(names)} pictures in {time.time() - t0:.0f}s')
