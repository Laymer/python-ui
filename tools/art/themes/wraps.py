"""Wraparound art per theme: what surrounds the action bar and the minimap.

wrap(s)      drawn on both surfaces (see pyart/wrap.py)
cap(p, side) end pieces of the bar
crest(s)     extra parts on the minimap only
smoky        the moving layer is dark smoke instead of light
"""
from dataclasses import dataclass
from typing import Callable
from pyart.growth import *
from pyart.theme import Pen
from pyart.wrap import RING0
from . import druid, hunter, mage, paladin, priest, rogue, shaman, warlock, warrior

DARKBONE = Mat('#060507 #242127 #524c55 #a69ca6', 'hammer', .6, .5)

WRAPS = {}


@dataclass
class Wrap:
    wrap: Callable
    cap: Callable
    crest: Callable = lambda s: None
    smoky: bool = False
    rail: Mat = None


def wrap(key, **kw):
    def deco(f):
        WRAPS[key] = Wrap(f, **kw)
        return f
    return deco


def ring_at(s, a, r=RING0, k=1, rot=0, flip=False, layer='front'):
    return Pen(getattr(s, layer), at(a, r, k, rot, flip))


# --- Rogue -------------------------------------------------------------------
def su_cap(p, side):
    q = p.to(T(-44, 0))
    for a, k in ((-62, 1.0), (-118, 1.0)):
        r = q.to(T(26, 0, a, 1.15 * k))
        r(poly((-9, 0), (-10, -58), (0, -98), (10, -58), (9, 0)), STEEL, 6, eng=[[(0, -6), (0, -80)]])
        r(taper([(0, -96), (1, -70), (-4, -44)], [1, 9, 1]), BLOOD, 3, shadow=0)
    head(q.to(T(0, 40, 0, 1.12)), DARKBONE, REDLIGHT, blood=BLOOD)


def su_crest(s):
    head(Pen(s.front, T(0, 248, 0, .92)), DARKBONE, REDLIGHT, blood=BLOOD)
    for a in (-44, 44):
        slashes(Pen(s.front, at(a, 206, .8, 20 if a > 0 else -20, a < 0)))


@wrap('ROGUE_SUBTLETY', cap=su_cap, crest=su_crest, rail=SOOT, smoky=True)
def su(s):
    s.halo('#5a0408', 34, .55)
    s.fog('#010102 #08070a #1b171d #3d343c', reach=50, dens=1.15, turb=1.0, up=.45, cell=58)
    s.grow(spike(SOOT, 40, 13, 14), 58, seed=4, ring=lambda a: .9)
    s.rail(SOOT, -6, 15, 5, 9, bevel=9)
    s.rail(BLOOD, 0, 4, 1.5, 7, bevel=2, shadow=.6)
    s.drips(BLOOD, 40, (14, 48), 8)
    s.fog('#020203 #0c0a0e #221c22 #453a42', reach=15, dens=.8, turb=1.5, up=.2, cell=40, seed=9, layer='front', alpha=.85, inner=9)
    s.fog('#020203 #0c080b #3a0a10', reach=48, dens=.95, turb=1.5, up=.45, cell=60, seed=6, layer='mist', alpha=.8, inner=9)


# --- Druid -------------------------------------------------------------------
def re_cap(p, side):
    q = p.to(T(-46, 0))
    for y, b in ((-30, 1), (0, -1), (30, 1)):
        q(taper([(52, y * .5), (10, y * 1.5), (-34, y * 1.2), (-52, y * 2.1), (-28, y * 2.7)], [17, 15, 12, 8, 2]), BARK, 6)
    q(circle(0, 0, 36), BARK, 12)
    q(circle(0, 0, 25), Mat('#041003 #123a0c #2c6a1a #7cc850', 'grain', .8, .4), 9)
    q(leaf(40, 26).tf(T(0, 20)), HEAL, 8, eng=[[(0, 16), (0, -16)], [(0, 4), (-8, -5)], [(0, 4), (8, -5)]], ewidth=2)
    g = np.random.default_rng(3 + side)
    for a in np.arange(-150, 160, 30):
        x, y = polar(a, 34)
        leaves((LEAF, LEAF2, VINE), 38, 21, 2)(q.to(T(x, y, a)), g)
    for a in (-120, -20, 80):
        x, y = polar(a, 44)
        flower(q.to(T(x, y, a, .8)), Mat('#3c5a30 #a8d890 #e4ffd0 #ffffff', amt=.3, spec=.3), HOLY)


def re_crest(s):
    p = ring_at(s, 180, RING0 - 4)
    p(circle(0, -30, 28), BARK, 10)
    p(leaf(42, 26).tf(T(0, -9)), HEAL, 8, eng=[[(0, -13), (0, -46)]], ewidth=2)
    for a in (-60, -28, 22, 58, 100, -104):
        flower(ring_at(s, a, 222, 1.1), Mat('#3c5a30 #a8d890 #e4ffd0 #ffffff', amt=.3, spec=.3), HOLY)


@wrap('DRUID_RESTORATION', cap=re_cap, crest=re_crest, rail=BARK)
def re(s):
    s.halo('#4cff3a', 38, .6)
    s.grow(leaves((LEAF, VINE), 46, 24, 3), 40, seed=2, n=6, bottom=.75, ring=lambda a: 1.25 - abs(a) / 300)
    s.grow(lambda p, g: p(taper([(0, 6), (14, -20), (4, -40), (18, -58), (30, -50)], [9, 7, 5, 3, 1]), VINE, 3), 92, seed=5)
    s.rail(BARK, -6, 15, 5, 8, bevel=10)
    s.grow(leaves((LEAF, LEAF2), 30, 17, 3), 44, seed=7, n=9, bottom=.8)
    s.braid(BARK, VINE, 12, 6, 8, 5)
    s.grow(leaves((LEAF2, LEAF), 19, 11, 2), 50, layer='front', seed=11, n=9, side=.8)
    s.fog('#0c5a10 #38d838 #c8ffa0', reach=42, dens=.8, turb=1.3, cell=60, seed=6, layer='mist', alpha=.6)


def fe_cap(p, side):
    q = p.to(T(-52, 0))
    for a in (-150, -112, -72, -34):
        rib(BONE, 62, 14, 20)(q.to(T(*polar(a, 28), a)), None)
    g = np.random.default_rng(5)
    for a in np.arange(-180, 180, 24):
        tuft(FUR, 30, 13)(q.to(T(*polar(a, 30), a)), g)
    if side:
        druid.bear(q.to(T(0, 42, 0, 1.45)), FUR, FURTAN, EMBER)
    else:
        druid.cat(q.to(T(0, 42, 0, 1.45)), Mat('#080605 #27201c #4c4038 #8c7a68', 'fur', 1, .15), FURTAN, EMBER)


def fe_crest(s):
    druid.cat(Pen(s.front, T(-182, 244, 0, 1.6)), Mat('#080605 #27201c #4c4038 #8c7a68', 'fur', 1, .15), FURTAN, EMBER)
    druid.bear(Pen(s.front, T(182, 244, 0, 1.5)), FUR, FURTAN, EMBER)
    slashes(Pen(s.front, at(38, 210, 1.15, 10)))
    slashes(Pen(s.front, at(-52, 208, .95, -30, True)))
    femur(Pen(s.front, at(180, 214, 1.1, 78)).to(T(0, 38)), BONE, 74, 13)
    femur(Pen(s.front, at(180, 214, 1.1, -78)).to(T(0, 38)), BONE, 74, 13)


@wrap('DRUID_FERAL', cap=fe_cap, crest=fe_crest, rail=FUR)
def fe(s):
    s.halo('#6a0c04', 30, .4)
    s.grow(rib(BONE, 58, 14, 22), 62, seed=4, spin=6, bottom=.55, ring=lambda a: 1 if abs(a) < 118 else .4)
    s.grow(tuft(FUR, 34, 13, 4), 17, seed=2, n=2, spin=16)
    s.rail(FUR, -6, 15, 4, 11, bevel=10)
    s.strand(LEATHER, 8, 4, 2, 3, layer='back')

    def tie(p, g):
        femur(p.to(T(-34, 0, 90 + g.uniform(-9, 9))), OLDBONE, 66, 11)
        for x in (-16, 16):
            p(poly((x - 4, 10), (x - 4, -13), (x + 4, -13), (x + 4, 10)), LEATHER, 3)
    s.grow(tie, 172, layer='front', seed=8, n=5, spin=0, size=(1, 1), corner=0, side=0, jitter=.05)
    s.grow(lambda p, g: slashes(p.to(T(0, 0, 12)), l=50, gap=14, w=9), 172, layer='front', seed=3, n=6, spin=0, size=(1, 1), corner=0, side=0, jitter=.05, ring=lambda a: 0)
    s.drips(BLOOD, 86, (10, 26), 6, seed=8)
    s.fog('#2a0800 #a83008 #ff8a30', reach=36, dens=.7, turb=1.4, cell=60, seed=6, layer='mist', alpha=.45)


def as_cap(p, side):
    q = p.to(T(-48, 0))
    web(q.to(T(52, -48, 180)), Mat('#5c665e #8c988e #b8c4ba #e8f0ea', alpha=.8), 96, 6)
    web(q.to(T(52, 48, 90)), Mat('#5c665e #8c988e #b8c4ba #e8f0ea', alpha=.8), 96, 6)
    for f in (1, -1):
        for a, b, c in (((-20, -12), (-66, -72), (-46, -112)), ((-24, 0), (-84, -30), (-104, 18)), ((-20, 10), (-70, 34), (-78, 88)), ((-10, 22), (-36, 64), (-20, 112))):
            q.to(T(8, 0, 0, .92, sx=f))(taper([a, b, c], [12, 9, 1.2]), SCALE, 4.5)
    q(blob((8, 8), (-18, 18), (-20, 50), (8, 74), (36, 50), (34, 18)), SCALE, 16)
    q(poly((0, 26), (16, 26), (8, 40), (16, 56), (0, 56), (8, 40)), VENOM, 3, shadow=0)
    q(circle(8, -6, 21), LEATHER, 12)
    for x, y, r in ((0, -14, 4.5), (16, -14, 4.5), (-5, -5, 2.8), (21, -5, 2.8)):
        q(circle(x, y, r), VENOM, 3, shadow=0)
    q(taper([(0, 8), (-3, 20), (4, 29)], [8, 6, 1]) + taper([(16, 8), (19, 20), (12, 29)], [8, 6, 1]), BONE, 3)


def as_crest(s):
    p = Pen(s.front, T(0, -200, 180, .72))
    for f in (1, -1):
        for a, b, c in (((-20, -12), (-66, -50), (-120, -40)), ((-24, 0), (-84, -14), (-150, 16)), ((-20, 10), (-80, 34), (-120, 66))):
            p.to(T(0, 0, 0, 1, sx=f))(taper([a, b, c], [12, 9, 1.2]), SCALE, 4.5)
    p(blob((0, 8), (-26, 18), (-28, 46), (0, 62), (28, 46), (26, 18)), SCALE, 16)(poly((-8, 24), (8, 24), (0, 37), (8, 51), (-8, 51), (0, 37)), VENOM, 3, shadow=0)


@wrap('ROGUE_ASSASSINATION', cap=as_cap, crest=as_crest, rail=SCALE)
def assa(s):
    s.halo('#6ad010', 30, .4)
    s.fog('#020402 #0a120a #1c2a18 #3c5030', reach=34, dens=1, turb=1.2, up=.3, cell=52)
    s.grow(thorn(SCALE, 34, 13), 34, seed=3, n=6, spin=22)
    s.rail(LEATHER, -6, 15, 4, 9, bevel=9)
    s.braid(SCALE, LEATHER, 9, 5, 6, 7)
    s.grow(thorn(BONE, 20, 7), 86, layer='front', seed=9, n=8)
    s.drips(VENOM, 58, (14, 44), 8)
    s.fog('#1c5a04 #6cd018 #d8ff80', reach=38, dens=.75, turb=1.4, cell=60, seed=6, layer='mist', alpha=.5)


def crossed(p, draw, spread=38, k=1.0):
    for f in (-1, 1):
        draw(p.to(T(0, 0, f * spread, k, sx=-f)))


def cutlass(p):
    q = p.to(T(0, 46))
    rogue.cutlass(q, 128)
    rogue.co_hilt(q.to(T(0, 6, 180, .62)))


def co_cap(p, side):
    q = p.to(T(-46, 0))
    crossed(q.to(T(0, 6)), cutlass, 48, .86)
    head(q.to(T(0, 34, 0, .92)), BONE, REDLIGHT)
    q(poly((-34, -34), (34, -44), (35, -31), (-34, -21)), CRIMSON, 4, eng=[[(-32, -28), (33, -38)]])


def co_crest(s):
    for f in (1, -1):
        rogue.co_hilt(ring_at(s, f * 142, 208, 1.5, flip=f < 0))
        ring_at(s, f * 40, 196, 1, f * 24, layer='back')(poly((-10, 0), (-11, -46), (0, -76), (11, -46), (10, 0)), STEEL, 6, eng=[[(0, -4), (0, -62)]])
    head(Pen(s.front, T(0, 249, 0, .8)), BONE, REDLIGHT)


@wrap('ROGUE_COMBAT', cap=co_cap, crest=co_crest, rail=STEEL)
def combat(s):
    s.halo('#000000', 26, .7)
    s.grow(ragged(CRIMSON, 46, 26), 70, seed=6, top=0, side=0, ring=lambda a: abs(a) > 70)
    s.grow(spike(STEEL, 34, 16, 2, BRONZE), 74, seed=2, n=8, spin=3, bottom=0, ring=lambda a: abs(a) < 72)
    s.rail(STEEL, -6, 21, 2, 6, bevel=8)
    s.rail(BRONZE, 16, 22, 2, 6, bevel=3)
    s.strand(CRIMSON, 9, 4, 5, 8, layer='front')
    s.grow(stud(BRONZE, 6), 52, layer='front', seed=1, n=14, jitter=0, size=(1, 1))
    s.fog('#3a2408 #a87428 #ffd890', reach=30, dens=.6, turb=1.4, cell=60, seed=6, layer='mist', alpha=.35)


def ro_cap(p, side):
    q = p.to(T(-44, 0))
    for a in (-55, -125):
        r = q.to(T(18, 0, a, 1.2))
        r(poly((-8, 0), (-9, -54), (0, -90), (9, -54), (8, 0)), STEEL, 6, eng=[[(0, -6), (0, -74)]])
    boss(q, LEATHER, GOLD, 36)
    q(gem(24, 34), HOLY, 7)


@wrap('ROGUE_DEFAULT', cap=ro_cap, crest=lambda s: ring_at(s, 180, 214)(gem(44, 54), GOLD, 5)(gem(24, 32), HOLY, 7), rail=LEATHER, smoky=True)
def rogue_d(s):
    s.fog('#020202 #0b0a09 #1e1b17 #3e3830', reach=36, dens=1.05, turb=1.1, cell=54)
    s.rail(LEATHER, -6, 16, 3, 7, bevel=9)
    s.rail(GOLD, 14, 18, 3, 7, bevel=2)
    s.strand(SOOT, 7, 4, 5, 9, layer='front')
    s.strand(LEATHER, 7, 4, 5, 9, 3.14, layer='front')
    s.grow(stud(GOLD, 5), 104, layer='front', seed=1, n=6, jitter=0, size=(1, 1))
    s.fog('#020202 #0d0b08 #2c2616', reach=38, dens=.9, turb=1.5, up=.4, cell=58, seed=6, layer='mist', alpha=.7, inner=9)


# --- Warrior -----------------------------------------------------------------
def longsword(p):
    q = p.to(T(0, 42))
    sword(q, STEEL, BRONZE, LEATHER, 134, 25)
    hilt(q.to(T(0, 4, 180, .42)), STEEL, BRONZE, LEATHER, 58, 120)


def ar_cap(p, side):
    q = p.to(T(-48, 0))
    crossed(q.to(T(0, 4)), longsword, 46, .9)
    shield(q.to(T(0, 42)), STEEL, BRONZE, BRONZE, 62, 80)
    slashes(q.to(T(4, -4, 24)), GORE, 50, 14, 7, 2)


def arms_crest(s):
    ring_at(s, 42, 190, 1, 0, layer='back')(blade(74, 30, .4), STEEL, 9, eng=[[(0, -4), (0, -52)]])
    hilt(ring_at(s, 222, 204, .66).to(T(0, 0, 0)), STEEL, BRONZE, LEATHER, 52, 100)
    shield(Pen(s.front, T(0, 250)), STEEL, BRONZE, BRONZE, 50, 64)


def band_fn(mat, w=22, h=30):
    return lambda p, g: p(poly((-w / 2, 13), (-w * .55, -h * .3), (-w / 2, -h * .62), (w / 2, -h * .62), (w * .55, -h * .3), (w / 2, 13)), mat, 5, eng=[[(-w * .18, 11), (-w * .18, -h * .55)], [(w * .18, 11), (w * .18, -h * .55)]])


@wrap('WARRIOR_ARMS', cap=ar_cap, crest=arms_crest, rail=STEEL)
def arms(s):
    s.halo('#000000', 26, .75)
    s.grow(spike(STEEL, 40, 18, 2, IRON), 104, seed=2, n=10, spin=2, jitter=0, size=(.95, 1.05))
    s.grow(spike(IRON, 24, 14, 2), 104, seed=3, n=10, spin=2, jitter=.5)
    s.rail(STEEL, -6, 18, 1.5, 4, bevel=8, engrave=[])
    s.rail(IRON, -6, 3, 0, 4, bevel=3)
    s.grow(band_fn(LEATHER), 104, layer='front', seed=5, n=6, spin=4, corner=0, side=.9)
    s.grow(stud(IRON, 5.5), 52, layer='front', seed=1, n=10, jitter=0, size=(1, 1), side=0)
    s.fog('#3a3020 #8c7c60 #fff0c8', reach=30, dens=.6, turb=1.4, cell=60, seed=6, layer='mist', alpha=.3)


def waraxe(p):
    axe(p.to(T(0, 52, 0, .74)), Mat('#0c0203 #45090c #8e171a #ff9478', 'hammer', .7, .8), LEATHER, IRON, 140)


def fu_cap(p, side):
    q = p.to(T(-46, 0))
    crossed(q.to(T(0, 4)), waraxe, 40, .95)
    head(q.to(T(0, 40, 0, 1.08)), DARKBONE, EMBER, IRON, BLOOD)


def fury_crest(s):
    for f in (1, -1):
        axe(Pen(s.back, T(f * 150, -40, f * 24, .74, sx=f)), Mat('#0c0203 #45090c #8e171a #ff9478', 'hammer', .7, .8), LEATHER, IRON, 150)
    head(Pen(s.front, T(0, 249, 0, .86)), DARKBONE, EMBER, IRON, BLOOD)


@wrap('WARRIOR_FURY', cap=fu_cap, crest=fury_crest, rail=IRON)
def fury(s):
    s.halo('#d01804', 34, .55)
    s.fog('#030101 #120605 #32100b #6a2418', reach=36, dens=.95, turb=1.2, cell=52)
    s.grow(spike(IRON, 46, 20, 12), 46, seed=4, n=6, spin=14)
    s.rail(IRON, -6, 17, 7, 13, bevel=9)
    s.strand(EMBER, 3.4, 6, 6, 9, vary=.7, bevel=1.5, shadow=.3, outline=.4)
    s.strand(IRON, 7, 5, 4, 3, 1, layer='front')
    s.drips(BLOOD, 74, (12, 34), 7)
    s.fog('#5a0a02 #e03808 #ffb050', reach=42, dens=.85, turb=1.4, cell=60, seed=6, layer='mist', alpha=.6)


def pr_cap(p, side):
    q = p.to(T(-48, 0))
    q(poly((-48, 58), (-52, -40), (-52, -66), (-34, -66), (-34, -52), (-14, -52), (-14, -70), (14, -70), (14, -52), (34, -52), (34, -66), (48, -66), (48, 58)), STONE, 7)
    shield(q.to(T(-2, 58, 0, 1.3)), Mat('#0a0d12 #27333f #536473 #b0c0cc', 'brushed', .8, .7), BRONZE, GOLD, 60, 82)


def prot_crest(s):
    for f in (1, -1):
        ring_at(s, f * 90, 196, 1, layer='back')(poly((-52, 0), (-52, -42), (-36, -42), (-36, -30), (-18, -30), (-18, -44), (18, -44), (18, -30), (36, -30), (36, -42), (52, -42), (52, 0)), STONE, 6)
    shield(Pen(s.front, T(0, 251)), Mat('#0a0d12 #27333f #536473 #b0c0cc', 'brushed', .8, .7), BRONZE, GOLD, 58, 72)


def merlon(mat, w=34, h=30):
    return lambda p, g: p(poly((-w / 2, 6), (-w / 2, -h), (w / 2, -h), (w / 2, 6)), mat, 5, eng=[[(-w / 2, -h * .4), (w / 2, -h * .4)]])


@wrap('WARRIOR_PROTECTION', cap=pr_cap, crest=prot_crest, rail=STONE)
def prot(s):
    s.halo('#000000', 26, .75)
    s.grow(merlon(STONE), 51.7, seed=2, n=12, spin=0, jitter=0, size=(.94, 1.04), bottom=.55, side=.8, corner=0, ring=lambda a: 1 if abs(a) < 62 else .0)
    s.rail(STONE, -6, 19, 1, 4, bevel=8)
    s.rail(BRONZE, -2, 9, 0, 4, bevel=5, layer='back')
    s.grow(stud(IRON, 5), 34.5, layer='front', seed=1, n=3.5, jitter=0, size=(1, 1))
    s.grow(band_fn(IRON, 16, 34), 206.8, layer='front', seed=5, n=6, spin=0, corner=0, jitter=0)
    s.fog('#3a2408 #a87438 #ffe0a0', reach=30, dens=.6, turb=1.4, cell=60, seed=6, layer='mist', alpha=.32)


def wa_cap(p, side):
    q = p.to(T(-44, 0))
    around(q, spike(IRON, 40, 17, 3), range(-165, 0, 33), 28)
    boss(q, FURTAN, IRON, 40, BRONZE)


@wrap('WARRIOR_DEFAULT', cap=wa_cap, crest=lambda s: boss(Pen(s.front, T(0, 214)), FURTAN, IRON, 34, BRONZE), rail=IRON)
def warrior_d(s):
    s.halo('#000000', 26, .75)
    s.grow(spike(IRON, 26, 15, 3), 69, seed=2, n=10, spin=4)
    s.rail(IRON, -6, 17, 3, 6, bevel=8)
    s.strand(LEATHER, 9, 5, 5, 6)
    s.grow(stud(BRONZE, 5.5), 86, layer='front', seed=1, n=12, jitter=0, size=(1, 1))
    s.fog('#3a2814 #a07c4c #ffe0b0', reach=30, dens=.6, turb=1.4, cell=60, seed=6, layer='mist', alpha=.3)


# --- Paladin -----------------------------------------------------------------
def ray(l=46, w=15):
    return lambda p, g: p(blade(l * g.uniform(.7, 1.1), w, .97), GOLD, 5)


def ho_cap(p, side):
    q = p.to(T(-46, 0))
    q.glow(circle(0, 0, 44), '#ffcf60', 40, .75)
    for i, a in enumerate(range(0, 360, 20)):
        q.to(T(0, 0, a))(blade(94 if i % 2 else 70, 17, .75), GOLD if i % 2 else BRONZE, 5)
    boss(q, PALESTONE, GOLD, 42)
    paladin.chalice(q.to(T(0, 25, 0, .92)), GOLD)
    q(circle(0, -28, 5), HOLY, 4, shadow=0)


def pholy_crest(s):
    for a in range(-60, 61, 15):
        ring_at(s, a, 200, 1, layer='back')(blade(56 if a % 30 == 0 else 38, 17, .97), GOLD, 6)
    paladin.chalice(Pen(s.front, T(0, 250, 0, 1.05)), GOLD)


@wrap('PALADIN_HOLY', cap=ho_cap, crest=pholy_crest, rail=GOLD)
def pholy(s):
    s.halo('#ffc850', 40, .75)
    s.fog('#6a4a14 #c89a40 #ffe9b0 #fffbe8', reach=30, dens=.7, turb=1.2, cell=56, alpha=.55)
    s.grow(ray(44, 15), 34.5, seed=2, n=8, spin=2, jitter=0, bottom=.6, ring=lambda a: .55 if abs(a) > 68 else 0)
    s.rail(GOLD, -6, 17, 2, 6, bevel=8)
    s.rail(PALESTONE, 0, 11, 0, 6, bevel=5)
    s.strand(GOLD, 6, 5, 5, 6)
    s.strand(GOLD, 6, 5, 5, 6, math.pi)
    s.grow(stud(HOLY, 5), 86.2, layer='front', seed=1, n=5, jitter=0, size=(1, 1))
    s.fog('#6a4408 #f0b038 #fff4c0', reach=44, dens=.85, turb=1.3, cell=64, seed=6, layer='mist', alpha=.6)


def pp_cap(p, side):
    q = p.to(T(-48, 0))
    for f in (1, -1):
        wing(q.to(T(f * 8, 10, f * 4, .62, sx=f)), [STEEL, SILVER, STEEL], 150, 7, 8, 100, 28)
    shield(q.to(T(0, 62, 0, 1.42)), ROYAL, GOLD, HOLY, 58, 84, True)


def pp_crest(s):
    for f in (1, -1):
        wing(Pen(s.back, T(f * 150, 70, f * 8, .8, sx=f)), [STEEL, SILVER, STEEL], 150, 7, 4, 80, 30)
    shield(Pen(s.front, T(0, 252, 0, 1.05)), ROYAL, GOLD, HOLY, 58, 76, True)


@wrap('PALADIN_PROTECTION', cap=pp_cap, crest=pp_crest, rail=STEEL)
def pprot(s):
    s.halo('#3c78ff', 30, .45)
    s.grow(lambda p, g: p(poly((-26, 6), (-22, -18), (0, -40), (22, -18), (26, 6)), ROYAL, 6, eng=[[(0, 4), (0, -30)]])(poly((-9, 6), (0, -22), (9, 6)), GOLD, 3), 103.4, seed=2, n=12, spin=0, jitter=0, size=(1, 1), bottom=.6, side=.8, ring=lambda a: 1 if abs(a) < 80 else .5)
    s.rail(STEEL, -6, 18, 0, 4, bevel=8)
    s.rail(GOLD, 14, 19, 0, 4, bevel=3)
    s.rail(ROYAL, 0, 10, 0, 4, bevel=4)
    s.grow(lambda p, g: p(gem(15, 20), GOLD, 4)(gem(8, 12), HOLY, 3, shadow=0), 103.4, layer='front', seed=7, n=4, jitter=0, spin=0, size=(1, 1))
    s.fog('#0c2a6a #4a8aff #e0f0ff', reach=36, dens=.75, turb=1.3, cell=60, seed=6, layer='mist', alpha=.45)


def warhammer(p):
    q = p.to(T(0, 60))
    q(poly((-6, 0), (-6, -112), (6, -112), (6, 0)), LEATHER, 4, eng=[[(-6, -y), (6, -y - 6)] for y in range(8, 70, 10)])
    q(poly((-42, -92), (-36, -108), (-42, -128), (-14, -122), (0, -134), (14, -122), (42, -128), (36, -108), (42, -92), (14, -98), (0, -88), (-14, -98)), GOLD, 9, eng=[[(-28, -96), (-28, -124)], [(28, -96), (28, -124)]])
    q(gem(16, 24).tf(T(0, -110)), HOLY, 5, shadow=0)


def rt_cap(p, side):
    q = p.to(T(-46, 0))
    g = np.random.default_rng(4)
    for x in (-34, -10, 14):
        ragged(CRIMSON, 78, 30)(q.to(T(x, 8, 180)), g)
    crossed(q, warhammer, 34, .98)
    boss(q.to(T(0, 14)), CRIMSON, GOLD, 26, HOLY)


def rt_crest(s):
    g = np.random.default_rng(4)
    for a in (120, 138, 156, -120, -138, -156):
        ragged(CRIMSON, 62, 34)(ring_at(s, a, 196, 1, layer='back'), g)
    warhammer(Pen(s.front, T(0, 226, 0, .5)))
    for a in (-52, 52):
        ring_at(s, a, 198, layer='back')(blade(60, 20, .97), GOLD, 7)


@wrap('PALADIN_RETRIBUTION', cap=rt_cap, crest=rt_crest, rail=GOLD)
def ret(s):
    s.halo('#ff9a18', 34, .55)
    s.grow(ragged(CRIMSON, 50, 30), 64, seed=6, top=0, side=0, corner=0, ring=lambda a: 0)
    s.grow(fire((FLAMEMAT, HOLY), 44, 22), 34, seed=3, n=6, bottom=0, side=.8, ring=lambda a: .9 if abs(a) < 104 else 0)
    s.rail(BRONZE, -6, 17, 2, 6, bevel=8)
    s.strand(CRIMSON, 13, 4, 4, 5)
    s.strand(GOLD, 5, 4, 7, 5, math.pi)
    s.grow(lambda p, g: p(gem(16, 22), GOLD, 4), 103.4, layer='front', seed=7, n=5, jitter=0, spin=0, size=(1, 1))
    s.fog('#6a2002 #ff8418 #ffeaa0', reach=42, dens=.85, turb=1.4, cell=60, seed=6, layer='mist', alpha=.6)


def pd_cap(p, side):
    q = p.to(T(-44, 0))
    around(q, lambda p, g: p(blade(44, 18, .97), GOLD, 5), range(-160, 0, 32), 26)
    boss(q, Mat('#1c0610 #6a2444 #c4648e #ffd9ea', amt=.4, spec=.8), GOLD, 40)
    paladin.hammer(q.to(T(0, 30, 0, .84)))


@wrap('PALADIN_DEFAULT', cap=pd_cap, crest=lambda s: paladin.hammer(Pen(s.front, T(0, 254, 0, 1.0))), rail=GOLD)
def paladin_d(s):
    s.halo('#ff9ac8', 28, .45)
    s.rail(GOLD, -6, 17, 3, 6, bevel=8)
    s.rail(Mat('#1c0610 #6a2444 #c4648e #ffd9ea', amt=.4, spec=.8), 0, 10, 0, 6, bevel=5)
    s.grow(ray(22, 14), 51.7, seed=2, n=12, spin=0, jitter=0)
    s.grow(stud(GOLD, 6), 51.7, layer='front', seed=1, n=5, jitter=0, size=(1, 1))
    s.fog('#5a1c38 #e070a4 #ffe0f0', reach=32, dens=.65, turb=1.4, cell=60, seed=6, layer='mist', alpha=.36)


# --- Hunter ------------------------------------------------------------------
WOLFGREY = Mat('#0d0e11 #3b3d42 #787a80 #c8ccd2', 'fur', 1, .15)


def bm_cap(p, side):
    q = p.to(T(-48, 0))
    around(q, tuft(FURTAN, 36, 14), range(-180, 180, 22), 34)
    around(q, spike(BONE, 44, 13, 18), (-140, -105, -70, -35), 34)
    wolf(q.to(T(0, 50, 0, 1.4)), WOLFGREY, FURTAN, HOLY)


def bm_crest(s):
    wolf(Pen(s.front, T(0, 252, 0, 1.12)), WOLFGREY, FURTAN, HOLY)
    for f in (1, -1):
        paw(Pen(s.front, T(f * 176, 238, -f * 12, 1.5)), FUR, BONE)
        for a, l in ((36, 74), (50, 60)):
            ring_at(s, f * a, 196, layer='back')(taper([(0, 6), (f * 12, -l * .5), (-f * 6, -l)], [22, 17, 1]), BONE, 7)


@wrap('HUNTER_BEASTMASTERY', cap=bm_cap, crest=bm_crest, rail=FURTAN)
def bm(s):
    s.halo('#c06a10', 28, .35)
    s.grow(tuft(FURTAN, 40, 14, 4), 16, seed=2, n=4, spin=18)
    s.grow(spike(BONE, 32, 11, 10), 86, seed=4, n=10, ring=lambda a: abs(a) > 70)
    s.rail(LEATHER, -6, 15, 3, 7, bevel=9)
    s.braid(LEATHER, WOOD, 9, 4, 5, 8)
    s.grow(band_fn(LEATHER, 18, 30), 172, layer='front', seed=5, n=4, spin=3, corner=0, jitter=.1)
    s.grow(thorn(BONE, 26, 10), 86, layer='front', seed=9, n=9)
    s.fog('#4a2404 #d08018 #ffd880', reach=36, dens=.7, turb=1.4, cell=60, seed=6, layer='mist', alpha=.42)


def shaft(p, l=112):
    p(poly((-3, 0), (-3, -l), (3, -l), (3, 0)), WOOD, 2.5)
    p(poly((-12, -l + 8), (0, -l - 26), (12, -l + 8), (0, -l)), SILVER, 5, eng=[[(0, -l - 16), (0, -l + 2)]])
    for i in range(3):
        p(poly((-3, -6 - i * 11), (-14, 3 - i * 11), (-14, -9 - i * 11), (-3, -19 - i * 11)).sym(), FEATHER if i % 2 else ROYAL, 2.5)


def mm_cap(p, side):
    q = p.to(T(-34, 0))
    for a, y in ((-68, 8), (-90, 0), (-112, -8)):
        shaft(q.to(T(34, y, a, .95)), 98)
    q(taper([(22, -108), (-22, -74), (-34, -28), (-16, 0), (-34, 28), (-22, 74), (22, 108)], [4, 13, 17, 15, 17, 13, 4]), Mat('#0c0502 #3c1f0c #7c4a20 #d09a5c', 'grain', 1, .4), 7)
    q(taper([(22, -108), (30, -118)], [6, 3]) + taper([(22, 108), (30, 118)], [6, 3]), SILVER, 3)
    for y in (-52, 52):
        q(poly((-42, y - 8), (-14, y - 8), (-14, y + 8), (-42, y + 8)), SILVER, 4)
    q(poly((-28, -16), (-6, -16), (-6, 16), (-28, 16)), LEATHER, 4, eng=[[(-28, y), (-6, y + 5)] for y in range(-12, 12, 7)])


def mm_crest(s):
    q = Pen(s.back, T(-214, 0))
    q(taper([(66, -226), (4, -150), (-10, -56), (4, 0), (-10, 56), (4, 150), (66, 226)], [5, 15, 20, 17, 20, 15, 5]), Mat('#0c0502 #3c1f0c #7c4a20 #d09a5c', 'grain', 1, .4), 8)
    for y in (-100, 100):
        q(poly((-16, y - 12), (14, y - 12), (14, y + 12), (-16, y + 12)), SILVER, 4)
    for x, y, l in ((222, 150, 270), (238, 176, 250)):
        shaft(Pen(s.front, T(x, y)), l)
    ring_at(s, 0, 196)(gem(34, 48).tf(T(0, -16)), SILVER, 6)
    ring_at(s, 180, 196)(gem(34, 48).tf(T(0, -16)), SILVER, 6)


@wrap('HUNTER_MARKSMANSHIP', cap=mm_cap, crest=mm_crest, rail=WOOD)
def mm(s):
    s.halo('#000000', 24, .7)
    s.grow(plume((FEATHER, Mat('#141a20 #3c4852 #788894 #d8e4ec', 'cloth', .6, .3)), 46, 17), 34.5, seed=3, n=6, spin=16, bottom=.7, ring=lambda a: .8 if 24 < abs(a) < 80 or abs(a) > 130 else 0)
    s.rail(WOOD, -6, 16, 2, 5, bevel=8)
    s.rail(SILVER, 13, 17, 2, 5, bevel=2.5)
    s.grow(band_fn(LEATHER, 26, 30), 129.25, layer='front', seed=5, n=5, spin=2, corner=0, jitter=0)
    s.grow(lambda p, g: p(gem(16, 26), SILVER, 4), 129.25, layer='front', seed=6, n=5, jitter=.02, spin=0, size=(1, 1), corner=1.3)
    s.fog('#1c3448 #7ab0d8 #f0faff', reach=32, dens=.65, turb=1.4, cell=60, seed=6, layer='mist', alpha=.35)


def sv_cap(p, side):
    q = p.to(T(-46, 0))
    around(q, leaves((DEADLEAF, LEAF, VINE), 48, 26, 2), (-160, -128, -96, -64, -30, 0, 180), 30)
    q(circle(0, 0, 50), RUST, 8)(circle(0, 0, 40), SOOT, 6)
    for i in range(14):
        q.to(at(i * 360 / 14, 45))(blade(26, 13, .95).tf(T(0, 0, 180)), RUST, 4)
    q(circle(0, 0, 17), RUST, 8)(circle(0, 0, 8), EMBER, 7, shadow=0)


def sv_crest(s):
    q = Pen(s.front, T(0, 216, 0, .72))
    q(circle(0, 0, 50), RUST, 8)(circle(0, 0, 40), SOOT, 6)
    for i in range(14):
        q.to(at(i * 360 / 14, 45))(blade(26, 13, .95).tf(T(0, 0, 180)), RUST, 4)
    q(circle(0, 0, 17), RUST, 8)(circle(0, 0, 8), EMBER, 7, shadow=0)


@wrap('HUNTER_SURVIVAL', cap=sv_cap, crest=sv_crest, rail=WOOD)
def sv(s):
    s.halo('#b04808', 26, .3)
    s.grow(lambda p, g: p(poly((-9, 8), (-8, -44), (1, -66), (8, -42), (9, 8)), WOOD, 5), 58, seed=4, n=4, spin=20, bottom=.7, ring=lambda a: 1 if int(abs(a) / 24) % 2 == 0 else .5)
    s.grow(leaves((DEADLEAF, VINE), 34, 19, 2), 60, seed=5, n=6, bottom=.8)
    s.rail(WOOD, -6, 14, 4, 8, bevel=9)
    s.braid(Mat('#120b05 #453219 #856840 #d0b483', 'fur', 1, .1), Mat('#0e0804 #35260f #6a5130 #b0926a', 'fur', 1, .1), 11, 5, 6, 12)
    s.grow(thorn(RUST, 24, 11), 86, layer='front', seed=9, n=9)
    s.fog('#4a1c04 #d86818 #ffc070', reach=34, dens=.7, turb=1.4, cell=60, seed=6, layer='mist', alpha=.42)


def hu_cap(p, side):
    q = p.to(T(-44, 0))
    for a in (-62, -90, -118):
        shaft(q.to(T(28, 0, a, .92)), 84)
    around(q, leaves((LEAF, LEAF2), 38, 21, 2), (-150, -30, 0, 180), 26)
    boss(q, WOOD, LEATHER, 36, VINE)


@wrap('HUNTER_DEFAULT', cap=hu_cap, crest=lambda s: boss(Pen(s.front, T(0, 214)), WOOD, LEATHER, 32, VINE), rail=WOOD)
def hunter_d(s):
    s.halo('#000000', 24, .6)
    s.grow(leaves((LEAF, LEAF2), 30, 17, 2), 74, seed=2, n=8)
    s.rail(WOOD, -6, 16, 3, 7, bevel=9)
    s.strand(LEATHER, 9, 4, 5, 7)
    s.strand(VINE, 6, 5, 7, 5, 1)
    s.fog('#1c3a0c #7cb040 #e8ffc0', reach=30, dens=.65, turb=1.4, cell=60, seed=6, layer='mist', alpha=.35)


# --- Priest ------------------------------------------------------------------
def dc_cap(p, side):
    q = p.to(T(-48, 0))
    q.glow(circle(0, 0, 46), '#7ac8ff', 34, .55)
    around(q, shard((ICE, Mat('#1a3448 #5a90b4 #a8d4ec #ffffff', 'crystal', .7, 1)), 58, 24, 2), range(-170, 0, 28), 26)
    boss(q, PALESTONE, GOLD, 46)
    priest.book(q.to(T(0, 27, 0, .82)))


def dc_crest(s):
    for a in (0, 60, -60, 120, -120):
        ring_at(s, a, 206)(gem(36, 44), GOLD, 5)(gem(22, 28), ICE, 6)
    priest.book(Pen(s.front, T(0, 248, 0, .95)))


@wrap('PRIEST_DISCIPLINE', cap=dc_cap, crest=dc_crest, rail=PALESTONE)
def disc(s):
    s.halo('#7ac8ff', 32, .5)
    s.grow(shard((ICE, DEEPICE), 40, 22, 1), 51.7, seed=3, n=10, spin=8, jitter=.1, bottom=.65, ring=lambda a: 1.05 - abs((abs(a) % 60) - 30) / 60)
    s.rail(PALESTONE, -6, 18, 1, 5, bevel=8)
    s.rail(GOLD, 13, 18, 1, 5, bevel=2.5)
    s.rail(ICE, 1, 8, 0, 5, bevel=3)
    s.grow(lambda p, g: p(gem(20, 24), GOLD, 4)(gem(11, 14), ICE, 4, shadow=0), 103.4, layer='front', seed=7, n=5, jitter=0, spin=0, size=(1, 1))
    s.fog('#1c4a70 #70bcf0 #ffffff', reach=38, dens=.78, turb=1.3, cell=64, seed=6, layer='mist', alpha=.5)


def hp_cap(p, side):
    q = p.to(T(-44, 0))
    q.glow(circle(0, -8, 48), '#ffd870', 40, .75)
    for f in (1, -1):
        wing(q.to(T(f * 4, 34, f * 6, .72, sx=f)), [FEATHER, Mat('#4a4030 #b0a488 #ece2cc #ffffff', 'cloth', .5, .3), FEATHER], 150, 8, 4, 104, 30)
    boss(q.to(T(0, 6)), GOLD, GOLD, 24, HOLY)
    q(Shape(circle(0, -70, 34, 11).polys, circle(0, -70, 25, 5.5).polys), HOLY, 4)


def hp_crest(s):
    ring_at(s, 0, 214)(Shape(circle(0, -14, 62, 16).polys, circle(0, -14, 50, 8).polys), HOLY, 4)
    for f in (1, -1):
        wing(Pen(s.back, T(f * 128, 120, f * 12, 1.24, sx=f)), [FEATHER, Mat('#4a4030 #b0a488 #ece2cc #ffffff', 'cloth', .5, .3), FEATHER], 168, 9, 2, 74, 32)
    boss(Pen(s.front, T(0, 218)), GOLD, GOLD, 28, HOLY)


@wrap('PRIEST_HOLY', cap=hp_cap, crest=hp_crest, rail=GOLD)
def pr_holy(s):
    s.halo('#ffe090', 42, .75)
    fe2 = Mat('#4a4030 #b0a488 #ece2cc #ffffff', 'cloth', .5, .3)
    s.grow(plume((FEATHER, fe2), 58, 21), 23, seed=3, n=4, spin=14, bottom=.7, ring=lambda a: 0)
    s.grow(plume((fe2, FEATHER), 36, 16), 26, seed=5, n=6, spin=14, bottom=.8, ring=lambda a: .8 if abs(a) > 20 else 0)
    s.rail(GOLD, -6, 15, 2, 6, bevel=8)
    s.rail(HOLY, 2, 6, 0, 6, bevel=3, shadow=.5)
    s.strand(GOLD, 6, 6, 6, 6)
    s.fog('#7a5a14 #ffd060 #ffffff', reach=46, dens=.88, turb=1.3, cell=66, seed=6, layer='mist', alpha=.6)


def void_eye(q, k=1.0):
    q = q.to(T(s=k))
    q.glow(circle(0, 0, 36), '#ff40d0', 26, .6)
    q(blob((-54, 0), (-28, -32), (0, -40), (28, -32), (54, 0), (28, 32), (0, 40), (-28, 32)), VOIDSKIN, 13)
    q(blob((-40, 0), (-20, -20), (0, -25), (20, -20), (40, 0), (20, 20), (0, 25), (-20, 20)), SHADOWLIGHT, 12)
    q(blob((0, -23), (-7, 0), (0, 23), (7, 0)), DARK, 3, shadow=0)
    q(circle(-9, -10, 4), Mat('#ffffff #ffffff #ffffff #ffffff', spec=0), 3, shadow=0, outline=0)


def sp_cap(p, side):
    q = p.to(T(-50, 0))
    around(q, tentacle(VOIDSKIN, SHADOWLIGHT, 74, 21), (-170, -140, -110, -80, -50, -18), 26, 3)
    void_eye(q, .98)


def sp_crest(s):
    void_eye(Pen(s.front, T(0, 216)), .92)
    for a in (-62, 62, -20, 28, 104, -104):
        ring_at(s, a, 199)(circle(0, 0, 8), VOIDSKIN, 6)(circle(0, 0, 4.5), SHADOWLIGHT, 4, shadow=0)


@wrap('PRIEST_SHADOW', cap=sp_cap, crest=sp_crest, rail=VOIDSKIN)
def shadow(s):
    s.halo('#8a10a0', 36, .5)
    s.fog('#030106 #100720 #2a1248 #5a2c88', reach=46, dens=1.1, turb=1.1, up=.35, cell=58)
    s.grow(tentacle(VOIDSKIN, SHADOWLIGHT, 62, 18), 52, seed=4, n=4, spin=16, bottom=.7)
    s.rail(VOIDSKIN, -6, 15, 5, 9, bevel=10)
    s.strand(VOIDSKIN, 10, 6, 7, 5)
    s.grow(lambda p, g: p(circle(0, 0, 7), VOIDSKIN, 5)(circle(0, 0, 4), SHADOWLIGHT, 4, shadow=0), 62, layer='front', seed=9, n=7, size=(.7, 1.2))
    s.fog('#3a0650 #c028c8 #ffa0f0', reach=44, dens=.85, turb=1.4, cell=60, seed=6, layer='mist', alpha=.55)


def pt_cap(p, side):
    q = p.to(T(-46, 0))
    q.glow(circle(0, -34, 34), '#ffe8b0', 30, .6)
    boss(q.to(T(0, 14)), PALESTONE, SILVER, 38)
    for x, y, k in ((-22, 26, 1.25), (22, 26, 1.25), (0, 30, 1.75)):
        priest.candle(q.to(T(x, y)), k)


@wrap('PRIEST_DEFAULT', cap=pt_cap, crest=lambda s: [priest.candle(Pen(s.front, T(x, 250)), k) for x, k in ((-17, 1.0), (17, 1.0), (0, 1.35))], rail=PALESTONE)
def priest_d(s):
    s.halo('#ffffff', 28, .4)
    s.rail(PALESTONE, -6, 17, 3, 6, bevel=8)
    s.rail(SILVER, 13, 18, 3, 6, bevel=2.5)
    s.strand(SILVER, 6, 4, 5, 6)
    s.strand(SILVER, 6, 4, 5, 6, math.pi)
    s.grow(stud(PEARL, 5), 86, layer='front', seed=1, n=4, jitter=0, size=(1, 1))
    s.fog('#4a4a54 #c0c0d0 #ffffff', reach=32, dens=.65, turb=1.4, cell=60, seed=6, layer='mist', alpha=.36)


# --- Shaman ------------------------------------------------------------------
def lightning_part(l=62, w=8):
    def f(p, g):
        p.glow(taper([(0, 0), (0, -l * .8)], [6, 3]), '#58b0ff', 14, .55)
        bolt(STORM, l, w)(p, g)
        bolt(STORM, l * .55, w * .6)(p.to(T(4, -l * .3, 34)), g)
    return f


def el_cap(p, side):
    q = p.to(T(-46, 0))
    around(q, lightning_part(72, 9), (-164, -130, -96, -62, -26), 34, 5)
    around(q, rock(BASALT, STORM, 24), range(-180, 180, 45), 38, 2)
    orb(q, STORM, BASALT, 27)


def el_crest(s):
    for a in (-46, 46, -134, 134):
        around(ring_at(s, a, 224), rock(BASALT, STORM, 30), (0,), 0, int(abs(a)) + (a > 0))
    orb(Pen(s.front, T(0, 214)), STORM, BASALT, 22)


@wrap('SHAMAN_ELEMENTAL', cap=el_cap, crest=el_crest, rail=BASALT)
def elem(s):
    s.halo('#3c9cff', 34, .5)
    s.fog('#04060a #101823 #26364a #587490', reach=44, dens=1.05, turb=1.1, up=.35, cell=58)
    s.grow(lightning_part(58, 7), 66, seed=4, n=6, spin=24, bottom=.7)
    s.grow(rock(BASALT, STORM, 19), 40, seed=2, n=10, size=(.6, 1.15))
    s.rail(BASALT, -6, 15, 6, 11, bevel=9)
    s.strand(STORM, 3.2, 5, 6, 11, vary=.7, bevel=1.5, shadow=.3, outline=.3)
    s.fog('#0c3a78 #48a8ff #f0faff', reach=46, dens=.85, turb=1.5, cell=60, seed=6, layer='mist', alpha=.6)


def en_cap(p, side):
    q = p.to(T(-46, 0))
    around(q, plume((Mat('#2a0604 #7a1c10 #c04a24 #ffc090', 'cloth', .6, .3), KELP, FEATHER), 72, 22), (-60, -36, -12, 12, 36, 60), 40, 4)
    q(taper([(-34, 30), (-74, 22), (-84, -16), (-66, -44)], [20, 17, 12, 1]).sym(), BONE, 7)
    shaman.totem(q.to(T(0, 74, 0, .98)), False)


def en_crest(s):
    for f in (1, -1):
        shaman.totem(Pen(s.front, T(f * 212, 84, 0, .98)), False)
        ring_at(s, f * 128, 200, layer='back')(taper([(0, 4), (f * 14, -30), (-f * 6, -62)], [22, 16, 1]), BONE, 7)
    around(ring_at(s, 0, 196), plume((Mat('#2a0604 #7a1c10 #c04a24 #ffc090', 'cloth', .6, .3), KELP, FEATHER), 54, 19), (-52, -26, 0, 26, 52), 4, 4)
    boss(Pen(s.front, T(0, 214)), WOOD, BRONZE, 28, TIDE)


@wrap('SHAMAN_ENHANCEMENT', cap=en_cap, crest=en_crest, rail=WOOD)
def enh(s):
    s.halo('#18b8a0', 28, .35)
    s.grow(spike(BONE, 36, 14, 14, BRONZE), 103.4, seed=2, n=8, spin=6, bottom=.7, ring=lambda a: 1 if abs(a) > 140 or 24 < abs(a) < 60 else 0)
    s.grow(plume((Mat('#2a0604 #7a1c10 #c04a24 #ffc090', 'cloth', .6, .3), KELP), 42, 15), 51.7, seed=7, n=6, spin=18, bottom=1, ring=lambda a: .8 if 18 < abs(a) < 64 else 0)
    s.rail(WOOD, -6, 16, 2, 6, bevel=9)
    s.rail(BRONZE, 12, 17, 2, 6, bevel=3)
    s.grow(band_fn(BRONZE, 26, 30), 129.25, layer='front', seed=5, n=5, spin=0, corner=0, jitter=0)
    s.grow(rune(TIDE, None, 10), 43, layer='front', seed=8, n=10, spin=0, jitter=.1, size=(.9, 1))
    s.fog('#04504a #20c8b0 #c0fff0', reach=36, dens=.75, turb=1.4, cell=60, seed=6, layer='mist', alpha=.48)


def wave_part(l=46):
    def f(p, g):
        k = l * g.uniform(.75, 1.15)
        p(Shape([np.vstack([spline([(-k * .75, 8), (-k * .5, -k * .45), (-k * .02, -k * .92), (k * .5, -k * .8), (k * .62, -k * .4)]),
                            spline([(k * .62, -k * .4), (k * .36, -k * .52), (k * .16, -k * .3), (k * .3, 8)])])]), Mat('#021418 #08505c #1c9aa0 #b0fff0', 'cloth', .6, .9), 8,
          eng=[spline([(-k * .4, 2), (-k * .2, -k * .4), (k * .2, -k * .68)]), spline([(-k * .1, 2), (0, -k * .3), (k * .22, -k * .5)])])
        for i in range(3):
            p(circle(k * (.3 + .22 * i), -k * (1.02 - .1 * i), 2.4 + g.uniform(0, 2.4)), PEARL, 2, shadow=0)
    return f


def rs_cap(p, side):
    q = p.to(T(-48, 0))
    q.glow(circle(0, 0, 44), '#30e0d0', 34, .55)
    for a in (-150, -112, -74, -36):
        wave_part(56)(q.to(at(a, 30)), np.random.default_rng(abs(a)))
    around(q, tentacle(KELP, None, 60, 13), (150, 175, -170, 20), 28, 2)
    boss(q, KELP, CORAL, 42)
    shaman.shell(q.to(T(0, 33, 0, 1.12)))


def rs_crest(s):
    shaman.shell(Pen(s.front, T(0, 250, 0, .98)))
    for a in (-70, 48, 110):
        ring_at(s, a, 204)(circle(0, 0, 9), CORAL, 5)(circle(0, 0, 6), PEARL, 6)


@wrap('SHAMAN_RESTORATION', cap=rs_cap, crest=rs_crest, rail=KELP)
def rsham(s):
    s.halo('#20d8c8', 36, .55)
    s.grow(wave_part(50), 64, seed=4, n=4, spin=6, bottom=.6, ring=lambda a: 1.1 if abs(a) < 130 else .7)
    s.grow(tentacle(KELP, None, 44, 11), 52, seed=6, n=6, top=.8, ring=lambda a: abs(a) > 60)
    s.rail(CORAL, -6, 15, 5, 9, bevel=9)
    s.braid(Mat('#021418 #08505c #1c9aa0 #b0fff0', 'cloth', .6, .9), KELP, 11, 6, 7, 5)
    s.grow(stud(PEARL, 6), 86, layer='front', seed=8, n=8, size=(.6, 1.1))
    s.fog('#045058 #28d0c8 #e0fff8', reach=42, dens=.82, turb=1.3, cell=64, seed=6, layer='mist', alpha=.58)


def sh_cap(p, side):
    q = p.to(T(-44, 0))
    around(q, spike(BONE, 40, 15, 12), (-150, -115, -65, -30), 30)
    around(q, plume((ROYAL, FEATHER), 50, 18), (-132, -90, -48), 30)
    boss(q, WOOD, STONE, 38, STORM)


@wrap('SHAMAN_DEFAULT', cap=sh_cap, crest=lambda s: boss(Pen(s.front, T(0, 214)), WOOD, STONE, 32, STORM), rail=WOOD)
def shaman_d(s):
    s.halo('#1c60d8', 26, .35)
    s.grow(rock(STONE, None, 14), 46, seed=2, n=12)
    s.rail(WOOD, -6, 16, 4, 8, bevel=9)
    s.strand(LEATHER, 8, 4, 5, 8)
    s.grow(rune(STORM, None, 10), 86, layer='front', seed=8, n=9, spin=0, jitter=.05, size=(.9, 1))
    s.fog('#0c2c70 #3c8cf0 #d0e8ff', reach=32, dens=.68, turb=1.4, cell=60, seed=6, layer='mist', alpha=.4)


# --- Mage --------------------------------------------------------------------
def orbits(q, k=1.0):
    for a in (24, -30, 84):
        q(Shape(circle(0, 0, 74 * k, 25 * k).polys, circle(0, 0, 69 * k, 20 * k).polys).tf(T(0, 0, a)), GOLD, 2.5)


def am_cap(p, side):
    q = p.to(T(-50, 0))
    around(q, shard((CRYSTAL, Mat('#0c041c #2c1466 #6838b8 #dcc0ff', 'crystal', .8, 1)), 66, 24, 2), range(-172, 0, 29), 22)
    orbits(q)
    orb(q, ARCANE, GOLD, 28)
    for x, y in ((-62, -40), (-30, 72), (48, -62)):
        q.glow(circle(x, y, 7), '#e08cff', 10, .8)(circle(x, y, 7), ARCANE, 6)


def am_crest(s):
    orb(Pen(s.front, T(0, 216)), ARCANE, GOLD, 21)
    s.back.add(Shape(circle(0, 0, 250, 206).polys, circle(0, 0, 246, 202).polys).tf(T(0, 0, 38)), GOLD, bevel=2)
    s.back.add(Shape(circle(0, 0, 250, 206).polys, circle(0, 0, 246, 202).polys).tf(T(0, 0, -38)), GOLD, bevel=2)
    for a, r in ((52, 246), (-52, 246), (128, 246), (-128, 246)):
        ring_at(s, a, r).glow(circle(0, 0, 11), '#e08cff', 14, .8)(circle(0, 0, 11), CRYSTAL, 9)


@wrap('MAGE_ARCANE', cap=am_cap, crest=am_crest, rail=CRYSTAL)
def arcane(s):
    s.halo('#a040ff', 36, .55)
    s.fog('#07030f #1c0c3a #44208a #9a60e0', reach=38, dens=.95, turb=1.2, cell=58)
    s.grow(shard((CRYSTAL, Mat('#0c041c #2c1466 #6838b8 #dcc0ff', 'crystal', .8, 1)), 48, 18, 2), 47, seed=4, n=6, bottom=.65, ring=lambda a: .55 + .45 * abs(math.cos(math.radians(a * 2))))
    s.rail(Mat('#06030c #190d30 #3a2068 #8c68d0', 'crystal', .8, .8), -6, 17, 2, 6, bevel=8)
    s.rail(GOLD, 14, 18, 2, 6, bevel=2.5)
    s.grow(rune(ARCANE, None, 11), 34.5, layer='front', seed=8, n=10, spin=0, jitter=0, size=(1, 1.05))
    s.fog('#4a0c90 #b050ff #ffd8ff', reach=46, dens=.86, turb=1.4, cell=62, seed=6, layer='mist', alpha=.6)


def fi_cap(p, side):
    q = p.to(T(-46, 0))
    q.glow(circle(0, 0, 46), '#ff6a10', 38, .7)
    for r, l, n, m in ((26, 86, 24, (FLAMEMAT, MOLTEN)), (20, 60, 30, (MOLTEN,))):
        around(q, fire(m, l, 28), range(-180, 180, n), r, int(l))
    mage.phoenix(q.to(T(0, 34, 0, 1.45)))


def fi_crest(s):
    mage.phoenix(Pen(s.front, T(0, 244, 0, 1.15)))


@wrap('MAGE_FIRE', cap=fi_cap, crest=fi_crest, rail=BASALT)
def firem(s):
    s.halo('#ff5a08', 42, .75)
    s.fog('#0a0302 #2a0a04 #5c1c08 #a84414', reach=44, dens=.95, turb=1.2, up=.5, cell=54)
    s.grow(fire((FLAMEMAT, MOLTEN), 64, 27), 21, seed=3, n=4, spin=16, bottom=.55, ring=lambda a: 1.1 - abs(a) / 330)
    s.rail(BASALT, -6, 15, 5, 10, bevel=9)
    s.strand(MOLTEN, 4, 5, 6, 9, vary=.7, bevel=2, shadow=.3, outline=.3)
    s.strand(MOLTEN, 3, 6, 5, 7, 2, vary=.7, bevel=1.5, shadow=.3, outline=.3)
    s.fog('#7a1402 #ff6810 #fff0a0', reach=52, dens=.95, turb=1.5, up=.6, cell=54, seed=6, layer='mist', alpha=.75)


def fr_cap(p, side):
    q = p.to(T(-46, 0))
    q.glow(circle(0, 0, 46), '#80d0ff', 36, .55)
    around(q, shard((DEEPICE, ICE), 84, 30, 2), range(-180, 180, 27), 18)
    q(circle(0, 0, 38), DEEPICE, 16)
    mage.flake(q.to(T(0, 34, 0, 1.12)), 28, Mat('#8cc8f0 #c8eaff #f0fbff #ffffff', spec=.6))


def fr_crest(s):
    ring_at(s, 180, 214)(circle(0, 0, 32), DEEPICE, 13)
    mage.flake(Pen(s.front, T(0, 243, 0, .98)), 28, Mat('#8cc8f0 #c8eaff #f0fbff #ffffff', spec=.6))


@wrap('MAGE_FROST', cap=fr_cap, crest=fr_crest, rail=DEEPICE)
def frost(s):
    s.halo('#70c8ff', 36, .55)
    s.fog('#24486c #5a92bc #b4dcf0 #ffffff', reach=32, dens=.75, turb=1.3, cell=56, alpha=.6)
    s.grow(shard((DEEPICE, ICE), 60, 23, 2), 34, seed=4, n=4, spin=14, bottom=0, side=.9, ring=lambda a: 1 if abs(a) < 118 else .75)
    s.drips(ICE, 21, (26, 66), 13, 9, seed=6, layer='back', point=True, top=False)
    s.rail(DEEPICE, -6, 15, 5, 10, bevel=9)
    s.grow(shard((ICE,), 24, 13, 2), 40, layer='front', seed=9, n=7, spin=30)
    s.drips(ICE, 52, (14, 30), 9, 8, seed=8, point=True, top=False)
    s.fog('#1c5488 #78c8ff #ffffff', reach=44, dens=.84, turb=1.3, cell=64, seed=6, layer='mist', alpha=.52)


def ma_cap(p, side):
    q = p.to(T(-46, 0))
    around(q, lambda p, g: p(blade(46, 17, .97), SILVER, 5), (-150, -120, -90, -60, -30), 28)
    q(star(8, 30, 44), SILVER, 5)
    orb(q, STORM, ROYAL, 24)


@wrap('MAGE_DEFAULT', cap=ma_cap, crest=lambda s: orb(Pen(s.front, T(0, 214)), STORM, SILVER, 22), rail=ROYAL)
def mage_d(s):
    s.halo('#30a8e8', 30, .45)
    s.rail(ROYAL, -6, 17, 3, 6, bevel=8)
    s.rail(SILVER, 13, 18, 3, 6, bevel=2.5)
    s.grow(lambda p, g: p(star(4, 4, 13), SILVER, 3), 86, layer='front', seed=8, n=6, jitter=0, spin=0, size=(1, 1))
    s.grow(rune(STORM, None, 9), 86, layer='front', seed=9, n=10, spin=0, jitter=.5, size=(.8, .9), corner=0)
    s.fog('#0c4470 #40b8f0 #e0f8ff', reach=34, dens=.7, turb=1.4, cell=60, seed=6, layer='mist', alpha=.42)


# --- Warlock -----------------------------------------------------------------
WITHERED = Mat('#090709 #2a2028 #54434e #9c8694', 'grain', 1.1, .15)


def briar(mat, l=60):
    def f(p, g):
        b = g.choice([-1, 1])
        q = [(0, 8), (b * 16, -l * .35), (-b * 5, -l * .65), (b * 20, -l)]
        p(taper(q, [12, 9, 6, 1]), mat, 4)
        c = spline(q)
        for i in range(6, len(c) - 6, 8):
            p(blade(12, 6, .95).tf(T(*c[i], 70 if (i // 8) % 2 else -70)), mat, 2)
    return f


def af_cap(p, side):
    q = p.to(T(-46, 0))
    q.glow(circle(0, 6, 40), '#a050ff', 34, .6)
    around(q, briar(WITHERED, 76), range(-176, 0, 25), 26, 4)
    q(circle(0, 0, 48), WITHERED, 9)(circle(0, 0, 38), SOOT, 5)
    warlock.lantern(q.to(T(0, 34, 0, 1.12)))


def af_crest(s):
    warlock.lantern(Pen(s.front, T(0, 252, 0, .92)))
    for a in (-48, 70):
        ring_at(s, a, 214)(circle(0, 0, 13), WITHERED, 8)(circle(0, 0, 8), WITHER, 7, shadow=0)


@wrap('WARLOCK_AFFLICTION', cap=af_cap, crest=af_crest, rail=WITHERED)
def affl(s):
    s.halo('#8030d8', 34, .45)
    s.fog('#040305 #150d1c #30203e #5e4478', reach=42, dens=1.05, turb=1.2, up=.3, cell=58)
    s.grow(briar(WITHERED, 58), 50, seed=4, n=5, spin=26, bottom=.75)
    s.rail(WITHERED, -6, 14, 5, 9, bevel=9)
    s.braid(WITHERED, Mat('#0a0410 #2c1444 #5a3482 #a880d8', 'grain', 1, .3), 11, 6, 8, 6)
    s.grow(thorn(WITHERED, 18, 8), 40, layer='front', seed=9, n=9, spin=40)
    s.drips(WITHER, 104, (10, 30), 6)
    s.fog('#30106a #9040e8 #e0b0ff', reach=44, dens=.84, turb=1.4, cell=60, seed=6, layer='mist', alpha=.55)


def ramhorn(p, k=1.0, mat=OLDBONE):
    pts = [(0, 0), (-34, -22), (-66, -6), (-74, 34), (-50, 54), (-34, 36)]
    c = spline(pts)
    e = [[tuple(c[i] + [-9, -9]), tuple(c[i] + [9, 9])] for i in range(6, len(c) - 14, 5)]
    p.to(T(s=k))(taper(pts, [30, 29, 24, 17, 9, 1.5]), mat, 11, eng=e, ewidth=2)


def dm_cap(p, side):
    q = p.to(T(-46, 0))
    q.glow(circle(0, 0, 40), '#50e010', 34, .5)
    around(q, spike(SOOT, 46, 17, 14), (-160, -20, 0, 180, 20, 160), 30)
    for f in (1, -1):
        ramhorn(q.to(T(f * 14, -22, 0, .8, sx=f)))
    head(q.to(T(0, 44, 0, 1.16)), DARKBONE, FEL)


def dm_crest(s):
    for f in (1, -1):
        pts = [polar(f * 12, 204), polar(f * 40, 246), polar(f * 78, 246), polar(f * 112, 226)]
        c = spline(pts)
        s.back.add(taper(pts, [40, 38, 24, 1.5]), OLDBONE, bevel=14, engrave=[[tuple(c[i] * .92), tuple(c[i] * 1.09)] for i in range(4, len(c) - 5, 4)], ewidth=2.4)
    head(Pen(s.front, T(0, 249, 0, .94)), DARKBONE, FEL)


@wrap('WARLOCK_DEMONOLOGY', cap=dm_cap, crest=dm_crest, rail=SOOT)
def demo(s):
    s.halo('#48d010', 36, .5)
    s.fog('#030503 #0c140a #1c3014 #3c6024', reach=38, dens=1, turb=1.2, up=.4, cell=54)
    s.grow(fire((Mat('#0a3002 #2c8a0a #6cf020 #e8ffb0', 'cloth', .5, .3),), 46, 21), 46, seed=6, n=5, bottom=0, ring=lambda a: 0)
    s.grow(spike(OLDBONE, 46, 17, 18, SOOT), 69, seed=4, n=6, spin=8, bottom=.7, ring=lambda a: 1 if abs(a) > 118 else .4)
    s.rail(SOOT, -6, 16, 5, 9, bevel=9)
    s.strand(FEL, 3.4, 5, 6, 8, vary=.7, bevel=1.5, shadow=.3, outline=.3)
    s.grow(stud(OLDBONE, 7), 103.4, layer='front', seed=1, n=5, jitter=.05)
    s.fog('#185a04 #60e818 #e0ffa0', reach=46, dens=.88, turb=1.4, up=.45, cell=56, seed=6, layer='mist', alpha=.6)


MAGMA = Mat('#060201 #1e0f0b #3e221a #7c4a38', 'stone', 1.2, .2)


def ds_cap(p, side):
    q = p.to(T(-46, 0))
    q.glow(circle(0, 0, 46), '#ff4008', 38, .65)
    around(q, fire((FLAMEMAT, MOLTEN), 60, 26), (-165, -130, -95, -60, -25), 34, 7)
    around(q, rock(MAGMA, MOLTEN, 25), range(-180, 180, 40), 38, 6)
    head(q.to(T(0, 44, 0, 1.16)), Mat('#080302 #2a1510 #553026 #a06a52', 'stone', .9, .3), MOLTEN)
    q(taper([(2, -44), (8, -30), (2, -18), (10, -6)], [1, 4, 4, 1], smooth=False), MOLTEN, 2, shadow=0, outline=0)


def ds_crest(s):
    g = np.random.default_rng(12)
    for a in (28, 44, 58, -150, -134, -118, -100, 74):
        rock(MAGMA, MOLTEN, 34)(ring_at(s, a, 206), g)
    head(Pen(s.front, T(0, 249, 0, .9)), Mat('#080302 #2a1510 #553026 #a06a52', 'stone', .9, .3), MOLTEN)


@wrap('WARLOCK_DESTRUCTION', cap=ds_cap, crest=ds_crest, rail=MAGMA)
def destro(s):
    s.halo('#ff3a04', 38, .65)
    s.fog('#040202 #160806 #3a130b #7a2c14', reach=44, dens=1.05, turb=1.1, up=.5, cell=56)
    s.grow(fire((FLAMEMAT, MOLTEN), 46, 22), 64, seed=3, n=8, bottom=0, side=.8, ring=lambda a: 1.1 if -20 < a < 130 else 0)
    s.grow(rock(MAGMA, MOLTEN, 21), 33, seed=2, n=9, size=(.6, 1.2), ring=lambda a: .8)
    s.rail(MAGMA, -6, 15, 7, 12, bevel=9)
    s.strand(MOLTEN, 4.4, 5, 7, 10, vary=.8, bevel=2, shadow=.3, outline=.3)
    s.drips(MOLTEN, 58, (14, 42), 8)
    s.fog('#6a0c02 #ff4a0c #ffd070', reach=48, dens=.9, turb=1.5, up=.5, cell=56, seed=6, layer='mist', alpha=.7)


def wk_cap(p, side):
    q = p.to(T(-44, 0))
    around(q, spike(IRON, 46, 17, 14), (-155, -122, -90, -58, -25), 28)
    boss(q, SOOT, IRON, 40)
    q(gem(34, 46), WITHER, 10)


@wrap('WARLOCK_DEFAULT', cap=wk_cap, crest=lambda s: Pen(s.front, T(0, 216))(gem(54, 62), IRON, 6)(gem(30, 38), WITHER, 9), rail=IRON)
def warlock_d(s):
    s.halo('#6a60e0', 30, .4)
    s.fog('#030305 #0f0e18 #242338 #4c4a78', reach=32, dens=.95, turb=1.2, cell=54)
    s.grow(spike(IRON, 28, 14, 8), 86, seed=2, n=10, spin=6)
    s.rail(IRON, -6, 16, 4, 8, bevel=9)
    s.strand(WITHER, 3, 5, 6, 7, vary=.6, bevel=1.5, shadow=.3, outline=.3)
    s.fog('#28206a #8078f0 #e0e0ff', reach=36, dens=.72, turb=1.4, cell=60, seed=6, layer='mist', alpha=.42)


# --- Druid: Balance and class default ----------------------------------------
NIGHTBARK = Mat('#04060e #141d3a #2f4174 #8aa2dc', 'grain', 1.1, .3)
MOONLIGHT = emit('#7088d8', '#e8f0ff')


def branchy(p, mat, l=70):
    p(taper([(0, 8), (8, -l * .3), (-4, -l * .62), (8, -l)], [15, 11, 7, 1.5]), mat, 5)
    p(taper([(6, -l * .28), (24, -l * .5), (24, -l * .74)], [9, 6, 1]), mat, 3.5)
    p(taper([(-3, -l * .55), (-20, -l * .72), (-18, -l * .94)], [7, 5, 1]), mat, 3)


def bl_cap(p, side):
    q = p.to(T(-48, 0))
    for a in (-158, -124, -56, -22):
        branchy(q.to(at(a, 30, 1, 0, a < -90)), NIGHTBARK, 74)
    q(circle(0, 0, 50), NIGHTBARK, 10)(circle(0, 0, 40), Mat('#02040c #0a1230 #1c2c60 #5c78c8', 'smoke', .5, .3), 8)
    if side:
        q.glow(circle(0, 0, 24), '#ffb838', 22, .8, behind=False)
        for i in range(12):
            q.to(T(0, 0, i * 30))(blade(40 if i % 2 else 32, 11, .97), GOLD, 3)
        q(circle(0, 0, 19), HOLY, 14)
    else:
        q.glow(circle(0, 0, 24), '#a8c0ff', 22, .7, behind=False)
        q(crescent(32, 27, 15, 90).tf(T(-3, 0)), MOONLIGHT, 8)
        for x, y, r in ((14, -10, 7), (18, 12, 5), (4, 4, 4)):
            q(star(4, r * .28, r).tf(T(x, y)), MOONLIGHT, 2, shadow=0)


def bl_crest(s):
    m = Pen(s.front, T(-222, -4))
    m(crescent(60, 52, 27, 90).tf(T(34, 0)), MOONLIGHT, 12)
    q = Pen(s.front, T(222, -4))
    for i in range(12):
        q.to(T(0, 0, i * 30))(blade(36 if i % 2 else 28, 13, .97), GOLD, 4)
    q(circle(0, 0, 18), HOLY, 14)
    for f in (1, -1):
        branchy(ring_at(s, f * 24, 200, 1, 0, f < 0, 'back'), NIGHTBARK, 70)
        branchy(ring_at(s, f * 52, 200, 1.1, 0, f < 0, 'back'), NIGHTBARK, 70)
    ring_at(s, 180, 214)(star(4, 11, 34), SILVER, 6)(circle(0, 0, 8), MOONLIGHT, 6, shadow=0)


@wrap('DRUID_BALANCE', cap=bl_cap, crest=bl_crest, rail=NIGHTBARK)
def balance(s):
    s.halo('#7898ff', 38, .55)
    s.fog('#04061a #101c48 #28448c #7898e0', reach=40, dens=.95, turb=1.2, cell=60)
    s.grow(lambda p, g: branchy(p, NIGHTBARK, 56), 103.4, seed=4, n=4, spin=14, bottom=.7, ring=lambda a: .7 if abs(a) > 118 else 0)
    s.grow(leaves((Mat('#040a18 #123048 #2c6478 #9ae0e8', 'grain', .5, .4), NIGHTBARK), 32, 18, 2), 58, seed=5, n=8, bottom=.8)
    s.rail(NIGHTBARK, -6, 15, 4, 8, bevel=9)
    s.braid(NIGHTBARK, SILVER, 8, 5, 6, 5)
    s.grow(lambda p, g: p(star(4, 3.4, 13), MOONLIGHT, 2, shadow=.4), 52, layer='front', seed=9, n=11, spin=40, size=(.6, 1.15))
    s.fog('#182c78 #7098ff #f4f8ff', reach=46, dens=.86, turb=1.3, cell=64, seed=6, layer='mist', alpha=.56)


def dr_cap(p, side):
    q = p.to(T(-44, 0))
    around(q, leaves((DEADLEAF, LEAF), 46, 25, 2), (-160, -128, -96, -64, -30), 28)
    boss(q, WOOD, BARK, 40)
    paw(q.to(T(0, 27, 0, 1.0)), Mat('#2a0f02 #8a3c08 #e07818 #ffd49c', amt=.4, spec=.5), BONE)


@wrap('DRUID_DEFAULT', cap=dr_cap, crest=lambda s: paw(Pen(s.front, T(0, 250, 0, 1.05)), Mat('#2a0f02 #8a3c08 #e07818 #ffd49c', amt=.4, spec=.5), BONE), rail=WOOD)
def druid_d(s):
    s.halo('#c05808', 26, .35)
    s.grow(leaves((DEADLEAF, LEAF), 32, 18, 2), 62, seed=2, n=7)
    s.rail(WOOD, -6, 15, 4, 8, bevel=9)
    s.braid(WOOD, BARK, 9, 5, 6, 6)
    s.fog('#4a1c04 #e07818 #ffd8a0', reach=32, dens=.68, turb=1.4, cell=60, seed=6, layer='mist', alpha=.4)