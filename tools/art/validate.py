"""Check theme registration, files, formats, geometry, contrast and distinctness. Exit code 1 on failure."""
import itertools
import struct
import sys
from multiprocessing import get_context
from pathlib import Path
import numpy as np
from lupa import lua51
from pyart.kit import KEYS, SIZES, lum

ROOT = Path(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).resolve().parents[2] / 'PythonUI')
SPECS = dict(WARRIOR='ARMS FURY PROTECTION', PALADIN='HOLY PROTECTION RETRIBUTION', HUNTER='BEASTMASTERY MARKSMANSHIP SURVIVAL',
             ROGUE='ASSASSINATION COMBAT SUBTLETY', PRIEST='DISCIPLINE HOLY SHADOW', SHAMAN='ELEMENTAL ENHANCEMENT RESTORATION',
             MAGE='ARCANE FIRE FROST', WARLOCK='AFFLICTION DEMONOLOGY DESTRUCTION', DRUID='BALANCE FERAL RESTORATION')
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


def check(item):
    (tok, key), theme = item
    err, A = [], {}
    for k in KEYS:
        rel = theme['textures'][k]
        p = ROOT / rel[len(PREFIX):].replace('\\', '/')
        try:
            A[k] = decode(p)
        except Exception as e:
            err.append(f'{k}: {e}')
            continue
        if A[k].shape[:2] != SIZES[k][::-1]:
            err.append(f'{k}: size {A[k].shape}')
        if A[k][..., 3].max() < .3:
            err.append(f'{k}: almost empty')
    if err:
        return tok, key, err, None
    y, x = np.mgrid[0:128, 0:128] - 63.5
    m, mn = np.maximum(abs(x), abs(y)), np.minimum(abs(x), abs(y))
    b = A['buttonBorder'][..., 3]
    if b[m < 44].any():
        err.append('buttonBorder covers the icon')
    if (b[(m > 52.5) & (mn < 24)] > .05).any():
        err.append('solid rim passes 8 px')
    y, x = np.mgrid[0:512, 0:512] - 255.5
    r = np.hypot(x, y)
    for k in ('minimapRing', 'minimapOrnament'):
        if A[k][..., 3][r < 184].any():
            err.append(k + ' covers the map')
        e = A[k][..., 3]
        if max((v > .5).sum() for v in (e[0], e[-1], e[:, 0], e[:, -1])) > 12:
            err.append(k + ' is cut off at the edge')
    for k, g in (('barPlate', 32), ('windowPanel', 48)):
        a = A[k] * np.dstack([A[k][..., 3:]] * 3 + [np.ones_like(A[k][..., 3:])])
        h, w = a.shape[:2]
        d = max(np.ptp(a[:g, g:w - g], 1).max(), np.ptp(a[h - g:, g:w - g], 1).max(), np.ptp(a[g:h - g, :g], 0).max(), np.ptp(a[g:h - g, w - g:], 0).max())
        if d > .02:
            err.append(f'{k}: edge changes along its stretch direction ({d:.2f})')
    t = lum(np.array(theme['colors']['text'][:3]))
    con = min((t + .05) / (lum(z[..., :3] * z[..., 3:] + (1 - z[..., 3:])).max() + .05)
              for z in (A['windowPanel'][52:204, 52:204], A['windowHeader'][22:42, 80:432]))
    if con < 4.5:
        err.append(f'text contrast {con:.1f}')
    ring = np.maximum(A['minimapRing'][..., 3], A['minimapOrnament'][..., 3]) > .4
    return tok, key, err, (ring & (r > 208), b > .4, con)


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
        if set(t) != {'name', 'colors', 'textures'} or set(t['textures']) != set(KEYS) or set(t['colors']) != {'primary', 'secondary', 'accent', 'text'}:
            bad.append(f'{c}/{s}: wrong fields')
        if any(v is None or not 0 <= v <= 1 for q in t['colors'].values() for v in q):
            bad.append(f'{c}/{s}: bad color')
        if not all(v.startswith(PREFIX) for v in t['textures'].values()):
            bad.append(f'{c}/{s}: bad path')
        used |= {v[len(PREFIX):].replace('\\', '/') for v in t['textures'].values()}
    have = {p.relative_to(ROOT).as_posix() for p in (ROOT / 'Media').rglob('*') if p.is_file()}
    if used != have:
        bad.append(f'file mismatch: {sorted(used ^ have)[:6]}')
    with get_context('fork').Pool(12) as p:
        res = p.map(check, list(reg.items()), chunksize=1)
    bad += [f'{c}/{s}: {e}' for c, s, er, _ in res for e in er]
    m = [(c + '/' + s, *d[:2]) for c, s, _, d in res if d and s != 'DEFAULT']
    iou = lambda a, b: (a & b).sum() / max(1, (a | b).sum())
    pr = [(iou(a[1], b[1]), iou(a[2], b[2]), a[0] + ' - ' + b[0]) for a, b in itertools.combinations(m, 2)]
    for i, lim, n in ((0, .55, 'ring'), (1, .85, 'button border')):
        top = max(pr, key=lambda q: q[i])
        print(f'{n} overlap: highest {top[i]:.3f} ({top[2]}), limit {lim}')
        bad += [f'{n} overlap {q[i]:.3f}: {q[2]}' for q in pr if q[i] > lim]
    size = sum((ROOT / f).stat().st_size for f in have) / 1e6
    if size > 64:
        bad.append(f'{size:.1f} MB is over 64 MB')
    print(f'{len(reg)} themes, {len(have)} textures, {size:.1f} MB, lowest text contrast {min(d[2] for *_, d in res if d):.1f}:1')
    print('\n'.join('FAIL ' + b for b in bad) or 'All checks passed.')
    return bool(bad)


if __name__ == '__main__':
    sys.exit(main())
