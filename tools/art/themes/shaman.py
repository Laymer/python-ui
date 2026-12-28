from pyart.motifs import *
from pyart.theme import Theme, Pen

TOTEM = Mat('#1b110b #573a26 #916846 #d2a87c', 'grain', .7, .2)
STONE = Mat('#141619 #434a50 #7a848b #bcc6cb', 'stone', .8, .2)
BLUE = Mat('#021a44 #0a4a9c #2a86ee #b4dcff', amt=.5, spec=.9)
BASALT = Mat('#08090c #262a31 #525a66 #9aa6b4', 'stone', 1, .3)
COPPER = Mat('#2b0f06 #8a3f1c #cf7440 #ffd0a0', 'hammer', .6, .8)
BOLT = emit('#3f9cf4', '#d8f2ff')
LAVA = emit('#c03404', '#ffa02c')
BRONZE = Mat('#1e1307 #6d4a1c #b18237 #f4d58a', 'hammer', .6, .7)
OCHRE = Mat('#2a1606 #85501a #c98936 #f5cf8c', 'leather', .8, .2)
TUSK = Mat('#4c3c26 #ab946a #e6d6ac #fffce8', 'grain', .3, .5)
TEALF = Mat('#04302e #0f756c #39c4b4 #c4fff4', 'grain', .4, .3)
TEAL = emit('#0c8a80', '#5cf0dc')
DRIFT = Mat('#26221d #6f665a #a89d8c #ded5c6', 'grain', .8, .2)
TURQ = Mat('#032c34 #0d7480 #35b8ba #c6fff4', 'smooth', .7, .9)
FOAM = Mat('#3f8c98 #a4dadc #eafcfa #ffffff', amt=.4, spec=.6)
PEARL = Mat('#7a7488 #c9c2d0 #f6f0f4 #ffffff', amt=.3, spec=1)


def el_corner(p):
    p(poly((-16, 5), (-14, -7), (-4, -16), (7, -13), (15, -3), (13, 5)), BASALT, 5)
    p(lightning([(-3, 4), (4, -6), (-2, -9), (3, -27)], 6, 1), BOLT, 2)


def el_emblem(p):
    p(poly((-26, -14), (-20, -44), (4, -56), (25, -38), (22, -10), (-4, 0)), BASALT, 8)
    p(lightning([(6, -62), (-8, -34), (6, -32), (-6, 2)], 11, 2), BOLT, 3)


def el_ring(r, o):
    R = [(24, 268, 34), (45, 304, 58), (70, 252, 30), (92, 240, 20), (112, 256, 30), (134, 300, 56), (157, 258, 30), (203, 258, 30), (227, 300, 58), (250, 252, 28), (272, 240, 20), (290, 254, 30), (315, 304, 60), (338, 264, 34)]
    for a, d, s in R:
        m = 206 + (d - 206) * .5
        r.add(lightning([polar(a - 8, 204), polar(a + 3, m - 4), polar(a - 5, m + 4), polar(a, d)], 14, 7), BOLT, bevel=3)
        rng = np.random.default_rng(a)
        k = np.radians(np.arange(7) * 51.4 + rng.uniform(-15, 15, 7))
        q = rng.uniform(.68, 1, 7) * s * .82
        c = np.array(polar(a, min(d, 246 / max(abs(math.sin(math.radians(a))), abs(math.cos(math.radians(a)))) - s * .8)))
        r.glow(circle(*c, s * .7), '#4aa8ff', 10, .4)
        r.add(Shape([np.c_[np.sin(k) * q, -np.cos(k) * q] + c]), BASALT, bevel=s * .32)
        if s > 50:
            r.add(taper([c + v for v in ((-22, 8), (-6, -8), (6, 6), (24, -12))], [2, 6, 6, 2], False), BOLT, bevel=2, shadow=0)
    for a, b, h in ((52, 84, 268), (140, 162, 288), (218, 196, 288), (308, 280, 268)):
        r.add(lightning([polar(a, h + 14), polar(a + (b - a) * .35, h - 16), polar(a + (b - a) * .5, h + 6), polar(b, h - 22)], 9, 3), BOLT, bevel=2)
    rock = lambda a: 207 + 6 * abs(((a / 17) % 2) - 1) + 5 * abs(((a / 41) % 2) - 1)
    rim(r, BASALT, COPPER, rock)
    for a in range(12, 372, 40):
        o.add(taper([polar(a, 192), polar(a + 7, 200), polar(a + 12, 194), polar(a + 21, 203)], [2, 5, 5, 1], False), LAVA, bevel=2, shadow=0)
    el_emblem(Pen(o, T(0, 254, 0, 1.25, sx=1.2)))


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


def en_ring(r, o):
    for f in (1, -1):
        for k, (h, a0, a1) in enumerate(((236, 100, 170), (262, 112, 158), (290, 124, 148))):
            r.add(taper([polar(f * (a0 + (a1 - a0) * t), h + 10 * math.sin(t * 6)) for t in (0, .3, .6, 1)], [2, 13, 11, 1]), TEAL, bevel=4)
        for a, l in ((-30, 74), (30, 74), (-15, 92), (15, 92), (0, 104)):
            Pen(r, T(f * 206, -146, a))(feather(l, 28), TEALF if abs(a) == 15 else TUSK, 5, eng=[[(0, -10), (0, -l * .85)]])
        totem(Pen(r, T(f * 206, 78, 0, 1.6, sx=f)), False)
    hide = lambda a: 207 + 4 * math.sin(math.radians(a * 12))
    rim(r, OCHRE, BRONZE, hide)
    for a in list(range(-60, 61, 20)) + [150, 165, 195, 210]:
        Pen(o, at(a, 184))(poly((-8, 0), (-9, -29), (9, -29), (8, 0)), TOTEM, 4, eng=[[(-8, -9), (0, -15), (8, -9)], [(-8, -19), (0, -25), (8, -19)]])
    for f in (1, -1):
        Pen(o, at(f * 12, 196))(taper([(0, 0), (f * 14, -24), (f * 2, -56)], [20, 15, 1]), TUSK, 6)
    Pen(o, at(180, 184))(circle(0, -30, 30), BRONZE, 8)(circle(0, -30, 19), STONE, 7)(taper([(-10, -30), (-2, -40), (9, -34), (4, -24), (-3, -28)], [2, 5, 5, 4, 1]), TEAL, 2, shadow=0)
    Pen(o, at(0, 186))(circle(0, -14, 12), BLUE, 6)


def re_corner(p):
    p(blob((0, 6), (-15, -4), (-13, -16), (0, -22), (13, -16), (15, -4)), PEARL, 6, eng=[[(0, 4), (x, -19)] for x in (-10, -4, 4, 10)])
    p(circle(0, 0, 4.5), TURQ, 3)


def shell(p):
    p(blob((0, 0), (-8, -4), (-30, -22), (-26, -44), (-10, -56), (0, -58), (10, -56), (26, -44), (30, -22), (8, -4)), PEARL, 9, eng=[[(0, -3), (x, -50 + abs(x) * .5)] for x in (-24, -15, -6, 6, 15, 24)])
    p(circle(0, -8, 7), TURQ, 5)


def re_ring(r, o):
    ang = lambda t: 212 + t * 196
    sm = lambda x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, x)))
    wv = lambda k, a: 206 + (31 * sm((a - 206) / 75) + 58 * sm((a - 290) / 30) * (1 - sm((a - 325) / 32)) + 66 * sm((a - 366) / 42)) * k
    r.add(band(186, lambda a: wv(1, a), 206, 408), TURQ, bevel=20, engrave=[[polar(a, 200 + (wv(1, a) - 200) * k) for a in np.linspace(222, 402, 60)] for k in (.35, .6, .82)], ewidth=2.5)
    r.add(taper([polar(a, wv(1, a) - 3) for a in range(214, 409, 12)], [3, 12, 16, 20]), FOAM, bevel=6)
    r.add(taper([polar(42, 286), (228, -178), (230, -122), (198, -104), (188, -134), (207, -146)], [44, 36, 28, 20, 12, 3]), TURQ, bevel=10)
    r.add(taper([polar(40, 306), (241, -194), (247, -126), (218, -92)], [17, 14, 11, 2]), FOAM, bevel=5)
    for x, y, s in ((-226, -196, 9), (-190, -238, 6), (-244, -160, 5), (226, -66, 8), (240, -44, 5), (212, -40, 5)):
        r.add(circle(x, y, s), FOAM, bevel=s * .8)
    rim(r, DRIFT, PEARL, 207)
    r.add(band(200, lambda a: 212 + 8 * abs(math.sin(math.radians(a * 7.5))), 60, 206), TURQ, bevel=6)
    studs(o, range(75, 200, 14), 196, 6, PEARL)
    shell(Pen(o, T(26, 252, -8, 1.3)))
    for a, s in ((152, 10), (146, 7), (214, 9)):
        o.add(circle(*polar(a, 222), s), PEARL, bevel=s * .8)


def d_corner(p):
    p(poly((-10, 5), (-10, -8), (10, -8), (10, 5)), STONE, 4)


def d_ring(r, o):
    z = [[polar(a, 196 + (8 if i % 2 else 0)) for i, a in enumerate(np.linspace(0, 360, 73))]]
    rim(r, TOTEM, STONE, 214, eng=z)
    studs(o, range(45, 360, 90), 199, 10, STONE)
    Pen(o, at(180, 185))(circle(0, -17, 14), BLUE, 7)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('SHAMAN', 'ELEMENTAL', 'Elemental', C('#525a66', '#cf7440', '#9ad8ff', '#eaf5fd'), STONE, BASALT, COPPER, BLUE, '#8fd4ff', lambda t: 3 + 5 * abs(((t / 11 + .3) % 2) - 1) * (.6 + .4 * abs(((t / 29) % 2) - 1)), el_corner, el_emblem, el_ring, 47),
    Theme('SHAMAN', 'ENHANCEMENT', 'Enhancement', C('#b18237', '#85501a', '#5cf0dc', '#fbf1dc'), TOTEM, OCHRE, BRONZE, BLUE, '#3fe6d0', lambda t: 7.5 if (t + 208) % 26 > 7 else 5, en_corner, en_emblem, en_ring, 49),
    Theme('SHAMAN', 'RESTORATION', 'Restoration', C('#35b8ba', '#8a8072', '#d0fff6', '#eefbfa'), DRIFT, TURQ, PEARL, BLUE, '#7ff0e4', lambda t: 4.6 + 3 * math.sin(t * math.pi / 15), re_corner, shell, re_ring, 45),
    Theme('SHAMAN', 'DEFAULT', 'Shaman', C('#2a86ee', '#6d4c33', '#9acbff', '#eaf3fd'), TOTEM, TOTEM, STONE, BLUE, '#2a86ee', lambda t: 5, d_corner, el_emblem, d_ring, 48),
]
