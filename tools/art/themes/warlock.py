from pyart.motifs import *
from pyart.theme import Theme, Pen

BIRON = Mat('#060607 #211f24 #47434d #8d8896', 'hammer', .8, .5)
PARCH = Mat('#3a2c18 #8f7448 #c9ae78 #f3e2b8', 'leather', .5, .2)
PERI = Mat('#232458 #5557a8 #8788ee #dcdcff', amt=.4, spec=.8)
WITH = Mat('#1c1c13 #57593f #92966e #cdd3a4', 'grain', 1, .2)
SICK = Mat('#160a22 #452a5c #7c5798 #c8a8dc', 'stone', .7, .3)
SVIO = emit('#6a24a8', '#cf86ff')
BONE = Mat('#241c14 #6e5c44 #ad9a78 #e8dcbc', 'grain', .6, .4)
OBS = Mat('#040405 #15131a #38333f #a49cb4', 'crystal', .5, 1)
FEL = emit('#1f8a0a', '#7cff2e')
CRACK = Mat('#060303 #211312 #4a2a24 #94604c', 'stone', 1.1, .5)
HBRASS = Mat('#2c1002 #944810 #dc8a2c #ffe08c', 'hammer', .6, .9)
MELT = emit('#b81c04', '#ff6a1c')


def shackle(p):
    p(Shape(circle(0, -9, 13, 11).polys, circle(0, -9, 7, 5.6).polys), BIRON, 3)


def af_corner(p):
    p(taper([(-10, 4), (0, -10), (13, -10), (14, -22)], [8, 7, 5, 1]), WITH, 3)
    p(taper([(8, 5), (-4, -8), (-14, -9)], [8, 6, 1]), WITH, 3)
    shackle(p.to(T(0, -1, s=.8)))


def lantern(p):
    p(taper([(0, -70), (0, -58)], [4, 4], False), BIRON, 2)
    p(poly((-9, -50), (0, -62), (9, -50)), BIRON, 3)(poly((-18, -44), (-12, -52), (12, -52), (18, -44)), BIRON, 3)
    p(poly((-14, -45), (-17, -12), (17, -12), (14, -45)), SVIO, 11)
    p(taper([(-15, -45), (-17, -12)], [4, 4], False).sym() + taper([(0, -45), (0, -12)], [3, 3], False), BIRON, 2)
    p(poly((-20, -12), (-12, 0), (12, 0), (20, -12)), BIRON, 4)


def horn(p, l=60, m=BONE, w=16, b=1):
    pts = [(0, 0), (-b * l * .32, -l * .3), (-b * l * .3, -l * .68), (b * l * .06, -l)]
    q = spline(pts)
    e = [[tuple(q[i] + [-w * .5, 1]), tuple(q[i] + [w * .5, -1])] for i in range(4, len(q) - 8, 4)]
    p(taper(pts, [w, w * .85, w * .55, 1.5]), m, w * .4, eng=e)


def de_corner(p):
    horn(p.to(T(-5, 5, 0)), 27, BONE, 12, 1), horn(p.to(T(5, 5, 0)), 27, BONE, 12, -1)
    p(circle(0, -3, 5), FEL, 4)


def ds_corner(p):
    p(poly((-18, 6), (-15, -8), (-5, -8), (-3, -19), (9, -16), (17, -5), (16, 6)), CRACK, 5)
    p(taper([(-12, 2), (-2, -5), (3, -3), (8, -13)], [1.5, 4, 4, 1], False), MELT, 1.5, shadow=0)


def meteor(p):
    for a, l in ((-52, 40), (-38, 52), (-24, 44)):
        p.to(T(0, -22, a + 80))(flame(l, 15), MELT, 4, shadow=.2)
    p(poly((-20, -8), (-23, -28), (-10, -44), (10, -43), (21, -28), (17, -8), (0, 0)), CRACK, 8)
    p(taper([(-13, -14), (-5, -26), (3, -20), (11, -35)], [2, 6, 6, 2], False), MELT, 2, shadow=0)


def d_corner(p):
    p(poly((-9, 4), (-5, -12), (0, -7), (5, -12), (9, 4)), BIRON, 4)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('WARLOCK', 'AFFLICTION', 'Affliction', C('#6f7256', '#5e3d78', '#cf86ff', '#f3eef6'), BIRON, WITH, SICK, PERI, '#b45cff', lambda t: 3.5 + 1.3 * math.sin(t * .3) + (3 if (t + 200) % 21 < 4 else 0), af_corner, lantern, 47),
    Theme('WARLOCK', 'DEMONOLOGY', 'Demonology', C('#ad9a78', '#2a2630', '#7cff2e', '#f1f8e6'), BIRON, BONE, OBS, PERI, '#66f020', lambda t: 3 + 4 * abs(math.sin(t * math.pi / 13)) ** .6 * (1 - abs(t) / 90), de_corner, lambda p: skull(p.to(T(s=.95)), BONE, FEL, OBS), 46),
    Theme('WARLOCK', 'DESTRUCTION', 'Destruction', C('#4a2a24', '#c0701e', '#ff6a1c', '#ffeadd'), BIRON, CRACK, HBRASS, PERI, '#ff4c10', lambda t: (8, 5, 7, 4)[int((t + 200) / 15) % 4], ds_corner, meteor, 51),
    Theme('WARLOCK', 'DEFAULT', 'Warlock', C('#8788ee', '#47434d', '#c4c5ff', '#efeffd'), BIRON, BIRON, PARCH, PERI, '#8788ee', lambda t: 5, d_corner, lambda p: skull(p, PARCH, PERI), 47),
]
