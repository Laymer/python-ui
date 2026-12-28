"""Shared dark materials and parts that grow out of an outline.

Every part is a function (pen, rng) with its base at the origin, pointing outward (-y).
"""
import math
from .motifs import *

# --- materials: shadow, body, light, highlight ------------------------------
SOOT = Mat('#020203 #0b0b0f #1c1c24 #4a4a58', 'hammer', .8, .5)
STEEL = Mat('#07090c #20262d #4c5762 #aab8c4', 'brushed', .8, .8)
IRON = Mat('#050506 #17181b #35383d #7f868e', 'hammer', .9, .6)
RUST = Mat('#0c0502 #34190b #6b3a1a #b9793e', 'hammer', 1, .3)
STONE = Mat('#0a0b0d #2b2f34 #555c64 #98a2ab', 'stone', 1, .2)
PALESTONE = Mat('#2b2a2c #77757a #b3afb0 #f3efe8', 'stone', .7, .4)
BASALT = Mat('#040405 #151417 #302d33 #5f5a66', 'stone', 1.1, .3)
GOLD = Mat('#1c0e02 #6a4310 #b98526 #ffe59a', 'hammer', .6, .9)
BRONZE = Mat('#120903 #4a2c10 #8e5e26 #e0b066', 'hammer', .7, .8)
SILVER = Mat('#12151d #4d5669 #97a4bb #f2f7ff', 'brushed', .5, 1)
BONE = Mat('#1c140b #6f5f43 #b9a67e #f6ebcb', 'grain', .8, .35)
OLDBONE = Mat('#120d08 #4b3f2d #8a7a5a #cfc09a', 'grain', 1, .2)
WOOD = Mat('#0a0603 #2c1b0e #563a20 #94703f', 'grain', 1.1, .15)
BARK = Mat('#070804 #22261a #474c30 #838a5c', 'grain', 1.2, .15)
VINE = Mat('#050b03 #1b3410 #3c6a22 #8cc45a', 'grain', .9, .3)
LEAF = Mat('#041003 #17400f #3b7a1f #a2dc62', 'grain', .5, .35)
LEAF2 = Mat('#071405 #28551a #5c9a30 #c8f088', 'grain', .5, .4)
DEADLEAF = Mat('#0f0803 #46240c #8a4c18 #d6924a', 'grain', .6, .2)
FUR = Mat('#070403 #251710 #4b3222 #8a6646', 'fur', 1.2, .1)
FURTAN = Mat('#120904 #4c2f16 #8a5c2c #d0a064', 'fur', 1.1, .1)
LEATHER = Mat('#080504 #2a1a11 #523724 #947052', 'leather', .9, .3)
BLOOD = Mat('#0e0001 #45050a #8c0b13 #ff8c84', amt=.2, spec=1)
GORE = Mat('#080001 #2c0306 #5e080e #c94a4a', 'cloth', .8, .6)
CRIMSON = Mat('#120103 #4c0810 #8f1721 #e2685e', 'cloth', .9, .25)
ROYAL = Mat('#030714 #0f2150 #234690 #82aaf0', 'cloth', .7, .4)
VOIDSKIN = Mat('#050209 #1d0c33 #41206a #9a68d8', 'leather', .9, .7)
SCALE = Mat('#020806 #0c2c22 #1f5a44 #74b893', 'leather', .9, .6)
ICE = Mat('#0b1c38 #2f6296 #7fbce2 #f2fcff', 'crystal', .8, 1)
DEEPICE = Mat('#030a1a #10294e #2b5a92 #9cd4ff', 'crystal', .9, 1)
CRYSTAL = Mat('#12052a #45209a #8c5ae0 #ecd8ff', 'crystal', .8, 1)
MOLTEN = emit('#8c1a02', '#ff6a10', '#ffe9a0')
FLAMEMAT = Mat('#3a0500 #b52c02 #ff7a10 #ffe69a', 'cloth', .5, .3)
FEATHER = Mat('#2a2620 #8a8070 #cfc6b2 #ffffff', 'cloth', .6, .3)
CORAL = Mat('#1a0a0c #5e2c30 #a35a56 #f0b0a0', 'stone', .7, .3)
KELP = Mat('#020c0c #083430 #14685c #62c8ae', 'grain', .7, .5)
PEARL = Mat('#26343a #7d979c #c6dcdb #ffffff', amt=.4, spec=1)

FEL, VENOM, HEAL = emit('#1e6a04', '#6cf020'), emit('#2a6e06', '#a0ea28'), emit('#2c8a1c', '#9cff6a')
ARCANE, HOLY, STORM = emit('#6a1cc0', '#e08cff'), emit('#c07a10', '#ffe9a0'), emit('#1c66c8', '#a8e4ff')
SHADOWLIGHT, TIDE, EMBER = emit('#7a0c78', '#ff50d8'), emit('#0a6a78', '#5cf0e0'), emit('#a82004', '#ff7a1c')
REDLIGHT, WITHER = emit('#6a0206', '#ff2a24'), emit('#5a1c9c', '#c078ff')


# --- parts ------------------------------------------------------------------
def spike(mat, l=34, w=13, bend=8, socket=None):
    def f(p, g):
        b = g.uniform(-bend, bend)
        p(taper([(0, 6), (b * .4, -l * .45), (b, -l)], [w, w * .72, .8]), mat, w * .42)
        if socket:
            p(blob((-w * .75, 7), (-w * .6, -4), (0, -7), (w * .6, -4), (w * .75, 7)), socket, 4)
    return f


def thorn(mat, l=20, w=9):
    return lambda p, g: p(taper([(0, 5), (3, -l * .5), (10, -l)], [w, w * .6, .6]), mat, w * .45)


def leaves(mats, l=36, w=20, n=3):
    def f(p, g):
        for i in range(n):
            a = (i - (n - 1) / 2) * 42 + g.uniform(-14, 14)
            k = l * g.uniform(.75, 1.1)
            p.to(T(g.uniform(-5, 5), 2, a))(leaf(k, w * k / l, g.uniform(-6, 6)), mats[int(g.integers(len(mats)))], 4,
                                            eng=[[(0, -4), (0, -k * .85)], [(0, -k * .35), (-w * .3, -k * .55)], [(0, -k * .35), (w * .3, -k * .55)]], shadow=.65)
    return f


def rib(mat, l=52, w=13, bend=22):
    """Curved bone, thicker at the joint."""
    def f(p, g):
        p(taper([(0, 8), (-bend * .55, -l * .35), (-bend * .3, -l * .75), (bend * .6, -l)], [w * 1.25, w * .85, w * .7, 1]), mat, w * .45,
          eng=[[(-bend * .5, -l * .3), (-bend * .3, -l * .7)]])
    return f


def femur(p, mat, l=70, w=11):
    p(taper([(0, 0), (1, -l * .5), (0, -l)], [w, w * .72, w]), mat, w * .45, eng=[[(-2, -l * .25), (0, -l * .7)]])
    for y, d in ((3, 1), (-l - 3, -1)):
        p(circle(-w * .5, y, w * .66) + circle(w * .5, y + d * 1.5, w * .6), mat, w * .5)


def tuft(mat, l=26, w=11, n=3):
    def f(p, g):
        for i in range(n):
            p.to(T((i - n / 2) * 6, 3, g.uniform(-26, 26)))(leaf(l * g.uniform(.6, 1.15), w, g.uniform(-5, 5)), mat, 3, shadow=.4)
    return f


def fire(mats, l=46, w=22):
    def f(p, g):
        b = g.uniform(-14, 14)
        k = l * g.uniform(.6, 1.15)
        p(flame(k, w, b), mats[0], 7, shadow=.3, outline=.6)
        if len(mats) > 1:
            p(flame(k * .62, w * .55, b * .6), mats[1], 5, shadow=0, outline=0)
    return f


def shard(mats, l=44, w=17, n=2):
    def f(p, g):
        for i in range(n):
            k = l * g.uniform(.5, 1.1)
            p.to(T(g.uniform(-9, 9), 5, g.uniform(-24, 24)))(crystal(k, w * g.uniform(.7, 1.1), g.uniform(-.2, .2)), mats[i % len(mats)], 5,
                                                             eng=[[(0, 0), (1, -k * .6), (2, -k * .95)]], ewidth=1.2)
    return f


def plume(mats, l=54, w=18):
    def f(p, g):
        k = l * g.uniform(.75, 1.1)
        p(feather(k, w, g.uniform(-5, 5)), mats[int(g.integers(len(mats)))], 5, eng=[[(0, 0), (0, -k * .9)]], shadow=.7)
    return f


def tentacle(mat, glow=None, l=62, w=18):
    def f(p, g):
        b = g.choice([-1, 1]) * g.uniform(.7, 1.2)
        q = [(0, 8), (b * 12, -l * .3), (-b * 4, -l * .62), (b * 14, -l * .92), (b * 27, -l * .82)]
        p(taper(q, [w * 1.2, w, w * .7, w * .42, 1.5]), mat, w * .42)
        if glow:
            for t, r in ((.12, 2.6), (.34, 2.2), (.55, 1.7)):
                p(circle(b * (6 - 9 * t), -l * t, r), glow, 2, shadow=0, outline=0)
    return f


def rock(mat, crack=None, r=17):
    def f(p, g):
        k = r * g.uniform(.7, 1.2)
        a = np.arange(7) * TAU7 + g.uniform(0, 1)
        q = np.c_[np.cos(a), np.sin(a)] * k * g.uniform(.72, 1.1, (7, 1)) + [0, -k * .5]
        p(Shape([q]), mat, k * .35)
        if crack:
            p(taper([(-k * .5, -k * .9), (-1, -k * .5), (k * .1, 0)], [1, 3, 1], smooth=False), crack, 1.5, shadow=0, outline=0)
    return f


TAU7 = 2 * math.pi / 7


def bolt(mat, l=44, w=7):
    def f(p, g):
        x = np.r_[0, g.uniform(-13, 13, 3)]
        p(taper([(x[i], 4 - i * l / 3) for i in range(4)], [w, w * .7, w * .5, .8], smooth=False), mat, 2.5, shadow=0, outline=0)
    return f


def rune(mat, stone=None, r=11):
    def f(p, g):
        if stone:
            p(gem(r * 2.2, r * 2.8).tf(T(0, -r * .7)), stone, 5)
        q = [[(-3, -12), (3, -7), (-3, -2)], [(0, -13), (0, -1), (5, -6)], [(-4, -2), (0, -13), (4, -2)]][int(g.integers(3))]
        p(taper(q, [2.4, 2.4], smooth=False), mat, 1.4, shadow=0, outline=0)
    return f


def stud(mat, r=6.5):
    return lambda p, g: p(circle(0, 0, r), mat, r * .8, shadow=.7)


def ragged(mat, l=44, w=26):
    """Torn cloth strip."""
    def f(p, g):
        k = l * g.uniform(.6, 1.15)
        t = g.uniform(.6, 1, 4)
        p(poly((-w / 2, 8), (-w * .55, -k * t[0]), (-w * .25, -k * .74 * t[1]), (-w * .05, -k), (w * .18, -k * .7 * t[2]), (w * .5, -k * .92 * t[3]), (w / 2, 8)), mat, 4,
          eng=[[(-w * .2, 6), (-w * .22, -k * .6)], [(w * .15, 6), (w * .2, -k * .55)]])
    return f


def slashes(p, mat=BLOOD, l=74, gap=19, w=11, n=3, edge=SOOT):
    """Claw marks through the surface; centered on the origin."""
    for i in range(n):
        x, k = (i - (n - 1) / 2) * gap, l * (1 - .16 * abs(i - (n - 1) / 2))
        q = [(x + k * .24, -k * .5), (x + 3, 0), (x - k * .2, k * .5)]
        p(taper(q, [1, w, 1]), edge, 2, shadow=.6)
        p(taper(q, [.5, w * .62, .5]), mat, 3, shadow=0, outline=.5)


def web(p, mat, r=60, n=5):
    for i in range(n):
        a = math.radians(-90 + i * 90 / (n - 1))
        p(taper([(0, 0), (math.cos(a) * r, math.sin(a) * r)], [2.2, 1], smooth=False), mat, 1, shadow=0)
    for k in (.35, .6, .85):
        q = []
        for i in range(n):
            a = math.radians(-90 + i * 90 / (n - 1))
            q.append((math.cos(a) * r * k, math.sin(a) * r * k))
            if i < n - 1:
                b = a + math.radians(45 / (n - 1))
                q.append((math.cos(b) * r * k * .86, math.sin(b) * r * k * .86))
        p(taper(q, [1.5, 1.5], smooth=False), mat, 1, shadow=0)


# --- end piece helpers ------------------------------------------------------
def head(p, bone, eye, horns=None, blood=None):
    """Skull with brow, cheekbones and teeth; about 74 px tall, base at the jaw."""
    if horns:
        p(taper([(-20, -54), (-44, -62), (-58, -46), (-60, -74), (-46, -96)], [20, 18, 14, 9, 1]).sym(), horns, 7,
          eng=[[(-30, -66), (-34, -52)], [(-42, -68), (-44, -52)], [(-52, -60), (-60, -52)]])
    p(poly((-15, -14), (-12, 0), (-6, 4), (6, 4), (12, 0), (15, -14)), bone, 5)
    p(blob((0, -74), (-22, -70), (-33, -52), (-31, -36), (-34, -26), (-22, -18), (-15, -10), (0, -8), (15, -10), (22, -18), (34, -26), (31, -36), (33, -52), (22, -70)), bone, 13,
      eng=[[(-9, -70), (-5, -60), (-10, -52), (-7, -46)], [(-28, -44), (-16, -42), (-5, -36)], [(28, -44), (16, -42), (5, -36)]], ewidth=2)
    p(poly((-4, -31), (-11, -39), (-25, -41), (-27, -30), (-19, -22), (-8, -24)).sym(), DARK, 4, shadow=0)
    p(poly((0, -28), (-6, -15), (0, -18), (6, -15)), DARK, 2, shadow=0)
    p(circle(-16, -31, 4.2).sym(), eye, 4, shadow=0, outline=0)
    p.glow(circle(-16, -31, 5).sym(), '#%02x%02x%02x' % tuple(int(v * 255) for v in eye.ramp[1]), 9, .8, behind=False)
    p(Shape([[(x, -11), (x + 5, -11), (x + 4.4, -3), (x + .6, -3)] for x in (-14.5, -8.5, -2.5, 3.5, 9.5)]), bone, 2, shadow=.8)
    p(Shape([[(x, -2), (x + 5, -2), (x + 4.4, -7), (x + .6, -7)] for x in (-11.5, -5.5, .5, 6.5)]).tf(T(0, 3)), bone, 2, shadow=.6)
    if blood:
        for x, y, l in ((-17, -22, 30), (15, -22, 40), (3, 2, 16)):
            p(taper([(x, y), (x + 1, y + l * .6), (x, y + l)], [6, 3, 5.5]), blood, 2.5, shadow=.4)


def boss(p, mat, trim, r=38, inner=None):
    p(circle(0, 0, r), trim, 7)(circle(0, 0, r - 7), mat, r * .4)
    if inner:
        p(circle(0, 0, r * .42), trim, 4)(circle(0, 0, r * .32), inner, r * .3, shadow=0)


def around(p, fn, angs, r, seed=1):
    g = np.random.default_rng(seed)
    for a in angs:
        fn(p.to(T(*polar(a, r), a)), g)


def orb(p, light, trim, r=26):
    p.glow(circle(0, 0, r), '#%02x%02x%02x' % tuple(int(v * 255) for v in light.ramp[1]), 24, .7)
    p(circle(0, 0, r + 6), trim, 6)(circle(0, 0, r), light, r)
    p(blob((-r * .55, -r * .2), (-r * .3, -r * .62), (r * .1, -r * .66), (-r * .25, -r * .35)), Mat('#ffffff #ffffff #ffffff #ffffff', spec=0, alpha=.45), 3, shadow=0, outline=0)
