from pyart.motifs import *
from pyart.theme import Theme, Pen

IRON = Mat('#0b0c0f #30343b #6d747e #c3cad2', 'hammer', .8, .5)
STEEL = Mat('#1b222c #6b7886 #b3c0cc #ffffff', 'brushed', .6, .9)
TAN = Mat('#2c190c #7d5431 #c69b6d #f2d6b0', 'leather', .6, .3)
IVORY = Mat('#54452c #b9a67c #efe3c2 #ffffff', amt=.4)
RED = Mat('#1d0204 #7d0a10 #c81f1c #ff8a5c', 'smooth', .6, .8)
BLACK = Mat('#070607 #1f1c1e #4a4344 #9b8f8d', 'hammer', .9, .5)
EMBER = emit('#8a1404', '#ff5a1c', '#ffd890')
BRONZE = Mat('#23130a #7c4f25 #c98f4c #ffe2a6', 'hammer', .5, .8)
SLATE = Mat('#12161b #3c4650 #6d7a86 #b6c2cc', 'stone', .7, .3)


def bolts(cv, angs, r=197, mat=IRON, s=7):
    for a in angs:
        Pen(cv, at(a, r))(poly((-s, -s), (s, -s), (s, s), (-s, s)), mat, 4)


def arms_corner(p):
    p(blade(25, 15, .55).tf(T(0, 3)), STEEL, 5, eng=[[(0, 0), (0, -17)]])
    p(poly((-13, 1), (-9, -6), (9, -6), (13, 1)), TAN, 3)


def arms_emblem(p):
    p(blade(62, 15, .25), STEEL, 6, eng=[[(0, -16), (0, -48)]])
    p(poly((-22, -10), (-19, -17), (19, -17), (22, -10)), IVORY, 4)
    p(poly((-4, 0), (-4, -10), (4, -10), (4, 0)), TAN, 3)


def arms_ring(r, o):
    p = Pen(r, at(45, 190))
    sword(p, STEEL, IVORY, TAN, l=152, w=52)
    p = Pen(r, at(225, 206))
    hilt(p, STEEL, IVORY, TAN, l=92, guard=176)
    for a, l in ((0, 50), (90, 50), (180, 50), (270, 50), (315, 74), (135, 74)):
        Pen(r, at(a, 198))(blade(l, 30, .8), STEEL, 7, eng=[[(0, -8), (0, -l * .7)]])
        Pen(r, at(a, 206))(poly((-22, 0), (-17, -11), (17, -11), (22, 0)), IVORY, 4)
    r.add(band(180, 215), STEEL, bevel=6)
    rim(r, IRON, STEEL, 209)
    for a in (120, 135, 150, 300, 315, 330):
        Pen(o, at(a, 184))(poly((-11, 2), (-11, -29), (11, -29), (11, 2)), TAN, 5, eng=[[(-7, -3), (-7, -25)], [(7, -3), (7, -25)]])
    bolts(o, (0, 90, 180, 270))
    Pen(o, at(45, 183))(poly((-40, 2), (-34, -20), (0, -34), (34, -20), (40, 2), (0, -8)), IVORY, 6)


def fury_corner(p):
    p(taper([(-7, 4), (-6, -8), (2, -17), (15, -19)], [13, 11, 7, 1]), BLACK, 4)
    p(taper([(7, 4), (6, -6), (-1, -13), (-12, -13)], [9, 8, 5, 1]), RED, 3)


def fury_emblem(p):
    axe(p.to(T(-3, 0, -20, .42)), RED, TAN, BLACK, 128)
    axe(p.to(T(3, 0, 20, .42, sx=-1)), RED, TAN, BLACK, 128)


def fury_ring(r, o):
    for f in (1, -1):
        p = Pen(r, T(f * 146, 70, f * 9, 1.2, sx=f))
        axe(p, RED, TAN, BLACK, l=196)
    jag = lambda a: 211 + 9 * abs(((a * 11 / 90) % 2) - 1) * (1 if int(a / 13) % 3 else 1.9)
    rim(r, BLACK, RED, jag)
    for a in (18, -18, 0):
        Pen(r, at(a, 200))(blade(46 if a else 55, 22, .9), BLACK, 6)
    chain(o, [polar(238, 214), polar(215, 236), polar(200, 238), polar(188, 222)], IRON, 10)
    chain(o, [polar(122, 214), polar(145, 236), polar(160, 238), polar(168, 246)], IRON, 10)
    Pen(o, at(180, 186))(gem(46, 58).tf(T(0, -24)), BLACK, 6)(gem(24, 34).tf(T(0, -24)), EMBER, 5)
    studs(o, range(30, 360, 60), 197, 6, IRON)


def prot_corner(p):
    p(poly((-15, 5), (-15, -7), (-9, -7), (-9, -16), (9, -16), (9, -7), (15, -7), (15, 5)), SLATE, 4)
    p(circle(0, -6, 6.5), BRONZE, 5)


def prot_emblem(p):
    shield(p, SLATE, BRONZE, BRONZE, 48, 60)


def prot_ring(r, o):
    bricks = [[polar(a, 232) for a in range(-56, 57, 2)]] + ticks(9, 214, 232, -56, 56) + ticks(8, 232, 244, -50, 50)
    r.add(band(180, 243, -56, 56), SLATE, bevel=8, engrave=bricks)
    for i in range(-3, 4):
        Pen(r, at(i * 17, 238))(poly((-23, 0), (-24, -18), (24, -18), (23, 0)), SLATE, 5)
    for f in (1, -1):
        p = Pen(r, T(f * 219, 74, 0, .86))
        p(poly((-34, 0), (-34, -96), (34, -96), (34, 0)), SLATE, 8, eng=[[(-34, -y), (34, -y)] for y in (24, 48, 72)])
        for x in (-26, 0, 26):
            p(poly((x - 9, -92), (x - 9, -118), (x + 9, -118), (x + 9, -92)), SLATE, 5)
        p(poly((-38, 6), (-38, -8), (38, -8), (38, 6)), BRONZE, 5)(poly((-38, -86), (-38, -100), (38, -100), (38, -86)), BRONZE, 5)
        p(poly((-5, -36), (-5, -66), (5, -66), (5, -36)), DARK, 2, shadow=0)
    rim(r, BRONZE, BRONZE, 213)
    studs(o, range(-80, 81, 20), 201, 6, SLATE)
    shield(Pen(o, T(0, 255)), SLATE, BRONZE, BRONZE, 150, 88)


def d_corner(p):
    p(poly((-9, 4), (-9, -9), (9, -9), (9, 4)), IRON, 4)


def d_ring(r, o):
    rim(r, IRON, STEEL, 214)
    bolts(o, range(0, 360, 45), 200, STEEL, 7)
    Pen(o, at(180, 186))(poly((-20, 0), (-24, -30), (0, -42), (24, -30), (20, 0)), TAN, 7)


notch = lambda t: 4 if (int(t + 200) % 17) < 5 else (8 if int(t + 200) // 17 % 2 else 6.3)
STEP = lambda t: 8 if abs(t) > 30 or abs(t) < 12 else 5.5
C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('WARRIOR', 'ARMS', 'Arms', C('#aebbc7', '#8a6440', '#f3e9cc', '#f4efe2'), IRON, STEEL, IVORY, TAN, '#fff0c4', lambda t: 6.5, arms_corner, arms_emblem, arms_ring, 40),
    Theme('WARRIOR', 'FURY', 'Fury', C('#c4201d', '#2b2628', '#ff6a2a', '#ffe9dc'), BLACK, RED, IRON, TAN, '#ff4a18', notch, fury_corner, fury_emblem, fury_ring, 50),
    Theme('WARRIOR', 'PROTECTION', 'Protection', C('#c08a4a', '#46525d', '#ffdf9e', '#f7efe0'), SLATE, BRONZE, BRONZE, TAN, '#ffd596', STEP, prot_corner, prot_emblem, prot_ring, 52),
    Theme('WARRIOR', 'DEFAULT', 'Warrior', C('#c69b6d', '#4a5058', '#e6c79c', '#f3ece0'), IRON, IRON, STEEL, TAN, '#c69b6d', lambda t: 5, d_corner, prot_emblem, d_ring, 48),
]
