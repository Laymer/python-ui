from pyart.motifs import *
from pyart.theme import Theme, Pen

TOTEM = Mat('#1b110b #573a26 #916846 #d2a87c', 'grain', .7, .2)
STONE = Mat('#141619 #434a50 #7a848b #bcc6cb', 'stone', .8, .2)
BLUE = Mat('#021a44 #0a4a9c #2a86ee #b4dcff', amt=.5, spec=.9)
BASALT = Mat('#08090c #262a31 #525a66 #9aa6b4', 'stone', 1, .3)
COPPER = Mat('#2b0f06 #8a3f1c #cf7440 #ffd0a0', 'hammer', .6, .8)
BOLT = emit('#3f9cf4', '#d8f2ff')
BRONZE = Mat('#1e1307 #6d4a1c #b18237 #f4d58a', 'hammer', .6, .7)
OCHRE = Mat('#2a1606 #85501a #c98936 #f5cf8c', 'leather', .8, .2)
TUSK = Mat('#4c3c26 #ab946a #e6d6ac #fffce8', 'grain', .3, .5)
TEAL = emit('#0c8a80', '#5cf0dc')
DRIFT = Mat('#26221d #6f665a #a89d8c #ded5c6', 'grain', .8, .2)
TURQ = Mat('#032c34 #0d7480 #35b8ba #c6fff4', 'smooth', .7, .9)
PEARL = Mat('#7a7488 #c9c2d0 #f6f0f4 #ffffff', amt=.3, spec=1)


def el_corner(p):
    p(poly((-16, 5), (-14, -7), (-4, -16), (7, -13), (15, -3), (13, 5)), BASALT, 5)
    p(lightning([(-3, 4), (4, -6), (-2, -9), (3, -27)], 6, 1), BOLT, 2)


def el_emblem(p):
    p(poly((-26, -14), (-20, -44), (4, -56), (25, -38), (22, -10), (-4, 0)), BASALT, 8)
    p(lightning([(6, -62), (-8, -34), (6, -32), (-6, 2)], 11, 2), BOLT, 3)


def en_corner(p):
    p(taper([(-12, 5), (-13, -8), (-3, -24)], [11, 9, 1]).sym(), TUSK, 4)
    p(circle(0, -1, 8), OCHRE, 4)


def totem(p, wings=True):
    if wings:
        for i, (l, y) in enumerate(((74, -118), (62, -104), (48, -92))):
            p(poly((14, y + 10), (14 + l * .5, y - 4), (14 + l, y - 26), (14 + l * .74, y + 6), (14, y + 22)), (OCHRE, BRONZE, TOTEM)[i], 5, eng=[[(18, y + 12), (l, y - 12)]])
    p(poly((-25, 0), (-27, -62), (27, -62), (25, 0)), TOTEM, 9, eng=[[(-24, -10), (-12, -20), (0, -10), (12, -20), (24, -10)]])
    p(circle(-11, -44, 6).sym(), DARK, 3, shadow=0)(circle(-11, -44, 3).sym(), TEAL, 2, shadow=0)
    p(poly((-14, -26), (14, -26), (10, -33), (-10, -33)), DARK, 2, shadow=0)
    p(poly((-31, -60), (-31, -71), (31, -71), (31, -60)), OCHRE, 4)
    p(poly((-24, -70), (-29, -132), (-15, -146), (15, -146), (29, -132), (24, -70)), BRONZE, 9, eng=[[(-20, -128), (-6, -120)], [(20, -128), (6, -120)]])
    p(poly((-20, -120), (-5, -112), (-18, -108)).sym(), TEAL, 2, shadow=0)
    p(poly((-10, -110), (0, -74), (10, -110)), TUSK, 5)


def en_emblem(p):
    totem(p.to(T(0, 0, 0, .42)))
    totem(p.to(T(0, 0, 0, .42, sx=-1)))


def re_corner(p):
    p(blob((0, 6), (-15, -4), (-13, -16), (0, -22), (13, -16), (15, -4)), PEARL, 6, eng=[[(0, 4), (x, -19)] for x in (-10, -4, 4, 10)])
    p(circle(0, 0, 4.5), TURQ, 3)


def shell(p):
    p(blob((0, 0), (-8, -4), (-30, -22), (-26, -44), (-10, -56), (0, -58), (10, -56), (26, -44), (30, -22), (8, -4)), PEARL, 9, eng=[[(0, -3), (x, -50 + abs(x) * .5)] for x in (-24, -15, -6, 6, 15, 24)])
    p(circle(0, -8, 7), TURQ, 5)


def d_corner(p):
    p(poly((-10, 5), (-10, -8), (10, -8), (10, 5)), STONE, 4)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('SHAMAN', 'ELEMENTAL', 'Elemental', C('#525a66', '#cf7440', '#9ad8ff', '#eaf5fd'), STONE, BASALT, COPPER, BLUE, '#8fd4ff', lambda t: 3 + 5 * abs(((t / 11 + .3) % 2) - 1) * (.6 + .4 * abs(((t / 29) % 2) - 1)), el_corner, el_emblem, 47),
    Theme('SHAMAN', 'ENHANCEMENT', 'Enhancement', C('#b18237', '#85501a', '#5cf0dc', '#fbf1dc'), TOTEM, OCHRE, BRONZE, BLUE, '#3fe6d0', lambda t: 7.5 if (t + 208) % 26 > 7 else 5, en_corner, en_emblem, 49),
    Theme('SHAMAN', 'RESTORATION', 'Restoration', C('#35b8ba', '#8a8072', '#d0fff6', '#eefbfa'), DRIFT, TURQ, PEARL, BLUE, '#7ff0e4', lambda t: 4.6 + 3 * math.sin(t * math.pi / 15), re_corner, shell, 45),
    Theme('SHAMAN', 'DEFAULT', 'Shaman', C('#2a86ee', '#6d4c33', '#9acbff', '#eaf3fd'), TOTEM, TOTEM, STONE, BLUE, '#2a86ee', lambda t: 5, d_corner, el_emblem, 48),
]
