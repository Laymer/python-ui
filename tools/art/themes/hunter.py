from pyart.motifs import *
from pyart.theme import Theme, Pen

WOOD = Mat('#1a0f07 #54351c #8d6236 #d3a66c', 'grain', .8, .3)
LEATHER = Mat('#1f110a #5c3820 #92623a #d2a474', 'leather', .7, .3)
GREEN = Mat('#14290c #4c7a30 #aad372 #e6ffc4', amt=.4)
FUR = Mat('#1e1007 #6b4220 #b5793a #f2c883', 'fur', 1, .15)
PALE = Mat('#5a3e22 #b48c58 #e6cb98 #fff6dc', 'fur', .7, .15)
BONE = Mat('#4a3a24 #a89268 #e3d3a8 #fffbe6', 'grain', .35, .5)
AMBER = emit('#b45a08', '#ffb52e')
YEW = Mat('#3a1c0a #8f5524 #cf8d45 #ffd896', 'grain', .5, .8)
SILVER = Mat('#26323d #8494a2 #cfdbe4 #ffffff', 'brushed', .5, 1)
SKY = Mat('#123a5c #3f86b8 #8fcbee #ffffff', amt=.4, spec=.8)
ROPE = Mat('#2b2010 #7a6338 #b89c62 #ead8a6', 'grain', .7, .2)
RUST = Mat('#14100e #453a34 #7c6c62 #c2b2a6', 'stone', .6, .5)
TRAP = emit('#a83a04', '#ff8a24')


def bm_corner(p):
    for a, l in ((-34, 19), (0, 26), (34, 19)):
        p.to(T(a * .2, 3, a))(taper([(0, 0), (-1, -l * .55), (3, -l)], [9, 7, 1]), BONE, 3)
    p(blob((-14, 5), (-10, -5), (0, -8), (10, -5), (14, 5)), FUR, 4)


def mm_corner(p):
    p(poly((-11, 0), (0, -27), (11, 0), (0, -6)), SILVER, 4, eng=[[(0, -20), (0, -8)]])
    p(poly((-4, 6), (-3, -5), (3, -5), (4, 6)), YEW, 2)


def arrow(p, l):
    p(poly((-4, 0), (-4, -l + 20), (4, -l + 20), (4, 0)), YEW, 3)
    p(poly((-17, -l + 26), (0, -l - 26), (17, -l + 26), (0, -l + 14)), SILVER, 6, eng=[[(0, -l - 12), (0, -l + 12)]])
    for i in range(3):
        p(poly((-4, -8 - i * 17), (-20, 2 - i * 17), (-20, -14 - i * 17), (-4, -30 - i * 17)).sym(), GREEN if i == 1 else SKY, 3)


def sv_corner(p):
    p(circle(-7, -5, 9), ROPE, 4, eng=[[(-14, -9), (-1, -1)]])(circle(7, -5, 9), ROPE, 4, eng=[[(0, -9), (13, -1)]])
    p(circle(0, -12, 8), ROPE, 4, eng=[[(-6, -14), (6, -10)]])


def trap(p):
    p(band(17, 25, -100, 100).tf(T(0, -26)), RUST, 4)(band(17, 25, 80, 280).tf(T(0, -26)), RUST, 4)
    for i in range(12):
        p.to(mul(T(0, -26), at(i * 30, 22)))(blade(13, 9, .95), RUST, 3)
    p(circle(0, -26, 8), TRAP, 6)


def d_corner(p):
    p(circle(0, -3, 9), LEATHER, 4, eng=[[(-4, -7), (4, 1)], [(4, -7), (-4, 1)]])


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
fur = lambda t: 4 + 2.4 * math.sin(t * .9) + 1.6 * math.sin(t * 1.7 + 1)
THEMES = [
    Theme('HUNTER', 'BEASTMASTERY', 'Beast Mastery', C('#b5793a', '#e3d3a8', '#ffb52e', '#fff3dc'), LEATHER, FUR, BONE, GREEN, '#ffa826', fur, bm_corner, lambda p: wolf(p.to(T(s=.8)), FUR, PALE, AMBER), 48),
    Theme('HUNTER', 'MARKSMANSHIP', 'Marksmanship', C('#cfdbe4', '#a9682f', '#8fcbee', '#f2f8fc'), WOOD, YEW, SILVER, GREEN, '#dff2ff', lambda t: 3.2, mm_corner, lambda p: arrow(p.to(T(s=.75)), 58), 44),
    Theme('HUNTER', 'SURVIVAL', 'Survival', C('#64853a', '#8a744a', '#ff8a24', '#f3f1dd'), WOOD, ROPE, RUST, GREEN, '#ff8420', lambda t: 4.5 + 3 * abs(math.sin(t * math.pi / 9)), sv_corner, trap, 46),
    Theme('HUNTER', 'DEFAULT', 'Hunter', C('#aad372', '#7a5230', '#d6f2ae', '#f4fae8'), WOOD, WOOD, LEATHER, GREEN, '#aad372', lambda t: 5, d_corner, lambda p: p(feather(56, 22), GREEN, 5, eng=[[(0, -4), (0, -50)]]), 48),
]
