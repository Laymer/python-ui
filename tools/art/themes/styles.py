"""What makes the effects of a theme its own: their shape, strength and movement.

kind     shape of the effect around bars, minimap and portrait (pyart/wrap.py):
         smoke, flame, mist, rays, bolt, wave, wind
smoke    strength, 1 is the most
speed    how fast it travels along the edge
sway     how far its outer end leans over and back
pulse    light behind portrait and minimap: darkest, brightest, seconds
sigils   glowing signs that turn around the minimap: only for those who use runes or magic circles
motes    a few faint motes around the portrait
add      made of light, brightens what is behind it
rim      how much further out the hollow frame has its rim, in pixels (Crownforged)
"""


def style(kind, smoke, speed, sway, pulse, sigils=False, motes=False, add=False):
    return dict(kind=kind, smoke=smoke, speed=speed, sway=sway, low=pulse[0], high=pulse[1], seconds=pulse[2],
                sigils=sigils, motes=motes, add=add)


CALM, HEART, FURY, FLICKER, HOLY, STORM = (.35, .5, 4), (.2, .65, .85), (.35, .9, .45), (.5, .8, .3), (.45, .85, 4.5), (.25, .9, .2)

STYLES = {
    # Crownforged: embers, a rolling red haze, and a steady sapphire glow.
    'WARRIOR_ARMS': style('flame', .42, .42, .5, (.24, .48, 5), motes=True) | dict(rim=15),
    'WARRIOR_FURY': style('smoke', .78, .95, 1.45, (.32, .76, 2.4), motes=True) | dict(rim=15),
    'WARRIOR_PROTECTION': style('mist', .4, .25, .2, (.34, .44, 6), sigils=True, motes=True, add=True) | dict(rim=15),
    'WARRIOR_DEFAULT': style('mist', .4, .5, .4, CALM),
    # Light: shafts for Holy, a steady shine for Protection, golden fire for Retribution.
    'PALADIN_HOLY': style('rays', .85, .25, .8, HOLY, sigils=True, add=True),
    'PALADIN_PROTECTION': style('rays', .6, .1, .3, (.45, .55, 5), add=True),
    'PALADIN_RETRIBUTION': style('flame', .65, .5, 1.1, (.4, .8, 1.2), add=True),
    'PALADIN_DEFAULT': style('rays', .6, .2, .6, HOLY, add=True),
    # Out in the wild: warm dust, cold wind, ground fog.
    'HUNTER_BEASTMASTERY': style('mist', .6, .7, 1.0, (.3, .6, 1.6)),
    'HUNTER_MARKSMANSHIP': style('wind', .6, 2.2, .5, (.25, .4, 3)),
    'HUNTER_SURVIVAL': style('mist', .7, .35, .6, CALM),
    'HUNTER_DEFAULT': style('wind', .5, 1.2, .5, CALM),
    # Poison fumes, a clean blade, black smoke with a heartbeat behind it.
    'ROGUE_ASSASSINATION': style('mist', .95, .5, 1.6, (.35, .75, 1.8)),
    'ROGUE_COMBAT': style('wind', .4, 2.6, .3, (.2, .35, 2)),
    'ROGUE_SUBTLETY': style('smoke', 1.0, .6, 1.3, HEART),
    'ROGUE_DEFAULT': style('smoke', .8, .7, 1.0, CALM),
    'PRIEST_DISCIPLINE': style('rays', .6, .15, .4, (.4, .65, 5), sigils=True, add=True),
    'PRIEST_HOLY': style('rays', .95, .35, 1.2, HOLY, motes=True, add=True),
    'PRIEST_SHADOW': style('smoke', .95, 1.0, 2.2, (.2, .7, 2.4)),
    'PRIEST_DEFAULT': style('rays', .5, .2, .5, CALM, add=True),
    'SHAMAN_ELEMENTAL': style('bolt', 1.0, 3.0, .4, STORM, add=True),
    'SHAMAN_ENHANCEMENT': style('wind', .8, 3.2, 1.2, (.3, .7, .9), sigils=True),
    'SHAMAN_RESTORATION': style('wave', .85, .9, .8, (.35, .65, 3.2)),
    'SHAMAN_DEFAULT': style('wind', .6, 1.6, .8, CALM),
    'MAGE_ARCANE': style('smoke', .75, 1.5, .8, (.35, .85, 1.5), sigils=True, motes=True, add=True),
    'MAGE_FIRE': style('flame', 1.0, .7, 1.8, FLICKER),
    'MAGE_FROST': style('mist', .85, .3, .3, (.4, .55, 6)),
    'MAGE_DEFAULT': style('smoke', .6, 1.0, .8, CALM, sigils=True, add=True),
    # Slow decay, fel fire, burning ruin.
    'WARLOCK_AFFLICTION': style('smoke', .75, .3, 2.0, (.25, .55, 3.5), sigils=True),
    'WARLOCK_DEMONOLOGY': style('flame', .85, .45, 1.2, (.35, .75, 1.1), sigils=True),
    'WARLOCK_DESTRUCTION': style('flame', .95, 1.1, 1.5, (.4, .9, .6)),
    'WARLOCK_DEFAULT': style('smoke', .7, .6, 1.2, CALM),
    'DRUID_BALANCE': style('rays', .75, .5, 1.0, (.4, .8, 3), sigils=True, motes=True, add=True),
    'DRUID_FERAL': style('mist', .5, 1.1, 1.3, (.25, .6, .7)),
    'DRUID_RESTORATION': style('mist', .75, .4, .9, (.4, .75, 3.6), motes=True),
    'DRUID_DEFAULT': style('mist', .5, .5, .8, CALM),
}

# Specializations with much white or strong light: how much their highlights are softened, 0 to 1 (build.soften).
SOFTER = dict(
    PRIEST_DEFAULT=.3, PRIEST_DISCIPLINE=.3, PRIEST_HOLY=.3, PALADIN_HOLY=.3, MAGE_FROST=.28,
    SHAMAN_ELEMENTAL=.25, MAGE_ARCANE=.25, MAGE_DEFAULT=.25, PALADIN_DEFAULT=.25, PALADIN_PROTECTION=.25,
    PALADIN_RETRIBUTION=.25, DRUID_BALANCE=.25, SHAMAN_RESTORATION=.2, WARLOCK_DEMONOLOGY=.2, MAGE_FIRE=.2,
    WARRIOR_PROTECTION=.2, SHAMAN_ENHANCEMENT=.17, WARRIOR_ARMS=.17,
)
# Their smoke and rays are thinner by up to a third, most of all where they are made of light.
for _id, _much in SOFTER.items():
    STYLES[_id]['smoke'] = round(STYLES[_id]['smoke'] * (1 - _much * (1 if STYLES[_id]['add'] else .5)), 2)


# 2.0: the currents around the bars (sources/2.0/flow/flow.py): strength, speed, sway.
FLOW = dict(
    MAGE_ARCANE=(0.92, 0.72, .5),
    MAGE_FIRE=(0.88, 0.63, .9),
    MAGE_FROST=(1.01, 0.5, .5),
    ROGUE_ASSASSINATION=(1.01, 0.36, .5),
    ROGUE_COMBAT=(1.01, 1.17, .3),
    ROGUE_SUBTLETY=(0.84, 0.54, 1.3),
    DRUID_BALANCE=(1.01, 0.32, .4),
    DRUID_FERAL=(1.01, 0.81, .7),
    DRUID_RESTORATION=(1.01, 0.36, .7),
    HUNTER_BEASTMASTERY=(1.01, 0.41, .2),
    HUNTER_MARKSMANSHIP=(1.01, 1.17, .2),
    HUNTER_SURVIVAL=(1.01, 0.45, .9),
    PALADIN_HOLY=(1.01, 0.27, .4),
    PALADIN_PROTECTION=(1.01, 0.23, .1),
    PALADIN_RETRIBUTION=(1.01, 0.72, .7),
    PRIEST_DISCIPLINE=(1.01, 0.27, .2),
    PRIEST_HOLY=(1.01, 0.32, .8),
    PRIEST_SHADOW=(0.84, 0.63, 1.8),
    SHAMAN_ELEMENTAL=(1.01, 0.99, .3),
    SHAMAN_ENHANCEMENT=(1.01, 1.08, .7),
    SHAMAN_RESTORATION=(1.01, 0.5, .4),
    WARLOCK_AFFLICTION=(0.88, 0.45, 1.3),
    WARLOCK_DEMONOLOGY=(0.84, 0.68, 1),
    WARLOCK_DESTRUCTION=(0.88, 0.54, 1.2),
    WARRIOR_ARMS=(1.01, 0.41, .5),
    WARRIOR_FURY=(1.01, 0.72, .9),
    WARRIOR_PROTECTION=(1.01, 0.27, .3),
)
for _id, _flow in FLOW.items():
    STYLES[_id].update(zip(('smoke', 'speed', 'sway'), _flow))


def calm_pulse(style, bright):
    """The light behind portrait and minimap, for a glow of this luminance: what shines more than .45 is softened."""
    top = style['high'] * bright
    k = min(1, (.45 + (top - .45) * .35) / top)
    return dict(style, low=round(style['low'] * k, 2), high=round(style['high'] * k, 2))
