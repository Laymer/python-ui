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


def thorny(cv, pts, w, m, side=1):
    q = spline(pts)
    cv.add(taper(pts, [w, w * .85, w * .6, 1.5]), m, bevel=w * .45)
    for i in range(6, len(q) - 6, 7):
        d = q[i + 1] - q[i - 1]
        a = math.degrees(math.atan2(d[1], d[0])) + (0 if (i // 7) % 2 else 180)
        k = w * (1 - i / len(q)) + 5
        Pen(cv, T(*q[i], a))(blade(k * 1.25, k * .7, .95).tf(T(0, -w * .25 * (1 - i / len(q)))), m, 3)


def af_ring(r, o):
    A = lambda *v: [polar(a, d) for a, d in v]
    thorny(r, A((150, 200), (185, 226), (214, 300), (238, 318)), 30, WITH)
    thorny(r, A((290, 200), (262, 232), (236, 312), (222, 330)), 32, WITH)
    thorny(r, A((200, 200), (222, 262), (252, 262), (284, 236)), 28, SICK)
    thorny(r, A((175, 204), (200, 246), (226, 282), (246, 246)), 26, WITH)
    thorny(r, A((262, 206), (292, 244), (318, 268), (334, 246)), 22, WITH)
    thorny(r, A((330, 204), (352, 238), (14, 236), (30, 214)) if False else A((318, 204), (340, 240), (366, 238), (384, 212)), 20, SICK)
    thorny(r, A((160, 204), (146, 232), (130, 236), (118, 214)), 18, WITH)
    rot_ = lambda a: 205 + 5 * math.sin(math.radians(a * 9)) + 3 * math.sin(math.radians(a * 23))
    rim(r, BIRON, SICK, rot_)
    r.add(taper([polar(30, 206), polar(38, 252), polar(50, 292), (232, -166)], [20, 15, 11, 7]), WITH, bevel=6)
    chain(o, [(232, -166), (232, -112)], BIRON, 8)
    o.glow(circle(224, -52, 22), '#a03cf0', 20, .7)
    lantern(Pen(o, T(228, 8, 0, 1.55)))
    for a in (186, 208, 232, 256):
        shackle(Pen(o, at(a, 190, 1.35)))
    Pen(o, at(222, 190))(leaf(46, 24, 6), SICK, 5, eng=[[(0, -4), (5, -40)]])


def horn(p, l=60, m=BONE, w=16, b=1):
    pts = [(0, 0), (-b * l * .32, -l * .3), (-b * l * .3, -l * .68), (b * l * .06, -l)]
    q = spline(pts)
    e = [[tuple(q[i] + [-w * .5, 1]), tuple(q[i] + [w * .5, -1])] for i in range(4, len(q) - 8, 4)]
    p(taper(pts, [w, w * .85, w * .55, 1.5]), m, w * .4, eng=e)


def de_corner(p):
    horn(p.to(T(-5, 5, 0)), 27, BONE, 12, 1), horn(p.to(T(5, 5, 0)), 27, BONE, 12, -1)
    p(circle(0, -3, 5), FEL, 4)


def de_ring(r, o):
    for f in (1, -1):
        pts = [(f * 40, -204), (f * 120, -236), (f * 206, -210), (f * 240, -130), (f * 226, -56), (f * 250, -4)]
        q = spline(pts)
        e = []
        for i in range(5, len(q) - 8, 4):
            d = q[i + 1] - q[i - 1]
            d = d / np.hypot(*d)
            n = np.array([-d[1], d[0]]) * 34 * (1 - i / len(q))
            e.append([tuple(q[i] - n), tuple(q[i] + d * 5), tuple(q[i] + n)])
        r.add(taper(pts, [66, 68, 58, 42, 24, 2]), BONE, bevel=20, engrave=e, ewidth=2.6)
        for a, l in ((118, 74), (134, 104), (150, 70)):
            Pen(r, at(f * a, 194))(taper([(0, 0), (f * 10, -l * .5), (-f * 8, -l)], [26, 19, 1]), OBS, 7)
    ridge = lambda a: 206 + 7 * abs(math.sin(math.radians(a * 9)))
    rim(r, OBS, BONE, ridge)
    for a in (25, 50, 75, 105, -25, -50, -75, -105):
        Pen(o, at(a, 197))(gem(10, 19), FEL, 3)
    skull(Pen(o, T(0, 255, 0, 1.22, sx=1.25)), BONE, FEL, OBS)
    Pen(o, at(0, 186))(poly((-34, 0), (-24, -30), (0, -58), (24, -30), (34, 0)), OBS, 8)(gem(18, 32).tf(T(0, -25)), FEL, 5)


def ds_corner(p):
    p(poly((-18, 6), (-15, -8), (-5, -8), (-3, -19), (9, -16), (17, -5), (16, 6)), CRACK, 5)
    p(taper([(-12, 2), (-2, -5), (3, -3), (8, -13)], [1.5, 4, 4, 1], False), MELT, 1.5, shadow=0)


def meteor(p):
    for a, l in ((-52, 40), (-38, 52), (-24, 44)):
        p.to(T(0, -22, a + 80))(flame(l, 15), MELT, 4, shadow=.2)
    p(poly((-20, -8), (-23, -28), (-10, -44), (10, -43), (21, -28), (17, -8), (0, 0)), CRACK, 8)
    p(taper([(-13, -14), (-5, -26), (3, -20), (11, -35)], [2, 6, 6, 2], False), MELT, 2, shadow=0)


def ds_ring(r, o):
    rng = np.random.default_rng(9)
    for a, l, w, b in ((-26, 46, 36, -22), (-8, 58, 44, -26), (10, 64, 52, -26), (24, 88, 60, -30), (64, 88, 60, 30), (80, 60, 50, 26), (98, 50, 40, 22)):
        Pen(r, at(a, 198))(flame(l, w, b), MELT, 9, shadow=.2)
    k = np.radians([0, 38, 80, 120, 165, 205, 250, 300, 332])
    q = np.array([64, 74, 62, 72, 66, 74, 62, 73, 60])
    c = np.array(polar(45, 253))
    P = np.c_[np.sin(k) * q, -np.cos(k) * q] + c
    r.glow(circle(*c, 60), '#ff5a14', 26, .6)
    r.add(Shape([P]), CRACK, bevel=20)
    for ln in ([(-44, 6), (-16, -14), (6, 4), (22, -30), (50, -34)], [(6, 4), (10, 30), (38, 44)], [(-16, -14), (-24, -46)]):
        r.add(taper([c + v for v in ln], [3, 9, 9, 3], False), MELT, bevel=3, shadow=0)
    slab = lambda a: 206 + (15 if int(a / 21) % 3 == 0 else 5 if int(a / 21) % 3 == 1 else 10)
    rim(r, CRACK, HBRASS, slab)
    for i in range(46):
        a, d, s = 226 + rng.normal(0, 26), rng.uniform(218, 330), rng.uniform(9, 30)
        x, y = polar(a, d)
        if abs(x) > 256 - s * .8 or abs(y) > 256 - s * .8:
            continue
        t = np.radians(np.arange(6) * 60 + rng.uniform(-20, 20, 6))
        r.add(Shape([np.c_[np.sin(t), -np.cos(t)] * s * rng.uniform(.7, 1, (6, 1)) + [x, y]]), CRACK, bevel=s * .4)
        if s > 17:
            r.add(taper([(x - s * .5, y), (x, y - 3), (x + s * .4, y + 5)], [1, 4, 1], False), MELT, bevel=1.5, shadow=0)
    for a in range(75, 420, 32):
        o.add(taper([polar(a, 191), polar(a + 6, 201), polar(a + 9, 194), polar(a + 17, 204)], [2, 6, 6, 2], False), MELT, bevel=2, shadow=0)
    for a in (180, 270):
        Pen(o, at(a, 183))(poly((-26, 0), (-30, -26), (-12, -42), (16, -38), (29, -22), (26, 0)), HBRASS, 7)(gem(16, 24).tf(T(0, -20)), MELT, 5)


def d_corner(p):
    p(poly((-9, 4), (-5, -12), (0, -7), (5, -12), (9, 4)), BIRON, 4)


def d_ring(r, o):
    rim(r, BIRON, PARCH, 209)
    for i in range(24):
        a = i * 15
        s = circle(0, 0, 14, 8) if i % 2 else circle(0, 0, 14, 4)
        Pen(o, at(a, 201))(Shape(s.polys, circle(0, 0, 8, 3).polys if i % 2 else []), BIRON, 3)
    Pen(o, at(180, 185))(gem(28, 40).tf(T(0, -19)), PERI, 7)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('WARLOCK', 'AFFLICTION', 'Affliction', C('#6f7256', '#5e3d78', '#cf86ff', '#f3eef6'), BIRON, WITH, SICK, PERI, '#b45cff', lambda t: 3.5 + 1.3 * math.sin(t * .3) + (3 if (t + 200) % 21 < 4 else 0), af_corner, lantern, af_ring, 47),
    Theme('WARLOCK', 'DEMONOLOGY', 'Demonology', C('#ad9a78', '#2a2630', '#7cff2e', '#f1f8e6'), BIRON, BONE, OBS, PERI, '#66f020', lambda t: 3 + 4 * abs(math.sin(t * math.pi / 13)) ** .6 * (1 - abs(t) / 90), de_corner, lambda p: skull(p.to(T(s=.95)), BONE, FEL, OBS), de_ring, 46),
    Theme('WARLOCK', 'DESTRUCTION', 'Destruction', C('#4a2a24', '#c0701e', '#ff6a1c', '#ffeadd'), BIRON, CRACK, HBRASS, PERI, '#ff4c10', lambda t: (8, 5, 7, 4)[int((t + 200) / 15) % 4], ds_corner, meteor, ds_ring, 51),
    Theme('WARLOCK', 'DEFAULT', 'Warlock', C('#8788ee', '#47434d', '#c4c5ff', '#efeffd'), BIRON, BIRON, PARCH, PERI, '#8788ee', lambda t: 5, d_corner, lambda p: skull(p, PARCH, PERI), d_ring, 47),
]
