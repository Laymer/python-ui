"""What the dragon around the player's portrait wears in each spec. See pyart/dress.py for the parts."""
from pyart.dress import *
from . import mage, rogue

DRESS = {}


def dress(key):
    def deco(f):
        DRESS[key] = f
        return f
    return deco


def render(th):
    d = Dress(th)
    DRESS[th.id](d)
    return d.finish()


BACK = range(244, 366, 13)
CLOTHRED = Mat('#160204 #5a0a12 #a81a24 #f0786a', 'cloth', .7, .3)
BLUESTEEL = Mat('#050a16 #17305e #3462ac #a8d0ff', 'brushed', .6, .9)
VIOLET = Mat('#0a0410 #2c1444 #5a3482 #a880d8', 'grain', 1, .3)
WATER = Mat('#021418 #08505c #1c9aa0 #b0fff0', 'cloth', .6, .9)
WHITEICE = Mat('#1a3448 #5a90b4 #a8d4ec #ffffff', 'crystal', .7, 1)
ICE = Mat('#0c2a4c #3c86bc #94d4f4 #ffffff', 'crystal', .6, 1)
IVORY = Mat('#4a4030 #b0a488 #ece2cc #ffffff', 'cloth', .5, .3)
PINK = Mat('#1c0610 #6a2444 #c4648e #ffd9ea', amt=.4, spec=.8)
FELFLAME = Mat('#0a3002 #2c8a0a #6cf020 #e8ffb0', 'cloth', .5, .3)
MAGMA = Mat('#060201 #1e0f0b #3e221a #7c4a38', 'stone', 1.2, .2)
NIGHTBARK = Mat('#04060e #141d3a #2f4174 #8aa2dc', 'grain', 1.1, .3)
BLOSSOM = Mat('#5c3050 #d888b0 #ffd0e4 #ffffff', amt=.3, spec=.3)
CORE = emit('#ff7a08', '#ffc830', '#fffbd0')
veil = lambda ramp, a, tex='cloth': Mat(ramp, tex, .6, .3, alpha=a)


def cracks(d, light, angs, w=3):
    """Glowing cracks between the scales."""
    for a in angs:
        x = d.g.uniform(-3, 3, 4)
        q = [(x[i] + (i % 2) * 4 - 2, 11 - i * 7.5) for i in range(4)]
        pen = d.ring(a, MID)
        pen.glow(taper(q, [w] * 4, smooth=False), '#%02x%02x%02x' % tuple(int(v * 255) for v in light.ramp[1]), 6, .7)
        pen(taper(q, [w * .5, w, w * .8, .6], smooth=False), light, 1.2, shadow=0, outline=0)


def coil(d, mat, angs, w=6, slant=9):
    d.bands(mat, angs, w, slant)


def sprinkle(d, fn, spots, s=.5):
    for x, y, rot in spots:
        fn(d.at(x, y, rot, s), d.g)


def star4(p, mat, r=8):
    p(star(4, r * .28, r), mat, 1.5, shadow=0, outline=.5)


def moon(p, mat, r=13, ang=60):
    p(crescent(r, r * .82, r * .5, ang), mat, 3.5)


def mane(d, mats, n=12, l=40, w=13, a0=300, a1=384):
    """Hair or feathers from the neck down the back."""
    for row, k in ((0, 1), (1, .72)):
        for a in np.linspace(a0, a1, n):
            tuft(mats[row % len(mats)], l * k, w, 2)(d.ring(a, OUTER - 7 - row * 5, .5, -34), d.g)


def shoulder(d, s=1.0, rot=0):
    """On the joint of the wing."""
    return d.at(76, 42, -46 + rot, s)


# --- Rogue: blood and shadow, venom, a pirate's steel, a thief's tools -------
@dress('ROGUE_SUBTLETY')
def subtlety(d):
    d.membrane(veil('#050304 #160a0e #34121a #6a2a34', .82, 'smoke'))
    d.ribs(BLOOD, 2.6)
    d.spine(spike(SOOT, 50, 17, 14), BACK, s=.52, rot=-22)
    d.plates(SOOT, Mat('#120203 #3c060a #7a1016 #e05a50', 'hammer', .6, .7), (262, 280, 298, 334, 352))
    for f in (1, -1):
        rogue.dagger(shoulder(d, .78, f * 38).to(T(0, 14)))
    d.helm(SOOT, Mat('#120203 #3c060a #7a1016 #e05a50', 'hammer', .6, .7), REDLIGHT)
    d.eye(REDLIGHT, trail=26)
    d.claws(BLOOD)
    d.drips(BLOOD, [(9, 114), (23, 131), (42, 158), (107, 48), (115, 48), (164, 173), (180, 168)], 13)
    d.tail(SOOT, 6, 4, BLOOD)
    d.pendant(.6)


@dress('ROGUE_ASSASSINATION')
def assassination(d):
    silk = Mat('#5c665e #8c988e #c8d4ca #f4fcf6', alpha=.9)
    d.membrane(veil('#0c2206 #2c5a10 #5c9a20 #b8f060', .55))
    lines = [spline(q, n=20) for q in RIBS]  # a web between the ribs of the wing
    for q in lines:
        d.p(taper(q, [2, 1.6, .8]), silk, 1, shadow=0)
    for t in (.24, .38, .52, .66, .8):
        q = [line[int(t * 60)] for line in lines] + [np.array(polar(300 - t * 60, OUTER)) + FACE]
        sag = [v for a, b in zip(q, q[1:]) for v in (a, (a + b) / 2 - (0, 4))] + [q[-1]]
        d.p(taper(sag, [1.5, 1.5]), silk, .8, shadow=0)
    d.spine(thorn(SCALE, 46, 17), BACK, s=.5, rot=-18)
    d.spine(thorn(VENOM, 22, 7), range(250, 366, 13), s=.5, rot=-18)
    coil(d, SCALE, (258, 284, 340), 7)
    q = d.ring(312, MID + 6, .66)
    rogue.spider(q.to(T(0, 24)))
    d.eye(VENOM, trail=14)
    d.claws(VENOM)
    d.drips(VENOM, [(9, 114), (23, 131), (42, 159), (107, 49), (115, 48), (122, 45), (150, 172), (168, 173)], 14, 3.4)
    d.tail(SCALE, 6, 4, VENOM)


@dress('ROGUE_COMBAT')
def combat(d):
    d.bands(LEATHER, (256, 276, 344, 362), 9, 7, BRONZE)
    for f in (1, -1):
        q = shoulder(d, .5, f * 44).to(T(f * 4, 24, 0, 1, sx=-f))
        rogue.cutlass(q, 118)
        rogue.co_hilt(q.to(T(0, 6, 180, .55)))
    # A corsair's headscarf, knotted behind the horns.
    q = d.head(3, 3)
    for a, l in ((-150, 30), (-122, 36)):
        q.to(T(-17, -2, a + 60))(taper([(0, 0), (-3, -l * .5), (4, -l)], [7, 9, 3]), CLOTHRED, 3)
    q(poly((-21, 9), (-20, -5), (-9, -13), (7, -9), (20, 0), (8, 0), (-5, 3), (-9, 10)), CLOTHRED, 4, eng=[[(-18, -2), (6, -6)], [(-17, 3), (4, -2)]])
    for x, y in ((-12, -6), (-3, -7), (6, -5), (-14, 2)):
        q(circle(x, y, 1.5), IVORY, 1, shadow=0)
    d.eye(HOLY)
    d.hornrings(GOLD)
    d.claws(STEEL)
    d.ribs(BRONZE, 3)
    d.tips(lambda p, g: p(blade(34, 13, .6), STEEL, 4), .6)
    d.tail(BRONZE, 5, 4)
    d.at(163, 164)(circle(0, 0, 12), GOLD, 5)(circle(0, 0, 8.5), Mat('#3a2204 #a87418 #f0c050 #fff4c0', 'hammer', .6, 1), 3, shadow=0)


@dress('ROGUE_DEFAULT')
def rogue_default(d):
    d.bands(LEATHER, (252, 272, 292, 330, 350), 9, 6)
    d.spine(lambda p, g: rogue.dagger(p.to(T(0, 12)), STEEL), (262, 282, 340, 360), r=MID, s=.62)
    d.helm(LEATHER, GOLD, HOLY)
    d.eye(HOLY, trail=14)
    d.hornrings(GOLD)
    d.claws(STEEL)
    d.ribs(LEATHER, 3.4)
    d.tail(LEATHER, 6, 4, GOLD)
    d.pendant(.52)


# --- Warrior: blades, rage and a wall of steel -------------------------------
def plated(d, steel, trim, light, spikes, angs=(252, 268, 284, 300, 332, 348, 364)):
    d.spine(spikes, range(246, 372, 16), s=.5, rot=-10)
    d.plates(steel, trim, angs, 1.04, light)
    d.helm(steel, trim, light)
    d.ribs(steel, 4.4)
    d.tail(steel, 7, 4, trim)
    d.claws(steel)
    d.hornrings(trim)


@dress('WARRIOR_ARMS')
def arms(d):
    plated(d, STEEL, BRONZE, EMBER, lambda p, g: p(blade(46, 17, .55), STEEL, 5, eng=[[(0, 0), (0, -34)]]))
    q = shoulder(d, .58, -8).to(T(0, 34))
    sword(q, STEEL, BRONZE, LEATHER, 118, 26)
    hilt(q.to(T(0, 2, 180, .6)), STEEL, GOLD, LEATHER, 44, 86)
    d.tips(lambda p, g: p(blade(36, 14, .6), STEEL, 4), .66)
    d.eye(EMBER, trail=16)
    d.pendant(.5)


@dress('WARRIOR_FURY')
def fury(d):
    redsteel = Mat('#0c0203 #45090c #8e171a #ff9478', 'hammer', .7, .8)
    d.membrane(veil('#200204 #6a0a0c #b02014 #ff7a4a', .5))
    mane(d, (CLOTHRED, Mat('#2a0204 #8a0c10 #e02a20 #ffa080', 'fur', 1, .2)), 13, 52, 15, 306, 388)
    plated(d, IRON, redsteel, REDLIGHT, spike(IRON, 44, 16), (250, 266, 282))
    chain(d.cv, [(polar(a, MID)[0] + 34, polar(a, MID)[1] - 10) for a in range(290, 372, 14)], IRON, 4.6)
    for f in (1, -1):
        axe(shoulder(d, .36, f * 42 - 4).to(T(0, 64, 0, 1, sx=f)), redsteel, LEATHER, IRON, 150)
    slashes(d.at(30, 88, 24, .56), BLOOD)
    d.eye(REDLIGHT, 3.4, trail=30)
    d.claws(BLOOD)


@dress('WARRIOR_PROTECTION')
def protection(d):
    plated(d, BLUESTEEL, GOLD, STORM, lambda p, g: p(poly((-16, 6), (-16, -16), (-7, -16), (-7, -24), (7, -24), (7, -16), (16, -16), (16, 6)), STONE, 5))
    shield(shoulder(d, .62, 40).to(T(4, 34)), BLUESTEEL, GOLD, STORM, 58, 76)
    d.membrane(veil('#0a1a34 #1c4484 #4a8ae0 #c8e4ff', .3))
    d.tips(lambda p, g: p(gem(18, 34).tf(T(0, -10)), GOLD, 4)(gem(10, 22).tf(T(0, -10)), STORM, 4, shadow=0), .6)
    d.eye(STORM)
    d.pendant(.5)


@dress('WARRIOR_DEFAULT')
def warrior_default(d):
    plated(d, IRON, BRONZE, None, spike(IRON, 40, 17), (256, 274, 292, 338, 356))
    mane(d, (FURTAN,), 8, 34, 13, 300, 330)
    boss(shoulder(d, .5), FURTAN, IRON, 34, BRONZE)
    d.eye(EMBER)


# --- Paladin: light made of gold ---------------------------------------------
def feathers(d, mats, k=1.0, n=8, a0=-6, a1=66):
    """Feathers over the leathery wing, from the leading edge down."""
    wing(d.at(60, 44, 214, .82 * k), mats, 128, n, a0 - 12, a1 - 12, 24)


@dress('PALADIN_HOLY')
def paladin_holy(d):
    feathers(d, [IVORY, Mat('#5a4410 #c89a34 #ffe08a #ffffff', 'cloth', .5, .4), IVORY])
    d.spine(lambda p, g: p(taper([(0, 8), (0, -46)], [11, .8]), HOLY, 3, shadow=0, outline=.5), range(248, 372, 11), s=.56)
    d.plates(PALESTONE, GOLD, (254, 272, 290, 336, 354), 1, HOLY)
    d.halo(HOLY, Mat('#a06a10 #ffd050 #fff0a0 #ffffff', emit=.6), 19)
    d.helm(PALESTONE, GOLD, HOLY)
    d.eye(HOLY, 3.2)
    d.claws(GOLD)
    d.hornrings(GOLD)
    d.tail(GOLD, 5, 4, HOLY)
    d.pendant(.62)


@dress('PALADIN_PROTECTION')
def paladin_protection(d):
    feathers(d, [BLUESTEEL, STEEL, GOLD], .96, 7)
    d.spine(lambda p, g: p(poly((-13, 6), (-13, -12), (0, -34), (13, -12), (13, 6)), GOLD, 4)(poly((-7, 4), (-7, -9), (0, -22), (7, -9), (7, 4)), ROYAL, 3, shadow=0), range(248, 372, 15), s=.58)
    d.plates(ROYAL, GOLD, (252, 268, 284, 334, 350, 366), 1.04, HOLY)
    shield(shoulder(d, .56, 40).to(T(2, 34)), ROYAL, GOLD, HOLY, 60, 80, kite=True)
    d.helm(STEEL, GOLD, STORM)
    d.eye(STORM)
    d.claws(GOLD)
    d.tail(ROYAL, 7, 4, GOLD)
    d.pendant(.5)


@dress('PALADIN_RETRIBUTION')
def retribution(d):
    holyfire = Mat('#7a3802 #e08a10 #ffd050 #fffbe0', 'cloth', .4, .4)
    d.spine(fire((holyfire, HOLY), 56, 25), range(244, 374, 9), s=.55, rot=-20)
    d.plates(GOLD, CRIMSON, (254, 272, 290, 338, 356), 1.02, HOLY)
    d.membrane(veil('#1c0205 #5c0a14 #a81c28 #ff8a70', .8))
    d.tips(lambda p, g: p(gem(17, 34).tf(T(0, -10)), GOLD, 4)(gem(8, 20).tf(T(0, -10)), HOLY, 3, shadow=0), .6)
    d.ribs(GOLD, 4)
    q = shoulder(d, .56, -6).to(T(0, 42))
    q(poly((-5, 0), (-5, -72), (5, -72), (5, 0)), CLOTHRED, 4, eng=[[(-5, -y), (5, -y - 5)] for y in range(8, 60, 10)])
    q(poly((-34, -66), (-34, -98), (-26, -104), (26, -104), (34, -98), (34, -66), (26, -60), (-26, -60)), GOLD, 8)
    q(gem(20, 26).tf(T(0, -82)), HOLY, 6)(circle(0, 3, 8), GOLD, 5)
    d.helm(GOLD, CRIMSON, HOLY)
    d.eye(HOLY, 3.2, trail=22)
    d.claws(HOLY)
    d.tail(CRIMSON, 7, 4, GOLD)


@dress('PALADIN_DEFAULT')
def paladin_default(d):
    d.plates(PINK, GOLD, (254, 274, 294, 336, 356), 1.02)
    d.spine(lambda p, g: p(gem(17, 38).tf(T(0, -8)), GOLD, 4), range(252, 372, 17), s=.58)
    d.helm(GOLD, PINK, HOLY)
    d.ribs(GOLD, 4)
    d.eye(HOLY)
    d.hornrings(GOLD)
    d.claws(GOLD)
    d.tail(PINK, 6, 4, GOLD)
    d.pendant(.5)


# --- Hunter: the pack, the bow and the trap ----------------------------------
@dress('HUNTER_BEASTMASTERY')
def beastmastery(d):
    mane(d, (FUR, FURTAN), 15, 52, 15, 292, 388)
    d.bands(LEATHER, (252, 270), 9, 6, BRONZE)
    paw_ = Mat('#5c2c04 #d07a18 #ffc060 #fff0c8', amt=.4, spec=.5)
    for x, y, r in ((24, 78, 14), (36, 112, 4)):
        paw(d.at(x, y + 10, r, .5), paw_, BONE)
    # A necklace of fangs around the shoulder.
    for a in range(270, 296, 5):
        d.ring(a, MID + (a - 283) * .2, .5)(taper([(0, -12), (3, 6), (0, 20)], [11, 8, .8]), BONE, 4)
    for r, m in ((-22, FEATHER), (0, Mat('#2a0604 #7a1c10 #c04a24 #ffc090', 'cloth', .6, .3)), (22, FEATHER)):
        plume((m,), 58, 19)(d.head(-14, 2, -52 + r, .62), d.g)
    d.ribs(BONE, 3)
    d.eye(EMBER, 3)
    d.claws(BONE)
    d.tail(LEATHER, 7, 4)
    tuft(FURTAN, 40, 14, 4)(d.at(186, 158, 100, .5), d.g)
    d.pendant(.6)


@dress('HUNTER_MARKSMANSHIP')
def marksmanship(d):
    hawk = Mat('#141a20 #3c4852 #788894 #e8f4fc', 'cloth', .6, .3)
    feathers(d, [hawk, FEATHER, hawk], 1, 8)
    # Quiver on the back.
    q = shoulder(d, .56, 6).to(T(0, 26))
    for x, r in ((-10, -9), (0, 0), (10, 9)):
        a = q.to(T(x, -40, r))
        a(poly((-1.6, 0), (-1.6, -52), (1.6, -52), (1.6, 0)), WOOD, 1.5)
        a(poly((0, -58), (-8, -50), (-8, -30), (0, -24), (8, -30), (8, -50)), FEATHER if x else CLOTHRED, 3, eng=[[(0, -56), (0, -26)]])
    q(poly((-18, -46), (18, -46), (13, 14), (-13, 14)), LEATHER, 6)(poly((-20, -40), (-20, -50), (20, -50), (20, -40)), SILVER, 3)(poly((-15, 4), (-16, -5), (16, -5), (15, 4)), SILVER, 3)
    d.spine(lambda p, g: p(poly((0, -40), (-11, -12), (0, -18), (11, -12)), SILVER, 4)(poly((-2, 6), (-2, -16), (2, -16), (2, 6)), WOOD, 1.5), range(336, 374, 11), s=.6)
    d.bands(LEATHER, (252, 270, 340, 360), 7, 6, SILVER)
    # A far-sight lens over the eye.
    e = d.at(*EYE)
    e(circle(0, 0, 9), SILVER, 3)(circle(0, 0, 6), STORM, 6, shadow=0)
    e(circle(-2, -2, 1.6), Mat('#ffffff #ffffff #ffffff #ffffff', spec=0), 1, shadow=0, outline=0)
    q = d.head(-4, 2)
    q(taper([(4, 0), (-8, -7), (-20, -4)], [5, 5, 4]), LEATHER, 2)
    d.claws(SILVER)
    d.hornrings(SILVER)
    d.tail(LEATHER, 6, 4, SILVER)


@dress('HUNTER_SURVIVAL')
def survival(d):
    rope = Mat('#120b05 #453219 #856840 #d0b483', 'fur', 1, .1)
    d.spine(leaves((LEAF, DEADLEAF, VINE), 46, 24, 3), range(246, 372, 12), s=.5)
    d.bands(rope, (250, 256, 272, 278, 338, 344, 360), 5.5, 9)
    # Camouflage on the wing.
    for (x, y, r), m in zip(((26, 66, 8), (17, 92, 7), (30, 90, 8), (29, 118, 6), (40, 76, 6), (38, 136, 4)), (LEAF, FUR, DEADLEAF, LEAF, VINE, LEAF)):
        k = d.g.uniform(.6, 1.1, 6) * r
        d.at(x, y)(blob(*[(math.cos(i * math.pi / 3) * k[i], math.sin(i * math.pi / 3) * k[i] * 1.4) for i in range(6)]), Mat(' '.join('#%02x%02x%02x' % tuple(int(v * 255) for v in c) for c in m.ramp), 'grain', .6, .1, alpha=.8), 3, shadow=0, outline=0)
    # The jaws of a trap on the shoulder.
    q = shoulder(d, .62)
    for i in range(12):
        q.to(T(*polar(i * 30, 24), i * 30))(poly((-6, 4), (0, -15), (6, 4)), IRON, 3)
    q(Shape(circle(0, 0, 27).polys, circle(0, 0, 19).polys), RUST, 4)(circle(0, 0, 9), IRON, 5)(circle(0, 0, 4), EMBER, 3, shadow=0)
    leaves((LEAF, DEADLEAF), 48, 22, 4)(d.head(-13, 3, -40, .6), d.g)
    d.eye(EMBER)
    d.claws(IRON)
    d.tail(rope, 6, 4)
    d.tips(thorn(BONE, 28, 12), .6)


@dress('HUNTER_DEFAULT')
def hunter_default(d):
    d.bands(LEATHER, (252, 272, 292, 340, 360), 8, 6)
    green = Mat('#0c1804 #44681c #8ab850 #e0ffb8', 'cloth', .6, .3)
    for r, m in ((-24, green), (0, FEATHER), (24, green)):
        plume((m,), 58, 19)(d.head(-14, 2, -52 + r, .62), d.g)
    d.spine(plume((green, FEATHER), 44, 16), range(250, 366, 13), s=.5, rot=-24)
    d.ribs(WOOD, 3.4)
    d.eye(HEAL)
    d.claws(BONE)
    d.tail(LEATHER, 6, 4)
    d.pendant(.56)


# --- Priest: light, wings and the void ---------------------------------------
@dress('PRIEST_DISCIPLINE')
def discipline(d):
    d.membrane(veil('#5a90b4 #90c8e8 #d0f0ff #ffffff', .45, 'crystal'))
    d.spine(shard((WHITEICE, PALESTONE), 52, 20, 2), range(248, 372, 13), s=.54)
    d.plates(PALESTONE, GOLD, (254, 272, 290, 336, 354), 1, STORM)
    # A stole with golden ends over the shoulder.
    q = shoulder(d, .62)
    for f, l in ((-1, 58), (1, 46)):
        q.to(T(f * 9, -16, 180 + f * 7))(poly((-8, 0), (-9, -l), (0, -l - 8), (9, -l), (8, 0)), IVORY, 4)(poly((-9, -l + 6), (-9, -l), (0, -l - 8), (9, -l), (9, -l + 6)), GOLD, 3)(poly((-2, -l + 26), (2, -l + 26), (2, -l + 12), (-2, -l + 12)) + poly((-6, -l + 21), (6, -l + 21), (6, -l + 17), (-6, -l + 17)), GOLD, 1.5, shadow=0)
    d.halo(STORM, Mat('#3c88c0 #a0dcff #e4f8ff #ffffff', emit=.6), 18)
    d.helm(PALESTONE, GOLD, STORM)
    d.eye(STORM, 3)
    d.ribs(GOLD, 2.6)
    d.claws(GOLD)
    d.tail(PALESTONE, 6, 4, GOLD)


@dress('PRIEST_HOLY')
def priest_holy(d):
    feathers(d, [FEATHER, IVORY, FEATHER], .97, 9)
    d.spine(plume((FEATHER, IVORY), 50, 19), range(246, 374, 9), s=.52, rot=-28)
    d.halo(HOLY, Mat('#c08a20 #ffe070 #fff8c8 #ffffff', emit=.7), 21)
    d.bands(GOLD, (256, 276, 342, 360), 6, 6, HOLY)
    for r in (-24, 0, 24):
        plume((FEATHER,), 48, 17)(d.head(-14, 2, -56 + r, .6), d.g)
    d.eye(HOLY, 3.2)
    d.claws(GOLD)
    d.hornrings(GOLD)
    d.tail(GOLD, 5, 4)
    d.pendant(.6)


@dress('PRIEST_SHADOW')
def priest_shadow(d):
    d.membrane(veil('#07020c #1c0830 #48166a #a040d0', .85, 'smoke'))
    d.ribs(VOIDSKIN, 4.4)
    d.spine(tentacle(VOIDSKIN, SHADOWLIGHT, 74, 19), range(244, 374, 14), s=.56, rot=-12)
    d.tips(tentacle(VOIDSKIN, None, 50, 18), .55)
    for a, k in ((260, .52), (284, .62), (344, .56), (12, .44)):
        q = d.ring(a, MID, k, 90)
        eye(q.to(T(0, 14)), VOIDSKIN, SHADOWLIGHT, 46, 30)
    for x, k in ((-16, 1), (-8, .8), (4, .6)):
        tentacle(VOIDSKIN, SHADOWLIGHT, 70, 17)(d.head(x, 3, -44 + x, .56 * k), d.g)
    d.eye(SHADOWLIGHT, 3.4, trail=26)
    d.claws(SHADOWLIGHT)
    d.tail(VOIDSKIN, 7, 4, SHADOWLIGHT)


@dress('PRIEST_DEFAULT')
def priest_default(d):
    d.bands(IVORY, (252, 270, 288, 340, 358), 9, 6, GOLD)
    d.spine(lambda p, g: p(poly((-7, 6), (-7, -26), (7, -26), (7, 6)), IVORY, 4)(flame(20, 10).tf(T(0, -27)), HOLY, 3, shadow=0), range(258, 368, 18), s=.62)
    d.halo(HOLY, SILVER, 16)
    d.eye(HOLY)
    d.ribs(SILVER, 3)
    d.claws(SILVER)
    d.hornrings(SILVER)
    d.tail(IVORY, 6, 4, SILVER)
    d.pendant(.5)


# --- Shaman: storm, spirit and tide -------------------------------------------
@dress('SHAMAN_ELEMENTAL')
def elemental(d):
    d.spine(rock(BASALT, STORM, 22), range(244, 372, 11), s=.6)
    cracks(d, STORM, (256, 280, 338, 360), 3.4)
    d.spine(bolt(STORM, 60, 9), (268, 318, 348), r=OUTER + 4, s=.6)
    d.membrane(veil('#04122c #0e3a7c #3c88d8 #c0ecff', .45, 'smoke'))
    for i in range(3):  # lightning runs down the wing
        q = np.array(RIBS[i], float)
        q[1:-1] += d.g.uniform(-3, 3, (2, 2))
        q = np.vstack([q[0], (q[0] + q[1]) / 2 + 4, q[1], (q[1] + q[2]) / 2 - 4, q[2], q[3]])
        d.p.glow(taper(q, [2.6] * 3, smooth=False), '#3ca0ff', 7, .8)
        d.p(taper(q, [2.6, 2.2, .8], smooth=False), STORM, 1.2, shadow=0, outline=0)
    for x in (-15, -5):
        shard((BASALT, STONE), 50, 18, 2)(d.head(x, 3, -38 + x, .62), d.g)
    d.eye(STORM, 3.4, trail=24)
    d.claws(STORM)
    d.tail(BASALT, 8, 4, STORM)


@dress('SHAMAN_ENHANCEMENT')
def enhancement(d):
    redfeather = Mat('#2a0604 #7a1c10 #c04a24 #ffc090', 'cloth', .6, .3)
    d.spine(plume((redfeather, KELP, FEATHER), 54, 19), range(248, 372, 11), s=.54, rot=-18)
    d.bands(LEATHER, (254, 274, 340, 358), 9, 5, TIDE)
    for i, m in ((0, redfeather), (1, TIDE), (2, redfeather)):  # war paint
        q = spline(RIBS[i])
        for t in (.3, .48, .66):
            x, y = q[int(t * len(q))]
            d.at(x, y, 20)(taper([(-7, 3), (0, -2), (7, 3)], [1, 4, 1]), m, 1.5, shadow=0, outline=.5)
    # A wolf's mask between the horns.
    wolf(shoulder(d, .56, 46).to(T(0, 34)), Mat('#0d0e11 #3b3d42 #787a80 #c8ccd2', 'fur', 1, .15), FURTAN, TIDE)
    for r, m in ((-26, redfeather), (-8, FEATHER), (12, KELP), (30, redfeather)):
        plume((m,), 58, 18)(d.head(-14, 2, -50 + r, .62), d.g)
    for y, m in ((0, CLOTHRED), (5, TIDE)):
        d.at(197, 37 + y, 14)(taper([(-4, 0), (3, 1)], [2.4, 1]), m, 1, shadow=0, outline=.4)
    d.eye(TIDE, 3, trail=16)
    d.claws(BRONZE)
    d.hornrings(BRONZE)
    d.tail(LEATHER, 7, 4, TIDE)
    d.pendant(.5)


@dress('SHAMAN_RESTORATION')
def shaman_restoration(d):
    d.membrane(veil('#04343c #0c7c88 #38d0c8 #d0fff4', .5))
    fin = lambda p, g: p(poly((-14, 8), (-20, -20), (-9, -14), (-8, -40), (3, -22), (12, -44), (12, -16), (22, -22), (14, 8)), WATER, 5, eng=[[(-9, 4), (-14, -12)], [(0, 4), (-4, -28)], [(9, 4), (10, -28)]])
    d.spine(fin, range(248, 374, 14), s=.62, rot=-8)
    for a in (258, 296, 336):  # coral branches
        q = d.ring(a, MID + 2, .5, -14)
        for x0, x1, x2, l in ((0, -4, -14, 44), (2, 8, 22, 40), (0, 2, 4, 54)):
            q(taper([(x0, 8), (x1, -l * .5), (x2, -l)], [10, 8, 5]), CORAL, 3)
    for a, r in ((250, 4), (268, 5), (276, 3.4), (286, 4.4), (314, 3.6), (322, 5), (350, 4.4), (358, 3.4)):
        d.ring(a, MID + d.g.uniform(-6, 6))(circle(0, 0, r), PEARL, r, shadow=.5)
    d.tips(lambda p, g: p(taper([(-6, 6), (8, -14), (0, -30), (-14, -26)], [14, 12, 7, 1]), WATER, 4), .62)
    fin(d.head(-10, 2, -34, .7), d.g)
    d.eye(TIDE, 3)
    d.claws(PEARL)
    coil(d, KELP, (262, 342), 5, 12)
    d.tail(KELP, 5, 4)
    fin(d.at(187, 156, 96, .56), d.g)


@dress('SHAMAN_DEFAULT')
def shaman_default(d):
    d.bands(LEATHER, (252, 272, 340, 360), 8, 6)
    d.spine(rune(STORM, STONE, 13), range(256, 366, 15), s=.72)
    plume((FEATHER, KELP), 56, 18)(d.head(-14, 2, -60, .6), d.g)
    plume((KELP,), 56, 18)(d.head(-12, 2, -30, .6), d.g)
    d.ribs(WOOD, 3.4)
    d.eye(STORM)
    d.claws(BONE)
    d.tail(LEATHER, 6, 4, STORM)
    d.pendant(.5)


# --- Mage: arcane, fire, frost ------------------------------------------------
@dress('MAGE_ARCANE')
def arcane(d):
    d.membrane(veil('#1c0a48 #4c22a0 #9058e8 #f0c8ff', .55, 'crystal'))
    d.spine(shard((CRYSTAL, Mat('#0c041c #2c1466 #6838b8 #dcc0ff', 'crystal', .8, 1)), 62, 21, 2), range(246, 374, 13), s=.56)
    d.bands(GOLD, (252, 278, 338, 362), 6, 5, ARCANE)
    for a in (265, 291, 326, 350):
        rune(ARCANE, None, 12)(d.ring(a, MID - 4, .95), d.g)
    d.spine(lambda p, g: star4(p, ARCANE, 14), (257, 283, 309, 335, 2), r=OUTER + 20, s=.55)
    orb(shoulder(d, .5), ARCANE, GOLD, 22)
    d.ribs(ARCANE, 2.2)
    d.tips(lambda p, g: p(crystal(38, 15), CRYSTAL, 5), .62)
    for x, k in ((-15, 1), (-6, .75)):
        shard((CRYSTAL,), 60, 20, 1)(d.head(x, 3, -36, .66 * k), d.g)
    d.eye(ARCANE, 3.4, trail=22)
    d.claws(ARCANE)
    d.tail(GOLD, 6, 4, ARCANE)


@dress('MAGE_FIRE')
def fire_mage(d):
    d.membrane(veil('#3a0a02 #a02c04 #ff7a14 #ffe080', .55))
    d.spine(fire((FLAMEMAT, CORE), 74, 30), range(242, 378, 8), s=.58, rot=-24)
    d.wingline(fire((FLAMEMAT, CORE), 46, 22), 8, .5, -44)
    d.tips(fire((FLAMEMAT, CORE), 46, 24), .6)
    cracks(d, MOLTEN, (250, 263, 277, 291, 306, 332, 346, 360), 3.6)
    for x, k in ((-17, 1), (-10, .9), (-2, .7), (6, .5)):
        fire((FLAMEMAT, CORE), 70, 28)(d.head(x, 4, -38, .62 * k), d.g)
    d.eye(MOLTEN, 3.4, trail=20)
    d.claws(MOLTEN)
    d.tail(BASALT, 7, 4, MOLTEN)
    fire((FLAMEMAT, CORE), 54, 26)(d.at(186, 160, 110, .55), d.g)


@dress('MAGE_FROST')
def frost(d):
    d.membrane(veil('#2c6c9c #78bce4 #c8ecff #ffffff', .5, 'crystal'))
    d.spine(shard((ICE, WHITEICE), 66, 21, 2), range(244, 376, 11), s=.58, rot=-8)
    d.plates(DEEPICE, ICE, (252, 270, 288, 338, 356), .98)
    for i, n in ((0, 2), (1, 2), (2, 3)):  # icicles from the wing
        q = spline(RIBS[i])
        for t in np.linspace(.5, .96, n):
            x, y = q[int(t * (len(q) - 1))]
            d.at(x, y, 180, .5)(poly((-7, 4), (0, -44), (7, 4)), ICE, 4)
    mage.flake(shoulder(d, .8).to(T(0, 28)), 24, Mat('#8cc8f0 #c8eaff #f0fbff #ffffff', spec=.6))
    for x, k in ((-17, 1), (-9, .85), (0, .62)):
        shard((ICE, WHITEICE), 68, 20, 1)(d.head(x, 3, -34, .66 * k), d.g)
    d.eye(STORM, 3.2, trail=18)
    d.claws(ICE)
    d.tail(ICE, 7, 4)
    shard((ICE, WHITEICE), 48, 18, 3)(d.at(187, 158, 104, .55), d.g)


@dress('MAGE_DEFAULT')
def mage_default(d):
    d.bands(ROYAL, (252, 270, 288, 340, 358), 10, 5, SILVER)
    d.spine(lambda p, g: star4(p, STORM, 17), range(256, 372, 19), r=OUTER + 6, s=.6)
    for x, y in ((24, 74), (17, 98), (34, 96), (31, 124)):
        star4(d.at(x, y), STORM, 5)
    d.helm(ROYAL, SILVER, STORM)
    orb(shoulder(d, .46), STORM, SILVER, 22)
    d.ribs(SILVER, 2.8)
    d.eye(STORM, trail=12)
    d.claws(SILVER)
    d.tail(ROYAL, 7, 4, SILVER)


# --- Warlock: curses, demons, ruin -------------------------------------------
@dress('WARLOCK_AFFLICTION')
def affliction(d):
    withered = Mat('#090709 #2a2028 #54434e #9c8694', 'grain', 1.1, .15)
    d.membrane(veil('#0c0612 #2a1240 #5a2c86 #b478f0', .7, 'smoke'))
    for x, y, r in ((21, 84, 5), (31, 104, 5), (15, 104, 3.4), (37, 86, 3.6), (30, 72, 3)):  # rotten holes
        d.at(x, y, 15)(blob((-r, 0), (0, -r * 1.6), (r, 0), (0, r * 1.7)), DARK, 2, shadow=0, outline=.4)
    coil(d, withered, (248, 264, 280, 296, 332, 348, 364), 6, 11)
    d.spine(thorn(withered, 52, 15), range(246, 372, 9), s=.54, rot=-14)
    d.spine(thorn(VIOLET, 34, 11), range(250, 372, 13), s=.54, rot=20)
    for a in (256, 288, 340):
        rune(WITHER, None, 12)(d.ring(a, MID - 3, .95), d.g)
    d.horns(withered, 38, 9, 1.1)
    head(d.at(163, 180, 0, .42), OLDBONE, WITHER)
    d.eye(WITHER, 3.2, trail=26)
    d.claws(WITHER)
    d.drips(WITHER, [(9, 114), (23, 131), (42, 159), (182, 47), (190, 47)], 11)
    d.tail(withered, 6, 4, WITHER)


@dress('WARLOCK_DEMONOLOGY')
def demonology(d):
    d.membrane(veil('#061402 #14400a #348a14 #a0ff50', .5))
    d.spine(fire((FELFLAME, FEL), 58, 25), range(244, 374, 10), s=.54, rot=-22)
    d.plates(SOOT, IRON, (254, 272, 290, 338, 356), 1.06, FEL)
    d.spine(spike(OLDBONE, 38, 15), (263, 281, 299, 347, 5), r=MID + 6, s=.6)
    d.horns(OLDBONE, 42, 13, 1.0)
    head(shoulder(d, .5, 46).to(T(0, 40)), OLDBONE, FEL)
    d.helm(SOOT, IRON, FEL)
    d.eye(FEL, 3.4, trail=24)
    d.ribs(SOOT, 4)
    d.tips(spike(OLDBONE, 36, 14), .62)
    d.claws(FEL)
    d.tail(IRON, 7, 4, FEL)
    d.pendant(.5)


@dress('WARLOCK_DESTRUCTION')
def destruction(d):
    d.membrane(veil('#140402 #4a1006 #a02c08 #ff9030', .7))
    d.spine(rock(MAGMA, MOLTEN, 22), range(246, 374, 12), s=.62)
    d.spine(fire((FLAMEMAT, CORE), 54, 24), range(252, 374, 17), s=.56, rot=-20)
    cracks(d, MOLTEN, (250, 262, 275, 288, 302, 334, 348, 362), 4)
    for i in range(3):
        q = np.array(RIBS[i], float)
        q[1:-1] += d.g.uniform(-5, 5, (2, 2))
        d.p.glow(taper(q, [2.4] * 3, smooth=False), '#ff4a08', 6, .8)
        d.p(taper(q, [3, 2.6, .8], smooth=False), MOLTEN, 1.2, shadow=0, outline=0)
    d.horns(MAGMA, 40, 13, .8)
    head(shoulder(d, .5, 46).to(T(0, 40)), Mat('#080302 #2a1510 #553026 #a06a52', 'stone', .9, .3), MOLTEN)
    d.eye(MOLTEN, 3.4, trail=26)
    d.claws(MOLTEN)
    d.drips(MOLTEN, [(182, 47), (190, 48), (199, 45), (150, 172), (168, 173)], 11)
    d.tail(MAGMA, 8, 4, MOLTEN)


@dress('WARLOCK_DEFAULT')
def warlock_default(d):
    d.spine(spike(IRON, 44, 15), BACK, s=.54, rot=-14)
    d.plates(IRON, VIOLET, (254, 274, 294, 338, 356), 1, WITHER)
    d.horns(IRON, 36, 11, 1)
    d.ribs(VIOLET, 4)
    d.eye(WITHER, 3, trail=18)
    d.claws(WITHER)
    d.tail(IRON, 6, 4, WITHER)
    d.at(163, 164)(gem(26, 32), IRON, 4)(gem(15, 20), WITHER, 5, shadow=0)


# --- Druid: stars, beasts, the forest -----------------------------------------
@dress('DRUID_BALANCE')
def balance(d):
    d.membrane(veil('#040a20 #10245c #3454a8 #a8c8ff', .72, 'smoke'))
    for x, y, r in ((25, 66, 5), (16, 88, 4), (32, 84, 6), (24, 106, 4.4), (36, 112, 4), (12, 106, 2.6), (38, 138, 3), (43, 70, 3)):
        star4(d.at(x, y), Mat('#a0b8ff #e0ecff #ffffff #ffffff', emit=.8), r)
    coil(d, NIGHTBARK, (252, 270, 288, 336, 354), 7, 9)
    d.spine(leaves((Mat('#040a18 #123048 #2c6478 #9ae0e8', 'grain', .5, .4), NIGHTBARK), 42, 21, 3), range(246, 372, 12), s=.5)
    q = shoulder(d, 1, 46)
    q.glow(circle(0, 0, 15), '#c8d8ff', 9, .8)
    moon(q, SILVER, 17, 60)
    d.spine(lambda p, g: star4(p, HOLY, 14), (262, 338, 2), r=OUTER + 14, s=.6)
    d.antlers(NIGHTBARK, 37)
    star4(d.head(-2, -22), HOLY, 7)
    d.eye(STORM, 3.2)
    d.claws(SILVER)
    d.tail(NIGHTBARK, 6, 4, SILVER)
    q = d.at(163, 164)
    q(circle(0, 0, 12), GOLD, 5)
    for i in range(8):
        q.to(T(*polar(i * 45, 13), i * 45))(poly((-4, 1), (0, -8), (4, 1)), HOLY, 2)


@dress('DRUID_FERAL')
def feral(d):
    mane(d, (FUR, FURTAN), 17, 54, 15, 262, 388)
    d.spine(rib(BONE, 60, 15, 22), range(250, 372, 15), s=.52, rot=-10)
    d.bands(LEATHER, (256, 276, 344), 7, 7)
    slashes(d.at(28, 88, 22, .72), BLOOD)
    d.ribs(BONE, 3)
    d.tips(rib(BONE, 34, 13, 12), .6)
    sk = shoulder(d, .56, 46).to(T(0, 32))
    cat_ = Mat('#080605 #27201c #4c4038 #8c7a68', 'fur', 1, .15)
    cat(sk, cat_, FURTAN, EMBER)
    slashes(d.ring(330, MID, .34, 60), BLOOD)
    d.horns(BONE, 28, 9, .7)
    d.eye(EMBER, 3.4, trail=14)
    d.claws(BLOOD)
    d.tail(FUR, 8, 4)
    femur(d.at(146, 168, 74, .56), BONE, 60, 12)
    femur(d.at(180, 170, -74, .56), BONE, 60, 12)


@dress('DRUID_RESTORATION')
def druid_restoration(d):
    d.membrane(veil('#0a2a08 #20701a #58c838 #d0ffa0', .45, 'grain'))
    coil(d, BARK, (250, 268, 286, 334, 352), 6.5, 11)
    coil(d, VINE, (259, 277, 295, 343, 361), 4.5, -11)
    d.spine(leaves((LEAF, LEAF2, VINE), 48, 25, 3), range(244, 374, 9), s=.52)
    for i in range(3):  # veins of a leaf
        d.p(taper(RIBS[i], [4, 3, .8]), VINE, 1.4, shadow=0, outline=.6)
    d.wingline(leaves((LEAF2, LEAF), 34, 19, 2), 8, .5, -58)
    d.tips(leaves((LEAF, LEAF2), 40, 21, 2), .58)
    d.antlers(BARK, 36)
    for x, y in ((-18, -21), (-27, -31), (-8, -23), (-2, -14)):
        leaves((LEAF2, LEAF), 26, 15, 2)(d.head(x, y, d.g.uniform(-50, 30), .52), d.g)
    for x, y, k in ((70, 36, .74), (55, 82, .54), (88, 19, .56), (134, 12, .5), (172, 139, .56), (20, 72, .46)):
        flower(d.at(x, y, 20, k), BLOSSOM, HOLY)
    d.eye(HEAL, 3.2)
    d.claws(BARK)
    d.tail(VINE, 5, 4)
    leaves((LEAF, LEAF2), 42, 21, 3)(d.at(186, 158, 100, .52), d.g)
    d.pendant(.5)


@dress('DRUID_DEFAULT')
def druid_default(d):
    coil(d, WOOD, (252, 270, 288, 336, 354), 6.5, 10)
    d.spine(leaves((LEAF, DEADLEAF), 42, 21, 2), range(248, 372, 12), s=.52)
    d.antlers(WOOD, 34)
    plume((FEATHER, Mat('#2a0f02 #8a3c08 #e07818 #ffd49c', amt=.4, spec=.5)), 54, 18)(d.head(-15, 4, -84, .56), d.g)
    d.ribs(WOOD, 3.4)
    d.eye(EMBER)
    d.claws(BONE)
    d.tail(WOOD, 6, 4)
    d.pendant(.5)
