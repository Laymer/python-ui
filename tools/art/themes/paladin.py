from pyart.motifs import *
from pyart.theme import Theme, Pen

ENAMEL = Mat('#5b5468 #b9b2c0 #efeaf0 #ffffff', amt=.45, spec=.8)
GOLD = Mat('#3a1f05 #a26a18 #e8b548 #fff3b8', 'hammer', .35, .9)
IVORY = Mat('#6d5636 #cdb88c #f7ecd0 #ffffff', amt=.4, spec=.6)
PINK = Mat('#4d1230 #b34a7c #f48cba #ffd9ea', amt=.4, spec=.7)
SUN = emit('#c98a2c', '#ffd98a')
BLUE = Mat('#040a26 #12307c #2f62c8 #a9ccff', amt=.5, spec=.9)
CRIMSON = Mat('#200208 #7e0b1c #c4202e #ff9b80', 'cloth', .5, .4)
DGOLD = Mat('#241002 #7d4a10 #c98a26 #ffe08a', 'hammer', .5, .9)
HOT = emit('#e07a10', '#ffe9a8')


def seal(p, s=1):
    q = p.to(T(s=s))
    q(poly((-9, 0), (-13, 22), (-5, 17), (0, 23), (5, 17), (13, 22), (9, 0)), IVORY, 3)
    q(star(12, 12, 15), PINK, 5)


def holy_corner(p):
    p(circle(0, -6, 13), GOLD, 5)(circle(0, -6, 7), SUN, 5, shadow=0)
    for a in (-52, 0, 52):
        p.to(T(0, -6, a))(leaf(20, 7).tf(T(0, -8)), IVORY, 3)


def chalice(p, m=GOLD):
    p(poly((-15, 0), (-13, -6), (-4, -10), (-4, -24), (4, -24), (4, -10), (13, -6), (15, 0)), m, 4)
    p(blob((-20, -56), (-20, -38), (-8, -24), (8, -24), (20, -38), (20, -56), (0, -52)), m, 8, eng=[[(-19, -46), (0, -42), (19, -46)]])
    p(circle(0, -36, 5), PINK, 4)


def prot_corner(p):
    p(poly((-14, 5), (-14, -9), (-7, -13), (0, -27), (7, -13), (14, -9), (14, 5)), GOLD, 4)
    p(poly((-7, 2), (-7, -8), (0, -18), (7, -8), (7, 2)), BLUE, 3, shadow=0)


def prot_emblem(p):
    shield(p, BLUE, GOLD, ENAMEL, 46, 64, True)


def ret_corner(p):
    p(poly((-16, 4), (-9, -10), (0, -26), (9, -10), (16, 4), (0, -3)), DGOLD, 5)
    p(gem(9, 14).tf(T(0, -8)), HOT, 3, shadow=0)


def hammer(p):
    p(poly((-6, 0), (-6, -40), (6, -40), (6, 0)), CRIMSON, 4)
    p(poly((-34, -36), (-30, -48), (-34, -62), (-12, -58), (0, -66), (12, -58), (34, -62), (30, -48), (34, -36), (12, -40), (0, -34), (-12, -40)), DGOLD, 8)
    p(gem(12, 18).tf(T(0, -49)), HOT, 4, shadow=0)


def d_corner(p):
    p(circle(0, -2, 10), GOLD, 5)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('PALADIN', 'HOLY', 'Holy', C('#f0dfb6', '#c8923a', '#ffd9b0', '#fff6e4'), ENAMEL, IVORY, GOLD, PINK, '#ffcf9a', lambda t: 4.2 + 3.4 * abs(math.cos(t * math.pi / 10)), holy_corner, chalice, 44),
    Theme('PALADIN', 'PROTECTION', 'Protection', C('#2d5dbd', '#dda93f', '#d8ecff', '#eef5ff'), ENAMEL, BLUE, GOLD, PINK, '#bfe0ff', lambda t: 8 if (t + 200) % 20 < 8 else 4, prot_corner, prot_emblem, 52),
    Theme('PALADIN', 'RETRIBUTION', 'Retribution', C('#bd1f2d', '#b67a22', '#ffe39a', '#fff0da'), ENAMEL, DGOLD, CRIMSON, PINK, '#ffd36a', lambda t: 3 + 5 * abs(((t / 16) % 2) - 1), ret_corner, hammer, 48),
    Theme('PALADIN', 'DEFAULT', 'Paladin', C('#f48cba', '#cfa045', '#ffd9ea', '#fff3f7'), ENAMEL, ENAMEL, GOLD, PINK, '#f48cba', lambda t: 5, d_corner, lambda p: seal(p.to(T(0, -36, s=1.8))), 46),
]
