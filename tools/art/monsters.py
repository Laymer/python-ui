"""Target frame art for everything that is not a player: one look per creature type.

monsters.py [--out DIR] [KEY ...]    DIR defaults to the repository's PythonUI folder.

Writes Media/Monsters/<Key>/ and Skins/MonsterThemes.lua. A look has only the textures that a unit frame
needs. Three have smoke of their own, the others share the smoke of a class theme to keep the addon small.
The ring around the portrait and the side piece are drawn in enemies.py.
"""
import argparse
import math
import time
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image
import enemies
from build import ROOT, WORKERS, cap, light, tga, write
from pyart.growth import *
from pyart.kit import bleed, plate, render_group
from pyart.render import rgb, to_image
from pyart.theme import Theme
from soften import even
from themes import druid, hunter
from themes.styles import style
from themes.wraps import DARKBONE, Wrap, crossed, longsword

HORN = Mat('#070304 #2a1416 #57302c #a87c68', 'grain', 1, .4)
HIDE_RED = Mat('#0c0203 #3f0d0c #7e2417 #e08050', 'leather', .9, .6)
SCALE_RED = Mat('#120304 #5a130e #a33a1a #ffb070', 'leather', .7, .8)
GRAVE = Mat('#07090a #252b2e #4d575b #93a3a6', 'stone', 1, .25)
SPIRIT = emit('#2c8a94', '#b4fff4')
GRANITE = Mat('#0b0b0a #34332e #69665b #b3ae9c', 'stone', 1.2, .2)
MOSS = Mat('#050a03 #20330f #45642a #8fae58', 'grain', .8, .15)
ROPE = Mat('#100a04 #4a341a #8c6a3a #d8b880', 'grain', 1.1, .2)
BRASS = Mat('#160c02 #6b4715 #b98a34 #ffe3a0', 'hammer', .7, .9)
COPPER = Mat('#120603 #5a2814 #a8562c #ffb88a', 'brushed', .7, .9)
SACK = Mat('#0c0704 #3b2816 #6e5030 #b8935f', 'cloth', 1, .15)
AMBER, STEAMLIGHT, RUNE = emit('#a86008', '#ffc840'), emit('#1a7c8c', '#8cf4ff'), emit('#5a7024', '#d8f090')


# --- parts --------------------------------------------------------------------
def gear(p, mat, r=30, n=10, hub=None, light=None):
    q = []
    for i in range(n):
        for a, k in ((-.30, .8), (-.20, 1), (.20, 1), (.30, .8)):
            t = 2 * math.pi * (i + a) / n
            q.append((math.sin(t) * r * k, -math.cos(t) * r * k))
    p(Shape([q], circle(0, 0, r * .46).polys), mat, r * .14)
    p(Shape(circle(0, 0, r * .56).polys, circle(0, 0, r * .42).polys), hub or IRON, r * .08)
    if light:
        p(circle(0, 0, r * .24), light, r * .2, shadow=0)


def coin(p, r=14, mat=BRASS):
    p(circle(0, 0, r), mat, r * .22)
    p(Shape(circle(0, 0, r * .74).polys, circle(0, 0, r * .62).polys), mat, 1.4, shadow=.6)
    p(gem(r * .55, r * .8), mat, 2, shadow=.5)


def curved_horn(mat, l=62, w=20, bend=24):
    def f(p, g):
        b = bend * g.choice([-1, 1])
        p(taper([(0, 8), (b * .15, -l * .35), (b * .7, -l * .72), (b * 1.5, -l)], [w, w * .85, w * .5, 1]), mat, w * .42,
          eng=[[(-w * .4 + b * t * .4, -l * t), (w * .4 + b * t * .4, -l * t - 4)] for t in (.12, .26, .4, .54)])
    return f


def scales(mat, w=30, h=34):
    return lambda p, g: p(blob((-w * .5, 6), (-w * .5, -h * .45), (0, -h), (w * .5, -h * .45), (w * .5, 6)), mat, 7, eng=[[(0, 4), (0, -h * .7)]])


def bat_wing(p, skin, bone, k=1.0):
    q = p.to(T(s=k))
    tips = [(-14, -112), (40, -104), (74, -58), (72, -6)]
    edge = [(0, 0), (-14, -112), (16, -92), (40, -104), (50, -72), (74, -58), (58, -30), (72, -6), (34, -8)]
    q(poly(*edge), skin, 5)
    for x, y in tips:
        q(taper([(0, 0), (x * .5 - 4, y * .52), (x, y)], [8, 5.5, 1]), bone, 3)


def tombstone(p, mat=GRAVE, w=44, h=66):
    p(Shape([np.vstack([[(-w / 2, 0), (-w / 2, -h * .6)], spline([(-w / 2, -h * .6), (-w * .3, -h * .92), (0, -h), (w * .3, -h * .92), (w / 2, -h * .6)]), [(w / 2, 0)]])]), mat, 6,
      eng=[[(-w * .32, -4), (-w * .2, -h * .3), (-w * .3, -h * .46)], [(w * .1, -h * .9), (w * .24, -h * .66)]])
    p(poly((-3, -14), (-3, -h * .72), (3, -h * .72), (3, -14)) + poly((-11, -h * .56), (11, -h * .56), (11, -h * .47), (-11, -h * .47)), DARK, 1.5, shadow=0)


def claw(mat=BONE, l=46, w=16):
    return lambda p, g: p(taper([(0, 8), (-7, -l * .4), (4, -l * .78), (15, -l)], [w, w * .85, w * .5, .8]), mat, w * .42)


def rope_tie(p, g):
    for x in (-9, 0, 9):
        p(taper([(x - 3, 15), (x + 2, 0), (x - 2, -20)], [8, 9, 8]), ROPE, 3.4, eng=[[(x - 4, y), (x + 4, y - 5)] for y in (8, 0, -8)])


def boulder(p, r, seed, crack=None, moss=True):
    g = np.random.default_rng(seed)
    a = np.sort(g.uniform(0, 2 * math.pi, 3)).tolist() + [i * math.pi / 4 for i in range(8)]
    q = np.array([(math.cos(t) * r * g.uniform(.84, 1.06), math.sin(t) * r * g.uniform(.78, 1)) for t in sorted(a)])
    p(Shape([q]), GRANITE, r * .3, eng=[[(-r * .7, -r * .1), (-r * .2, -r * .3), (0, r * .2)], [(r * .1, -r * .7), (r * .35, -r * .2)]], ewidth=2.4)
    if crack:
        p(taper([(-r * .5, r * .35), (-r * .12, r * .06), (r * .1, -r * .22), (r * .5, -r * .42)], [1, 5, 4, 1], smooth=False), crack, 2, shadow=0, outline=0)
    if moss:
        for x, y, k in ((-.5, -.62, .34), (-.1, -.8, .3), (.3, -.74, .24)):
            p(circle(x * r, y * r, k * r, k * r * .55), MOSS, 4, shadow=.4)


def helm(p, steel, trim, eyes):
    p(blob((0, -70), (-24, -62), (-31, -36), (-28, -12), (-15, 2), (0, 6), (15, 2), (28, -12), (31, -36), (24, -62)), steel, 12)
    p(poly((-26, -36), (-5, -32), (-5, -24), (-24, -28)).sym(), DARK, 3, shadow=0)
    p(poly((-21, -33.5), (-9, -30.5), (-9, -27.5), (-20, -30)).sym(), eyes, 1.5, shadow=0, outline=0)
    p(poly((-4, -74), (4, -74), (5, -20), (0, -12), (-5, -20)), trim, 4)
    p(poly((-3, -14), (3, -14), (2, 4), (-2, 4)), DARK, 2, shadow=0)


def goblin(p, skin, eye, tooth):
    p(poly((-20, -44), (-66, -64), (-54, -42), (-22, -24)).sym(), skin, 7, eng=[[(-28, -38), (-54, -54)], [(28, -38), (54, -54)]])
    p(blob((0, 4), (-15, -2), (-26, -24), (-24, -48), (0, -58), (24, -48), (26, -24), (15, -2)), skin, 11, eng=[[(-14, -46), (-4, -40)], [(14, -46), (4, -40)]])
    p(blob((0, -36), (-6, -18), (-3, -10), (3, -10), (6, -18)), skin, 4, shadow=.5)
    p(blob((-19, -31), (-12, -36), (-6, -29), (-13, -26)).sym(), eye, 2, shadow=0)
    p(taper([(-14, -5), (0, -8), (14, -5)], [2, 3.5, 2]), DARK, 1.5, shadow=0)
    p(poly((-9, -5), (-7, -13), (-4, -6)).sym(), tooth, 1.5, shadow=.3)


# --- looks ----------------------------------------------------------------------
LOOKS, WRAPS, STYLES, SMOKES, NAMES = {}, {}, {}, {}, {}
C = lambda a, b, c, d='#f4f0e8': dict(primary=a, secondary=b, accent=c, text=d)


def look(key, name, colors, mats, glow, corner, emblem, cap, rail, style, smoke=None, band=(-14, 12)):
    """smoke: the class theme that lends its pictures, True for its own, None for none."""
    def deco(f):
        LOOKS[key] = Theme('MONSTER', key, name, colors, *mats, glow, lambda t: 5, corner, emblem, extra=dict(band=band))
        WRAPS[key], STYLES[key], SMOKES[key] = Wrap(f, cap, rail=rail), style, smoke
        return f
    return deco


def spikes_corner(mat, l=26, w=9):
    def f(p):
        for a in (-38, 38):
            p.to(T(0, 4, a))(taper([(0, 0), (0, -l * .75)], [w, .8]), mat, 3)
        p.to(T(0, 4))(taper([(0, 0), (0, -l)], [w * 1.2, .8]), mat, 4)
    return f


def beast_cap(p, side):
    q = p.to(T(-46, 0))
    around(q, tuft(FUR, 40, 15), range(-180, 180, 20), 36)
    around(q, claw(BONE, 52, 17), (-150, -118, -86, -54, -22), 34)
    if side:
        druid.bear(q.to(T(0, 42, 0, 1.4)), FUR, FURTAN, AMBER)
    else:
        hunter_wolf(q.to(T(0, 50, 0, 1.32)))


def hunter_wolf(p):
    wolf(p, Mat('#0a0807 #332a24 #6a5a4c #b8a48c', 'fur', 1, .15), FURTAN, AMBER)


@look('BEAST', 'Beast', C('#6e5138', '#3a2a1e', '#e0a050'), (WOOD, FUR, BONE, BLOOD), '#ff9a3c', spikes_corner(BONE), lambda p: paw(p, FURTAN, BONE),
      beast_cap, FUR, style('mist', .55, .6, .9, (.28, .5, 2.2)), 'HUNTER_BEASTMASTERY')
def beast(s):
    s.grow(tuft(FUR, 44, 15, 4), 15, seed=2, n=6, spin=18)
    s.grow(tuft(FURTAN, 30, 11, 3), 34, seed=6, n=6, spin=22)
    s.grow(claw(BONE, 42, 15), 74, seed=4, n=8, spin=8)


def undead_cap(p, side):
    q = p.to(T(-46, 0))
    around(q, rib(OLDBONE, 74, 15, 22), (-150, -120, -60, -30), 26)
    q.to(T(0, 0, -5 if side else 5))(circle(0, 30, 40, 12), SOOT, 5)
    tombstone(q.to(T(0, 44, -5 if side else 5, 1.5)))
    head(q.to(T(0, 56, 0, .72)), OLDBONE, SPIRIT)


@look('UNDEAD', 'Undead', C('#4d575b', '#2c3a3c', '#9ff0e4'), (GRAVE, DARKBONE, OLDBONE, SOOT), '#7fe8dc', spikes_corner(OLDBONE), lambda p: head(p.to(T(s=.8)), OLDBONE, SPIRIT),
      undead_cap, GRAVE, style('mist', .8, .3, .7, (.25, .55, 4.5)), True)
def undead(s):
    s.grow(rib(OLDBONE, 56, 13, 22), 58, seed=4, n=6, spin=6)
    s.grow(lambda p, g: tombstone(p.to(T(0, 6, g.uniform(-12, 12), g.uniform(.55, .75)))), 116, seed=9, n=4, spin=6)
    s.fog('#04100f #14403e #5cc8bc #d8fff8', reach=44, dens=.95, turb=1.2, cell=64, layer='mist', alpha=.6)


def demon_head(p, k=1.0):
    head(p.to(T(s=k)), Mat('#0a0405 #351416 #6e2c26 #c87c58', 'leather', .8, .5), FEL, HORN)


def demon_cap(p, side):
    q = p.to(T(-44, 0))
    around(q, fire((Mat('#0c2a02 #2f7a0a #7cdc28 #f0ffb0', 'cloth', .5, .3), FEL), 64, 28), (-155, -125, -95, -65, -35), 30, 4)
    demon_head(q.to(T(0, 42)), 1.12)


@look('DEMON', 'Demon', C('#4c1c1a', '#2c5a10', '#a6f040'), (BASALT, HORN, IRON, FEL), '#86f02c', spikes_corner(HORN, 30, 11), lambda p: demon_head(p, .66),
      demon_cap, BASALT, style('flame', .7, .7, 1.1, (.35, .75, .9), add=True), True)
def demon(s):
    s.grow(curved_horn(HORN, 56, 19, 14), 78, seed=4, n=4, spin=8)
    s.grow(fire((Mat('#0c2a02 #2f7a0a #7cdc28 #f0ffb0', 'cloth', .5, .3), FEL), 38, 19), 40, seed=8, n=6)
    s.fog('#0a2a02 #3c9a10 #9cff3c #f4ffc8', reach=42, dens=.85, turb=1.4, cell=60, layer='mist', alpha=.6)


def dragon_eye(p, k=1.0):
    eye(p.to(T(s=k)), SCALE_RED, Mat('#7a1c02 #ff8a10 #ffd040 #ffffff', emit=.8, spec=.4), 66, 46)


def dragon_cap(p, side):
    q = p.to(T(-40, 20))
    for f in (1, -1):
        bat_wing(q.to(T(f * 10, 14, f * 8, .96, sx=f)), HIDE_RED, HORN)
    around(q.to(T(0, -4)), scales(SCALE_RED, 30, 30), range(-180, 180, 36), 22)
    dragon_eye(q.to(T(0, 17)), .95)


@look('DRAGONKIN', 'Dragonkin', C('#7e2417', '#4a120c', '#ffb060'), (HIDE_RED, SCALE_RED, HORN, EMBER), '#ff7a30', spikes_corner(HORN), dragon_eye,
      dragon_cap, SCALE_RED, style('flame', .5, .45, .7, (.3, .62, 2.8), motes=True), 'WARRIOR_FURY')
def dragonkin(s):
    s.grow(lambda p, g: bat_wing(p.to(T(0, 6, -28 * (f := g.choice([-1, 1])), .5, sx=f)), HIDE_RED, HORN), 150, seed=5, n=2, spin=4)
    s.grow(spike(HORN, 40, 15, 6), 58, seed=4, n=6, spin=6)
    s.grow(scales(SCALE_RED, 27, 30), 22, seed=2, n=0, spin=0, jitter=0, size=(.95, 1.05))


def elemental_cap(p, side):
    q = p.to(T(-46, 0))
    around(q, shard((CRYSTAL, DEEPICE), 70, 26, 2), (-165, -120, -75, -30, 20, 160), 26, 3)
    around(q, rock(BASALT, STORM, 24), range(-180, 180, 45), 34, 2)
    orb(q, Mat('#12308c #4aa8ff #a8f0ff #ffffff', emit=.8, spec=.6), BASALT, 26)


def bolt_emblem(p):
    p.glow(poly((8, -60), (-16, -26), (-2, -26), (-10, 0), (18, -36), (4, -36), (16, -60)), '#58b0ff', 12, .6)
    p(poly((8, -60), (-16, -26), (-2, -26), (-10, 0), (18, -36), (4, -36), (16, -60)), STORM, 4)


@look('ELEMENTAL', 'Elemental', C('#302d50', '#2b5a92', '#a8e4ff'), (BASALT, BASALT, CRYSTAL, STORM), '#74c4ff', spikes_corner(CRYSTAL, 28, 12), bolt_emblem,
      elemental_cap, BASALT, style('bolt', .6, .9, .8, (.25, .75, .5), add=True), 'SHAMAN_ELEMENTAL')
def elemental(s):
    s.grow(shard((CRYSTAL, DEEPICE), 48, 20, 2), 52, seed=3, n=6, spin=10)
    s.grow(rock(BASALT, STORM, 20), 44, seed=2, n=8, size=(.7, 1.15))
    s.grow(bolt(STORM, 46, 7), 96, seed=7, n=6, spin=16)


def giant_cap(p, side):
    q = p.to(T(-44, 2))
    for x, y, r, i in ((-30, -34, 27, 1), (24, -40, 23, 2), (-34, 30, 25, 3), (26, 36, 24, 4)):
        boulder(q.to(T(x, y)), r, i + 7 * side, None, i < 3)
    boulder(q, 46, 11 + side, RUNE)


def rune_stone(p):
    p(poly((-20, 0), (-24, -40), (-10, -60), (14, -58), (24, -36), (19, 0)), GRANITE, 9)
    p(taper([(-8, -10), (-8, -46), (9, -32), (-6, -24), (10, -10)], [5, 5], smooth=False), RUNE, 2, shadow=0, outline=0)


@look('GIANT', 'Giant', C('#69665b', '#45642a', '#d8e0a8'), (GRANITE, GRANITE, MOSS, RUNE), '#c4dc78', lambda p: p(blob((-15, 7), (-13, -8), (0, -20), (13, -8), (15, 7)), GRANITE, 5), rune_stone,
      giant_cap, GRANITE, style('mist', .45, .2, .3, (.25, .4, 6)), 'HUNTER_SURVIVAL', (-14, 15))
def giant(s):
    s.grow(lambda p, g: boulder(p.to(T(0, -6)), 22 * g.uniform(.8, 1.2), int(g.integers(99)), RUNE if g.random() < .35 else None, g.random() < .7), 40, seed=6, n=6, spin=0, size=(1, 1))
    s.grow(leaves((MOSS, VINE), 20, 12, 3), 88, seed=3, n=6)


def humanoid_cap(p, side):
    q = p.to(T(-46, 0))
    g = np.random.default_rng(4 + side)
    for x in (-32, -8, 16):
        ragged(CRIMSON, 74, 28)(q.to(T(x, 14, 180)), g)
    crossed(q.to(T(0, -2)), longsword, 44, .92)
    helm(q.to(T(0, 36, 0, 1.12)), STEEL, IRON, REDLIGHT)


@look('HUMANOID', 'Humanoid', C('#4c5762', '#6a1c1c', '#ff8a78'), (IRON, STEEL, LEATHER, CRIMSON), '#ff5a44', spikes_corner(STEEL), lambda p: helm(p.to(T(s=.86)), STEEL, IRON, REDLIGHT),
      humanoid_cap, STEEL, style('smoke', .6, .5, .9, (.25, .45, 3.2)), 'ROGUE_SUBTLETY')
def humanoid(s):
    s.grow(ragged(CRIMSON, 46, 27), 74, seed=6, n=4)
    s.grow(spike(STEEL, 42, 17, 2, IRON), 64, seed=2, n=8, spin=3, jitter=0)
    s.grow(band_part(LEATHER), 128, seed=5, n=5, spin=3)


def band_part(mat, w=26, h=34):
    return lambda p, g: p(poly((-w / 2, 13), (-w * .55, -h * .3), (-w / 2, -h * .62), (w / 2, -h * .62), (w * .55, -h * .3), (w / 2, 13)), mat, 5)


def neutral_cap(p, side):
    q = p.to(T(-46, 0))
    q(blob((-46, 44), (-54, 6), (-30, -34), (0, -44), (30, -34), (54, 6), (46, 44), (0, 54)), SACK, 14, eng=[[(-14, -30), (-28, 6)], [(12, -30), (26, 8)]])
    q(poly((-24, -36), (-32, -66), (-8, -56), (6, -70), (18, -56), (34, -64), (24, -36)), SACK, 6)
    q(taper([(-27, -38), (0, -31), (27, -38)], [10, 11, 10]), ROPE, 4)
    for x, y, r in ((-44, 46, 15), (46, 44, 15), (-24, 56, 16), (22, 56, 16)):
        coin(q.to(T(x, y)), r)
    goblin(q.to(T(0, 42, 0, .98)), Mat('#070b03 #2c3d14 #5f7c30 #b4cf74', 'leather', .8, .4), AMBER, BONE)


@look('NEUTRAL', 'Neutral', C('#8c6a3a', '#5a4020', '#ffd070'), (SACK, BRASS, ROPE, AMBER), '#ffbe48', lambda p: coin(p.to(T(0, -6)), 13), lambda p: coin(p.to(T(0, -28)), 27),
      neutral_cap, BRASS, style('mist', .4, .35, .5, (.3, .48, 4)), 'ROGUE_COMBAT')
def neutral(s):
    s.grow(lambda p, g: coin(p.to(T(0, -10, g.uniform(-20, 20))), 14 * g.uniform(.8, 1.15)), 46, seed=4, n=6, spin=0)
    s.grow(lambda p, g: p(poly((-13, 8), (-11, -30), (0, -42), (11, -30), (13, 8)), SACK, 5, eng=[[(0, 6), (0, -30)]]), 64, seed=7, n=6, spin=8)
    s.grow(rope_tie, 104, seed=2, n=4, spin=3, layer='front')


def mechanical_cap(p, side):
    q = p.to(T(-46, 0))
    for x, y, r, n, m in ((26, -46, 34, 11, BRASS), (-34, 40, 38, 12, STEEL), (30, 46, 26, 9, COPPER)):
        gear(q.to(T(x, y, 9)), m, r, n)
    q(taper([(-58, -20), (-58, -62), (-30, -74)], [15, 15, 15]), COPPER, 6)
    q(circle(-28, -74, 11), BRASS, 4)
    gear(q.to(T(0, 0, 4)), COPPER, 52, 14, BRASS, STEAMLIGHT)


@look('MECHANICAL', 'Mechanical', C('#a8562c', '#4c5762', '#a8f0ff'), (IRON, COPPER, BRASS, STEAMLIGHT), '#80e4f4', lambda p: gear(p.to(T(0, -5)), BRASS, 15, 8), lambda p: gear(p.to(T(0, -29)), BRASS, 30, 10, COPPER, STEAMLIGHT),
      mechanical_cap, COPPER, style('mist', .65, .8, 1.3, (.3, .5, 1.4)), True)
def mechanical(s):
    s.grow(lambda p, g: gear(p.to(T(0, -8, g.uniform(0, 40))), (BRASS, STEEL, COPPER)[int(g.integers(3))], 26 * g.uniform(.75, 1.15), 10), 58, seed=4, n=6, spin=0, size=(1, 1))
    s.grow(lambda p, g: p(poly((-7, 8), (-7, -30), (7, -30), (7, 8)), COPPER, 5)(poly((-10, -26), (-10, -35), (10, -35), (10, -26)), BRASS, 3), 92, seed=6, n=6, spin=4)
    s.fog('#20282c #5c6a70 #b4c4c8 #ffffff', reach=44, dens=.85, turb=1.2, cell=66, layer='mist', alpha=.6)


def critter_cap(p, side):
    q = p.to(T(-40, 0))
    q(taper([(30, 26), (0, 6), (-34, -4), (-52, -28)], [8, 7, 5, 1]), WOOD, 3)
    q(taper([(0, 6), (-22, 24), (-46, 26)], [6, 4, 1]), WOOD, 2.5)
    around(q, leaves((LEAF, LEAF2), 30, 17, 2), (-120, -75, -30, 200), 16, 3)


@look('CRITTER', 'Critter', C('#563a20', '#3b7a1f', '#c8e898'), (WOOD, WOOD, LEAF2, LEAF), '#b8dc80', lambda p: p.to(T(0, 4))(leaf(17, 11), LEAF2, 3), lambda p: p(leaf(46, 25), LEAF2, 5, eng=[[(0, -4), (0, -38)]]),
      critter_cap, WOOD, style('mist', 0, .2, .2, (.12, .2, 6)), None, (-14, -2))
def critter(s):
    s.grow(leaves((LEAF, LEAF2), 21, 13, 1), 118, seed=5, n=3)
    s.grow(thorn(WOOD, 20, 7), 90, seed=2, n=3)


def plain_cap(p, side):
    q = p.to(T(-44, 0))
    around(q, spike(IRON, 40, 17, 3), range(-165, 0, 33), 28)
    boss(q, SOOT, IRON, 38, STEEL)


@look('DEFAULT', 'Unknown', C('#35383d', '#1c1c24', '#c4ccd8'), (SOOT, IRON, STEEL, SOOT), '#b4c0d0', spikes_corner(IRON), lambda p: p(gem(26, 40).tf(T(0, -22)), IRON, 6)(gem(12, 20).tf(T(0, -22)), STEEL, 4),
      plain_cap, IRON, style('smoke', .5, .4, .7, (.2, .3, 5)), 'ROGUE_SUBTLETY')
def plain(s):
    s.grow(spike(IRON, 36, 16, 5), 58, seed=3, n=8, spin=5)
    s.grow(spike(SOOT, 24, 12, 8), 40, seed=5, n=6, spin=10)


# --- output -----------------------------------------------------------------------
OWN = ('portraitRing', 'portraitSmall', 'frameBorder', 'minimapFlanks')
SMOKE = ('barSmoke', 'minimapSmoke')
SIZES = dict(portraitRing=(512, 512), portraitSmall=(256, 256), frameBorder=(256, 256), minimapFlanks=(512, 256), barSmoke=(512, 256), minimapSmoke=(256, 256))
for _key, _style in STYLES.items():
    _style['ring'] = enemies.RING
    _style['add'] = False  # nothing is made of light
    LOOKS[_key].corner = enemies.CORNERS.get(_key, LOOKS[_key].corner)
folder = lambda key: Path('Media/Monsters') / key.title()


def files(key):
    """Every texture of a look -> its file."""
    d = {k: folder(key) / f'{cap(k)}.tga' for k in OWN}
    lender = SMOKES[key]
    if lender:
        where = folder(key) if lender is True else Path('Media') / Path(*(p.title() for p in lender.split('_')))
        d |= {k: where / f'{cap(k)}.tga' for k in SMOKE}
    return d


def render(key, part):
    th, w = LOOKS[key], WRAPS[key]
    if part == 'frameBorder':
        from bold import finish
        a = finish(to_image(bleed(plate(th, 256, 256, 48, 27, 1.25, 8, w.rail, True))), 'FrameBorder', key)
        return {part: np.asarray(even(Image.fromarray(a), 48), np.float32) / 255}
    if part != 'smoke':
        return {part: bleed(enemies.picture(key, part))}
    group = render_group(th, w, 'smoke', kind_of(key))
    for a in group.values():  # calm, deep colors: bright smoke reads as a glow
        a[..., :3] *= .6 / (.35 + a[..., :3].max(-1, keepdims=True))
    return group


kind_of = lambda key: STYLES[key]['kind']


def job(a):
    key, part, out = a
    for k, v in render(key, part).items():
        path = out / folder(key) / f'{cap(k)}.tga'
        path.parent.mkdir(parents=True, exist_ok=True)
        write(path, tga(v))


def lua():
    L = ['-- Generated by tools/art/monsters.py. Do not edit.', 'local _, ns = ...', '', 'ns.MonsterThemes = {']
    num = lambda c: '{ ' + ', '.join(f'{v:.3f}' for v in c) + ', 1 }'
    for key, t in LOOKS.items():
        L += [f'    {key} = {{', f'        name = "{t.name}",', '        colors = {']
        L += [f'            {k} = {num(rgb(t.colors[k]))},' for k in ('primary', 'secondary', 'accent', 'text')]
        L += [f'            glow = {num(light(t))},', '        },']
        L.append('        style = { ' + ', '.join(f'{k} = {str(v).lower() if isinstance(v, bool) else v}' for k, v in STYLES[key].items() if k != 'kind') + ' },')
        L.append('        textures = {')
        for k, p in files(key).items():
            L.append(f'            {k} = "' + f'Interface/AddOns/PythonUI/{p.as_posix()}'.replace('/', '\\\\') + '",')
        L += ['        },', '    },']
    return '\n'.join(L + ['}', ''])


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', type=Path, default=ROOT)
    ap.add_argument('keys', nargs='*')
    o = ap.parse_args()
    t0 = time.time()
    jobs = [(k, p, o.out) for p in OWN + ('smoke',) for k in o.keys or LOOKS if p != 'smoke' or SMOKES[k] is True]
    with ProcessPoolExecutor(WORKERS) as pool:
        list(pool.map(job, jobs))
    (o.out / 'Skins').mkdir(parents=True, exist_ok=True)
    write(o.out / 'Skins/MonsterThemes.lua', lua().encode())
    print(f'{len(jobs)} jobs in {time.time() - t0:.0f}s')
