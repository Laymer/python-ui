from pyart.motifs import *
from pyart.theme import Theme, Pen

ENAMEL = Mat('#5b5468 #b9b2c0 #efeaf0 #ffffff', amt=.45, spec=.8)
GOLD = Mat('#3a1f05 #a26a18 #e8b548 #fff3b8', 'hammer', .35, .9)
IVORY = Mat('#6d5636 #cdb88c #f7ecd0 #ffffff', amt=.4, spec=.6)
PINK = Mat('#4d1230 #b34a7c #f48cba #ffd9ea', amt=.4, spec=.7)
SUN = emit('#c98a2c', '#ffd98a')
BLUE = Mat('#040a26 #12307c #2f62c8 #a9ccff', amt=.5, spec=.9)
LIGHTB = emit('#4d86d8', '#d8ecff')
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


def holy_ring(r, o):
    L = [58, 30, 104, 34, 70, 32, 146, 38, 84]
    for i, l in enumerate([58] + L[1:]):
        for f in ((1,) if i == 0 else (1, -1)):
            Pen(r, at(f * i * 7.4, 200))(blade(l, 21 if l > 50 else 15, .92), GOLD if l > 50 else IVORY, 6)
    r.glow(band(195, 214, -62, 62), '#ffd070', 18, .8, False)
    rim(r, ENAMEL, GOLD, 211)
    studs(r, np.arange(75, 286, 7.5), 211, 5.5, GOLD)
    for a in range(-60, 61, 20):
        Pen(o, at(a, 187))(blob((-13, 0), (-13, -12), (0, -24), (13, -12), (13, 0)), GOLD, 4)(blob((-7, -2), (-7, -11), (0, -18), (7, -11), (7, -2)), SUN, 4, shadow=0)
    chalice(Pen(o, T(0, 254, 0, 1.2)))
    seal(Pen(o, at(120, 200)), 1.1), seal(Pen(o, T(*polar(240, 200))), 1.1)


def prot_corner(p):
    p(poly((-14, 5), (-14, -9), (-7, -13), (0, -27), (7, -13), (14, -9), (14, 5)), GOLD, 4)
    p(poly((-7, 2), (-7, -8), (0, -18), (7, -8), (7, 2)), BLUE, 3, shadow=0)


def prot_emblem(p):
    shield(p, BLUE, GOLD, ENAMEL, 46, 64, True)


def spire(p):
    p(poly((-34, 0), (-30, -130), (30, -130), (34, 0)), ENAMEL, 8, eng=[[(-31, -y), (31, -y)] for y in (30, 100)])
    p(poly((-38, -122), (-38, -138), (38, -138), (38, -122)), GOLD, 5)
    p(poly((-31, -136), (0, -236), (31, -136)), BLUE, 10, eng=[[(0, -225), (0, -138)], [(0, -225), (-16, -138)], [(0, -225), (16, -138)]])
    p(poly((-4, -226), (0, -262), (4, -226)), GOLD, 3)
    p(blob((-14, -40), (-14, -76), (0, -96), (14, -76), (14, -40)), GOLD, 4)(blob((-9, -43), (-9, -74), (0, -88), (9, -74), (9, -43)), LIGHTB, 5, shadow=0)


def prot_ring(r, o):
    for f in (1, -1):
        spire(Pen(r, T(f * 214, 40, 0, 1.08)))
        Pen(r, T(f * 206, 44))(poly((-26, 0), (-22, 60), (0, 84), (22, 60), (26, 0)), GOLD, 9)
    for a in (128, 144, 160, 200, 216, 232, 318, 330, 342, 18, 30, 42):
        Pen(r, at(a, 204))(poly((-14, 0), (-12, -14), (0, -38), (12, -14), (14, 0)), GOLD, 5)
    rim(r, ENAMEL, GOLD, 213, eng=ticks(40, 194, 212))
    Pen(o, at(0, 186))(poly((-46, 0), (-40, -26), (-16, -34), (0, -66), (16, -34), (40, -26), (46, 0)), GOLD, 7)(gem(20, 32).tf(T(0, -28)), LIGHTB, 5)
    shield(Pen(o, T(0, 256)), BLUE, GOLD, ENAMEL, 86, 96, True)


def ret_corner(p):
    p(poly((-16, 4), (-9, -10), (0, -26), (9, -10), (16, 4), (0, -3)), DGOLD, 5)
    p(gem(9, 14).tf(T(0, -8)), HOT, 3, shadow=0)


def hammer(p):
    p(poly((-6, 0), (-6, -40), (6, -40), (6, 0)), CRIMSON, 4)
    p(poly((-34, -36), (-30, -48), (-34, -62), (-12, -58), (0, -66), (12, -58), (34, -62), (30, -48), (34, -36), (12, -40), (0, -34), (-12, -40)), DGOLD, 8)
    p(gem(12, 18).tf(T(0, -49)), HOT, 4, shadow=0)


def ret_ring(r, o):
    for f in (1, -1):
        for a, l, w in ((112, 100, 58), (132, 128, 60), (152, 92, 50)):
            banner(Pen(r, at(f * a, 200, rot=f * 14, flip=f < 0)), CRIMSON, DGOLD, l, w)
        Pen(r, at(f * 52, 196))(blade(110, 34, .95), DGOLD, 8, eng=[[(0, -10), (0, -88)]])
        Pen(r, at(f * 74, 196))(blade(60, 28, .95), DGOLD, 7)
    facet = lambda a: 206 + 10 * abs(((a / 15) % 2) - 1)
    rim(r, ENAMEL, DGOLD, facet)
    r.add(band(192, 204), CRIMSON, bevel=4)
    p = Pen(o, T(0, -182))
    p(poly((-9, -50), (-6, -74), (6, -74), (9, -50)), DGOLD, 4)
    p(poly((-66, -10), (-66, -58), (66, -58), (66, -10)), CRIMSON, 8, eng=[[(-52, -10), (-52, -58)], [(52, -10), (52, -58)]])
    p(poly((-108, 2), (-114, -14), (-114, -54), (-108, -70), (-78, -64), (-64, -54), (-64, -14), (-78, -4)).sym(), DGOLD, 11, eng=[[(-84, -6), (-84, -62)], [(84, -6), (84, -62)]])
    p(poly((-30, 0), (-24, -66), (24, -66), (30, 0)), DGOLD, 8)
    p(gem(42, 48).tf(T(0, -38)), CRIMSON, 6)(gem(22, 28).tf(T(0, -38)), HOT, 5, shadow=0)
    Pen(o, at(180, 184))(poly((-17, 0), (-13, -58), (0, -72), (13, -58), (17, 0)), DGOLD, 7, eng=[[(-14, -y), (14, -y - 8)] for y in (12, 26, 40)])


def d_corner(p):
    p(circle(0, -2, 10), GOLD, 5)


def d_ring(r, o):
    rim(r, ENAMEL, GOLD, 213)
    studs(o, range(0, 360, 30), 201, 5, GOLD)
    seal(Pen(o, T(0, 206)), 1.7)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('PALADIN', 'HOLY', 'Holy', C('#f0dfb6', '#c8923a', '#ffd9b0', '#fff6e4'), ENAMEL, IVORY, GOLD, PINK, '#ffcf9a', lambda t: 4.2 + 3.4 * abs(math.cos(t * math.pi / 10)), holy_corner, chalice, holy_ring, 44),
    Theme('PALADIN', 'PROTECTION', 'Protection', C('#2d5dbd', '#dda93f', '#d8ecff', '#eef5ff'), ENAMEL, BLUE, GOLD, PINK, '#bfe0ff', lambda t: 8 if (t + 200) % 20 < 8 else 4, prot_corner, prot_emblem, prot_ring, 52),
    Theme('PALADIN', 'RETRIBUTION', 'Retribution', C('#bd1f2d', '#b67a22', '#ffe39a', '#fff0da'), ENAMEL, DGOLD, CRIMSON, PINK, '#ffd36a', lambda t: 3 + 5 * abs(((t / 16) % 2) - 1), ret_corner, hammer, ret_ring, 48),
    Theme('PALADIN', 'DEFAULT', 'Paladin', C('#f48cba', '#cfa045', '#ffd9ea', '#fff3f7'), ENAMEL, ENAMEL, GOLD, PINK, '#f48cba', lambda t: 5, d_corner, lambda p: seal(p.to(T(0, -36, s=1.8))), d_ring, 46),
]
