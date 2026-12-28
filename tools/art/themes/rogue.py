from pyart.motifs import *
from pyart.theme import Theme, Pen

HIDE = Mat('#0b0908 #2b2320 #55473f #94816f', 'leather', .7, .3)
DSTEEL = Mat('#0c0f13 #353c45 #707a86 #c6d0da', 'brushed', .7, .8)
YELLOW = Mat('#4d4210 #b5a02c #fff468 #ffffd8', amt=.4, spec=.8)
VERD = Mat('#04140f #17493a #3f8d6c #a4e6bf', 'stone', .6, .5)
BONE = Mat('#3f3a28 #97906c #d6cfa4 #fbf8dc', 'grain', .4, .4)
VENOM = emit('#2f8a08', '#a4f02c')
WORN = Mat('#171a1e #596069 #98a1ab #e8eef2', 'hammer', .7, .8)
BRASS = Mat('#2a1704 #8a5a16 #d29a35 #ffeb9c', 'hammer', .5, .9)
RED = Mat('#190305 #64101a #a3252d #ef8068', 'cloth', .6, .3)
NIGHT = Mat('#040308 #120e1c #2a2240 #5c4d86', amt=.6, spec=.6)
COLD = Mat('#1c1d2c #6c7090 #b4b9d4 #ffffff', 'brushed', .5, 1)
VIOLET = emit('#4a1c98', '#a566ff')
SMOKE = Mat('#07050c #1c1530 #43306e #8a68c8', 'smoke', 1, 0, alpha=.95)


def as_corner(p):
    p(taper([(0, 6), (-3, -8), (4, -19), (17, -16)], [15, 11, 7, 1]), VERD, 4)
    p(taper([(2, 5), (7, -3), (3, -11), (-8, -14)], [8, 7, 5, 1]), HIDE, 3)
    p(circle(-7, -15, 3.4) + poly((-10, -16), (-7, -25), (-4, -16)), VENOM, 3)


def spider(p, legs=True):
    if legs:
        for x, k in ((-40, 0), (-46, 1), (-40, 2), (-28, 3)):
            p(taper([(-6, -30), (x * .7, -44 + k * 10), (x, -26 + k * 12), (x * .92, -6 + k * 8)], [6, 5, 4, 1]).sym(), HIDE, 2.5)
    p(blob((0, -2), (-15, -12), (-15, -28), (0, -36), (15, -28), (15, -12)), HIDE, 8)
    p(poly((-6, -8), (6, -8), (0, -18), (6, -28), (-6, -28), (0, -18)), VENOM, 3, shadow=0)
    p(circle(0, -41, 9), VERD, 6)(circle(-3.5, -44, 2).sym(), VENOM, 2, shadow=0)
    p(taper([(-4, -48), (-7, -55), (-3, -60)], [4, 3, 1]).sym(), BONE, 2)


def as_ring(r, o):
    for f in (1, -1):
        for a0, h, a1, w in ((9, 232, 34, 13), (12, 300, 62, 15), (15, 306, 96, 15), (18, 268, 126, 14)):
            am = (a0 + a1) / 2
            r.add(taper([polar(f * a0, 214), polar(f * am * .8, h), polar(f * (a1 - 5), h * .92), polar(f * a1, 200)], [w, w * .95, w * .8, 5]), HIDE, bevel=5)
            r.add(circle(*polar(f * am * .8, h), w * .62), VERD, bevel=5)
    barb = lambda a: 204 + 12 * (((a if a < 180 else 360 - a) / 14) % 1)
    rim(r, HIDE, VERD, barb)
    r.add(band(194, 203), VERD, bevel=4)
    spider(Pen(o, T(0, -181, 0, 1.18, sx=1.5)), False)
    p = Pen(o, T(0, 256))
    p(blob((0, 0), (-24, -10), (-26, -30), (-10, -46), (-9, -60), (9, -60), (10, -46), (26, -30), (24, -10)), VERD, 6)
    p(blob((0, -5), (-17, -13), (-18, -28), (0, -34), (18, -28), (17, -13)), VENOM, 8, shadow=0)
    p(poly((-13, -58), (-11, -72), (11, -72), (13, -58)), BONE, 4)
    for a, l in ((158, 34), (150, 20), (204, 28), (213, 40)):
        x, y = polar(a, 200)
        o.add(blob((x - 5, y - 4), (x - 5, y + l), (x, y + l + 7), (x + 5, y + l), (x + 5, y - 4)), VENOM, bevel=4)


def co_corner(p):
    p(poly((-19, 6), (-19, -4), (-8, -15), (8, -15), (19, -4), (19, 6)), BRASS, 4)
    p(circle(0, -5, 4.6), WORN, 4)


def cutlass(p, l=150, s=1):
    p(Shape([np.vstack([spline([(-9, 0), (-13, -l * .4), (-2, -l * .78), (26, -l)]), spline([(26, -l), (24, -l * .7), (13, -l * .35), (10, 0)])])]), WORN, 7,
      eng=[spline([(-4, -8), (-6, -l * .4), (8, -l * .8)])])


def co_hilt(p):
    p(poly((-6, 0), (-6, -52), (6, -52), (6, 0)), RED, 4, eng=[[(-6, -y), (6, -y - 5)] for y in (10, 20, 30, 40)])
    p(taper([(-24, 2), (-32, -22), (-22, -46), (0, -56)], [12, 13, 10, 7]), BRASS, 5)
    p(poly((-27, 7), (-24, -7), (24, -7), (27, 7)), BRASS, 5)(circle(0, -58, 10), BRASS, 7)


def co_emblem(p):
    for f in (1, -1):
        q = p.to(T(f * 14, -10, -f * 34, .5, sx=-f))
        cutlass(q, 100), co_hilt(q.to(T(rot=180, s=.55)))


def co_ring(r, o):
    for f in (1, -1):
        q = Pen(r, T(f * 158, -92, f * 15, 1.25, sx=f))
        cutlass(q, 122)
    r.add(band(180, 221), BRASS, bevel=11)
    rim(r, WORN, BRASS, 210)
    studs(o, np.arange(7.5, 360, 15), 201, 6.2, BRASS)
    for a in (0, 90, 270):
        Pen(o, at(a, 183))(poly((-30, 0), (-34, -34), (-16, -50), (16, -50), (34, -34), (30, 0)), BRASS, 8)(circle(0, -25, 10), RED, 7)
    for f in (1, -1):
        co_hilt(Pen(o, at(f * 141, 208, 1.75, flip=f < 0)))
    Pen(o, at(180, 184))(circle(0, -27, 26), BRASS, 8)(circle(0, -27, 15), WORN, 7)


def su_corner(p):
    p(taper([(-14, 3), (-5, -9), (0, -27)], [6, 6, 1]), COLD, 3)(taper([(14, 3), (5, -9), (0, -27)], [6, 6, 1]), NIGHT, 3)


def dagger(p, m=COLD):
    p(poly((-6, -18), (-7, -40), (0, -62), (7, -40), (6, -18)), m, 4, eng=[[(0, -22), (0, -50)]])
    p(taper([(-15, -22), (-6, -16), (6, -16), (15, -22)], [2, 6, 6, 2]), NIGHT, 3)
    p(poly((-3, 0), (-3, -14), (3, -14), (3, 0)), NIGHT, 2)(circle(0, -2, 4), VIOLET, 3)


def su_ring(r, o):
    fade_a = lambda a: math.cos(math.radians(a - 262))
    for i, (a, b, h, w) in enumerate(((20, 58, 262, 46), (34, 70, 310, 40), (6, 40, 250, 34), (62, 96, 240, 34), (48, 52, 330, 26))):
        smoke_plume(r, [polar(a - 8, 200), polar((a + b) / 2, (200 + h) / 2 + 8), polar(b, h), polar(b - 14, h + 16)], [w, w, w * .7, 4], SMOKE)
    r.glow(band(196, 206, 10, 100), '#7a3fe0', 22, .5)
    outer = lambda a: 189 + 58 * max(0, fade_a(a)) ** .8
    r.add(band(180, outer), NIGHT, bevel=16)
    r.add(band(lambda a: outer(a) - 1 - 7 * max(0, fade_a(a)), outer, 175, 349), COLD, bevel=3)
    r.add(band(180, 189), COLD, bevel=3)
    for a in (222, 242, 262, 282, 302):
        h = 1 - abs(a - 262) / 90
        Pen(o, at(a, 187))(crescent(15 * h, 13 * h, 8 * h, 90).tf(T(0, -26 * h)), VIOLET, 3)
    Pen(r, at(338, 196, rot=-52))(blade(94, 22, .9), COLD, 6, eng=[[(0, -6), (0, -70)]])
    Pen(r, at(186, 196, rot=52))(blade(94, 22, .9), COLD, 6, eng=[[(0, -6), (0, -70)]])


def d_corner(p):
    p(poly((-10, 4), (0, -14), (10, 4)), DSTEEL, 4)


def d_ring(r, o):
    rim(r, HIDE, DSTEEL, 212, eng=ticks(48, 197, 206))
    for a in range(45, 360, 90):
        Pen(o, at(a, 185))(gem(22, 36).tf(T(0, -14)), DSTEEL, 5)
    Pen(o, at(180, 186))(gem(26, 40).tf(T(0, -17)), YELLOW, 6)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('ROGUE', 'ASSASSINATION', 'Assassination', C('#3f8d6c', '#2b2320', '#a4f02c', '#eefbe2'), HIDE, VERD, BONE, YELLOW, '#8ee61e', lambda t: 2 + 6 * ((t / 13 + 20) % 1), as_corner, spider, as_ring, 47),
    Theme('ROGUE', 'COMBAT', 'Combat', C('#98a1ab', '#c48d30', '#c23a34', '#f8f0dc'), HIDE, WORN, BRASS, YELLOW, '#ffc65a', lambda t: 7.5, co_corner, co_emblem, co_ring, 51),
    Theme('ROGUE', 'SUBTLETY', 'Subtlety', C('#2f2549', '#b4b9d4', '#a566ff', '#ece8fa'), HIDE, NIGHT, COLD, YELLOW, '#9a55ff', lambda t: 2 + 3.5 * (1 - abs(t) / 50), su_corner, dagger, su_ring, 45),
    Theme('ROGUE', 'DEFAULT', 'Rogue', C('#fff468', '#4a4038', '#fffab0', '#fbf8e6'), HIDE, HIDE, DSTEEL, YELLOW, '#fff468', lambda t: 4.5, d_corner, lambda p: dagger(p, DSTEEL), d_ring, 46),
]
