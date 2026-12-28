from pyart.motifs import *
from pyart.theme import Theme, Pen

WOOD = Mat('#1a0f07 #54351c #8d6236 #d3a66c', 'grain', .8, .3)
LEATHER = Mat('#1f110a #5c3820 #92623a #d2a474', 'leather', .7, .3)
GREEN = Mat('#14290c #4c7a30 #aad372 #e6ffc4', amt=.4)
FUR = Mat('#1e1007 #6b4220 #b5793a #f2c883', 'fur', 1, .15)
PALE = Mat('#5a3e22 #b48c58 #e6cb98 #fff6dc', 'fur', .7, .15)
BONE = Mat('#4a3a24 #a89268 #e3d3a8 #fffbe6', 'grain', .35, .5)
GREY = Mat('#17130f #5a4a3c #a08a72 #ecdcc0', 'fur', .8, .15)
AMBER = emit('#b45a08', '#ffb52e')
YEW = Mat('#3a1c0a #8f5524 #cf8d45 #ffd896', 'grain', .5, .8)
SILVER = Mat('#26323d #8494a2 #cfdbe4 #ffffff', 'brushed', .5, 1)
SKY = Mat('#123a5c #3f86b8 #8fcbee #ffffff', amt=.4, spec=.8)
ROPE = Mat('#2b2010 #7a6338 #b89c62 #ead8a6', 'grain', .7, .2)
MOSS = Mat('#0f1a09 #35501d #64853a #a9c46d', 'stone', .8, .1)
RUST = Mat('#14100e #453a34 #7c6c62 #c2b2a6', 'stone', .6, .5)
TRAP = emit('#a83a04', '#ff8a24')


def bm_corner(p):
    for a, l in ((-34, 19), (0, 26), (34, 19)):
        p.to(T(a * .2, 3, a))(taper([(0, 0), (-1, -l * .55), (3, -l)], [9, 7, 1]), BONE, 3)
    p(blob((-14, 5), (-10, -5), (0, -8), (10, -5), (14, 5)), FUR, 4)


def bm_ring(r, o):
    rng = np.random.default_rng(4)
    for i in range(230):
        a = i * 360 / 230
        Pen(r, at(a, 198, rot=20 + rng.uniform(-14, 14)))(leaf(rng.uniform(20, 38), 11, 3), FUR if i % 4 else PALE, 4, shadow=.3)
    rim(r, LEATHER, BONE, 205, eng=ticks(60, 193, 201))
    for f in (1, -1):
        paw(Pen(o, at(f * 137, 194, 1.95, flip=f < 0)), FUR, BONE)
    for a, l in ((330, 88), (314, 124), (298, 80)):
        Pen(r, at(a, 198))(taper([(0, 0), (12, -l * .5), (-8, -l)], [28, 21, 1]), BONE, 8)
    wolf(Pen(o, T(180, -122, 0, 1.68, sx=1.02)), GREY, PALE, AMBER)
    for a in (0, 90, 180, 270):
        Pen(o, at(a, 197))(circle(0, 0, 10), GREEN if a == 180 else BONE, 6)


def mm_corner(p):
    p(poly((-11, 0), (0, -27), (11, 0), (0, -6)), SILVER, 4, eng=[[(0, -20), (0, -8)]])
    p(poly((-4, 6), (-3, -5), (3, -5), (4, 6)), YEW, 2)


def arrow(p, l):
    p(poly((-4, 0), (-4, -l + 20), (4, -l + 20), (4, 0)), YEW, 3)
    p(poly((-17, -l + 26), (0, -l - 26), (17, -l + 26), (0, -l + 14)), SILVER, 6, eng=[[(0, -l - 12), (0, -l + 12)]])
    for i in range(3):
        p(poly((-4, -8 - i * 17), (-20, 2 - i * 17), (-20, -14 - i * 17), (-4, -30 - i * 17)).sym(), GREEN if i == 1 else SKY, 3)


def mm_ring(r, o):
    bow = [(-150, -246), (-196, -222), (-204, -176), (-236, -96), (-232, 0), (-236, 96), (-204, 176), (-196, 222), (-150, 246)]
    r.add(taper([(-152, -240), (-164, 0), (-152, 240)], [3, 3, 3], False), SILVER, bevel=2)
    r.add(taper(bow, [5, 13, 19, 25, 30, 25, 19, 13, 5]), YEW, bevel=10, engrave=[spline(bow[2:-2])])
    rim(r, WOOD, SILVER, 203, eng=ticks(72, 194, 200))
    for y in (-26, 0, 26):
        o.add(poly((-249, y - 9), (-214, y - 9), (-214, y + 9), (-249, y + 9)), LEATHER, bevel=5)
    for f in (1, -1):
        o.add(poly((-222, f * 128), (-190, f * 142), (-200, f * 162), (-232, f * 148)), SILVER, bevel=5)
    for y in (-30, 30):
        o.add(poly((196, y - 7), (246, y - 7), (246, y + 7), (196, y + 7)), LEATHER, bevel=4)
    arrow(Pen(o, T(228, 236)), 440)
    Pen(o, at(0, 186))(poly((-30, 0), (-14, -18), (0, -44), (14, -18), (30, 0)), SILVER, 5)(circle(0, -15, 7), SKY, 5)
    Pen(o, at(180, 186))(poly((-30, 0), (-14, -18), (0, -34), (14, -18), (30, 0)), SILVER, 5)


def sv_corner(p):
    p(circle(-7, -5, 9), ROPE, 4, eng=[[(-14, -9), (-1, -1)]])(circle(7, -5, 9), ROPE, 4, eng=[[(0, -9), (13, -1)]])
    p(circle(0, -12, 8), ROPE, 4, eng=[[(-6, -14), (6, -10)]])


def trap(p):
    p(band(17, 25, -100, 100).tf(T(0, -26)), RUST, 4)(band(17, 25, 80, 280).tf(T(0, -26)), RUST, 4)
    for i in range(12):
        p.to(mul(T(0, -26), at(i * 30, 22)))(blade(13, 9, .95), RUST, 3)
    p(circle(0, -26, 8), TRAP, 6)


def sv_ring(r, o):
    for i in range(-6, 7):
        a = 180 + i * 15.5
        Pen(r, at(a, 206))(poly((-19, 0), (-9, -20), (0, -58 - 10 * (i % 2)), (9, -20), (19, 0)), RUST, 7)
    r.add(band(188, 224, 80, 280), RUST, bevel=9)
    for f in (1, -1):
        for a, l, w in ((58, 128, 22), (44, 150, 24), (30, 98, 20)):
            Pen(r, at(f * a, 192, rot=-f * 6))(blade(l, w, .3), WOOD, 7, eng=[[(-2, -10), (2, -l * .7)]])
        for a in (68, 74):
            Pen(r, at(f * a, 204, rot=f * 32))(feather(64, 20), GREEN if a == 68 else ROPE, 5, eng=[[(0, -8), (0, -56)]])
    rim(r, MOSS, ROPE, 206)
    n = 58
    for i in range(n):
        Pen(o, at(i * 360 / n, 197))(blob((-9, 5), (-3, 9), (9, -4), (4, -9)), ROPE, 4, shadow=.4)
    for f in (1, -1):
        for a in (41, 50):
            Pen(o, at(f * a, 212))(circle(0, 0, 13, 9), ROPE, 5, eng=[[(-9, -3), (9, 3)]])
        Pen(o, at(f * 98, 184))(poly((-24, 0), (-24, -44), (24, -44), (24, 0)), RUST, 7)(circle(0, -22, 9), ROPE, 5)
    Pen(o, at(180, 186))(circle(0, -24, 25), RUST, 8)(circle(0, -24, 12), TRAP, 8)


def d_corner(p):
    p(circle(0, -3, 9), LEATHER, 4, eng=[[(-4, -7), (4, 1)], [(4, -7), (-4, 1)]])


def d_ring(r, o):
    rim(r, WOOD, LEATHER, 213)
    for a in range(0, 360, 60):
        Pen(o, at(a, 184))(poly((-17, 0), (-18, -31), (18, -31), (17, 0)), LEATHER, 5, eng=[[(-12, -4), (-12, -26)], [(12, -4), (12, -26)]])
    Pen(o, at(180, 192, rot=0))(feather(46, 20), GREEN, 5, eng=[[(0, -4), (0, -40)]])


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
fur = lambda t: 4 + 2.4 * math.sin(t * .9) + 1.6 * math.sin(t * 1.7 + 1)
THEMES = [
    Theme('HUNTER', 'BEASTMASTERY', 'Beast Mastery', C('#b5793a', '#e3d3a8', '#ffb52e', '#fff3dc'), LEATHER, FUR, BONE, GREEN, '#ffa826', fur, bm_corner, lambda p: wolf(p.to(T(s=.8)), FUR, PALE, AMBER), bm_ring, 48),
    Theme('HUNTER', 'MARKSMANSHIP', 'Marksmanship', C('#cfdbe4', '#a9682f', '#8fcbee', '#f2f8fc'), WOOD, YEW, SILVER, GREEN, '#dff2ff', lambda t: 3.2, mm_corner, lambda p: arrow(p.to(T(s=.75)), 58), mm_ring, 44),
    Theme('HUNTER', 'SURVIVAL', 'Survival', C('#64853a', '#8a744a', '#ff8a24', '#f3f1dd'), WOOD, ROPE, RUST, GREEN, '#ff8420', lambda t: 4.5 + 3 * abs(math.sin(t * math.pi / 9)), sv_corner, trap, sv_ring, 46),
    Theme('HUNTER', 'DEFAULT', 'Hunter', C('#aad372', '#7a5230', '#d6f2ae', '#f4fae8'), WOOD, WOOD, LEATHER, GREEN, '#aad372', lambda t: 5, d_corner, lambda p: p(feather(56, 22), GREEN, 5, eng=[[(0, -4), (0, -50)]]), d_ring, 48),
]
