"""Data/DungeonMaps.lua: the maps of the dungeons, where the bosses stand, and which quests need what in there.

  python tools/dungeons.py FOLDER

FOLDER holds, as CSV of the public tables of the game (wago.tools/db2/NAME/csv?build=...):
  mop_*  UiMap UiMapAssignment UiMapArtTile UiMapXMapArt UiMapGroupMember JournalEncounter JournalInstance (5.5.4)
  fvr_*  Map DungeonEncounter AreaTrigger (1.60.1)
and classic.sql.gz, the full database of cmangos/classic-db: spawn points in yards, and what a quest asks for.
The table of assignments says which yards a picture shows, so a spawn point becomes a place on it. The journal has places
of its own for some bosses; both agree within a few percent. Only facts are taken over: numbers and names.
"""
import csv
import gzip
import re
import sys
from collections import defaultdict
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / 'PythonUI/Modules/Data/DungeonMaps.lua'
MOST = 6        # so many places of one enemy or thing are still worth marks
NEAR = .025     # closer than this it is the same place
GROUP, DOTS = .035, 60  # enemies so near to each other are one mark; so many marks for one part of a quest
OLD = 1000      # classic maps have lower numbers
# One point on several floors: the right one, seen from its height and from the journal of later versions
FLOOR = {33: {'Rethilgore': 310, 'Razorclaw the Butcher': 311, 'Odo the Blindwatcher': 316, 'Fenrus the Devourer': 313, 'Wolf Master Nandos': 314},
         36: {"Rhahk'Zor": 291, 'Sneed': 291, 'Miner Johnson': 291, 'Gilnid': 292},
         48: {'Ghamoo-ra': 221, 'Lorgus Jett': 221, 'Gelihast': 221},
         329: {'Malor the Zealous': 317, 'Hearthsinger Forresten': 317}}
ALSO = {'Sneed': "Sneed's Shredder"}    # where the first stands is known by the second


def lua(value):
    return '"' + value.replace('\\', '\\\\').replace('"', '\\"') + '"'


def number(value):
    return f'{value:.3f}'.rstrip('0').lstrip('0') or '0'


def main(folder):
    def table(name):
        with open(folder / f'{name}.csv', encoding='utf8') as file:
            return list(csv.DictReader(file))

    sql = gzip.open(folder / 'classic.sql.gz', 'rt', encoding='utf8', errors='replace').read()

    def rows(name):
        start = sql.index(f'CREATE TABLE `{name}`')
        keys = re.findall(r'^  `(\w+)`', sql[start:sql.index(') ENGINE', start)], re.M)
        for line in re.finditer(rf'^INSERT INTO `{name}` VALUES (.*);$', sql, re.M):
            for row in re.finditer(r"\(((?:'(?:[^'\\]|\\.|'')*'|[^()'])*)\)", line[1]):
                values = [v.strip("'").replace("\\'", "'") for v in re.findall(r"'(?:[^'\\]|\\.|'')*'|[^,]+", row[1])]
                if len(values) == len(keys):
                    yield dict(zip(keys, values))

    kinds = {r['ID']: r for r in table('mop_UiMap')}
    names = {r['UiMapID']: r['Name_lang'] for r in table('mop_UiMapGroupMember')}
    arts = {r['UiMapID']: r['UiMapArtID'] for r in table('mop_UiMapXMapArt') if r['PhaseID'] == '0'}
    tiles = defaultdict(dict)
    for r in table('mop_UiMapArtTile'):
        if r['LayerIndex'] == '0':
            tiles[r['UiMapArtID']][int(r['RowIndex']) * 4 + int(r['ColIndex'])] = int(r['FileDataID'])
    regions = defaultdict(lambda: defaultdict(set))
    for r in table('mop_UiMapAssignment'):
        kind = kinds.get(r['UiMapID'], {}).get('Type')
        whole = (r['UiMin_0'], r['UiMin_1'], r['UiMax_0'], r['UiMax_1']) == ('0', '0', '1', '1')
        if kind in ('3', '4', '5', '6') and whole and len(tiles[arts.get(r['UiMapID'])]) == 12:
            low_x, low_y, low_z, high_x, high_y, high_z = box = tuple(float(r[f'Region_{k}']) for k in range(6))
            if high_x > low_x and high_y > low_y and high_z > low_z:
                regions[int(r['MapID'])][int(r['UiMapID'])].add(box)
    instances = {int(r['ID']): r for r in table('fvr_Map') if r['InstanceType'] in ('1', '2') and 1 < int(r['ID']) < OLD}

    enemies = {r['Entry']: r for r in rows('creature_template')}
    things = {r['entry']: r for r in rows('gameobject_template')}
    more, at = defaultdict(list), defaultdict(list)
    for r in rows('creature_spawn_entry'):
        more[r['guid']].append(r['entry'])
    for kind, name in (('enemy', 'creature'), ('thing', 'gameobject')):
        for r in rows(name):
            if int(r['map']) in instances:
                for entry in [r['id']] if r['id'] != '0' else more[r['guid']]:
                    at[kind, entry].append((int(r['map']), *(float(r[f'position_{k}']) for k in 'xyz')))

    def spots(kind, entry, floor=None):
        """map -> places on its floors, None: not clear on which floor"""
        found = defaultdict(list)
        for where, x, y, z in at.get((kind, entry), ()):
            here = set()
            for ui, boxes in regions[where].items():
                for low_x, low_y, low_z, high_x, high_y, high_z in boxes:
                    u, v = (high_y - y) / (high_y - low_y), (high_x - x) / (high_x - low_x)
                    if 0 < u < 1 and 0 < v < 1 and low_z <= z <= high_z and floor in (None, ui):
                        here.add((ui, round(u, 3), round(v, 3)))
            here = {h[0]: h for h in here if not (where == 36 and h[0] == 292 and abs(h[1] - .516) < .006 and abs(h[2] - .503) < .003)}
            place = next(iter(here.values())) if len(here) == 1 else None
            if place is None or not any(o and o[0] == place[0] and abs(o[1] - place[1]) < NEAR and abs(o[2] - place[2]) < NEAR for o in found[where]):
                found[where].append(place)
        return found

    journal, home = {}, {r['ID']: int(r['MapID']) for r in table('mop_JournalInstance')}
    for r in table('mop_JournalEncounter'):
        where = home.get(r['JournalInstanceID'])
        if int(r['UiMapID']) in regions.get(where, {}):
            journal[where, r['Name_lang']] = (int(r['UiMapID']), round(float(r['Map_0']), 3), round(float(r['Map_1']), 3))
    entries = defaultdict(list)
    for entry, r in enemies.items():
        entries[r['Name']].append(entry)
    bosses, missing = defaultdict(dict), []
    for r in table('fvr_DungeonEncounter'):
        where, name = int(r['MapID']), r['Name_lang']
        if where not in instances or not regions.get(where) or name in bosses[where]:
            continue
        places = []
        # The spawn points of the classic game come first: later versions have moved some bosses.
        for entry in entries.get(ALSO.get(name, name), ()):
            places += spots('enemy', entry, FLOOR.get(where, {}).get(name)).get(where, [])
        told = journal.get((where, name))
        if told and places == [None]:  # the journal knows the floor, the spawn point the place on it
            places = [p for e in entries.get(name, ()) for p in spots('enemy', e, told[0]).get(where, []) if p]
        if told and (len(places) != 1 or places[0] is None):
            places = [told]
        if places and None not in places and len(places) <= MOST:
            bosses[where][name] = places
        else:
            missing.append((where, name, len(places)))

    # What a quest asks for
    all_items = {r['entry']: r for r in rows('item_template')}
    asked = {q[f'ReqItemId{i}'] for q in rows('quest_template') for i in range(1, 5)}
    quest_items = {i for i, r in all_items.items() if r['class'] == '12'}
    # What lies in chests and the like counts for everything that is no trade good, but does not make it a quest of that dungeon.
    chests = {i for i in asked - quest_items if i in all_items and (all_items[i]['class'] not in ('0', '3', '5', '7') or all_items[i]['bonding'] in ('4', '5'))}
    # An item to use: the spell knows its target, or the kind of place where it works.
    works = defaultdict(set)
    for r in rows('spell_script_target'):
        if r['type'] in ('0', '1'):
            works[r['entry']].add(('enemy' if r['type'] == '1' else 'thing', r['targetEntry']))
    focus = defaultdict(set)
    for entry, r in things.items():
        if r['type'] == '8':
            focus[r['data0']].add(('thing', entry))
    # Fires, anvils and the like stand everywhere: only a place that is found in one or two maps tells something.
    focus = {k: v for k, v in focus.items() if len({p[0] for one in v for p in at.get(one, ())}) <= 2}
    for r in rows('spell_template'):
        if r['RequiresSpellFocus'] in focus:
            works[r['Id']] |= focus[r['RequiresSpellFocus']]
    # Who takes a quest back, and places that have only to be reached
    ends, reach = defaultdict(set), defaultdict(list)
    for kind, name in (('enemy', 'creature_involvedrelation'), ('thing', 'gameobject_involvedrelation')):
        for r in rows(name):
            ends[r['quest']].add((kind, r['id']))
    triggers = {r['ID']: r for r in table('fvr_AreaTrigger')}
    for r in rows('areatrigger_involvedrelation'):
        t = triggers.get(r['id'])
        if t and int(t['ContinentID']) in instances:
            reach[r['quest']].append(('place', r['id']))
            at['place', r['id']].append((int(t['ContinentID']), *(float(t[f'Pos_{k}']) for k in range(3))))
    drops, lies = defaultdict(set), defaultdict(set)
    for kind, name, key, base in (('enemy', 'creature_loot_template', 'LootId', enemies), ('thing', 'gameobject_loot_template', 'data1', things)):
        by = defaultdict(set)
        for entry, r in base.items():
            if kind == 'enemy' or r['type'] in ('3', '25'):
                by[r[key]].add(entry)
        for r in rows(name):
            if r['item'] in quest_items or r['ChanceOrQuestChance'].startswith('-'):
                for entry in by.get(r['entry'], ()):
                    drops[r['item']].add((kind, entry))
            elif r['item'] in chests:
                for entry in by.get(r['entry'], ()):
                    lies[r['item']].add((kind, entry))
    areas = {r['AreaTableID']: number_ for number_, r in instances.items() if r['AreaTableID'] != '0'}
    quests, areas_of, ends_of = defaultdict(dict), defaultdict(dict), defaultdict(dict)
    items = {i: r['name'] for i, r in all_items.items()}

    def groups(places):
        """Marks for enemies all over the dungeon, the largest group first"""
        size = GROUP
        while True:
            marks = []
            for p in places:
                near = next((m for m in marks if m[0] == p[0] and abs(m[1] / m[3] - p[1]) < size and abs(m[2] / m[3] - p[2]) < size), None)
                if near:
                    near[1:] = [near[1] + p[1], near[2] + p[2], near[3] + 1]
                else:
                    marks.append([*p, 1])
            if len(marks) <= DOTS:
                return [(m[0], m[1] / m[3], m[2] / m[3]) for m in sorted(marks, key=lambda m: -m[3])]
            size *= 1.3
    for q in rows('quest_template'):
        if not q['Title'].strip() or q['Title'].startswith(('<', 'zz', 'REUSE')):
            continue
        targets, more_ = [], []  # more_: only where the quest belongs anyway
        for i in range(1, 5):
            who, item = int(q[f'ReqCreatureOrGOId{i}'] or 0), q[f'ReqItemId{i}']
            if who:
                targets.append((None, {('enemy' if who > 0 else 'thing', str(abs(who)))}))
            if item != '0':
                targets.append((items.get(item), drops.get(item, set())))
                if item in lies and item not in drops:
                    more_.append((items.get(item), lies[item]))
        for i in {q['SrcItemId'], *(q[f'ReqItemId{i}'] for i in range(1, 5))} & all_items.keys():
            for k in range(1, 6):
                used = works.get(all_items[i][f'spellid_{k}'])
                if used:
                    more_.append((None, used))
        targets += [(None, {one}) for one in reach[q['entry']]]
        found = defaultdict(list)
        if q['ZoneOrSort'] in areas:
            found[areas[q['ZoneOrSort']]] = []
        wide = defaultdict(list)
        for number_, (item, target) in enumerate(targets + more_):
            here = defaultdict(list)
            for kind, entry in sorted(target):
                name = 'Place to reach' if kind == 'place' else enemies[entry]['Name'] if kind == 'enemy' and entry in enemies else things[entry]['name'] if entry in things else None
                if name and any(word in name for word in ('Trigger', 'Focus', 'Doodad', 'DND')):
                    name = 'Place to use'  # a name that no player ever sees
                for where, places in spots(kind, entry).items():
                    here[where].append((name, places))
            for where, list_ in here.items():
                if number_ >= len(targets) and where not in found:
                    continue
                found[where] += []  # it belongs there even if the target is everywhere
                boss = [n for n, _ in list_ if n in bosses[where]]
                total = sum(len(p) for _, p in list_)
                if boss and len(list_) <= 2:
                    found[where] += boss
                elif total <= MOST and all(None not in p for _, p in list_):
                    for n, places in list_:
                        for p in places:
                            if not any(o[0] == n and o[1] == p[0] and abs(o[2] - p[1]) < GROUP and abs(o[3] - p[2]) < GROUP for o in found[where] if not isinstance(o, str)):
                                found[where].append((n, *p))
                else:
                    known = [p for _, places in list_ for p in places if p]
                    if known and (item or list_[0][0]):
                        wide[where].append((item or list_[0][0], groups(known)))
        for kind, entry in sorted(ends[q['entry']]):
            for where, places in spots(kind, entry).items():
                if where not in found:
                    continue
                name = (enemies.get(entry, {}).get('Name') if kind == 'enemy' else things.get(entry, {}).get('name'))
                if name and None not in places and len(places) <= 2:
                    ends_of[where].setdefault(int(q['entry']), []).extend((name, *p) for p in places)
        for where, list_ in found.items():
            if where in instances:
                quests[where][int(q['entry'])] = list(dict.fromkeys(list_))
                if wide[where]:
                    areas_of[where][int(q['entry'])] = wide[where]

    out = ['-- Made by tools/dungeons.py. The maps of the dungeons (pictures of the game by their numbers, 4 x 3 of them), where the bosses',
           '-- stand and which quests lead there. A place: floor, from the left, from the top. More than one: the enemy stands at one of them.',
           '--   quests[id] = what it needs: the name of a boss, or a name and a place. Nothing: everywhere, or not known.',
           '--   ends[id] = who takes the quest back inside.',
           '--   areas[id] = what many enemies all over the dungeon have or are: a name and the places where they stand, the largest group first.',
           'local _, ns = ...', '', 'ns.DungeonMaps = {']
    for where in sorted(set(bosses) | set(quests)):
        floors = sorted(regions.get(where, {}))
        index = {ui: i + 1 for i, ui in enumerate(floors)}
        place = lambda p: f'{index[p[0]]}, {number(p[1])}, {number(p[2])}'
        out.append(f'    [{where}] = {{ -- {instances[where]["MapName_lang"]}')
        if floors:
            out.append('        floors = {')
            for ui in floors:
                picture = tiles[arts[str(ui)]]
                name = f'name = {lua(names[str(ui)])}, ' if str(ui) in names and len(floors) > 1 else ''
                out.append(f'            {{ {name}{", ".join(str(picture[i]) for i in range(12))} }},')
            out.append('        },')
        if bosses[where]:
            out.append('        bosses = {')
            for name, places in bosses[where].items():
                out.append(f'            [{lua(name)}] = {{ {", ".join("{ " + place(p) + " }" for p in places)} }},')
            out.append('        },')
        if quests[where]:
            out.append('        quests = {')
            for id_, list_ in sorted(quests[where].items()):
                parts = [lua(p) if isinstance(p, str) else f'{{ {lua(p[0])}, {place(p[1:])} }}' for p in list_]
                out.append(f'            [{id_}] = {{ {", ".join(parts)} }},' if parts else f'            [{id_}] = {{}},')
            out.append('        },')
        if ends_of[where]:
            out.append('        ends = {')
            for id_, list_ in sorted(ends_of[where].items()):
                out.append(f'            [{id_}] = {{ {", ".join("{ " + lua(p[0]) + ", " + place(p[1:]) + " }" for p in list_)} }},')
            out.append('        },')
        if areas_of[where]:
            out.append('        areas = {')
            for id_, list_ in sorted(areas_of[where].items()):
                out.append(f'            [{id_}] = {{ {", ".join("{ " + lua(n) + ", " + ", ".join(place(p) for p in marks) + " }" for n, marks in list_)} }},')
            out.append('        },')
        out.append('    },')
    out.append('}')
    OUT.write_text('\n'.join(out) + '\n', encoding='utf8', newline='\n')
    print(f'{len(out)} lines, {sum(map(len, bosses.values()))} bosses, {sum(map(len, quests.values()))} quests')
    print('without a place:', missing)


main(Path(sys.argv[1]))
