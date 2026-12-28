from pyart.motifs import *
from pyart.theme import Theme, Pen

LACQ = Mat('#040818 #142452 #2f4c94 #9cbcf4', amt=.5, spec=1)
SILVER = Mat('#20283a #7886a2 #c4d0e4 #ffffff', 'brushed', .4, 1)
LBLUE = Mat('#0a3a4c #1f8fb4 #3fc7eb #d0f6ff', amt=.4, spec=.9)
VIO = Mat('#12062e #43207e #7d48c8 #dcb8ff', amt=.6, spec=1)
PGOLD = Mat('#3c2a12 #a4823e #e6cc84 #fffbe0', 'brushed', .4, 1)
ARC = emit('#b43ce0', '#ffb4ff')
CHAR = Mat('#080504 #251a16 #50382c #9a6a4a', 'stone', .8, .4)
MOLT = Mat('#4a1402 #c0560a #ffb02c #fff6b0', 'hammer', .4, .9)
FL1 = Mat('#5a0c02 #c93206 #ff7a12 #ffd84a', 'grain', .4, .2, emit=.55)
FL2 = emit('#ff8a10', '#ffe060')
ICE = Mat('#1c4a7c #5a9cd0 #b4e2fa #ffffff', 'crystal', .7, 1)
ICE2 = Mat('#3a78a8 #9ccdea #eefaff #ffffff', 'crystal', .5, 1)
NAVY = Mat('#030a1c #0e2650 #2c5490 #94c0ea', amt=.5, spec=.8)
CY = emit('#58c4f0', '#e8fcff')


def rune(p, s=1, m=LBLUE):
    q = p.to(T(s=s))
    q(circle(0, 0, 15), SILVER, 5)(circle(0, 0, 10), LACQ, 5, shadow=0)
    q(taper([(-5, 5), (0, -7), (5, 5)], [2.6, 2.6, 2.6], False) + taper([(-3.5, 1), (3.5, 1)], [2.4, 2.4], False), m, 1.2, shadow=0, outline=0)


def ar_corner(p):
    p(band(15, 19, -80, 80).tf(T(0, 3)), PGOLD, 2)
    p(gem(15, 22).tf(T(0, -7)), VIO, 5)(gem(6, 10).tf(T(0, -7)), ARC, 2, shadow=0)


def orbit(cv, rx, ry, rot, m, w=6, c=(0, 0)):
    a = Shape(circle(0, 0, rx, ry, 160).polys, circle(0, 0, rx - w, ry - w, 160).polys)
    cv.add(a.tf(T(c[0], c[1], rot)), m, bevel=3)


def planet(cv, x, y, r, m, ring_=False):
    cv.glow(circle(x, y, r), '#c060ff', 10, .6)
    cv.add(circle(x, y, r), m, bevel=r * .9)
    if ring_:
        cv.add(Shape(circle(0, 0, r * 1.7, r * .5).polys, circle(0, 0, r * 1.4, r * .3).polys).tf(T(x, y, -24)), PGOLD, bevel=2)


def ar_emblem(p):
    p(circle(0, -30, 15), VIO, 12)(circle(0, -30, 6), ARC, 5, shadow=0)
    for a in (28, -28, 90):
        p(Shape(circle(0, 0, 30, 11).polys, circle(0, 0, 26.6, 7.6).polys).tf(T(0, -30, a)), PGOLD, 2)


def ar_ring(r, o):
    orbit(r, 308, 206, 45, PGOLD, 8)
    orbit(r, 292, 198, -45, SILVER, 7)
    orbit(r, 250, 214, 0, PGOLD, 5)
    for a, d, s, m, k in ((45, 302, 31, VIO, True), (225, 304, 21, LBLUE, False), (135, 287, 17, VIO, False), (315, 288, 25, LBLUE, True), (90, 238, 11, VIO, False), (270, 238, 11, VIO, False)):
        planet(r, *polar(a, d), s, m, k)
    rim(r, VIO, PGOLD, 209, eng=[[polar(a, 201) for a in range(0, 361, 3)]] + ticks(60, 202, 208))
    r.add(band(207, 212), PGOLD, bevel=2.5)
    for a in range(30, 360, 60):
        rune(Pen(o, at(a, 199)), 1.05)
    Pen(o, at(0, 186))(gem(46, 66).tf(T(0, -33)), PGOLD, 5)(gem(30, 48).tf(T(0, -33)), VIO, 8)(gem(10, 18).tf(T(0, -33)), ARC, 4, shadow=0)
    Pen(o, at(180, 186))(band(18, 24).tf(T(0, -26)), PGOLD, 3)(circle(0, -26, 13), ARC, 10)


def fi_corner(p):
    for a, l, m in ((-46, 19, FL1), (46, 19, FL1), (-20, 24, FL1), (20, 24, FL1), (0, 27, FL2)):
        p.to(T(0, 4, a))(flame(l, 12, a * .08), m, 3, shadow=.2)
    p(circle(0, -1, 5), MOLT, 4)


def phoenix(p):
    for a, l in ((-48, 34), (-32, 44), (32, 44), (48, 34), (-16, 50), (16, 50), (0, 54)):
        p.to(T(0, -26, a))(flame(l * .72, 12, a * .15), FL1 if a % 32 else FL2, 4, shadow=.3)
    p(poly((0, 6), (-9, -8), (-24, -22), (-20, -38), (0, -46), (20, -38), (24, -22), (9, -8)), MOLT, 9, eng=[[(-18, -34), (-5, -24)], [(18, -34), (5, -24)]])
    p(poly((0, 8), (-7, -8), (0, -24), (7, -8)), CHAR, 4)
    p(poly((-7, -22), (-18, -30), (-15, -21)).sym(), FL2, 2, shadow=0)


def fi_ring(r, o):
    rng = np.random.default_rng(3)
    for lay, (n, k, w, m) in enumerate(((25, 1, 46, FL1), (31, .66, 34, FL1), (37, .42, 24, FL2))):
        for i in range(n):
            a = -138 + 276 * i / (n - 1)
            room = 256 / max(abs(math.sin(math.radians(a))), abs(math.cos(math.radians(a)))) - 200
            l = min(room, 150) * k * (.72 + .28 * rng.random()) * (1.0 if i % 2 else .74)
            Pen(r, at(a, 196, rot=(14 if a > 0 else -14)))(flame(max(l, 16), w, (-l * .18 if a > 0 else l * .18)), m, 7, shadow=.15)
    rim(r, CHAR, MOLT, 207)
    for a in range(0, 360, 30):
        o.add(taper([polar(a + 5, 191), polar(a + 11, 200), polar(a + 16, 193), polar(a + 22, 201)], [1, 4.5, 4.5, 1], False), FL2, bevel=2, shadow=0)
    for f in (1, -1):
        for k, (a, l) in enumerate(((88, 118), (74, 112), (60, 98), (46, 80))):
            Pen(o, T(f * 16, -196, f * a))(feather(l, 25, -8 * f), (MOLT, FL1)[k % 2], 6, eng=[[(0, -14), (-5 * f, -l * .85)]], shadow=.6)
    phoenix(Pen(o, T(0, -184, 0, 1.12, sx=1.2)))
    p = Pen(o, at(180, 184))
    p(poly((-58, 0), (-40, -28), (-14, -34), (0, -62), (14, -34), (40, -28), (58, 0)), CHAR, 8)(circle(0, -26, 14), MOLT, 6)(circle(0, -26, 8), FL2, 6, shadow=0)


def fr_corner(p):
    for a, l, w in ((-44, 18, 9), (44, 18, 9), (0, 28, 13)):
        p.to(T(0, 4, a))(crystal(l, w), ICE if a else ICE2, 4)


def flake(p, r=28, m=ICE2):
    for i in range(6):
        q = p.to(T(0, -30, i * 60))
        q(blade(r, 6.5, .3), m, 2.5)
        q(poly((0, -r * .42), (-r * .36, -r * .78), (-r * .22, -r * .82), (0, -r * .6), (r * .22, -r * .82), (r * .36, -r * .78)), m, 2)
    p(gem(12, 14).tf(T(0, -30)), CY, 4)


def fr_ring(r, o):
    for i in range(6):
        a = 30 + 60 * i
        L = 256 / max(abs(math.sin(math.radians(a))), abs(math.cos(math.radians(a)))) - 192
        for da, k, w, m in ((-15, .42, 24, ICE), (15, .42, 24, ICE), (-8, .76, 32, ICE), (8, .76, 32, ICE), (0, 1, 42, ICE2)):
            Pen(r, at(a + da, 192, rot=da * .8))(crystal(L * k, w, .05 if da == 0 else .2), m, 9)
    rim(r, NAVY, ICE2, 205)
    for i in range(48):
        Pen(o, at(i * 7.5, 198))(poly((-7, 5), (0, -9), (7, 5)), ICE if i % 2 else ICE2, 3, shadow=.3)
    flake(Pen(o, T(0, 255, 0, 1.15)), 30)
    Pen(o, at(0, 186))(crystal(60, 26, 0), ICE2, 7)(crystal(36, 18, -.2).tf(T(-17, 0, -20)), ICE, 5)(crystal(36, 18).tf(T(17, 0, 20)), ICE, 5)


def d_corner(p):
    p(gem(16, 22).tf(T(0, -3)), SILVER, 5)


def d_ring(r, o):
    rim(r, LACQ, SILVER, 210, eng=[[polar(a, 201) for a in range(0, 361, 3)]])
    r.add(band(208, 213), SILVER, bevel=2.5)
    rune(Pen(o, T(0, 208)), 1.6)
    for a in (0, 90, 270):
        rune(Pen(o, at(a, 199)), .9)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('MAGE', 'ARCANE', 'Arcane', C('#7d48c8', '#d8bc72', '#ff9cff', '#f6ecff'), LACQ, PGOLD, VIO, LBLUE, '#e07cff', lambda t: 3.6, ar_corner, ar_emblem, ar_ring, 42),
    Theme('MAGE', 'FIRE', 'Fire', C('#ff7a12', '#3a2820', '#ffd84a', '#fff1dc'), LACQ, MOLT, FL1, LBLUE, '#ff8a1c', lambda t: 2.5 + 5.5 * (1 - abs(math.sin(t * math.pi / 14))) , fi_corner, phoenix, fi_ring, 47),
    Theme('MAGE', 'FROST', 'Frost', C('#b4e2fa', '#1f4076', '#e8fcff', '#f0faff'), LACQ, ICE, NAVY, LBLUE, '#a8ecff', lambda t: 2.5 + 5 * (((t + 200) / 19) % 1 if t < 0 else 1 - ((t + 200) / 19) % 1), fr_corner, flake, fr_ring, 43),
    Theme('MAGE', 'DEFAULT', 'Mage', C('#3fc7eb', '#24407c', '#b0ecfc', '#ecf9fd'), LACQ, LACQ, SILVER, LBLUE, '#3fc7eb', lambda t: 4.5, d_corner, lambda p: rune(p.to(T(0, -30)), 1.8), d_ring, 45),
]
