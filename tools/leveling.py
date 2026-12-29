"""Writes PythonUI/Modules/Data/Leveling.lua: the best item for every slot at every level below 60.

    python tools/leveling.py ITEMS.json ZONES.json

ITEMS.json: { id: item }, the item table of Wowhead's gear planner. ZONES.json: { zone id: name }.
Neither is part of this project. The rules and the limits: docs/research/leveling-gear.md
The weights are those of the addon (Modules/Upgrade.lua), so page and loot hints agree. Needs lupa.
"""
import json
import pathlib
import re
import sys

from lupa import lua51

ROOT = pathlib.Path(__file__).resolve().parents[1] / 'PythonUI'
SLOTS = 'head neck shoulder back chest wrist hands waist legs feet ring1 ring2 main off two ranged'.split()
TYPES = {1: 'head', 2: 'neck', 3: 'shoulder', 16: 'back', 5: 'chest', 20: 'chest', 9: 'wrist', 10: 'hands', 6: 'waist',
         7: 'legs', 8: 'feet', 11: 'ring', 13: 'one', 21: 'mainonly', 22: 'offonly', 17: 'two', 14: 'shield', 23: 'held',
         15: 'ranged', 26: 'ranged'}
CLASSES = {'WARRIOR': 1, 'PALADIN': 2, 'HUNTER': 4, 'ROGUE': 8, 'PRIEST': 16, 'SHAMAN': 64, 'MAGE': 128, 'WARLOCK': 256, 'DRUID': 1024}
CLASS_QUESTS = {-81: 'WARRIOR', -141: 'PALADIN', -261: 'HUNTER', -162: 'ROGUE', -262: 'PRIEST', -82: 'SHAMAN', -161: 'MAGE',
                -61: 'WARLOCK', -263: 'DRUID'}
HEAVIEST = {'WARRIOR': 4, 'PALADIN': 4, 'HUNTER': 3, 'SHAMAN': 3, 'ROGUE': 2, 'DRUID': 2, 'PRIEST': 1, 'MAGE': 1, 'WARLOCK': 1}
WEAPONS = {'WARRIOR': '0 1 2 3 4 5 6 7 8 10 13 15 18', 'PALADIN': '0 1 4 5 6 7 8', 'HUNTER': '0 1 2 3 6 7 8 10 13 15 18',
           'ROGUE': '0 2 3 4 7 13 15 18', 'PRIEST': '4 10 15 19', 'SHAMAN': '0 1 4 5 10 13 15', 'MAGE': '7 10 15 19',
           'WARLOCK': '7 10 15 19', 'DRUID': '4 5 6 10 13 15'}
WEAPONS = {k: {int(n) for n in v.split()} for k, v in WEAPONS.items()}
SHIELDS = {'WARRIOR', 'PALADIN', 'SHAMAN'}
# From which level a specialization fights with two weapons
DUAL = {'ROGUE': 10, 'HUNTER': 20, 'FURY': 40}
TWO_ONLY = {'ARMS', 'RETRIBUTION', 'ENHANCEMENT'}
PROFESSIONS = {164: 'Blacksmithing', 165: 'Leatherworking', 197: 'Tailoring', 202: 'Engineering', 333: 'Enchanting',
               755: 'Jewelcrafting', 171: 'Alchemy', 186: 'Mining', 773: 'Inscription'}
RAIDS = {16597, 1977, 2717, 2677, 3428, 3429, 3456, 2159}
SIDES = {'Alliance': 77, 'Horde': 178}  # the race bits of each side
# Dungeons and shops in the middle of the other side's land
FAR = {'Alliance': {2437, 1637, 1638, 1497, 14, 215, 85, 130, 17}, 'Horde': {717, 1519, 1537, 1657, 12, 1, 141, 38, 40, 44, 10, 148}}
JUNK = re.compile(r'^(monster|old|test|deprecated|recruit|zzold|\[|<)|\btest\b|\bdnd\b|<nyi>|<txt>|unused|placeholder|disposable|qa ', re.I)
CLEAR = 1.03          # a new pick is better by this much, so the list does not change for nothing
AUCTION = 1.08        # the same for the pick from the auction house against the one that can be planned

STATS = {'str': 'str', 'agi': 'agi', 'sta': 'sta', 'int': 'int', 'spi': 'spi', 'atkpwr': 'ap', 'hitpct': 'hit', 'critstrkpct': 'crit',
         'exppct': 'exp', 'hastepct': 'haste', 'manargn': 'mp5', 'armor': 'armor', 'def': 'def', 'dodgepct': 'dodge',
         'parrypct': 'parry', 'blockpct': 'block', 'blockamount': 'bv', 'splpen': 'pen'}
WORTH = {'str': 1, 'agi': 1, 'int': 1, 'spi': 1, 'sta': 1, 'ap': .5, 'sp': .9, 'heal': .5, 'mp5': 2.5, 'armor': .03, 'def': 1.5,
         'bv': .4, 'pen': 1, 'dps': 3, 'wand': 1.5, 'hit': 12, 'crit': 12, 'haste': 10, 'exp': 12, 'dodge': 12, 'parry': 12, 'block': 5}
SCHOOLS = {'ARCANE': 'arc', 'FIRE': 'fir', 'FROST': 'fro', 'SHADOW': 'sha', 'BALANCE': 'nat arc', 'ELEMENTAL': 'nat',
           'AFFLICTION': 'sha', 'DEMONOLOGY': 'sha fir', 'DESTRUCTION': 'fir sha'}


def addon():
    """The weights of the addon itself: function(class, spec, level), and the specializations."""
    rt = lua51.LuaRuntime()
    ns = rt.table(Stats=rt.table(), Readable=lambda *a: True)
    load = rt.eval('function(s, n, ns) assert(loadstring(s, n))("PythonUI", ns) end')
    for name in [f'Data/{c.title()}' for c in CLASSES] + ['Upgrade']:
        load((ROOT / f'Modules/{name}.lua').read_text('utf-8'), name, ns)
    specs = {c: sorted(ns.Stats[c]) for c in CLASSES}
    return (lambda c, k, level: dict(ns.StatWeights(ns, c, k, level).items())), specs


def origin(item, zones):
    """(kind, text, facts), None if it cannot be planned or nobody knows where it is from."""
    sources, more = item.get('source') or [], (item.get('sourcemore') or [{}])[0]
    name, zone = more.get('n'), more.get('z')
    where = zones.get(str(zone)) if zone else None
    if zone in RAIDS or JUNK.search(name or '') or 3 in sources and len(sources) == 1:
        return
    if 4 in sources and more.get('t') == 5:
        c, c2 = more['c'], more['c2']
        if c2 in (-2, 3, 5, 6) or c in (1977, 2597) or c < 0 and c not in CLASS_QUESTS:
            return
        return 'quest', 'Quest: ' + name, {'class': CLASS_QUESTS.get(c), 'zone': None}
    if 2 in sources and more.get('t') in (1, 2) and name and where:
        return 'drop', f'{name}, {where}', {'zone': zone}
    if 2 in sources and more.get('it') == 'd' and where and not name:
        return 'drop', f'Drops in {where}', {'zone': zone}
    if 1 in sources and more.get('t') == 6 and item.get('boe') and PROFESSIONS.get(more.get('s')):
        return 'crafted', f'{PROFESSIONS[more["s"]]}, or the auction house', {}
    if sources == [5] and more.get('t') == 1 and name and where and item['stats'].get('buyprice') and not item['stats'].get('reqfaction'):
        return 'shop', f'Sold by {name}, {where}', {'zone': zone}
    if sources == [2] and item.get('boe') and not more and item['quality'] in (2, 3):
        return 'auction', 'World drop, auction house', {}


def candidates(items, zones):
    result = []
    for item in items.values():
        kind = TYPES.get(item['inventoryType'])
        stats = item['stats']
        if not kind or item['class'] not in (2, 4) or not 1 <= item['quality'] <= 4 or JUNK.search(item['name']):
            continue
        if 200000 <= item['id'] < 250000 and not item.get('sourcemore') or item.get('placeholder') or item.get('randomEnchants'):
            continue
        if item.get('reputations') or stats.get('reqfaction') or stats.get('reqskill') or item.get('duration'):
            continue
        found = origin(item, zones)
        if not found:
            continue
        way, text, facts = found
        # A quest without a required level: what the planner says, or five levels below the item.
        level = item.get('requiredLevel') or 0
        if way == 'quest':
            level = max(level, item.get('obtainLevel') or item['itemLevel'] - 5)
        elif not level:
            level = item['itemLevel'] - 5 if item['quality'] > 1 else max(1, item['itemLevel'] - 5)
        level = max(1, level)
        if level < 60:
            result.append(dict(id=item['id'], name=item['name'], kind=kind, sort=item['subclass'], armor=item['class'] == 4,
                               level=level, way=way, text=text, facts=facts, stats=stats, unique=stats.get('maxcount') == 1,
                               races=item.get('raceMask'), classes=item.get('classMask') or stats.get('classes')))
    return result


def usable(it, cls, side):
    if it['classes'] and not it['classes'] & CLASSES[cls]:
        return False
    if it['facts'].get('class') not in (None, cls) or it['facts'].get('zone') in FAR[side]:
        return False
    if it['races'] and it['races'] & SIDES[side] != SIDES[side]:
        return False
    if not it['armor']:
        return it['sort'] in WEAPONS[cls]
    if it['kind'] == 'shield':
        return cls in SHIELDS
    return it['kind'] in ('back', 'neck', 'ring', 'held') or 1 <= it['sort'] <= HEAVIEST[cls]


def first_level(it, cls):
    """Mail and plate come at 40 for those who start in something lighter."""
    heavy = it['armor'] and it['kind'] not in ('back', 'neck', 'ring', 'held', 'shield') and HEAVIEST[cls] >= 3 and it['sort'] == HEAVIEST[cls]
    return max(it['level'], 40 if heavy else 1)


def worth(it, w, cls, key, place):
    s = it['stats']
    total = sum(s[a] * w.get(b, 0) * WORTH[b] for a, b in STATS.items() if a in s)
    if cls == 'HUNTER':
        total += s.get('rgdatkpwr', 0) * w.get('ap', 0) * WORTH['ap']
    sp, heal = w.get('sp', 0) * WORTH['sp'], w.get('heal', 0) * WORTH['heal']
    total += s.get('splpwr', 0) * max(sp, heal) + max(s.get('spldmg', 0) * sp, s.get('splheal', 0) * heal)
    total += sum(s.get(school + 'splpwr', 0) for school in SCHOOLS.get(key, '').split()) * sp
    dps = s.get('dps', 0)
    if place == 'ranged':
        total += dps * (3 if cls == 'HUNTER' else w.get('wand', 0) * WORTH['wand'] if it['sort'] == 19 else .1)
    elif dps:
        total += dps * w.get('dps', 0) * WORTH['dps'] * (.15 if cls == 'HUNTER' else 1) * (.5 if place == 'off' else 1)
    return total


def fits(it, slot, cls, key, level):
    kind = it['kind']
    if slot in ('ring1', 'ring2'):
        return kind == 'ring'
    if slot == 'main':
        return kind in ('one', 'mainonly') and (key != 'ASSASSINATION' or level < 10 or it['sort'] == 15)
    if slot == 'off':
        dual = level >= DUAL.get(key, DUAL.get(cls, 99))
        if key == 'PROTECTION':
            return kind == 'shield'
        if cls in ('ROGUE', 'HUNTER') or key == 'FURY':
            return dual and kind in ('one', 'offonly')
        return kind in ('shield', 'held')
    return kind == slot


def picks(pool, weigh, cls, key):
    """{ slot: [(level, item, other), ...] }: only where something changes."""
    result, held = {s: [] for s in SLOTS}, {}
    for level in range(1, 60):
        w = weigh(cls, key, level)
        ready = [it for it in pool if first_level(it, cls) <= level]

        def best(slot, ways, taken=(), last=None):
            place = slot if slot in ('off', 'ranged') else 'any'
            found = [(worth(it, w, cls, key, place), -it['id'], it) for it in ready
                     if (it['way'] == 'auction') == (ways == 'auction') and it['id'] not in taken and fits(it, slot, cls, key, level)]
            found = [f for f in found if f[0] > 0]
            if not found:
                return 0, None
            top = max(found, key=lambda f: f[:2])
            old = next((f for f in found if last and f[2]['id'] == last['id']), None)
            top = old if old and top[0] < old[0] * CLEAR else top
            return top[0], top[2]

        chosen = {}
        for slot in SLOTS:
            taken = {chosen[s][1]['id'] for s in ({'ring2': ['ring1'], 'off': ['main']}.get(slot, [])) if chosen[s][1]}
            value, it = best(slot, 'planned', taken, held.get(slot))
            chosen[slot] = value, it
        for slot in SLOTS:  # the auction house, if it has something clearly better
            taken = {chosen[s][2]['id'] for s in ({'ring2': ['ring1'], 'off': ['main']}.get(slot, [])) if len(chosen[s]) > 2 and chosen[s][2]}
            value, it = best(slot, 'auction', taken, held.get('+' + slot))
            chosen[slot] += (it if it and value > chosen[slot][0] * AUCTION else None,)
        # One two-hander, or a pair
        pair, two = chosen['main'][0] + chosen['off'][0], chosen['two'][0]
        if key == 'PROTECTION' or cls == 'ROGUE' or key == 'FURY' and level >= DUAL['FURY']:
            single = False
        elif key in TWO_ONLY or key == 'FURY':
            single = chosen['two'][1] is not None
        else:
            single = two > pair * (CLEAR if held.get('main') else 1)
        for slot in ('main', 'off') if single else ('two',):
            chosen[slot] = 0, None, None
        for slot in SLOTS:
            _, it, other = chosen[slot]
            held[slot], held['+' + slot] = it, other
            now = (it and it['id'], other and other['id'])
            before = result[slot][-1][1:] if result[slot] else (None, None)
            if now != before:
                result[slot].append((level, *now))
    return result


def encode(changes):
    return ','.join(f'{level}:{it or 0}' + (f'+{other}' if other else '') for level, it, other in changes)


def quote(text):
    return '"' + text.replace('\\', '\\\\').replace('"', '\\"') + '"'


def main():
    items, zones = (json.load(open(p, encoding='utf-8')) for p in sys.argv[1:3])
    weigh, specs = addon()
    every = candidates(items, zones)
    names, used, out = {it['id']: it for it in every}, set(), []
    for cls, keys in specs.items():
        out.append(f'leveling.classes.{cls} = {{')
        for key in keys:
            sides = {}
            for side in SIDES:
                found = picks([it for it in every if usable(it, cls, side)], weigh, cls, key)
                used |= {n for changes in found.values() for c in changes for n in c[1:] if n}
                sides[side] = [encode(found[s]) for s in SLOTS]
            horde = ['=' if a == b else b for a, b in zip(sides['Alliance'], sides['Horde'])]
            out += [f'    {key} = {{', f'        {quote(";".join(sides["Alliance"]))},', f'        {quote(";".join(horde))},', '    },']
        out += ['}', '']
    lines = [f'    [{n}] = {quote(names[n]["name"] + "|" + names[n]["text"])},' for n in sorted(used)]
    text = '\n'.join([
        '-- The best item for every slot at every level below 60, for every specialization. Written by',
        '-- tools/leveling.py, do not edit. Rules, sources and limits: docs/research/leveling-gear.md',
        '--',
        '-- Each specialization: a line for the Alliance and one for the Horde ("=": the same). Slots are separated by',
        '-- ";", in the order of slots. "12:345+678": from level 12 on item 345, or 678 from the auction house. 0: none.',
        'local _, ns = ...', '',
        'local leveling = {',
        '    date = "2026-12-28", gameVersion = "1.60.1",',
        '    slots = { ' + ', '.join(quote(s) for s in SLOTS) + ' },',
        '    classes = {},', '}', 'ns.Leveling = leveling', '', *out,
        '-- Name|where it comes from', 'leveling.items = {', *lines, '}', ''])
    (ROOT / 'Modules/Data/Leveling.lua').write_text(text, 'utf-8', newline='\n')
    print(len(every), 'items to choose from,', len(used), 'used,', len(text) // 1024, 'KB')


if __name__ == '__main__':
    main()
