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
NIGHT = Mat('#030303 #0f0d10 #252228 #5a5260', amt=.6, spec=.6)
COLD = Mat('#1c1d2c #6c7090 #b4b9d4 #ffffff', 'brushed', .5, 1)
GOREGLOW = emit('#6a0206', '#ff2a24')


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


def su_corner(p):
    p(taper([(-14, 3), (-5, -9), (0, -27)], [6, 6, 1]), COLD, 3)(taper([(14, 3), (5, -9), (0, -27)], [6, 6, 1]), NIGHT, 3)


def dagger(p, m=COLD):
    p(poly((-6, -18), (-7, -40), (0, -62), (7, -40), (6, -18)), m, 4, eng=[[(0, -22), (0, -50)]])
    p(taper([(-15, -22), (-6, -16), (6, -16), (15, -22)], [2, 6, 6, 2]), NIGHT, 3)
    p(poly((-3, 0), (-3, -14), (3, -14), (3, 0)), NIGHT, 2)(circle(0, -2, 4), GOREGLOW, 3)


def d_corner(p):
    p(poly((-10, 4), (0, -14), (10, 4)), DSTEEL, 4)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('ROGUE', 'ASSASSINATION', 'Assassination', C('#3f8d6c', '#2b2320', '#a4f02c', '#eefbe2'), HIDE, VERD, BONE, YELLOW, '#8ee61e', lambda t: 2 + 6 * ((t / 13 + 20) % 1), as_corner, spider, 47),
    Theme('ROGUE', 'COMBAT', 'Combat', C('#98a1ab', '#c48d30', '#c23a34', '#f8f0dc'), HIDE, WORN, BRASS, YELLOW, '#ffc65a', lambda t: 7.5, co_corner, co_emblem, 51),
    Theme('ROGUE', 'SUBTLETY', 'Subtlety', C('#7a1018', '#2a262c', '#ff3a32', '#fbecea'), HIDE, NIGHT, COLD, YELLOW, '#e01c20', lambda t: 2 + 3.5 * (1 - abs(t) / 50), su_corner, dagger, 45),
    Theme('ROGUE', 'DEFAULT', 'Rogue', C('#fff468', '#4a4038', '#fffab0', '#fbf8e6'), HIDE, HIDE, DSTEEL, YELLOW, '#fff468', lambda t: 4.5, d_corner, lambda p: dagger(p, DSTEEL), 46),
]
