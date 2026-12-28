from pyart.motifs import *
from pyart.theme import Theme, Pen

ALA = Mat('#4b4650 #a59fa8 #e4dfe0 #ffffff', 'stone', .3, .5)
RIB = Mat('#55505e #b8b2bc #f4f1f2 #ffffff', 'cloth', .5, .2)
WHITE = Mat('#8f8f98 #d8d8de #ffffff #ffffff', amt=.2, spec=.6)
AGOLD = Mat('#2e2110 #846735 #c4a463 #fbecc0', 'hammer', .4, .8)
ICE = Mat('#143048 #3f7ba6 #93cdee #ffffff', 'crystal', .5, 1, scale=1.4, alpha=.9)
ICEG = emit('#5aa8dc', '#d4f2ff')
SGOLD = Mat('#5a3608 #c08a28 #f6cc62 #fffbd8', 'hammer', .3, .9)
FEA = Mat('#7a6a58 #d6c8b2 #fffaf0 #ffffff', 'grain', .35, .2)
FEA2 = Mat('#8a6a34 #dcb868 #fff0c4 #ffffff', 'grain', .35, .2)
HONEY = emit('#e0982c', '#ffe7a0')
VOID = Mat('#08030f #281040 #562a80 #a56fd8', 'stone', .7, .5)
FLESH = Mat('#0a0312 #35124f #6d2f94 #d58cff', 'smooth', .8, .9)
PEW = Mat('#121016 #46414e #7d7788 #c6c0d0', 'hammer', .7, .6)
MAG = emit('#8a0c78', '#ff4fd8')


def candle(p, s=1):
    q = p.to(T(s=s))
    q(poly((-6, 0), (-6, -26), (6, -26), (6, 0)), WHITE, 4)(flame(18, 8).tf(T(0, -27)), HONEY, 3)


def hexa(r):
    return Shape([[polar(30 + 60 * i, r) for i in range(6)]])


def di_corner(p):
    p(hexa(15).tf(T(0, -7)), AGOLD, 4)(hexa(9.5).tf(T(0, -7)), ICE, 4, shadow=0)


def book(p, s=1):
    q = p.to(T(s=s))
    q(poly((0, 0), (-44, -8), (-46, -42), (0, -34), (46, -42), (44, -8)), AGOLD, 4)
    q(blob((0, -4), (-20, -11), (-39, -12), (-41, -44), (-20, -45), (0, -36)).sym(), WHITE, 5, eng=[[(-35, -y), (-8, -y + 4)] for y in (20, 28, 36)] + [[(35, -y), (8, -y + 4)] for y in (20, 28, 36)])
    q(poly((-3, 4), (-3, -36), (3, -36), (3, 4)), RIB, 2)


def di_ring(r, o):
    for i in (1, 2, 4, 5, 0, 3):
        a = i * 60 + 30
        w = 96
        Pen(r, at(a, 170))(poly((-w, 0), (-w * .92, -40), (-w * .3, -78), (w * .3, -78), (w * .92, -40), (w, 0)), AGOLD, 6, shadow=.7)
        Pen(r, at(a, 170))(poly((-w * .9, 0), (-w * .82, -38), (-w * .26, -70), (w * .26, -70), (w * .82, -38), (w * .9, 0)), ICE, 9, shadow=0, eng=[[(0, -30), (0, -74)]])
    rim(r, ALA, AGOLD, 206)
    for a in range(0, 360, 60):
        Pen(o, at(a, 184))(hexa(19).tf(T(0, -26)), AGOLD, 5)(hexa(11).tf(T(0, -26)), ICEG, 5, shadow=0)
    book(Pen(o, T(0, 252, s=1.35)))


def ho_corner(p):
    for a in (-48, 48, -24, 24, 0):
        p.to(T(0, 5, a))(feather(27 if a == 0 else 23, 11), FEA if abs(a) != 24 else FEA2, 3)
    p(Shape(circle(0, -4, 8).polys, circle(0, -4, 4.4).polys), SGOLD, 2)


def ho_emblem(p):
    for f in (1, -1):
        wing(p.to(T(f * 3, -8, 0, .33, sx=f)), [FEA, FEA2, FEA], 130, 7, 20, 100, 30)
    p(Shape(circle(0, -50, 16, 6).polys, circle(0, -50, 11, 3).polys), HONEY, 2)
    candle(p.to(T(0, 0, s=.8)))


def ho_ring(r, o):
    for f in (1, -1):
        for row, (k, w, m) in enumerate(((1, 42, FEA), (.7, 36, FEA2), (.45, 32, FEA))):
            n = 11
            for i in range(n):
                t = i / (n - 1)
                a = 26 + 92 * t
                x, y = polar(a, 196)
                d = 14 + 62 * t ** .8 + row * 7
                sx, cy = math.sin(math.radians(d)), math.cos(math.radians(d))
                l = min((252 - x) / max(sx, .05), (y + 252) / max(cy, .05), 190) * k * (.84 + .16 * math.sin(i * 2.4))
                Pen(r, T(f * x, y, f * d, 1, sx=f))(feather(max(l, 24), w, -5), m, 7, eng=[[(0, -8), (-4, -l * .88)]], shadow=.5)
    r.glow(Shape(circle(0, -224, 74, 25).polys, circle(0, -226, 58, 13).polys), '#ffd878', 8, .4)
    r.add(Shape(circle(0, -230, 78, 24).polys, circle(0, -230, 63, 13).polys), HONEY, bevel=5)
    rim(r, ALA, SGOLD, 207)
    r.add(band(198, 209), SGOLD, bevel=4)
    p = Pen(o, at(180, 184))
    for f in (1, -1):
        p(taper([(f * 20, -30), (f * 58, -22), (f * 86, -44), (f * 122, -26)], [20, 19, 15, 6]), RIB, 6)
        p(taper([(f * 14, -34), (f * 34, -56), (f * 60, -62)], [16, 15, 9]), RIB, 5)
    p(star(8, 17, 35).tf(T(0, -34)), SGOLD, 7)(circle(0, -34, 11), HONEY, 7, shadow=0)


def sh_corner(p):
    p(taper([(-8, 5), (-6, -10), (6, -20), (14, -13), (8, -8)], [12, 10, 7, 4, 1]), FLESH, 4)
    p(taper([(8, 5), (4, -5), (-6, -10), (-14, -5)], [8, 7, 4, 1]), PEW, 3)


def sh_ring(r, o):
    V = [(14, 60, -30, 17), (38, 138, 34, 26), (63, 92, -30, 21), (88, 48, 26, 16), (116, 72, 26, 20), (139, 120, -36, 25), (160, 50, 22, 16),
         (199, 62, -28, 18), (224, 134, 30, 25), (250, 60, -26, 17), (276, 52, 24, 17), (301, 104, 34, 22), (322, 140, -40, 27), (346, 54, 24, 16)]
    for a, l, b, w in V:
        l *= .98
        Pen(r, at(a, 192))(taper([(0, 0), (b * .5, -l * .35), (-b * .4, -l * .7), (b * .5, -l), (b * 1.1, -l * .93)], [w * 1.5, w * 1.15, w * .85, w * .5, 2]), FLESH, 7)
        for k in (.25, .42, .58):
            Pen(r, at(a, 192))(circle(b * (.42 - abs(k - .3)), -l * k, w * .17), MAG, 2, shadow=0)
    crack = lambda a: 206 + 7 * math.sin(a * .31) + 5 * math.sin(a * .83)
    rim(r, VOID, PEW, crack)
    eye(Pen(o, T(0, 252)), PEW, MAG, 132, 68)
    for a in (30, 75, 105, 255, 285, 330):
        Pen(o, at(a, 197))(gem(9, 20), MAG, 3)


def d_corner(p):
    p(circle(0, -4, 9), WHITE, 5)


def d_ring(r, o):
    rim(r, ALA, WHITE, 212)
    studs(o, range(0, 360, 45), 199, 7, WHITE)
    candle(Pen(o, T(0, 246)), 1.5)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('PRIEST', 'DISCIPLINE', 'Discipline', C('#93cdee', '#b89a5c', '#d4f2ff', '#f0f8fc'), ALA, AGOLD, ICE, WHITE, '#a8e0ff', lambda t: 6 if abs(t) < 26 else 3.5, di_corner, lambda p: book(p.to(T(0, -6)), 1), di_ring, 38),
    Theme('PRIEST', 'HOLY', 'Holy', C('#fff4dc', '#efc05a', '#ffe7a0', '#fffaf0'), ALA, FEA, SGOLD, WHITE, '#ffd76e', lambda t: 3.5 + 4 * ((abs(t) / 12) % 1), ho_corner, ho_emblem, ho_ring, 46),
    Theme('PRIEST', 'SHADOW', 'Shadow', C('#562a80', '#6a6474', '#ff4fd8', '#f5e8fb'), PEW, VOID, PEW, WHITE, '#f03cc8', lambda t: 5 + 2.2 * math.sin(t * .37) + 1.5 * math.sin(t * .9 + 2), sh_corner, lambda p: eye(p.to(T(0, -12)), PEW, MAG), sh_ring, 48),
    Theme('PRIEST', 'DEFAULT', 'Priest', C('#ffffff', '#8c8794', '#f2ead2', '#fbfafa'), ALA, ALA, WHITE, WHITE, '#ffffff', lambda t: 4.5, d_corner, lambda p: candle(p, 1.3), d_ring, 45),
]
