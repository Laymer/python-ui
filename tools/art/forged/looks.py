"""The colors of every look: what its frames are made of (stone, wood or iron), their color, the metal on them, the
jewels, and the colors that the addon gives to texts and lights. No two looks share a pair of color and metal."""
STONE, WOOD, IRON = 'stone', 'wood', 'iron'

# material, its color, metal, jewel; primary, accent and glow for the addon (None: as before)
LOOKS = {
    'WARRIOR_ARMS': (IRON, (.34, .20, .17), (.60, .58, .57), (.70, .10, .07), ((.52, .13, .10), (.94, .74, .60), (.88, .50, .38))),
    'WARRIOR_FURY': (IRON, (.40, .095, .075), (.27, .25, .27), (.92, .24, .05), ((.60, .09, .06), (.98, .44, .34), (.98, .40, .30))),
    'WARRIOR_PROTECTION': (STONE, (.25, .35, .49), (.62, .67, .74), (.16, .38, .74), ((.22, .38, .60), (.68, .84, 1.0), (.50, .72, .96))),
    'PALADIN_HOLY': (STONE, (.62, .44, .22), (.94, .68, .22), (1.0, .76, .24), ((.74, .54, .20), (1.0, .88, .58), (.98, .78, .40))),
    'PALADIN_PROTECTION': (IRON, (.15, .24, .50), (.80, .58, .22), (.18, .44, .92), None),
    'PALADIN_RETRIBUTION': (STONE, (.40, .055, .085), (.84, .64, .27), (.90, .10, .10), None),
    'HUNTER_BEASTMASTERY': (WOOD, (.38, .24, .13), (.70, .62, .47), (.84, .34, .07), None),
    'HUNTER_MARKSMANSHIP': (WOOD, (.18, .27, .30), (.55, .63, .67), (.14, .62, .78), None),
    'HUNTER_SURVIVAL': (WOOD, (.34, .31, .13), (.47, .42, .30), (.62, .70, .12), None),
    'ROGUE_ASSASSINATION': (WOOD, (.06, .215, .17), (.36, .47, .36), (.62, .92, .12), None),
    'ROGUE_COMBAT': (WOOD, (.25, .13, .075), (.80, .58, .23), (.80, .11, .08), None),
    'ROGUE_SUBTLETY': (STONE, (.092, .086, .108), (.25, .23, .285), (.68, .03, .05), ((.42, .04, .07), (.92, .17, .16), (.95, .38, .36))),
    'PRIEST_DISCIPLINE': (STONE, (.52, .36, .70), (.78, .76, .84), (.50, .28, .90), None),
    'PRIEST_HOLY': (STONE, (.84, .84, .84), (.90, .80, .54), (1.0, .88, .52), None),
    'PRIEST_SHADOW': (STONE, (.11, .08, .26), (.34, .26, .58), (.62, .22, .96), ((.32, .15, .56), (.78, .50, 1.0), (.72, .44, 1.0))),
    'SHAMAN_ELEMENTAL': (STONE, (.19, .27, .42), (.70, .46, .20), (.22, .62, 1.0), None),
    'SHAMAN_ENHANCEMENT': (WOOD, (.36, .22, .15), (.42, .54, .68), (1.0, .46, .12), None),
    'SHAMAN_RESTORATION': (STONE, (.08, .42, .45), (.66, .72, .66), (.16, .84, .82), None),
    'MAGE_ARCANE': (STONE, (.31, .14, .53), (.66, .55, .86), (.76, .36, 1.0), ((.40, .19, .72), (.82, .62, 1.0), (.77, .52, 1.0))),
    'MAGE_FIRE': (STONE, (.40, .085, .04), (.92, .46, .13), (1.0, .42, .04), None),
    'MAGE_FROST': (STONE, (.22, .50, .76), (.70, .86, .97), (.30, .74, 1.0), None),
    'WARLOCK_AFFLICTION': (STONE, (.125, .045, .17), (.35, .29, .35), (.44, .12, .56), ((.21, .07, .27), (.70, .42, .82), (.72, .48, .85))),
    'WARLOCK_DEMONOLOGY': (IRON, (.085, .145, .065), (.36, .37, .31), (.42, 1.0, .10), None),
    'WARLOCK_DESTRUCTION': (STONE, (.26, .075, .06), (.50, .24, .17), (1.0, .30, .04), None),
    'DRUID_BALANCE': (WOOD, (.16, .19, .39), (.66, .70, .86), (.48, .64, 1.0), None),
    'DRUID_FERAL': (WOOD, (.215, .125, .07), (.60, .37, .17), (.96, .60, .08), None),
    'DRUID_RESTORATION': (WOOD, (.30, .29, .13), (.60, .66, .30), (.10, .80, .42), None),
    # before the first talent: plain, honest gear in the color of the class
    'WARRIOR_DEFAULT': (IRON, (.36, .28, .20), (.52, .46, .40), (.72, .54, .34), None),
    'PALADIN_DEFAULT': (STONE, (.58, .38, .44), (.80, .62, .32), (.94, .54, .70), None),
    'HUNTER_DEFAULT': (WOOD, (.30, .33, .17), (.52, .47, .32), (.60, .80, .36), None),
    'ROGUE_DEFAULT': (WOOD, (.27, .24, .13), (.66, .60, .27), (.98, .90, .30), None),
    'PRIEST_DEFAULT': (STONE, (.64, .63, .64), (.72, .71, .72), (.94, .94, .98), None),
    'SHAMAN_DEFAULT': (WOOD, (.18, .26, .42), (.50, .44, .40), (.20, .56, .94), None),
    'MAGE_DEFAULT': (STONE, (.24, .43, .52), (.60, .70, .76), (.24, .80, .96), None),
    'WARLOCK_DEFAULT': (STONE, (.27, .26, .42), (.50, .50, .64), (.54, .54, .96), None),
    'DRUID_DEFAULT': (WOOD, (.42, .24, .10), (.62, .50, .34), (1.0, .50, .06), None),
    # enemies
    'MONSTER_BEAST': (WOOD, (.34, .21, .11), (.58, .50, .38), (.86, .42, .08), None),
    'MONSTER_UNDEAD': (STONE, (.24, .27, .23), (.52, .52, .43), (.46, .86, .36), None),
    'MONSTER_DEMON': (IRON, (.24, .12, .09), (.36, .39, .25), (.52, .96, .10), None),
    'MONSTER_DRAGONKIN': (STONE, (.36, .12, .10), (.66, .42, .17), (.94, .38, .10), None),
    'MONSTER_ELEMENTAL': (STONE, (.22, .30, .40), (.48, .58, .68), (.36, .78, 1.0), None),
    'MONSTER_GIANT': (STONE, (.42, .37, .29), (.46, .38, .28), (.82, .62, .28), None),
    'MONSTER_HUMANOID': (IRON, (.23, .21, .23), (.47, .44, .43), (.72, .13, .09), None),
    'MONSTER_NEUTRAL': (WOOD, (.40, .27, .14), (.70, .54, .24), (.96, .74, .24), None),
    'MONSTER_MECHANICAL': (IRON, (.34, .30, .24), (.72, .50, .24), (.98, .70, .24), None),
    'MONSTER_CRITTER': (WOOD, (.40, .33, .22), (.54, .46, .34), (.70, .66, .42), None),
    'MONSTER_DEFAULT': (STONE, (.27, .25, .25), (.45, .42, .40), (.76, .28, .16), None),
}
# leaves that grow over the frames: color, length, thorns
VINES = {
    'DRUID_RESTORATION': ((.17, .50, .16), 7.2, False), 'HUNTER_SURVIVAL': ((.46, .37, .09), 6.0, False),
    'DRUID_BALANCE': ((.20, .36, .46), 5.2, False), 'ROGUE_ASSASSINATION': ((.13, .30, .11), 5.4, True),
}
SNOW = {'MAGE_FROST'}

# How bright the finished frames of a look are (mean of their stone and metal). What is brighter than CALM comes half of the way
# back to it, so bright looks do not dazzle and still are the brighter ones. Looks that are not here are dark enough.
CALM = .34
BRIGHT = {
    'PRIEST_HOLY': .692, 'PRIEST_DEFAULT': .650, 'MAGE_FROST': .601, 'PRIEST_DISCIPLINE': .589, 'PALADIN_HOLY': .586,
    'PALADIN_DEFAULT': .563, 'MAGE_DEFAULT': .560, 'SHAMAN_RESTORATION': .553, 'WARRIOR_PROTECTION': .531, 'DRUID_BALANCE': .512,
    'ROGUE_DEFAULT': .502, 'HUNTER_BEASTMASTERY': .498, 'DRUID_RESTORATION': .497, 'DRUID_DEFAULT': .494, 'PALADIN_PROTECTION': .490,
    'MAGE_ARCANE': .488, 'HUNTER_MARKSMANSHIP': .487, 'WARRIOR_ARMS': .487, 'WARRIOR_DEFAULT': .470, 'SHAMAN_ENHANCEMENT': .466,
    'HUNTER_DEFAULT': .466, 'WARLOCK_DEFAULT': .465, 'PALADIN_RETRIBUTION': .456, 'SHAMAN_ELEMENTAL': .450, 'ROGUE_COMBAT': .450,
    'SHAMAN_DEFAULT': .435, 'MAGE_FIRE': .434, 'HUNTER_SURVIVAL': .429, 'DRUID_FERAL': .405, 'ROGUE_ASSASSINATION': .403,
    'WARLOCK_DEMONOLOGY': .373,
}


def light(look):
    m = .5 if 'MONSTER' in look else BRIGHT.get(look, CALM); return (CALM + (m - CALM) / 2) / m
