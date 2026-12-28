from pyart.motifs import *
from pyart.theme import Theme, Pen

IRON = Mat('#0b0c0f #30343b #6d747e #c3cad2', 'hammer', .8, .5)
STEEL = Mat('#1b222c #6b7886 #b3c0cc #ffffff', 'brushed', .6, .9)
TAN = Mat('#2c190c #7d5431 #c69b6d #f2d6b0', 'leather', .6, .3)
IVORY = Mat('#54452c #b9a67c #efe3c2 #ffffff', amt=.4)
RED = Mat('#1d0204 #7d0a10 #c81f1c #ff8a5c', 'smooth', .6, .8)
BLACK = Mat('#070607 #1f1c1e #4a4344 #9b8f8d', 'hammer', .9, .5)
BRONZE = Mat('#23130a #7c4f25 #c98f4c #ffe2a6', 'hammer', .5, .8)
SLATE = Mat('#12161b #3c4650 #6d7a86 #b6c2cc', 'stone', .7, .3)


def arms_corner(p):
    p(blade(25, 15, .55).tf(T(0, 3)), STEEL, 5, eng=[[(0, 0), (0, -17)]])
    p(poly((-13, 1), (-9, -6), (9, -6), (13, 1)), TAN, 3)


def arms_emblem(p):
    p(blade(62, 15, .25), STEEL, 6, eng=[[(0, -16), (0, -48)]])
    p(poly((-22, -10), (-19, -17), (19, -17), (22, -10)), IVORY, 4)
    p(poly((-4, 0), (-4, -10), (4, -10), (4, 0)), TAN, 3)


def fury_corner(p):
    p(taper([(-7, 4), (-6, -8), (2, -17), (15, -19)], [13, 11, 7, 1]), BLACK, 4)
    p(taper([(7, 4), (6, -6), (-1, -13), (-12, -13)], [9, 8, 5, 1]), RED, 3)


def fury_emblem(p):
    axe(p.to(T(-3, 0, -20, .42)), RED, TAN, BLACK, 128)
    axe(p.to(T(3, 0, 20, .42, sx=-1)), RED, TAN, BLACK, 128)


def prot_corner(p):
    p(poly((-15, 5), (-15, -7), (-9, -7), (-9, -16), (9, -16), (9, -7), (15, -7), (15, 5)), SLATE, 4)
    p(circle(0, -6, 6.5), BRONZE, 5)


def prot_emblem(p):
    shield(p, SLATE, BRONZE, BRONZE, 48, 60)


def d_corner(p):
    p(poly((-9, 4), (-9, -9), (9, -9), (9, 4)), IRON, 4)


notch = lambda t: 4 if (int(t + 200) % 17) < 5 else (8 if int(t + 200) // 17 % 2 else 6.3)
STEP = lambda t: 8 if abs(t) > 30 or abs(t) < 12 else 5.5
C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('WARRIOR', 'ARMS', 'Arms', C('#942013', '#373244', '#ff983c', '#fff1db'), IRON, STEEL, BRONZE, RED, '#ffb755', lambda t: 6.5, arms_corner, arms_emblem, 40),
    Theme('WARRIOR', 'FURY', 'Fury', C('#9f0e1e', '#26141d', '#ff3844', '#ffebe6'), BLACK, IRON, RED, TAN, '#ff7f36', notch, fury_corner, fury_emblem, 50),
    Theme('WARRIOR', 'PROTECTION', 'Protection', C('#123e85', '#162840', '#ffbe47', '#f4f7ff'), SLATE, STEEL, BRONZE, TAN, '#53aeff', STEP, prot_corner, prot_emblem, 52),
    Theme('WARRIOR', 'DEFAULT', 'Warrior', C('#c69b6d', '#4a5058', '#e6c79c', '#f3ece0'), IRON, IRON, STEEL, TAN, '#c69b6d', lambda t: 5, d_corner, prot_emblem, 48),
]
