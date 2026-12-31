"""Simple carved patterns for the looks without a specialization and for enemies: two shapes in turn on a band. The
patterns of the specializations (motif.py) have a meaning of their own and are not used here."""
import numpy as np
from motif import A, motif

# shape in the middle of a cell, shape between two cells, lines above and below
PLAIN = {
    'WARRIOR_DEFAULT': ('block', 'dot', 1), 'PALADIN_DEFAULT': ('disc', 'bar', 1), 'HUNTER_DEFAULT': ('slant', 'dot', 0), 'ROGUE_DEFAULT': ('diamond', 'slant', 0),
    'PRIEST_DEFAULT': ('arch', 'bar', 0), 'SHAMAN_DEFAULT': ('step', 'dot', 1), 'MAGE_DEFAULT': ('ringed', 'diamond', 1), 'WARLOCK_DEFAULT': ('hook', 'dot', 1), 'DRUID_DEFAULT': ('seed', 'seed', 0),
    'MONSTER_BEAST': ('notch', 'notch', 0), 'MONSTER_UNDEAD': ('bone', 'dot', 0), 'MONSTER_DEMON': ('tooth', 'tooth', 1), 'MONSTER_DRAGONKIN': ('scale', 'scale', 0), 'MONSTER_ELEMENTAL': ('shard', 'shard', 0),
    'MONSTER_GIANT': ('slab', 'bar', 0), 'MONSTER_HUMANOID': ('stripe', 'dot', 1), 'MONSTER_NEUTRAL': ('disc', 'diamond', 0), 'MONSTER_MECHANICAL': ('cog', 'dot', 1), 'MONSTER_CRITTER': ('dot', 'dot', 0), 'MONSTER_DEFAULT': ('gable', 'bar', 0),
}
up = lambda d, w: np.sqrt(np.clip(1 - np.square(d / w), 0, 1))
flat = lambda d: np.clip(d / .14, 0, 1) * .85


def shape(name, x, y):
    r, a, b = np.hypot(x, y), abs(x), abs(y)
    return {
        'dot': lambda: up(r, .26), 'disc': lambda: np.maximum(up(r, .34), .8 * up(r - .64, .15)), 'bar': lambda: up(x, .14) * (b < .8), 'block': lambda: flat(np.minimum(.62 - a, .56 - b)) * (1 - .5 * up(r, .3)),
        'slant': lambda: up(x + .55 * y, .22) * (b < .8), 'diamond': lambda: np.clip((.78 - a - b) * 1.6, 0, 1), 'arch': lambda: np.where(y < .1, up(np.hypot(x, y - .1) - .66, .17), up(a - .66, .17) * (y < .85)) + .8 * up(np.hypot(x, y - .3), .3),
        'step': lambda: flat(np.minimum(.95 - np.maximum(np.floor(a / .3 + .5) * .3, .3) - (y + .5) * .0 - b * .55, .8 - b)), 'ringed': lambda: np.maximum(up(r - .58, .13), up(np.hypot(a - .58, y), .2)), 'hook': lambda: np.maximum(up(np.hypot(x, y + .2) - .46, .15) * ((x > 0) | (y < -.2)), up(x - .46, .15) * (y > -.2) * (y < .8)),
        'seed': lambda: up(np.hypot(x / .34, y / .82), 1) * (1 - .4 * (a < .05)), 'notch': lambda: np.maximum(up(x + .5 * y, .16), up(x - .5 * y, .16)) * (b < .85), 'bone': lambda: np.maximum(up(y, .17) * (a < .8), up(np.hypot(a - .85, b - .2), .24)),
        'tooth': lambda: np.clip((.62 - a - (y + .8) * .36) * 2.4, 0, 1) * (y > -.85), 'scale': lambda: np.clip(1.05 - np.hypot(x * 1.05, y + .55), 0, 1) ** .6 * (y > -.75), 'shard': lambda: np.clip((.5 - abs(x - .22 * y) - .42 * b) * 2.6, 0, 1), 'slab': lambda: flat(np.minimum(.98 - a, .72 - b)) * .8,
        'stripe': lambda: up(((x + y) % .62) - .31, .17) * (a < 1.05) * (b < .72), 'cog': lambda: np.where(r > .26, up(r - .5, .17 + .12 * (np.cos(np.arctan2(y, x) * 8) > 0)), 0), 'gable': lambda: up(b * 0 + abs(y + .5 - a * .9), .18) * (b < .85),
    }[name]()


def pattern(look, kinds, u, v):
    if look in kinds: return motif(kinds[look], u, v)
    if look not in PLAIN: raise KeyError(look)
    one, two, lines = PLAIN[look]; i = np.floor(u + .5); X = (u - i) * 2 * A
    o = np.maximum(shape(one, X, v), shape(two, np.abs(X) - A, v) * .85)
    return np.maximum(o, .5 * up(np.abs(v) - .93, .1)) if lines else o
