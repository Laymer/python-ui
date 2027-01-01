"""Draws action bars the way the game does: runs PythonUI/Skins/BarWrap.lua with a small
stand-in for the game's frames and paints the textures that it places.

scene.py OUTDIR [THEME_ID ...]    animated previews of three stacked bars
"""
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path
import numpy as np
from scipy import ndimage
from lupa import lua51
from PIL import Image, ImageDraw, ImageFont
from build import ROOT, WORKERS, cap, folder, light
from pyart.kit import KEYS
from pyart.render import rgb
from themes import load
from themes.styles import STYLES, calm_pulse

PITCH, BUTTON, OPENING = 47, 45, 104 / 128
LAYERS = {'BACKGROUND': 0, 'BORDER': 1, 'ARTWORK': 2, 'OVERLAY': 3}

STUB = '''
local list = {}
local region = {}
region.__index = region
local function new(kind) return setmetatable({kind=kind, shown=true, scripts={}, points={}}, region) end
for name in ("EnableMouse SetFrameLevel SetFrameStrata SetScale"):gmatch("%S+") do region[name] = function() end end
function region:CreateTexture(_, layer, _, sub)
    local t = new("texture")
    t.layer, t.sub, t.n = layer, sub or 0, #list + 1
    list[t.n] = t
    return t
end
function region:SetVertexColor() end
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
function region:SetGradient(way, a, b) self.fade = {way, a.a, b.a} end
function region:SetScript(name, fn) self.scripts[name] = fn end
function region:GetFrameLevel() return 1 end
function region:GetEffectiveScale() return 1 end
function region:GetRect() return unpack(self.rect) end
function CreateColor(r, g, b, a) return {r=r, g=g, b=b, a=a} end
local frame
function CreateFrame() frame = new("frame"); return frame end
local function still() end
return function(source, name, ns)
    ns.BarAir = {New = function() return {Paint=still, Place=still, SetCalm=still, SetVeil=still, Draw=still} end} -- it only drifts in the game
    assert(loadstring(source, name))("PythonUI", ns)
end,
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
            if q.shown and q.path and q.coords:
                c = list(q.coords.values())
                if len(c) == 4:
                    c = [c[0], c[2], c[0], c[3], c[1], c[2], c[1], c[3]]
                x, y = q.points.TOPLEFT.values()
                fade = tuple(q.fade.values()) if q.fade else None
                draw.append(((LAYERS[q.layer], q.sub, q.n), 'barGlow' if 'BarGlow' in q.path else q.path, ox + x, oy + y, q.w, q.h, c, fade, q.add is True))
        out.append(sorted(draw))
    return joined, out


@lru_cache(2)
def art(i):
    t = load()[i]
    A = {k: np.asarray(Image.open(ROOT / folder(t) / f'{cap(k)}.tga').convert('RGBA'), np.float32) / 255 for k in KEYS}
    if (crest := ROOT / folder(t) / 'MinimapCrest.tga').exists():
        A['minimapCrest'] = np.asarray(Image.open(crest).convert('RGBA'), np.float32) / 255
    for a in A.values():
        a[..., :3] *= a[..., 3:]
    if (sway := ROOT / folder(t) / 'PortraitSway.tga').exists():
        a = np.asarray(Image.open(sway).convert('RGBA'), np.float32) / 255
        row = re.search(rf'{folder(t).parent.name}/{folder(t).name}/PortraitRing\.tga"\] = \{{.*?sway = \{{(.*?)\}}', (ROOT / 'Skins/LivingPortraits.lua').read_text('utf-8'), re.S)[1]
        A['portraitSway'] = np.dstack([a[..., :3] * a[..., 3:], a[..., 3:]]), {k: float(v) for k, v in re.findall(r'(\w+) = ([-\d.]+)', row)}
    # Colors and movement as the addon has them.
    lua = re.search(rf'Register\("{t.token}", "{t.key}".*?\n}}\)', (ROOT / f'Themes/{t.token.title()}.lua').read_text('utf-8'), re.S)[0]
    color = lambda k: [float(v) for v in re.search(rf'\b{k} = {{ ([^}}]*)', lua)[1].split(',')[:3]]
    A['style'] = STYLES[t.id] | {k: v == 'true' if v in ('true', 'false') else float(v) for k, v in re.findall(r'(\w+) = ([\w.]+)', re.search(r'style = {([^}]*)', lua)[1])}
    A['accent'], A['light'] = color('accent'), color('glow')
    a = np.asarray(Image.open(ROOT / 'Media/Shared/BarGlow.tga').convert('RGBA'), np.float32)[..., 3:] / 255
    A['barGlow'] = np.concatenate([a * np.array(A['light'], np.float32), a], -1)  # colored by Smoke.lua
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
    y, x = np.ogrid[0:h, 0:w]
    v = .5 + .5 * np.sin(x / 57 + np.sin(y / 49)) * np.cos(y / 61)
    return (np.stack([72 + 40 * v, 84 + 42 * v, 62 + 28 * v], 2) / 255).astype(np.float32)


@lru_cache(120)
def ability(b, binding=False):
    """Synthetic skill glyphs and optional cooldown, stack and key indicators."""
    y, x = np.mgrid[-1:1:128j, -1:1:128j]
    color = rgb(('#cf4926', '#8949ba', '#167396', '#308767', '#ce7b18', '#934041')[b % 6])
    icon = image((1.1 - .56 * np.hypot(x, y))[..., None] * color)
    d = ImageDraw.Draw(icon)
    motifs = (
        [(14, 102), (35, 81), (24, 58), (48, 69), (90, 22), (111, 16), (105, 38), (59, 80), (69, 104), (46, 94), (25, 115)],
        [(64, 15), (103, 26), (97, 81), (64, 113), (31, 81), (25, 26)],
        [(66, 14), (101, 14), (67, 55), (94, 55), (30, 116), (52, 69), (28, 69)],
        [(48, 20), (80, 20), (80, 48), (108, 48), (108, 80), (80, 80), (80, 108), (48, 108), (48, 80), (20, 80), (20, 48), (48, 48)],
    )
    shape = motifs[b % 4]
    d.polygon(shape, '#fff3c2', '#1d1722', width=4)
    d.polygon([(64 + (x - 64) * .68, 64 + (y - 64) * .68) for x, y in shape], '#333042')
    if binding:
        if b == 2:
            ImageDraw.Draw(icon, 'RGBA').pieslice((-28, -28, 156, 156), -90, 135, fill=(0, 0, 0, 170))
        style = dict(fill='white', font=ImageFont.load_default(44), stroke_width=4, stroke_fill='black')
        d.text((123, 6), '1234567890-='[b % 12], anchor='rt', **style)
        if b == 5:
            d.text((123, 121), '12', anchor='rb', **dict(style, font=ImageFont.load_default(50)))
    return np.asarray(icon.convert('RGBA'), np.float32) / 255


_depth = (ROOT / 'Skins/Depth.lua').read_text('utf-8')
REACH = float(re.search(r'REACH = ([\d.]+)', _depth)[1])
SHADOW, RIM = map(float, re.search(r'SHADOW, RIM = ([\d.]+), ([\d.]+)', _depth).groups())
DROP = float(re.search(r'DROP = ([\d.]+)', _depth)[1])


def depth(im, x, y, w, z, reach, k=1, rounded=False):
    """Shadow of PythonUI/Skins/Depth.lua. x, y, w, reach in pixels."""
    a = np.asarray(Image.open(ROOT / 'Media/Shared/ButtonDepth.tga').convert('RGBA'), np.float32)[..., 3:] / 255
    a = a[:, 256:] if rounded else a[:, :256]
    paint(im, np.dstack([a * 0] * 3 + [a]), x - reach, y - reach + DROP * z, w + 2 * reach, w + 2 * reach, alpha=SHADOW * k)


def button(im, A, cx, cy, b, z, state=None, k=1.0, binding=False):
    """k: size of the button as a part of the default size."""
    s = BUTTON * z * k
    if 'light' in A:
        depth(im, cx - s / 2, cy - s / 2, s, z, s * REACH, .3 if state == 'empty' else 1)
    paint(im, A['buttonBackdrop'], cx - s / 2, cy - s / 2, s, s)
    if state == 'empty':
        paint(im, A['buttonBorder'], cx - s / 2, cy - s / 2, s, s, alpha=.45)
        return
    n = s * OPENING
    paint(im, ability(b, binding), cx - n / 2, cy - n / 2, n, n)
    paint(im, A['buttonBorder'], cx - s / 2, cy - s / 2, s, s)
    if 'light' in A:
        paint(im, A['buttonBorder'], cx - s / 2, cy - s / 2, s, s, add=True, alpha=RIM)
    if state:
        q = s * (1.12 if state == 'buttonGlow' else 1)
        if state == 'checked':
            checked = A['buttonHover'].copy()
            checked[..., :3] = checked[..., :3].mean(2, keepdims=True) * (1 + np.array(A['accent'])) / 2
            checked = checked * .6
            paint(im, checked, cx - q / 2, cy - q / 2, q, q, add=True)
        else:
            a = A[state]
            if state == 'buttonPressed':  # without the color of the theme
                a = np.dstack([np.repeat(a[..., :3] @ np.float32([[.299], [.587], [.114]]), 3, 2) * .85, a[..., 3]])
            paint(im, a, cx - q / 2, cy - q / 2, q, q)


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
                    button(im, A, origin[0] + (x + (i * PITCH + BUTTON / 2) * k) * z, origin[1] - (y + (j * PITCH + BUTTON / 2) * k) * z, n, z, None, k, n < 12)
                    n += 1
        out.append(im)
    return joined, out


def turn(a, degrees, mirrored=False):
    """Rotate a premultiplied square texture clockwise."""
    # Rotate the four premultiplied channels directly, without applying alpha again.
    b = Image.fromarray((a.clip(0, 1) * 255).astype(np.uint8), 'RGBa')
    if mirrored:
        b = b.transpose(Image.FLIP_LEFT_RIGHT)
    return np.asarray(b.rotate(-degrees, Image.BILINEAR), np.float32) / 255


def shared(name, color):
    a = np.asarray(Image.open(ROOT / 'Media/Shared' / f'{name}.tga').convert('RGBA'), np.float32)[..., 3:] / 255
    return np.dstack([a * np.array(color, np.float32), a])


def pulse(style, time):
    """Approximate IN_OUT with a cosine, bouncing every style.seconds."""
    return style['low'] + (style['high'] - style['low']) * (.5 - .5 * np.cos(np.pi * time / style['seconds']))


@lru_cache
def terrain():
    """Offline map with a river, a road, markers and a player arrow."""
    y, x = np.mgrid[-1:1:384j, -1:1:384j]
    river = abs(x + .22 * np.sin(y * 4) + .35)
    road = abs(y + .24 * np.cos(3 * x) - .42)
    rgba = ground(384, 384) * 1.15
    rgba[river < .13] = (.23, .42, .52)
    rgba[road < .037] = (.76, .64, .48)
    m = image(rgba)
    d = ImageDraw.Draw(m)
    d.polygon([(192, 166), (209, 211), (192, 201), (175, 211)], 'white', '#18191b', width=3)
    for px, py in ((83, 92), (131, 173), (298, 255), (170, 321)):
        d.ellipse((px - 8, py - 8, px + 8, py + 8), '#ffd138', '#18191b', width=3)
    return np.dstack([np.asarray(m, np.float32) / 255, np.ones_like(x)]) * (np.hypot(x, y) <= 1)[..., None]


# Sizes of the outer art, straight from the addon.
_skin = (ROOT / 'Skins/Minimap.lua').read_text('utf-8')
CROWN = float(re.search(r'CROWN_RATIO = ([\d.]+)', _skin)[1])
FLANK, FLANK_X = map(float, re.search(r'FLANK_X = ([\d.]+), ([\d.]+)', _skin).groups())


def flow(im, A, x, y, size, time, row):
    """The design of the action bar around the map: NewRing in Smoke.lua, with the numbers of Minimap.lua."""
    code, q = (ROOT / 'Skins/Smoke.lua').read_text('utf-8'), A['style']
    near, far = map(float, re.search(r'FLOW_IN, FLOW_OUT = ([\d.]+), ([\d.]+)', (ROOT / 'Skins/Minimap.lua').read_text('utf-8')).groups())
    turns, bold = (float(re.search(rf'local {n} = ([\d.]+)', code)[1]) for n in ('TURNS', 'BOLD'))
    sway, period = float(re.findall(r'sway = (\d+)', code)[row]), 235  # it stays in place
    m = far * size + 2
    x0, y0, x1, y1 = (int(v) for v in (max(0, x + size / 2 - m), max(0, y + size / 2 - m), min(im.shape[1], x + size / 2 + m), min(im.shape[0], y + size / 2 + m)))
    Y, X = np.mgrid[y0:y1, x0:x1] + .5
    X, Y = X - x - size / 2, Y - y - size / 2
    v = 1 - (np.hypot(X, Y) / size - near) / (far - near)  # 0 outside, 1 at the map
    u = np.arctan2(X, -Y) / 2 / np.pi * turns - (1 - v) * sway * q['sway'] / period * np.sin(time)
    a = np.concatenate([A['barSmoke'][row * 128:row * 128 + 128]] * 2, 1)
    c = np.dstack([ndimage.map_coordinates(a[..., i], [6 + v * 116, (u % 1) * 512], order=1, mode='nearest') for i in range(4)]) * ((v > 0) & (v < 1))[..., None]
    c *= min(1, .62 * q['smoke'] * bold)
    im[y0:y1, x0:x1, :3] = c[..., :3] + im[y0:y1, x0:x1, :3] * (1 - c[..., 3:])


def minimap(im, A, x, y, size, time=0, color=(1, .8, .4), crown=True):
    """x, y, size: the ring. The outer art is larger, as in PythonUI/Skins/Minimap.lua."""
    def put(a, k, add=False, alpha=1, dx=0, dy=0):
        s = size * k
        paint(im, a, x + (size - s) / 2 + dx * size, y + (size - s) / 2 + dy * size, s, s, add=add, alpha=alpha)
    q = A['style']
    k = .62 * q['smoke']
    put(terrain(), 368 / 512)
    if q['sigils']:
        put(turn(A['minimapSigils'], -360 * time / 140), CROWN, True, .6)
    if crown:
        put(A['minimapCrown'], CROWN)
    flow(im, A, x, y, size, time, 0)
    put(A['minimapRing'], 1)
    flow(im, A, x, y, size, time, 1)
    put(A['minimapOrnament'], 1)
    if crown:
        s = A.get('minimapFlanksSize', 1)  # smaller while the player grows, as in Minimap.lua
        for side in (0, 1):
            dx = FLANK_X - FLANK * .3 * (1 - s)
            put(A['minimapFlanks'][:, side * 256:(side + 1) * 256], FLANK * s, dx=dx if side else -dx)
        if 'minimapCrest' in A:
            s = A.get('minimapCrestSize', 1)
            put(A['minimapCrest'], CROWN * s, dy=-CROWN * 183 / 512 * (1 - s))


def image(im):
    return Image.fromarray((im.clip(0, 1) * 255 + .5).astype(np.uint8))


STACK = [(0, 0, 12, 1, 1), (0, 51, 12, 1, 1), (0, 102, 12, 1, 1)]


def animate(a):
    tid, out = a
    i = next(i for i, t in enumerate(load()) if t.id == tid)
    A = art(i)
    times = np.arange(48) / 12
    joined, frames = bars(A, STACK, times, (1290, 330), (410, 256), 1.24)
    for im, t in zip(frames, times):
        minimap(im, A, 48, 61, 208, t, [float(v) for v in light(load()[i])])
    ims = [image(f).quantize(128, dither=0) for f in frames]
    ims[0].save(out / f'{tid}.gif', save_all=True, append_images=ims[1:], duration=83, loop=0)
    return tid, joined


if __name__ == '__main__':
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(WORKERS) as p:
        for tid, joined in p.map(animate, [(k, out) for k in sys.argv[2:] or ['ROGUE_SUBTLETY', 'DRUID_RESTORATION']]):
            print(tid, joined, 'bars joined')
