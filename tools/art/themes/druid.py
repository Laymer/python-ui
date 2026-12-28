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
FURB = Mat('#120a06 #48301e #7e5a3a #c49c70', 'fur', 1, .15)
BONE = Mat('#4a3a24 #a89268 #e3d3a8 #fffbe6', 'grain', .35, .5)
PALE = Mat('#5a4228 #b0906a #e2caa2 #fff8e4', 'fur', .5, .15)
BLOOD = emit('#a82404', '#ff7a1c')
BARK = Mat('#10180a #374a22 #66803e #a9c470', 'grain', 1, .2)
MOSS = Mat('#0c2208 #327020 #6cb83c #d2f890', 'grain', .5, .3)
PINK = Mat('#7c2c50 #d0769c #ffc0d6 #ffffff', amt=.3, spec=.3)
GOLDH = emit('#e0a020', '#fff0a0')


def ba_corner(p):
    p(star(4, 7, 21, 0).tf(T(0, -6)), SILV, 5)(circle(0, -6, 5), MOONG, 4, shadow=0)


def ba_emblem(p):
    p(crescent(27, 24, 13, 90).tf(T(-4, -30)), SILV, 6)
    for i in range(8):
        p.to(T(9, -30, i * 45))(blade(17, 6, .95), SUNG, 2)
    p(circle(9, -30, 9), SUNG, 7)


def antler(cv, f, m):
    main = [(f * 14, -196), (f * 60, -232), (f * 112, -214), (f * 156, -236), (f * 188, -252)]
    cv.add(taper(main, [20, 18, 15, 11, 3]), m, bevel=6)
    for x, y, tx, ty in ((52, -228, 46, -254), (92, -218, 98, -253), (128, -220, 138, -254), (150, -232, 196, -210)):
        cv.add(taper([(f * x, y), (f * (x + tx) / 2 + f * 5, (y + ty) / 2), (f * tx, ty)], [11, 8, 1.5]), m, bevel=4)


def ba_ring(r, o):
    antler(r, 1, WOOD), antler(r, -1, WOOD)
    m, s = polar(289, 250), polar(120, 252)
    for i in range(16):
        l = 62 if i % 2 else 40
        Pen(r, T(*s, i * 22.5))(blade(l, 21, .95).tf(T(0, -16)), SUNG, 6)
    for i in range(-3, 4):
        Pen(r, at(82 + i * 11, 202))(blade(30 if i % 2 else 44, 23, .95), SUNG, 6)
    r.glow(circle(m[0], m[1], 50), '#b8ccff', 12, .35)
    rim(r, MID, SILV, 209)
    r.add(band(190, 206, 22, 172), SUNG, bevel=7, engrave=ticks(20, 194, 204, 26, 168))
    for a in (195, 210, 225, 325, 345):
        Pen(o, at(a, 198))(star(4, 3.5, 11), MOONG, 3)
    o.add(crescent(74, 66, 34, 90).tf(T(m[0] + 62, m[1] + 8, -8)), SILV, bevel=12)
    for a, k in ((234, 13), (247, 9)):
        o.add(circle(*polar(a, 236), k), SILV, bevel=k * .8)
    o.add(circle(*s, 36), SUNG, bevel=18)
    o.add(circle(*s, 18), GOLDH, bevel=14, shadow=0)
    Pen(o, at(0, 186))(circle(0, -20, 19), WOOD, 6)(circle(0, -20, 12), ORANGE, 7)
    p = Pen(o, at(180, 184))
    p(leaf(56, 30).tf(T(-9, 0, -34)), LEAF, 5, eng=[[(-9, -2), (-34, -40)]])(leaf(56, 30).tf(T(9, 0, 34)), LEAF, 5, eng=[[(9, -2), (34, -40)]])(star(4, 9, 27).tf(T(0, -28)), SILV, 6)


def fe_corner(p):
    p(taper([(-9, 4), (-11, -9), (-4, -26)], [10, 8, 1]).sym(), BONE, 4)
    p(blob((-16, 6), (-11, -4), (0, -2), (11, -4), (16, 6)), HIDE, 3)


def fe_emblem(p):
    cat(p.to(T(-2, 0, 0, .95)), FURC, PALE, BLOOD)


def fe_ring(r, o):
    rng = np.random.default_rng(8)
    for i in range(150):
        Pen(r, at(i * 2.4, 198, rot=-18 + rng.uniform(-16, 16)))(leaf(rng.uniform(18, 34), 11, -3), HIDE, 4, shadow=.35)
    for f in (1, -1):
        for a, l in ((24, 66), (38, 116), (52, 116), (66, 66), (82, 42)):
            Pen(r, at(f * a, 196))(taper([(0, 0), (f * 14, -l * .5), (-f * 10, -l)], [28, 21, 1]), BONE, 8)
    rim(r, HIDE, BONE, 206)
    cat(Pen(o, T(-190, 248, 0, 1.9, sx=1.05)), FURC, PALE, BLOOD)
    bear(Pen(o, T(188, 248, 0, 1.78)), FURB, PALE, BLOOD)
    for x in (-34, 0, 34):
        o.add(taper([(x + 15, 186), (x, 214), (x - 14, 250)], [3, 17, 1.5]), BLOOD, bevel=5)
    Pen(o, at(0, 186))(circle(0, -22, 21), HIDE, 6)(circle(0, -22, 12), ORANGE, 7)


def re_corner(p):
    for a in (-44, 44):
        p.to(T(0, 4, a))(leaf(24, 13), MOSS, 3, eng=[[(0, -3), (0, -19)]])
    p.to(T(0, 4))(leaf(28, 14), LEAF, 3, eng=[[(0, -3), (0, -22)]])


def tree(p):
    p(taper([(0, 0), (-2, -18), (0, -34)], [16, 10, 8]) + taper([(-3, -4), (-16, 0), (-26, 4)], [8, 5, 1]).sym(), BARK, 4)
    for x, y, r in ((-17, -36, 13), (17, -36, 13), (0, -48, 16), (-8, -32, 9), (9, -33, 9)):
        p(circle(x, y, r), MOSS, 7)
    p(circle(-10, -45, 3.4) + circle(9, -50, 3.4) + circle(16, -35, 3.4), PINK, 2)


def re_ring(r, o):
    rng = np.random.default_rng(11)
    for f in (1, -1):
        for a, b, l, w in ((112, 1, 80, 24), (126, -1, 128, 32), (142, 1, 140, 34), (158, -1, 78, 28)):
            Pen(r, at(f * a, 194))(taper([(0, 0), (f * b * 20, -l * .35), (-f * b * 14, -l * .7), (f * b * 16, -l)], [w, w * .7, w * .45, 2]), BARK, 8)
            Pen(r, at(f * a, 194))(taper([(0, -l * .3), (-f * b * 26, -l * .55), (-f * b * 34, -l * .8)], [w * .45, w * .3, 1.5]), BARK, 4)
    for lay in range(3):
        for i in range(34):
            a = -92 + 184 * (i + rng.random() * .8) / 34
            room = 256 / max(abs(math.sin(math.radians(a))), abs(math.cos(math.radians(a)))) - 206
            d = 200 + min(room, 92) * (.72 - lay * .3) * rng.uniform(.6, 1)
            Pen(r, at(a, d, rot=rng.uniform(-55, 55)))(leaf(44 - lay * 5, 25, rng.uniform(-5, 5)), (LEAF, MOSS, LEAF)[lay], 5, eng=[[(0, -4), (0, -34)]], shadow=.5)
    wv = lambda a: 206 + 5 * math.sin(math.radians(a * 10))
    rim(r, WOOD, BARK, wv)
    for ph in (0, 180):
        r.add(taper([polar(a, 197 + 7 * math.sin(math.radians(a * 8 + ph))) for a in range(0, 361, 6)], [7, 7]), BARK if ph else MOSS, bevel=3)
    for a, s in ((-58, 1.6), (-48, 1.1), (34, 1.4), (66, 1.7), (8, 1.1), (-22, 1.3)):
        flower(Pen(o, at(a, 220, s)), PINK, GOLDH)
    p = Pen(o, at(180, 186))
    p(circle(0, -28, 26), BARK, 9)(leaf(34, 22).tf(T(0, -11)), MOSS, 6, eng=[[(0, -14), (0, -40)]])


def d_corner(p):
    p.to(T(0, 4))(leaf(18, 12), LEAF, 3)


def d_ring(r, o):
    rim(r, WOOD, LEAF, 212)
    for a in (-24, 24, 0):
        Pen(o, at(180 + a * .35, 188, rot=a))(leaf(48, 24), LEAF, 5, eng=[[(0, -4), (0, -38)]])
    studs(o, (45, 135, 225, 315), 198, 7, ORANGE)


C = lambda a, b, c, d: dict(primary=a, secondary=b, accent=c, text=d)
THEMES = [
    Theme('DRUID', 'BALANCE', 'Balance', C('#2e4484', '#f0b838', '#dce8ff', '#eef3ff'), WOOD, MID, SILV, ORANGE, '#cfe0ff', lambda t: 2.5 + 5 * math.sqrt(max(0, 1 - (t / 50) ** 2)), ba_corner, ba_emblem, ba_ring, 45),
    Theme('DRUID', 'FERAL', 'Feral', C('#6e5138', '#d08a34', '#ff7a1c', '#fdf0de'), WOOD, HIDE, BONE, ORANGE, '#ff6a14', lambda t: 4.5 + 3.3 * abs(((t / 7) % 2) - 1) * (1 if int(t / 23) % 2 else .3), fe_corner, fe_emblem, fe_ring, 49),
    Theme('DRUID', 'RESTORATION', 'Restoration', C('#6cb83c', '#66803e', '#ffc0d6', '#f2fbe8'), WOOD, BARK, MOSS, ORANGE, '#a6f060', lambda t: 4.8 + 2.6 * math.sin(t * math.pi / 11) * math.cos(t * math.pi / 37), re_corner, tree, re_ring, 47),
    Theme('DRUID', 'DEFAULT', 'Druid', C('#ff7c0a', '#5a4024', '#ffc48c', '#fff3e6'), WOOD, WOOD, LEAF, ORANGE, '#ff7c0a', lambda t: 5, d_corner, lambda p: p(leaf(56, 30), LEAF, 6, eng=[[(0, -4), (0, -46)]]), d_ring, 47),
]
