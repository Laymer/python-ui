"""Draws action bars the way the game does: runs PythonUI/Skins/BarWrap.lua with a small
stand-in for the game's frames and paints the textures that it places.

scene.py OUTDIR [THEME_ID ...]    animated previews of three stacked bars
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path
import numpy as np
from lupa import lua51
from PIL import Image
from build import ROOT, WORKERS, cap, folder, light
from pyart.kit import KEYS
from themes import load
from themes.styles import STYLES

PITCH, BUTTON, OPENING = 47, 45, 104 / 128
LAYERS = {'BACKGROUND': 0, 'BORDER': 1, 'ARTWORK': 2, 'OVERLAY': 3}

STUB = '''
local list = {}
local region = {}
region.__index = region
local function new(kind) return setmetatable({kind=kind, shown=true, scripts={}, points={}}, region) end
for name in ("EnableMouse SetFrameLevel SetScale"):gmatch("%S+") do region[name] = function() end end
function region:CreateTexture(_, layer, _, sub)
    local t = new("texture")
    t.layer, t.sub, t.n = layer, sub or 0, #list + 1
    list[t.n] = t
    return t
end
function region:SetBlendMode(m) self.add = m == "ADD" end
function region:Show() self.shown = true end
function region:Hide() self.shown = false end
function region:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
function region:IsShown() return self.shown end
function region:ClearAllPoints() self.points = {} end
function region:SetPoint(p, _, _, x, y) self.points[p] = {x, y} end
function region:SetSize(w, h) self.w, self.h = w, h end
function region:SetTexture(path) self.path = path end
function region:SetTexCoord(...) self.coords = {...} end
function region:SetGradient(way, a, b) self.fade = {way, a[4], b[4]} end
function region:SetScript(name, fn) self.scripts[name] = fn end
function region:GetFrameLevel() return 1 end
function region:GetEffectiveScale() return 1 end
function region:GetRect() return unpack(self.rect) end
function CreateColor(...) return {...} end
local frame
function CreateFrame() frame = new("frame"); return frame end
return function(source, name, ns) assert(loadstring(source, name))("PythonUI", ns) end,
    function(x, y, w, h) local bar = new("bar"); bar.rect = {x, y, w, h}; return {bar=bar, container=new("frame")} end,
    list, function(dt) frame.scripts.OnUpdate(frame, dt) end, function() return frame end
'''


def layout(bars, times, scale=1, options=None, style=None):
    """bars: rectangles (x, y up, w, h), the main bar first. Yields the joined count and draw lists."""
    rt = lua51.LuaRuntime(unpack_returned_tuples=True)
    run, bar, items, tick, frame = rt.execute(STUB)
    ns = rt.table()
    for f in ('Util', 'Smoke', 'BarWrap'):
        run((ROOT / 'Skins' / f'{f}.lua').read_text('utf-8'), f, ns)
    entries = [bar(*b) for b in bars]
    db = rt.table(**dict(dict(wrap=True, motion=True, endCaps=True), **(options or {})))
    theme = rt.table(textures=rt.table(**{k: k for k in KEYS}), style=style and rt.table(**style))
    ns.BarWrap.Layout(entries[0].bar, entries[0].container, scale)
    ns.BarWrap.Paint(theme, db)
    joined = len(list(ns.BarWrap.Stack(rt.table(*entries)).keys()))
    p = frame().points
    ox, oy = bars[0][0] + p.TOPLEFT[1], bars[0][1] + bars[0][3] + p.TOPLEFT[2]
    out, now = [], 0
    for t in times:
        tick(t - now)
        now = t
        draw = []
        for q in items.values():
            if q.shown and q.path:
                c = list(q.coords.values())
                if len(c) == 4:
                    c = [c[0], c[2], c[0], c[3], c[1], c[2], c[1], c[3]]
                x, y = q.points.TOPLEFT.values()
                fade = tuple(q.fade.values()) if q.fade else None
                draw.append(((LAYERS[q.layer], q.sub, q.n), q.path, ox + x, oy + y, q.w, q.h, c, fade, q.add is True))
        out.append(sorted(draw))
    return joined, out


@lru_cache(2)
def art(i):
    t = load()[i]
    A = {k: np.asarray(Image.open(ROOT / folder(t) / f'{cap(k)}.tga').convert('RGBA'), np.float32) / 255 for k in KEYS}
    for a in A.values():
        a[..., :3] *= a[..., 3:]
    A['style'] = STYLES[t.id]
    return A


def sample(a, u, v, repeat):
    h, w = a.shape[:2]
    x, y = u * w - .5, np.clip(v * h - .5, 0, h - 1)
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    f, g = (x - i)[..., None], (y - j)[..., None]
    fix = (lambda k: k % w) if repeat else (lambda k: np.clip(k, 0, w - 1))
    i0, i1, j1 = fix(i), fix(i + 1), np.minimum(j + 1, h - 1)
    return (a[j, i0] * (1 - f) + a[j, i1] * f) * (1 - g) + (a[j1, i0] * (1 - f) + a[j1, i1] * f) * g


def paint(im, a, x, y, w, h, coords=(0, 0, 0, 1, 1, 0, 1, 1), fade=None, repeat=False, add=False, alpha=1):
    """Put a premultiplied texture on im. x, y, w, h in pixels, y down."""
    x0, x1 = max(0, int(np.ceil(x - .5))), min(im.shape[1], int(np.ceil(x + w - .5)))
    y0, y1 = max(0, int(np.ceil(y - .5))), min(im.shape[0], int(np.ceil(y + h - .5)))
    if x0 >= x1 or y0 >= y1:
        return
    s, t = np.meshgrid((np.arange(x0, x1) + .5 - x) / w, (np.arange(y0, y1) + .5 - y) / h)
    ulx, uly, llx, lly, urx, ury, lrx, lry = coords
    mix = lambda ul, ll, ur, lr: (ul * (1 - s) + ur * s) * (1 - t) + (ll * (1 - s) + lr * s) * t
    c = sample(a, mix(ulx, llx, urx, lrx), mix(uly, lly, ury, lry), repeat) * alpha
    if fade:
        way, k0, k1 = fade
        k = s if way == 'HORIZONTAL' else 1 - t
        c = c * (k0 + (k1 - k0) * k)[..., None]
    view = im[y0:y1, x0:x1]
    view[:] = np.clip(view * (1 if add else 1 - c[..., 3:]) + c[..., :3], 0, 1)


def ground(w, h):
    y, x = np.mgrid[0:h, 0:w]
    v = .5 + .5 * np.sin(x / 57 + np.sin(y / 49)) * np.cos(y / 61)
    return (np.stack([72 + 40 * v, 84 + 42 * v, 62 + 28 * v], 2) / 255).astype(np.float32)


def button(im, A, cx, cy, b, z, state=None, k=1.0):
    """k: size of the button as a part of the default size."""
    s = BUTTON * z * k
    paint(im, A['buttonBackdrop'], cx - s / 2, cy - s / 2, s, s)
    n = round(s * OPENING)
    g = np.mgrid[0:n, 0:n] / n
    icon = np.stack([60 + 90 * g[0] + 12 * (b % 5), 50 + 60 * g[1] + 9 * (b % 4), 100 - 40 * g[0], np.full((n, n), 255)], 2).astype(np.float32) / 255
    paint(im, icon, cx - n / 2, cy - n / 2, n, n)
    paint(im, A['buttonBorder'], cx - s / 2, cy - s / 2, s, s)
    if state:
        q = s * (1.25 if state == 'buttonGlow' else 1)
        paint(im, A[state], cx - q / 2, cy - q / 2, q, q, add=state != 'buttonPressed')


def bars(A, rects, times, size, origin, z=2.0, scale=1):
    """rects: (x, y up, columns, rows, button scale). Returns the joined count and one image per time."""
    boxes = [(x, y, (c * PITCH - 2) * k, (r * PITCH - 2) * k) for x, y, c, r, k in rects]
    joined, frames = layout(boxes, times, scale, style=A['style'])
    out = []
    for draw in frames:
        im = ground(*size)
        for _, key, x, y, w, h, coords, fade, add in draw:
            paint(im, A[key], origin[0] + x * z, origin[1] - y * z, w * z, h * z, coords, fade, key == 'barSmoke', add)
        n = 0
        for x, y, c, r, k in rects:
            for j in range(r):
                for i in range(c):
                    button(im, A, origin[0] + (x + (i * PITCH + BUTTON / 2) * k) * z, origin[1] - (y + (j * PITCH + BUTTON / 2) * k) * z, n, z, None, k)
                    n += 1
        out.append(im)
    return joined, out


def turn(a, degrees, mirrored=False):
    """Rotate a premultiplied square texture clockwise."""
    b = Image.fromarray((a.clip(0, 1) * 255).astype(np.uint8), 'RGBA')
    if mirrored:
        b = b.transpose(Image.FLIP_LEFT_RIGHT)
    return np.asarray(b.rotate(-degrees, Image.BILINEAR), np.float32) / 255


def shared(name, color):
    a = np.asarray(Image.open(ROOT / 'Media/Shared' / f'{name}.tga').convert('RGBA'), np.float32)[..., 3:] / 255
    return np.dstack([a * np.array(color, np.float32), a])


def minimap(im, A, x, y, size, time=0, color=(1, .8, .4)):
    """x, y, size: the ring. The outer art is larger, as in PythonUI/Skins/Minimap.lua."""
    def put(a, k, add=False, alpha=1, dx=0):
        s = size * k
        paint(im, a, x + (size - s) / 2 + dx * size, y + (size - s) / 2, s, s, add=add, alpha=alpha)
    q = A['style']
    k = .62 * q['smoke']
    put(shared('Halo', color), 1.32 * 1.1, True, (q['low'] + q['high']) / 2)
    put(turn(A['minimapSmoke'], 360 * time * q['speed'] / 80), 1, q['add'], k)
    if q['sigils']:
        put(turn(A['minimapSigils'], -360 * time / 140), 1.32, True, .6)
    put(A['minimapCrown'], 1.32)
    put(A['minimapRing'], 1)
    put(turn(A['minimapSmoke'], 360 * time * q['speed'] / 47, True), 1, q['add'], .55 * k)
    put(A['minimapOrnament'], 1)
    for side in (0, 1):
        put(A['minimapFlanks'][:, side * 256:(side + 1) * 256], .36, dx=.5 if side else -.5)


def image(im):
    return Image.fromarray((im.clip(0, 1) * 255 + .5).astype(np.uint8))


STACK = [(0, 0, 12, 1, 1), (0, 51, 12, 1, 1), (0, 102, 12, 1, 1)]


def animate(a):
    tid, out = a
    i = next(i for i, t in enumerate(load()) if t.id == tid)
    A = art(i)
    times = np.arange(48) / 12
    joined, frames = bars(A, STACK, times, (1000, 330), (152, 275), 1.24)
    for im, t in zip(frames, times):
        minimap(im, A, 23, 23, 116, t, [float(v) for v in light(load()[i])])
    ims = [image(f).quantize(128, dither=0) for f in frames]
    ims[0].save(out / f'{tid}.gif', save_all=True, append_images=ims[1:], duration=83, loop=0)
    return tid, joined


if __name__ == '__main__':
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(WORKERS) as p:
        for tid, joined in p.map(animate, [(k, out) for k in sys.argv[2:] or ['ROGUE_SUBTLETY', 'DRUID_RESTORATION']]):
            print(tid, joined, 'bars joined')
