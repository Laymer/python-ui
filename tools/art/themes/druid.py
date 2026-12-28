from pyart.motifs import *
from pyart.theme import Theme, Pen

WOOD = Mat('#150d07 #48321c #7c5b34 #bd9760', 'grain', 1, .2)
LEAF = Mat('#0a1c06 #2f5a18 #5f9430 #bfe47c', 'grain', .5, .3)
ORANGE = Mat('#4a1c02 #b4500a #ff7c0a #ffd49c', amt=.4, spec=.7)
MID = Mat('#040818 #131f48 #2e4484 #93abe6', amt=.6, spec=.9)
SILV = Mat('#242a3c #7f8aa6 #ccd6ea #ffffff', 'brushed', .4, 1)
SUNG = Mat('#4c2604 #b87414 #f8c23c #fff6bc', 'hammer', .3, .9)
MOONG = emit('#8fa6e0', '#f2f7ff')
HIDE = Mat('#0e0a08 #3a2a1e #6e5138 #b48e66', 'fur', 1, .15)
FURC = Mat('#2a1404 #8a5018 #d08a34 #ffd88c', 'fur', .9, .15)
BONE = Mat('#4a3a24 #a89268 #e3d3a8 #fffbe6', 'grain', .35, .5)
PALE = Mat('#5a4228 #b0906a #e2caa2 #fff8e4', 'fur', .5, .15)
BLOOD = emit('#a82404', '#ff7a1c')
BARK = Mat('#10180a #374a22 #66803e #a9c470', 'grain', 1, .2)
MOSS = Mat('#0c2208 #327020 #6cb83c #d2f890', 'grain', .5, .3)
PINK = Mat('#7c2c50 #d0769c #ffc0d6 #ffffff', amt=.3, spec=.3)


def ba_corner(p):
    p(star(4, 7, 21, 0).tf(T(0, -6)), SILV, 5)(circle(0, -6, 5), MOONG, 4, shadow=0)


def ba_emblem(p):
    p(crescent(27, 24, 13, 90).tf(T(-4, -30)), SILV, 6)
    for i in range(8):
        p.to(T(9, -30, i * 45))(blade(17, 6, .95), SUNG, 2)
    p(circle(9, -30, 9), SUNG, 7)


def fe_corner(p):
    p(taper([(-9, 4), (-11, -9), (-4, -26)], [10, 8, 1]).sym(), BONE, 4)
    p(blob((-16, 6), (-11, -4), (0, -2), (11, -4), (16, 6)), HIDE, 3)


def fe_emblem(p):
    cat(p.to(T(-2, 0, 0, .95)), FURC, PALE, BLOOD)


def re_corner(p):
    for a in (-44, 44):
        p.to(T(0, 4, a))(leaf(24, 13), MOSS, 3, eng=[[(0, -3), (0, -19)]])
    p.to(T(0, 4))(leaf(28, 14), LEAF, 3, eng=[[(0, -3), (0, -22)]])


def tree(p):
    p(taper([(0, 0), (-2, -18), (0, -34)], [16, 10, 8]) + taper([(-3, -4), (-16, 0), (-26, 4)], [8, 5, 1]).sym(), BARK, 4)
    for x, y, r in ((-17, -36, 13), (17, -36, 13), (0, -48, 16), (-8, -32, 9), (9, -33, 9)):
        p(circle(x, y, r), MOSS, 7)
    p(circle(-10, -45, 3.4) + circle(9, -50, 3.4) + circle(16, -35, 3.4), PINK, 2)


def d_corner(p):
    p.to(T(0, 4))(leaf(18, 12), LEAF, 3)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('DRUID', 'BALANCE', 'Balance', C('#2e4484', '#f0b838', '#dce8ff', '#eef3ff'), WOOD, MID, SILV, ORANGE, '#cfe0ff', lambda t: 2.5 + 5 * math.sqrt(max(0, 1 - (t / 50) ** 2)), ba_corner, ba_emblem, 45),
    Theme('DRUID', 'FERAL', 'Feral', C('#6e5138', '#d08a34', '#ff7a1c', '#fdf0de'), WOOD, HIDE, BONE, ORANGE, '#ff6a14', lambda t: 4.5 + 3.3 * abs(((t / 7) % 2) - 1) * (1 if int(t / 23) % 2 else .3), fe_corner, fe_emblem, 49),
    Theme('DRUID', 'RESTORATION', 'Restoration', C('#6cb83c', '#66803e', '#ffc0d6', '#f2fbe8'), WOOD, BARK, MOSS, ORANGE, '#a6f060', lambda t: 4.8 + 2.6 * math.sin(t * math.pi / 11) * math.cos(t * math.pi / 37), re_corner, tree, 47),
    Theme('DRUID', 'DEFAULT', 'Druid', C('#ff7c0a', '#5a4024', '#ffc48c', '#fff3e6'), WOOD, WOOD, LEAF, ORANGE, '#ff7c0a', lambda t: 5, d_corner, lambda p: p(leaf(56, 30), LEAF, 6, eng=[[(0, -4), (0, -46)]]), 47),
]
