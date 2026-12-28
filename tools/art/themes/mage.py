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


def ar_emblem(p):
    p(circle(0, -30, 15), VIO, 12)(circle(0, -30, 6), ARC, 5, shadow=0)
    for a in (28, -28, 90):
        p(Shape(circle(0, 0, 30, 11).polys, circle(0, 0, 26.6, 7.6).polys).tf(T(0, -30, a)), PGOLD, 2)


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


def fr_corner(p):
    for a, l, w in ((-44, 18, 9), (44, 18, 9), (0, 28, 13)):
        p.to(T(0, 4, a))(crystal(l, w), ICE if a else ICE2, 4)


def flake(p, r=28, m=ICE2):
    for i in range(6):
        q = p.to(T(0, -30, i * 60))
        q(blade(r, 6.5, .3), m, 2.5)
        q(poly((0, -r * .42), (-r * .36, -r * .78), (-r * .22, -r * .82), (0, -r * .6), (r * .22, -r * .82), (r * .36, -r * .78)), m, 2)
    p(gem(12, 14).tf(T(0, -30)), CY, 4)


def d_corner(p):
    p(gem(16, 22).tf(T(0, -3)), SILVER, 5)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('MAGE', 'ARCANE', 'Arcane', C('#7d48c8', '#d8bc72', '#ff9cff', '#f6ecff'), LACQ, PGOLD, VIO, LBLUE, '#e07cff', lambda t: 3.6, ar_corner, ar_emblem, 42),
    Theme('MAGE', 'FIRE', 'Fire', C('#ff7a12', '#3a2820', '#ffd84a', '#fff1dc'), LACQ, MOLT, FL1, LBLUE, '#ff8a1c', lambda t: 2.5 + 5.5 * (1 - abs(math.sin(t * math.pi / 14))) , fi_corner, phoenix, 47),
    Theme('MAGE', 'FROST', 'Frost', C('#b4e2fa', '#1f4076', '#e8fcff', '#f0faff'), LACQ, ICE, NAVY, LBLUE, '#a8ecff', lambda t: 2.5 + 5 * (((t + 200) / 19) % 1 if t < 0 else 1 - ((t + 200) / 19) % 1), fr_corner, flake, 43),
    Theme('MAGE', 'DEFAULT', 'Mage', C('#3fc7eb', '#24407c', '#b0ecfc', '#ecf9fd'), LACQ, LACQ, SILVER, LBLUE, '#3fc7eb', lambda t: 4.5, d_corner, lambda p: rune(p.to(T(0, -30)), 1.8), 45),
]
