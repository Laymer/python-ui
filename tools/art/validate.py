"""Check theme registration, files, formats, geometry, contrast and distinctness. Exit code 1 on failure."""
import itertools
import re
import struct
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from lupa import lua51
import monsters
import homeward
import weather
import resources
import scene
from build import WORKERS
from pyart import dress, pad
from pyart.kit import KEYS, SIZES, lum
from pyart.render import over
from pyart.theme import HALF
from pyart.wrap import HH, HW, ICON, P, Q, Slot, Window

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parents[2] / 'PythonUI')
SPECS = dict(WARRIOR='ARMS FURY PROTECTION', PALADIN='HOLY PROTECTION RETRIBUTION', HUNTER='BEASTMASTERY MARKSMANSHIP SURVIVAL',
             ROGUE='ASSASSINATION COMBAT SUBTLETY', PRIEST='DISCIPLINE HOLY SHADOW', SHAMAN='ELEMENTAL ENHANCEMENT RESTORATION',
             MAGE='ARCANE FIRE FROST', WARLOCK='AFFLICTION DEMONOLOGY DESTRUCTION', DRUID='BALANCE FERAL RESTORATION')
COLOR = .045  # .06 until 3.0. The bright looks were calmed by up to a quarter since, and differences shrink with the light
SHARED = ('Halo', 'DragonGlow', 'BarsGap', 'BarsFade', 'PadGround', 'ButtonDepth', 'SmokeFill', 'BarGlow', 'QuestChevron', 'QuestNumber', 'QuestMark', 'QuestBar', 'QuestGround', 'MapStop', 'MapDot', 'MapGate', 'MapPlate', 'MapSigns', 'MapBar', 'RaidRing', 'RaidSigns', 'DriftSmoke', 'DriftFog', 'AirMask', 'RingFade') + tuple(f'Sign{n}' for n in homeward.OPENINGS) + tuple(f'Fold{n}' for n in homeward.FOLDS if n != 'Hearth')
STYLE = {'smoke', 'speed', 'sway', 'low', 'high', 'seconds', 'sigils', 'motes', 'add'}
PREFIX = 'Interface\\AddOns\\PythonUI\\'


def decode(p):
    """Independent TGA reader (the files are written by Pillow)."""
    b = p.read_bytes()
    w, h, bpp, desc = struct.unpack('<HHBB', b[12:18])
    assert b[2] in (2, 10) and bpp == 32 and desc & 15 == 8, 'not a 32-bit TGA with alpha'
    i, n, out, c = 18 + b[0], w * h, [], 0
    if b[2] == 2:
        out = [b[i:i + n * 4]]
    else:
        while c < n:
            m = (b[i] & 127) + 1
            if b[i] & 128:
                out.append(b[i + 1:i + 5] * m)
                i += 5
            else:
                out.append(b[i + 1:i + 1 + 4 * m])
                i += 1 + 4 * m
            c += m
        assert c == n, 'bad RLE length'
    a = np.frombuffer(b''.join(out), np.uint8).reshape(h, w, 4)[:, :, [2, 1, 0, 3]] / 255
    return a if desc & 32 else a[::-1]


def seam(a, period):
    # Compare six samples across both cuts. Vertical repeats are fractional.
    near = a.shape[1] / 2 - period / 2 + np.arange(-3, 3)

    def sample(x):
        j = np.floor(x).astype(int)
        return a[:, j] + (a[:, j + 1] - a[:, j]) * (x - j)[None, :, None]

    return np.abs(sample(near + period) - sample(near)).mean()


def reach(a, ring):
    """The area of the art around the portrait, in square units of the screen."""
    return (a[..., 3] > .4).sum() * (136 * ring / len(a)) ** 2


def check(item):
    (tok, key), theme = item
    err, A = [], {}
    new, ring = key != 'DEFAULT', theme['style'].get('ring', 1)  # the 2.0 art of the specializations
    for k in KEYS + (('minimapCrest', 'portraitSmall') if new else ()):
        rel = theme['textures'][k]
        p = ROOT / rel[len(PREFIX):].replace('\\', '/')
        try:
            A[k] = decode(p)
        except Exception as e:
            err.append(f'{k}: {e}')
            continue
        if A[k].shape[:2] != ((512, 512) if new and k in ('portraitRing', 'minimapCrest') else (256, 256) if k == 'portraitSmall' else SIZES[k][::-1]):
            err.append(f'{k}: size {A[k].shape}')
        if A[k][..., 3].max() < .3 and not (new and k == 'minimapCrown'):  # one ring and the crest, no second ring behind it
            err.append(f'{k}: almost empty')
    if err:
        return tok, key, err, None
    y, x = np.mgrid[0:128, 0:128] - 63.5
    m, mn = np.maximum(abs(x), abs(y)), np.minimum(abs(x), abs(y))
    b = A['buttonBorder'][..., 3]
    square = b > .4
    if b[m < HALF].any():
        err.append('buttonBorder covers the icon')
    if (b[(m > HALF + 9.5) & (mn < 28)] > .05).any():
        err.append('solid rim is too wide to leave a gap')
    y, x = np.mgrid[0:512, 0:512] - 255.5
    r = np.hypot(x, y)
    for k in ('minimapRing', 'minimapOrnament'):
        if A[k][..., 3][r < 184].any():
            err.append(k + ' covers the map')
        e = A[k][..., 3]
        if max((v > .5).sum() for v in (e[0], e[-1], e[:, 0], e[:, -1])) > 12:
            err.append(k + ' is cut off at the edge')
    for k, g in (('barPlate', 32), ('windowPanel', 48), ('frameBorder', 48)):
        a = A[k] * np.dstack([A[k][..., 3:]] * 3 + [np.ones_like(A[k][..., 3:])])
        h, w = a.shape[:2]
        d = max(np.ptp(a[:g, g:w - g], 1).max(), np.ptp(a[h - g:, g:w - g], 1).max(), np.ptp(a[g:h - g, :g], 0).max(), np.ptp(a[g:h - g, w - g:], 0).max())
        if d > .02:
            err.append(f'{k}: edge changes along its stretch direction ({d:.2f})')
    if new:  # the ring of small unit frames ends before the next frame of the group begins
        y, x = np.mgrid[:256, :256] - 127.5
        e, d = A['portraitSmall'][..., 3], np.hypot(x, y) * 288 / 256
        if e[d > 136].max() > .05 or e[d < 86].any() or (e[(d > 91) & (d < 98)] < .5).any():
            err.append('portraitSmall does not fit between its neighbors')
    # Wraparound bar: icons stay clear, nothing is cut off, the repeating middle has no seam.
    y, x = np.mgrid[0:512, 0:1024] + .5
    inside = np.maximum(abs(x - 512) - HW, abs(y - 256) - HH) < -ICON - 1
    if A['barFront'][..., 3][inside].any():
        err.append('barFront covers the icons')
    for k in ('barBack', 'barFront'):
        a = A[k]
        e = a[..., 3]
        if max(v.max() for v in (e[0], e[-1], e[:, 0], e[:, -1])) > .2:
            err.append(k + ' is cut off at the edge')
        a = a[..., :3] * a[..., 3:]
        for direction, d in (('horizontal', seam(a, P)), ('vertical', seam(a.transpose(1, 0, 2), Q))):
            if d > .02:
                err.append(f'{k}: visible {direction} seam between repeats ({d:.3f})')
    # Smoke: both rows end softly, repeat sideways and are thick enough to be seen moving.
    a = A['barSmoke'][..., :3] * A['barSmoke'][..., 3:]
    if A['barSmoke'][..., 3][[0, 127, 128, 255]].max() > .02:
        err.append('barSmoke is cut off')
    if abs(a[:, 0] - a[:, -1]).mean() > 1.6 * abs(a[:, 1:] - a[:, :-1]).mean() + .004:
        err.append('barSmoke: visible seam between repeats')
    for row in (0, 128):
        s = A['barSmoke'][row + 30:row + 110, :, 3]
        # Smoke by how thick it is; snow, arrows and lightning are thin, but clear.
        if s.max() < .3 or s.mean() < .02 and (s > .3).mean() < .004:
            err.append(f'barSmoke row {row // 128} is too faint ({s.mean():.2f}, {s.std():.2f})')
    y, x = np.mgrid[0:256, 0:256] - 127.5
    q = np.hypot(x, y) * 2
    s = A['minimapSmoke'][..., 3]
    if s[q < 182].any() or s[q > 253].any():
        err.append('minimapSmoke covers the map or is cut off')
    # Outer minimap art and portrait ring: the middle stays clear, nothing is cut off.
    for k, clear in (('minimapCrown', 174), ('minimapSigils', 88), ('portraitRing', 58 * A['portraitRing'].shape[0] / 256 / ring)):
        e = A[k][..., 3]
        y, x = np.mgrid[0:e.shape[0], 0:e.shape[1]] - (e.shape[0] - 1) / 2
        if (e[np.hypot(x, y) < clear] > .05).any():
            err.append(k + ' covers the middle')
        if max(v.max() for v in (e[0], e[-1], e[:, 0], e[:, -1])) > .2:
            err.append(k + ' is cut off at the edge')
    if new:  # the same at level 1, 20 and 40: smaller, but never bare (sources/2.0/grow)
        steps = [reach(A['portraitRing'], ring)]
        for level, n, fit in ((40, None, 1.324), (20, 256, 1.324 * 448 / 512), (1, 256, 1.324 * 448 / 512)):
            a = decode(ROOT / theme['textures']['portraitRing'][len(PREFIX):].replace('\\', '/').replace('.tga', f'{level}.tga'))
            n = n or a.shape[0]
            d = np.hypot(*(np.mgrid[:n, :n] - (n - 1) / 2)) * 136 * fit / n  # in units
            e = a[..., 3]
            if a.shape[:2] != (n, n) or n not in (256, 512) or (e[d < 29.8] > .05).any() or (e[(d > 32.2) & (d < 35)] < .5).any() or max(e[0].max(), e[-1].max(), e[:, 0].max(), e[:, -1].max()) > .2:
                err.append(f'portraitRing{level}: wrong size, not closed or over the portrait')
            steps.append(reach(a, fit))
            if decode(ROOT / theme['textures']['portraitDress'][len(PREFIX):].replace('\\', '/').replace('.tga', f'{level}.tga')).shape[:2] != (256, 256):
                err.append(f'portraitDress{level}: wrong size')
        for level in ('', 1, 20, 40):  # the mask for what lies in front of the dragon: clear at its edge, it would smear there
            e = decode(ROOT / theme['textures']['portraitRing'][len(PREFIX):].replace('\\', '/').replace('PortraitRing.tga', f'PortraitClasp{level}.tga'))[..., 3]
            if e.shape != (256, 256) or max(v.max() for v in (e[0], e[-1], e[:, 0], e[:, -1])) > 0 or not .004 < (e > .5).mean() < .2:
                err.append(f'portraitClasp{level}: wrong size, not closed or empty')
        if not all(a > b for a, b in zip(steps, steps[1:])):
            err.append('the ring around the portrait does not grow: ' + ', '.join(f'{v:.0f}' for v in steps))
    # Decorations of the player's dragon: the face, the name and the bars stay clear.
    e = A['portraitDress'][..., 3]
    y, x = np.mgrid[0:256, 0:256] + .5 - dress.OFFSET
    claw = (x > 97) & (x < 128) & (y > 27) & (y < 53)
    if e[(np.hypot(x - dress.FACE[0], y - dress.FACE[1]) < dress.CLEAR) & ~claw].any() or e[(x > 161) & (y > 48) & (y < 139)].any():
        err.append('portraitDress covers the portrait or the bars')
    if max(v.max() for v in (e[0], e[-1], e[:, 0], e[:, -1])) > .2:
        err.append('portraitDress is cut off at the edge')
    if (e > .3).mean() < .06:
        err.append('portraitDress is almost empty')
    e = A['windowCrest'][..., 3]
    if max(v.max() for v in (e[0], e[-1], e[:, 0], e[:, -1])) > .2 or (e > .5).mean() < .12:
        err.append('windowCrest is cut off or almost empty')
    # Around the windows: free inside, nothing cut off, the middle of each side repeats without a seam.
    a, e = A['windowWrap'], A['windowWrap'][..., 3]
    y, x = np.mgrid[0:512, 0:512] + .5 - 256
    if e[np.maximum(abs(x), abs(y)) < Window.HW - Window.IN - 1].any():
        err.append('windowWrap reaches into the window')
    if max(v.max() for v in (e[0], e[-1], e[:, 0], e[:, -1])) > .2:
        err.append('windowWrap is cut off at the edge')
    p = a[..., :3] * a[..., 3:]
    if (d := max(seam(p, 256), seam(p.transpose(1, 0, 2), 256))) > .02:
        err.append(f'windowWrap: visible seam between repeats ({d:.3f})')
    # Around gear slots and tabs: the icon stays clear except for its very corners, all four sides are closed.
    e, h = A['slotFrame'][..., 3], Slot.HW / 2
    y, x = np.mgrid[0:256, 0:256] + .5 - 128
    m, mn = np.maximum(abs(x), abs(y)), np.minimum(abs(x), abs(y))
    if e[(m < h - 14) | (m < h - 6) & (mn < h - 26)].any():
        err.append('slotFrame covers the icon')
    if (e.max(1, where=(abs(x) > h - 5) & (abs(x) < h + 8) & (x > 0), initial=0)[56:200] < .5).any() or (e.max(0, where=(abs(y) > h - 5) & (abs(y) < h + 8) & (y > 0), initial=0)[56:200] < .5).any():
        err.append('slotFrame has gaps')
    if max(v.max() for v in (e[0], e[-1], e[:, 0], e[:, -1])) > .2 or e[abs(y) > h + Slot.NEAR / 2 + 1].any():
        err.append('slotFrame reaches too far')
    e = A['minimapFlanks'][..., 3]
    if max(e[0].max(), e[-1].max(), e[:, 0].max(), e[:, -1].max(), e[:, 254:258].max()) > .2:
        err.append('minimapFlanks is cut off at the edge')
    # Controller bars: the buttons stay clear, nothing is cut off, the edging is all around.
    e = A['padWrap'][..., 3]
    y, x = np.mgrid[0:pad.SIZE[1], 0:pad.SIZE[0]] + .5
    x, y = (x / pad.SIZE[0] - .5) * pad.COVER[0], (y / pad.SIZE[1] - .5) * pad.COVER[1]
    for cx, cy in pad.SQUARES + pad.CIRCLES:
        if e[np.hypot(x - cx, y - cy) < 13].max() > .05:
            err.append('padWrap covers a button')
    if max(v.max() for v in (e[0], e[-1], e[:, 0], e[:, -1])) > .2:
        err.append('padWrap is cut off at the edge')
    pts = pad.outline()[0]
    u, v = (pts[:, 0] / pad.COVER[0] + .5) * pad.SIZE[0], (pts[:, 1] / pad.COVER[1] + .5) * pad.SIZE[1]
    near = np.max([e[np.clip(v + j, 0, 255).astype(int), np.clip(u + i, 0, 511).astype(int)] for i in range(-9, 10, 3) for j in range(-9, 10, 3)], 0)
    if (near > .3).mean() < .9:
        err.append(f'padWrap has gaps ({(near > .3).mean():.2f})')
    b = A['padButton'][:, :128, 3]
    y, x = np.mgrid[0:128, 0:128] - 63.5
    if b[np.hypot(x, y) < HALF - 1].any() or b[np.hypot(x, y) > 67].mean() > .08 or b[(np.hypot(x, y) > HALF) & (np.hypot(x, y) < HALF + 6)].mean() < .3:
        err.append('padButton is not a round frame')
    if A['frameBorder'][64:192, 64:192, 3].max() > .05:
        err.append('frameBorder is not hollow')
    # Every hollow frame has to touch what it surrounds: PythonUI/Skins/Aura.lua counts on this edge.
    inner = np.nonzero(A['frameBorder'][128, :128, 3] > .3)[0].max() + theme['style'].get('rim', 0)
    if inner != 39:
        err.append(f'frameBorder: rim ends at {inner}, not at 39')
    if A['frameBorder'].shape[:2] != (256, 256):  # cut into pieces by Aura.lua
        err.append('frameBorder: wrong size')
    if A['barCaps'][..., 3][:, 236 + ICON + 1:512 - 236 - ICON - 1].any():
        err.append('barCaps covers the icons')
    if tok == 'WARRIOR' and key != 'DEFAULT':
        # Composite in minimap ring coordinates, including each flank atlas cell.
        y, x = np.mgrid[:256, :256] - 127.5
        for side, cell in zip((-1, 1), np.hsplit(A['minimapFlanks'], 2)):
            d = np.hypot(x * 2 * scene.FLANK + side * 512 * scene.FLANK_X, y * 2 * scene.FLANK)
            if cell[..., 3][d < 184].any():
                err.append('minimapFlanks covers the map')
        for k, distance, opening in (
            ('minimapRing', r, 184),
            ('minimapCrown', r * scene.CROWN, 184), ('minimapSigils', q * scene.CROWN, 184),
            ('minimapSmoke', q, 184),
        ):
            alpha = A[k][..., 3]
            if alpha[distance < opening].any():
                err.append(f'{k}: overlap inside the final opening')
            if k in ('portraitRing', 'minimapRing') and (alpha[(distance >= opening + 2) & (distance < opening + 7)] < .5).any():
                err.append(f'{k}: gap in the reconstructed rim')
        for k in ('barCaps', 'minimapFlanks', 'padButton'):
            mid = A[k].shape[1] // 2
            if A[k][:, mid - 1:mid + 1, 3].any():
                err.append(f'{k}: alpha crosses atlas boundary')
    t = lum(np.array(theme['colors']['text'][:3]))
    con = min((t + .05) / (lum(z[..., :3] * z[..., 3:] + (1 - z[..., 3:])).max() + .05)
              for z in (A['windowPanel'][52:204, 52:204], A['windowHeader'][22:42, 80:432]))
    names = lum(np.array(theme['colors']['glow'][:3]))  # stat names in the window
    z = A['windowPanel'][52:204, 52:204]
    accent = (names + .05) / (lum(z[..., :3] * z[..., 3:] + (1 - z[..., 3:])).max() + .05)
    if accent < 4.5:
        err.append(f'glow text contrast {accent:.1f}')
    if con < 4.5:
        err.append(f'text contrast {con:.1f}')
    ring = np.maximum(A['minimapRing'][..., 3], A['minimapOrnament'][..., 3]) > .4
    small = lambda c: (c[..., :3] * c[..., 3:] + .3 * (1 - c[..., 3:])).reshape(64, c.shape[0] // 64, 64, c.shape[1] // 64, 3).mean((1, 3))
    # Keep the original round-outline/square-color test and compare each
    # actual frame independently. Controller glow is in the right atlas cell.
    button = small(A['buttonBorder'])
    looks = (
        (ring & (r > 208), small(over(A['minimapOrnament'], A['minimapRing']))),
        (b > .4, button),
        (square, button),
        (b > .4, small(A['padButton'][:, :128])),
    )
    return tok, key, err, (looks, con)


def check_monsters(rt, bad):
    """The looks of enemies in the target frame. Returns their own files."""
    look = lambda v: {k: look(x) for k, x in v.items()} if lua51.lua_type(v) == 'table' else v
    ns = rt.eval('{}')
    rt.eval('function(s) return assert(loadstring(s)) end')((ROOT / 'Skins/MonsterThemes.lua').read_text())('PythonUI', ns)
    themes, own = look(ns.MonsterThemes), set()
    if set(themes) != set(monsters.LOOKS):
        bad.append(f'wrong monster looks: {sorted(set(themes) ^ set(monsters.LOOKS))}')
    for key, theme in themes.items():
        if set(theme['style']) - {'rim', 'ring'} != STYLE or not {'portraitRing', 'portraitSmall', 'frameBorder', 'minimapFlanks'} <= set(theme['textures']):
            bad.append(f'{key}: wrong fields')
            continue
        A = {}
        for k, path in theme['textures'].items():
            file = path[len(PREFIX):].replace('\\', '/')
            if file.startswith('Media/Monsters/'):
                own.add(file)
            try:
                A[k] = decode(ROOT / file)
            except Exception as e:
                bad.append(f'{key}/{k}: {e}')
                continue
            if A[k].shape[:2] != monsters.SIZES[k][::-1]:
                bad.append(f'{key}/{k}: size {A[k].shape}')
            e = A[k][..., 3]
            if e.max() < .3:
                bad.append(f'{key}/{k}: almost empty')
            if k in ('portraitRing', 'minimapFlanks') and max(v.max() for v in (e[0], e[-1], e[:, 0], e[:, -1])) > .2:
                bad.append(f'{key}/{k} is cut off at the edge')
        if len(A) < len(theme['textures']):
            continue
        e = A['portraitRing'][..., 3]
        y, x = np.mgrid[0:e.shape[0], 0:e.shape[1]] - (e.shape[0] - 1) / 2
        if (e[np.hypot(x, y) < 87] > .05).any() or theme['style'].get('ring') != 1.324:
            bad.append(f'{key}: portraitRing covers the portrait')
        e = A['frameBorder'][..., 3]
        if e[64:192, 64:192].max() > .05:
            bad.append(f'{key}: frameBorder is not hollow')
        inner = np.nonzero(e[128, :128] > .3)[0].max() + theme['style'].get('rim', 0)
        if inner != 39:
            bad.append(f'{key}: rim ends at {inner}, not at 39')
    return own


def main():
    bad, reg = [], {}
    rt = lua51.LuaRuntime(unpack_returned_tuples=True)
    conv = lambda v: ({k: conv(x) for k, x in v.items()} if lua51.lua_type(v) == 'table' else v)
    ns = rt.eval('{Themes={}}')

    def register(_, c, s, t):
        if (c, s) in reg:
            bad.append(f'{c}/{s} registered twice')
        t = conv(t)
        t['colors'] = {k: [v.get(i) for i in range(1, 5)] for k, v in t['colors'].items()}
        reg[c, s] = t
    ns.Themes.Register = register
    xml = (ROOT / 'Themes/Themes.xml').read_text()
    files = [l.split('"')[1] for l in xml.splitlines() if '<Script' in l]
    if set(files) != {p.name for p in (ROOT / 'Themes').glob('*.lua')}:
        bad.append('Themes.xml does not match the Lua files')
    for f in files:
        rt.eval('function(s, n) return assert(loadstring(s, n)) end')((ROOT / 'Themes' / f).read_text(), f)('PythonUI', ns)
    want = {(c, s) for c, v in SPECS.items() for s in v.split() + ['DEFAULT']}
    if set(reg) != want:
        bad.append(f'wrong theme set: {set(reg) ^ want}')
    used = set()
    for (c, s), t in reg.items():
        if set(t) != {'name', 'colors', 'textures', 'style'} or set(t['style']) - {'rim', 'ring', 'reach'} != (STYLE if s == 'DEFAULT' else STYLE | {'pulse', 'beat'}) or set(t['textures']) != set(KEYS) | ({'minimapCrest', 'portraitSmall'} if s != 'DEFAULT' else set()) or set(t['colors']) != {'primary', 'secondary', 'accent', 'text', 'glow'}:
            bad.append(f'{c}/{s}: wrong fields')
        if any(v is None or not 0 <= v <= 1 for q in t['colors'].values() for v in q):
            bad.append(f'{c}/{s}: bad color')
        if not all(v.startswith(PREFIX) for v in t['textures'].values()):
            bad.append(f'{c}/{s}: bad path')
        for field, path in t['textures'].items():
            file = field[0].upper() + field[1:] + '.tga'
            if path != PREFIX + f'Media\\{c.title()}\\{s.title()}\\{file}':
                bad.append(f'{c}/{s}: wrong texture for {field}')
            used.add(path[len(PREFIX):].replace('\\', '/'))
    have = {p.relative_to(ROOT).as_posix() for p in (ROOT / 'Media').rglob('*') if p.is_file()}
    have -= (common := {p for p in have if p.startswith('Media/Shared/')})
    if common != {f'Media/Shared/{k}.tga' for k in SHARED} | {f'Media/Shared/Air{k}.blp' for k in weather.NAMES} | {'Media/Shared/FoldHearth.blp'}:
        bad.append(f'wrong shared files: {sorted(common)}')
    for name in weather.NAMES:  # the air of the hearthstone effect: BLP2 with DXT, without a cut at its edge
        image = weather.opened(ROOT / f'Media/Shared/Air{name}.blp')
        a, wide = np.asarray(image) / 255, 2048 if name == 'Fire' else 1024 if name in ('SmokeLight', 'FogLight', 'Snow', 'Things') else 512
        if image.size != (wide, wide // 2 if name == 'Things' else wide) or a[..., :3].max() * a[..., 3].max() < .4:
            bad.append(f'Air{name}: wrong size, or empty')
        if name[:3] in ('Smo', 'Fog') and max(a[0, :, 3].max(), a[-1, :, 3].max(), a[:, 0, 3].max(), a[:, -1, 3].max(), a[wide // 2, wide // 2, 3]) > .02:
            bad.append(f'Air{name}: cut off at its edge, or closed in the middle')
    for file in common:
        if file.endswith('.blp'):
            continue
        smoke = file.endswith('/SmokeFill.tga')
        gap = file.endswith(('/BarsGap.tga', '/BarsFade.tga'))  # solid at its edge, which goes on outside, and clear inside
        shape = Path(file).name.startswith('Sign')  # of the hearthstone effect: light, and nothing goes on outside
        portal = Path(file).name.startswith('Fold')  # clear in the middle, and nothing or the plain dark goes on outside
        expected = (512, 512, 4) if shape or '/Drift' in file else (128, 256, 4) if file.endswith('/AirMask.tga') else (2048, 2048, 4) if 'FoldRunes' in file else (64, 512, 4) if file.endswith('/BarGlow.tga') else (32, 128, 4) if file.endswith('/QuestBar.tga') else (64, 64, 4) if file.endswith(('/MapDot.tga', '/MapPlate.tga')) else (128, 128, 4) if '/Quest' in file or '/Map' in file or '/Raid' in file else (64, 128, 4) if gap else (128 if smoke else 256, 512 if smoke or file.endswith(('/PadGround.tga', '/ButtonDepth.tga')) else 256, 4)
        if decode(ROOT / file).shape != expected:
            bad.append(f'{file}: wrong size')
        elif shape:
            e = decode(ROOT / file)[..., 3]
            if max(e[0].max(), e[-1].max(), e[:, 0].max(), e[:, -1].max()) > .02 or e.max() < .6:
                bad.append(f'{file}: cut off at its edge, or empty')
        elif portal:
            e = decode(ROOT / file)[..., 3]
            n, edge = len(e) // 2, np.concatenate([e[0], e[-1], e[:, 0], e[:, -1]])
            middle = e[np.hypot(*(np.mgrid[:2 * n, :2 * n] + .5 - n)) < .22 * n]  # it stays free
            if middle.any() or (edge.min() < .99 if 'Dark' in file else edge.max() > .05):
                bad.append(f'{file}: closed in the middle or wrong at its edge')
        elif gap:
            e = decode(ROOT / file)[..., 3]
            if min(e[0].min(), e[-1].min(), e[:, 0].min(), e[:, -1].min()) < 1 or e[(q := 4 if 'Gap' in file else 12):-q, q:-q].any():
                bad.append(f'{file}: not clear inside or open at its edge')
    haze = decode(ROOT / 'Media/Shared/SmokeFill.tga')[..., 3].astype(float)
    for axis in (0, 1):  # it repeats in the text bar: no larger step across the seam than anywhere inside
        steps = np.abs(np.roll(haze, -1, axis) - haze).max(1 - axis)
        if steps[-1] > steps[:-1].max():
            bad.append('SmokeFill: visible seam')
    own = {p for p in have if p.startswith('Media/Resources/')}
    have -= own
    if own != {f'Media/Resources/{n}.tga' for n in resources.JOBS}:
        bad.append(f'wrong resource files: {sorted(own)[:6]}')
    for name in resources.JOBS:
        a = decode(ROOT / f'Media/Resources/{name}.tga')
        e = a[..., 3]
        if a.shape[:2] != resources.size_of(name)[::-1] or e.max() < .3 or name.startswith('Power') and (e.max() > .6 or (e > .1).mean() < .1):
            bad.append(f'{name}: wrong size or strength')
        elif name.startswith('Cast_'):  # fills the whole bar
            if e.min() < .9:
                bad.append(f'{name} has holes')
        elif not name.startswith('Power'):
            cells = np.split(e, dict(Point=2, Totem=4).get(name[:5], 1), 1)
            if any(max(v.max() for v in (c[0], c[-1], c[:, 0], c[:, -1])) > .2 for c in cells):
                bad.append(f'{name} is cut off at the edge')
            y, x = np.mgrid[0:e.shape[0], 0:e.shape[0]] + .5 - e.shape[0] / 2
            if name == 'Totems' and any(c[np.hypot(x, y) < resources.OPEN / resources.TOTEM_UNITS * 128 - 1].any() for c in cells):
                bad.append('Totems covers the icon')
    enemies = {p for p in have if p.startswith('Media/Monsters/')}
    have -= enemies
    if (looks := check_monsters(rt, bad)) != enemies:
        bad.append(f'monster file mismatch: {sorted(looks ^ enemies)[:6]}')
    code = (ROOT / 'Skins/LivingData.lua').read_text('utf-8')  # eyelids and slow movements, only for specializations
    alive = {p for p in have if p.endswith(('/EyeLids.tga', '/Living.tga'))}
    have -= alive
    code_ = (ROOT / 'Skins/LivingPortraits.lua').read_text('utf-8')  # the same for the frames around the portrait
    figures = {p for p in have if p.endswith(('/PortraitLids.tga', '/PortraitLiving.tga', '/PortraitSway.tga'))}
    have -= figures
    if figures != set(re.findall(r'(?:lids|picture) = "Interface/AddOns/PythonUI/([^"]+)"', code_)):
        bad.append('wrong files for the frames around the portrait')
    young = {p for p in have if re.search(r'/Portrait(Ring|Dress)(1|20|40)\.tga$', p)}  # Themes.lua makes their names
    have -= young
    if len(young) != 27 * 6:
        bad.append(f'{len(young)} pictures for growing art')
    clasps = {p for p in have if re.search(r'/PortraitClasp(1|20|40)?\.tga$', p)}  # Skins/Portrait.lua puts these names together
    have -= clasps
    if len(clasps) != 27 * 4:
        bad.append(f'{len(clasps)} masks for the dragon')
    if alive != set(re.findall(r'(?:lids|picture) = "Interface/AddOns/PythonUI/([^"]+)"', code)) or len(alive) != 26:
        bad.append('wrong files for eyes and movement')
    for name in alive:
        a = decode(ROOT / name)
        e = a[..., 3]
        if a.shape[1] != 256 or a.shape[0] not in ((128, 256) if name.endswith('EyeLids.tga') else (128,)):
            bad.append(f'{name}: wrong size')
        for y in range(0, e.shape[0], 128):  # nothing of a neighbor shows at the edge of a part
            for x in (0, 128):
                c = e[y:y + 128, x:x + 128]
                if name.endswith('EyeLids.tga') and (max(c[0].max(), c[-1].max(), c[:, 0].max(), c[:, -1].max()) > 0 or c.max() < .9):
                    bad.append(f'{name}: a lid is cut off or missing')
    book = {p for p in have if p.startswith('Media/Legend/')}  # the pictures of Skins/LegendBook.lua, see tools/art/legend
    have -= book
    told = (ROOT / 'Skins/LegendData.lua').read_text('utf-8')
    want = set(re.findall(r'picture = "(\w+)"', told)) | {'Sign' + s for s in re.findall(r'sign = "(\w+)"', told)}
    want |= {'Card1', 'Card2', 'Card3', 'Card4', 'CardBack', 'Paper', 'Leather', 'Patch', 'Ribbon'}
    if book != {f'Media/Legend/{n}.blp' for n in want}:
        bad.append(f'wrong pictures for the book: {sorted(book ^ {f"Media/Legend/{n}.blp" for n in want})[:6]}')
    for name in book:
        head = (ROOT / name).read_bytes()[:20]
        w, h = int.from_bytes(head[12:16], 'little'), int.from_bytes(head[16:20], 'little')
        if head[:4] != b'BLP2' or w & w - 1 or h & h - 1 or not w or not h:
            bad.append(f'{name}: not a picture the game can read')
    if used != have:
        bad.append(f'file mismatch: {sorted(used ^ have)[:6]}')
    with ProcessPoolExecutor(WORKERS) as p:
        res = list(p.map(check, list(reg.items())))
    bad += [f'{c}/{s}: {e}' for c, s, er, _ in res for e in er]
    m = [(c + '/' + s, d[0]) for c, s, _, d in res if d and s != 'DEFAULT']
    iou = lambda a, b: (a & b).sum() / max(1, (a | b).sum())
    # Solid frames share much of their outline. Two themes are too similar when both the
    # outline and the colors (mean difference over the shared area, 0..1) are close.
    for i, lim, n in ((0, .55, 'ring'), (1, .85, 'button border'),
                      (2, .85, 'square button'), (3, .85, 'round button')):
        close = []
        for a, b in itertools.combinations(m, 2):
            (mask, p), (other, q) = a[1][i], b[1][i]
            shape = iou(mask, other)
            used = (abs(p - .3).max(2) > .02) | (abs(q - .3).max(2) > .02)
            if shape > lim:
                close.append((abs(p - q)[used].mean(), shape, a[0] + ' - ' + b[0]))
        if close:
            d, shape, pair = min(close)
            print(f'{n}: {len(close)} pairs with outline overlap over {lim}, closest in color {d:.3f} ({pair}), limit {COLOR}')
        bad += [f'{n} too similar, outline {v[1]:.3f}, color {v[0]:.3f}: {v[2]}' for v in sorted(close) if v[0] < COLOR]
    code = (ROOT / 'Skins/Gamepad.lua').read_text('utf-8')
    if f'COVER_X, COVER_Y = {pad.COVER[0]} / {pad.BAR[0]}, {pad.COVER[1]} / {pad.BAR[1]}\n' not in code:
        bad.append('Gamepad.lua and pyart/pad.py disagree on the size of the art')
    size = sum((ROOT / f).stat().st_size for f in have | common | enemies | own | alive | young | figures | book) / 1e6
    if size > 200:
        bad.append(f'{size:.1f} MB is over 200 MB')
    print(f'{len(reg)} themes, {len(have)} theme + {len(common)} shared + {len(enemies)} monster + {len(own)} resource + {len(book)} book textures, {size:.1f} MB, lowest text contrast {min(d[1] for *_, d in res if d):.1f}:1')
    print('\n'.join('FAIL ' + b for b in bad) or 'All checks passed.')
    return bool(bad)


if __name__ == '__main__':
    sys.exit(main())
