"""The whole interface in one picture: stat window, portrait with an optional dragon, chat, bars, bags,
menu, experience bar and minimap. Bars, smoke and the text of the stat window come from the
addon's own Lua files; the rest is placed with the same numbers as in PythonUI/Skins.

hud.py OUTDIR [--open] [THEME_ID ...]    --open: without the background behind the buttons
hud.py OUTDIR --pages THEME_ID[@LEVEL] ...       only the stat window, all of its pages
hud.py OUTDIR --loot THEME_ID ...        all five windows for loot and rolls
hud.py OUTDIR --enemies                  target frames with their cast bars
hud.py OUTDIR --scores                   scoreboards of battlegrounds and the score at the top
hud.py OUTDIR --news                     the window of 2.0 and the banner for big moments
hud.py OUTDIR --cast THEME_ID ...        cast bar, mouseover, button text and the controller main menu
"""
import os
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path
import numpy as np
from lupa import lua51
from PIL import Image, ImageDraw, ImageFont
import monsters
from build import ROOT, WORKERS, cap, folder, light
from pyart import dress
from pyart.motifs import Mat, T, blob, circle, poly, taper, wing
from pyart.render import Canvas, rgb
from pyart.theme import Pen
from scene import ability, CROWN, PITCH, STACK, STUB, art, button, ground, image, layout, minimap, paint, pulse, turn
from themes import load as recipes


@lru_cache(None)
def load():
    """The themes with the colors of the addon: those of the specializations are newer than the recipes in themes/."""
    out = recipes()
    for t in out:
        code = re.search(rf'Register\("{t.token}", "{t.key}".*?\n}}\)', (ROOT / f'Themes/{t.token.title()}.lua').read_text('utf-8'), re.S)[0]
        own = {k: '#' + ''.join(f'{round(float(v) * 255):02x}' for v in c.split(',')[:3]) for k, c in re.findall(r'(\w+) = \{ ([\d., ]+) \}', code)}
        t.colors, t.glow = {k: own[k] for k in t.colors}, own['glow']
    return out

Z = 1080 / 768            # pixels per unit at 1080p
W, H = 1920, 1080
WINDOW, RIM = 250, 20     # PythonUI/Modules/SpecWindow.lua
FONTS = {'GameFontHighlight': 12, 'GameFontNormal': 12, 'GameFontNormalLarge': 16, 'GameFontHighlightSmall': 10, 'GameFontNormalSmall': 10, 'GameFontHighlightLarge': 16}
font = lambda name, z=1: ImageFont.load_default(FONTS[name] * z)


@lru_cache
def shared(name):
    a = np.asarray(Image.open(ROOT / 'Media/Shared' / f'{name}.tga').convert('RGBA'), np.float32) / 255
    return np.dstack([a[..., :3] * a[..., 3:], a[..., 3:]])


def tint(a, c, k=1.0):
    return np.dstack([a[..., 3:] * np.array(c, np.float32), a[..., 3:]]) * k


def nine(im, a, m, x, y, w, h, k):
    """Nine-slice: margins of m texture pixels are drawn k pixels per texture pixel."""
    n, s = m * k, a.shape[0]
    n = min(n, w / 2, h / 2)
    X, Y = (0, n, w - n, w), (0, n, h - n, h)
    U, V = (0, m, a.shape[1] - m, a.shape[1]), (0, m, s - m, s)
    for i in range(3):
        for j in range(3):
            u0, u1, v0, v1 = U[i] / a.shape[1], U[i + 1] / a.shape[1], V[j] / s, V[j + 1] / s
            if X[i + 1] > X[i] and Y[j + 1] > Y[j]:
                paint(im, a, x + X[i], y + Y[j], X[i + 1] - X[i], Y[j + 1] - Y[j], (u0, v0, u0, v1, u1, v0, u1, v1))


def smoke(im, a, x, y, w, h, scale, style, time=7, Z=Z):
    """x, y, w, h in pixels."""
    rt = lua51.LuaRuntime(unpack_returned_tuples=True)
    run, _, items, _, _ = rt.execute(STUB)
    ns = rt.table()
    run((ROOT / 'Skins/Smoke.lua').read_text('utf-8'), 'Smoke', ns)
    s = ns.Smoke.New(rt.eval('CreateFrame()'))
    s.SetTexture(s, 'barSmoke')
    s.SetStyle(s, rt.table(**style))
    s.Place(s, w / Z, h / Z, scale)
    s.Draw(s, time)
    out = []
    for q in items.values():
        if q.shown and q.coords:  # none where the style has no smoke
            px, py = q.points.TOPLEFT.values()
            out.append((q.layer == 'ARTWORK', (a, x + px * Z, y - py * Z, q.w * Z, q.h * Z, list(q.coords.values()), tuple(q.fade.values()), True, q.add is True)))
    return out


def edge(im, A, x, y, w, h, scale, Z=Z, ground=False):
    """The theme's edging of the main bar around any rectangle, cut by BarWrap.lua."""
    rt = lua51.LuaRuntime(unpack_returned_tuples=True)
    run = rt.execute(STUB)[0]
    ns = rt.table()
    for f in ('Util', 'Smoke', 'BarWrap'):
        run((ROOT / f'Skins/{f}.lua').read_text('utf-8'), f, ns)
    b = ns.BarWrap
    columns, rows = b.Split(w / Z, b.MARGIN_X, 1, 5, 1024, not ground, scale), b.Split(h / Z, b.MARGIN_Y, .5, 1, 512, not ground, scale)
    for key in ('barBack', 'barFront'):
        for r in rows.values():
            for q in columns.values():
                if ground or not (r[5] and q[5]):
                    paint(im, A[key], x + q[1] * Z, y + r[1] * Z, q[2] * Z, r[2] * Z, (q[3], r[3], q[3], r[4], q[4], r[3], q[4], r[4]))


def aura(im, A, c, x, y, w, h, scale, plate=False, border=None, Z=Z, flanks=None, left=True, right=True):
    parts = smoke(im, A['barSmoke'], x, y, w, h, scale, A['style'], Z=Z)
    for front, p in parts:
        if not front:
            paint(im, *p)
    if plate:
        nine(im, A['barPlate'], 32, x - 8 * Z, y - 8 * Z, w + 16 * Z, h + 16 * Z, .5 * Z)
    for front, p in parts:
        if front:
            paint(im, *p)
    if border:
        o = (30 - A['style'].get('rim', 0)) * border * Z
        nine(im, A['frameBorder'], 48, x - o, y - o, w + 2 * o, h + 2 * o, border * Z)
    if flanks:  # FLANK_OUT in Aura.lua
        n = flanks * Z
        for side in range(0 if left else 1, 2 if right else 1):
            cx = x + w + 12 * Z if side else x - 12 * Z
            paint(im, A['minimapFlanks'][:, side * 256:(side + 1) * 256], cx - n / 2, y + h / 2 - n / 2, n, n)


@lru_cache
def grown(i, level):
    """The art of a theme at this level, as in PythonUI/Core/Themes.lua. A['figure']: size of the figures at the bar."""
    A, t = dict(art(i)), load()[i]
    rt = lua51.LuaRuntime(unpack_returned_tuples=True)
    code = re.search(r'^ns\.Themes\.STEPS = (\{.*?^\})', (ROOT / 'Core/Themes.lua').read_text('utf-8'), re.M | re.S).group(1)
    step = rt.execute('return ' + code)[max(k for k in (1, 20, 40, 60) if k <= level)]
    A['figure'] = step.figure
    for k in step.bare:
        A[k] = np.zeros_like(A[k])
    for k, s in (('minimapCrest', step.crest), ('minimapFlanks', step.side)):
        if k in A:
            A[k + 'Size'] = s
    if level < 60 and 'minimapCrest' in A:
        for k in ('portraitRing', 'portraitDress'):
            a = np.asarray(Image.open(ROOT / folder(t) / f'{cap(k)}{max(n for n in (1, 20, 40) if n <= level)}.tga').convert('RGBA'), np.float32) / 255
            A[k] = a * np.dstack([a[..., 3:]] * 3 + [np.ones_like(a[..., 3:])])
        A['style'] = dict(A['style'], ring=step.ring)
    return A


def beside(im, beyond, side, left=False):
    """BarsFade.tga: ornaments above and below the bars fade out."""
    n = beyond.shape[1]
    f = np.clip(np.arange(n) / (14 * n / 162), 0, 1)
    f = (f * f * (3 - 2 * f))[None, ::-1 if left else 1, None]
    im[side] = im[side] * (1 - f) + beyond * f


def dragon():
    """A plain stand-in with the shape and place of the dragon from the Mytikas addon, whose art is not ours.
    PYTHONUI_DRAGON names a picture to use instead, for a look at the real one."""
    if os.environ.get('PYTHONUI_DRAGON'):
        a = np.asarray(Image.open(os.environ['PYTHONUI_DRAGON']).convert('RGBA'), np.float32) / 255
    else:
        c = Canvas(256, 256, 2, 'dragon')
        gold = Mat('#1c0e02 #6a4310 #b98526 #ffe59a', 'hammer', .6, .9)
        p = Pen(c, T(-128, -128))
        p(poly(*dress.MEMBRANE), gold, 5, eng=[dress.RIBS[1]])
        p(taper(dress.TAIL, [4, 15, 17, 15, 12, 10]), gold, 6)
        p(taper([(x + dress.FACE[0], y + dress.FACE[1]) for x, y in (dress.polar(a, dress.MID) for a in range(188, 378, 14))], [18, 25, 25, 24, 20]), gold, 9)
        p(taper([(152, 40), (157, 48), (168, 44), (166, 32), (158, 28)], [3, 7, 9, 9, 8]), gold, 3)
        p(poly((150, 18), (170, 14), (192, 22), (212, 40), (190, 48), (172, 45), (160, 36)), gold, 7)
        p(circle(*dress.EYE, 2.6), Mat('#ff3010 #ff6020 #ffb060 #ffffff'), 2)
        for x, y in dress.CLAWS:
            p(taper([(x - 4, y - 16), (x, y)], [7, 1]), gold, 2)
        a = c.finish()
    return np.dstack([a[..., :3] * a[..., 3:], a[..., 3:]]).astype(np.float32)


def portrait(im, A, c, x, y, time=9, with_dragon=True, Z=Z, rage=False):
    """x, y: top left of PlayerFrame."""
    cx, cy = x + 54 * Z, y + 49 * Z
    put = lambda a, size, add=False, alpha=1, dx=0, dy=0: paint(im, a, cx + (dx - size / 2) * Z, cy + (dy - size / 2) * Z, size * Z, size * Z, add=add, alpha=alpha)
    aura(im, A, c, x + 66 * Z, y + 22.8 * Z, 150.2 * Z, 53.4 * Z, .4, border=.36, Z=Z, flanks=40, left=False)
    # Blizzard's own frame behind the name and the bars.
    im[int(y + 24.5 * Z):int(y + 74.5 * Z), int(x + 70 * Z):int(x + 214.5 * Z)] = (.55, .47, .33)
    im[int(y + 27 * Z):int(y + 72 * Z), int(x + 70 * Z):int(x + 212 * Z)] = (.10, .09, .08)
    fit = 1.12 if with_dragon else 1  # MELD_FIT in Portrait.lua
    q = dict(A['style'], ring=A['style'].get('ring', 1) * fit, reach=A['style'].get('reach', 38) * fit)
    k = .62 * q['smoke']
    keep = np.s_[int(y + 24.5 * Z):int(y + 74.5 * Z), int(x + 68 * Z):int(x + 214.5 * Z)]  # BarsGap.tga in UnitArt.lua
    free = im[keep].copy()
    put(turn(A['minimapSmoke'], 360 * time * q['speed'] / 46), 98 * fit, q['add'], k)
    if 'portraitRing' in A:
        side = np.s_[max(int(cy - 80 * Z), 0):int(cy + 80 * Z), int(cx + q['reach'] * Z):int(cx + 200 * Z)]  # REACH in UnitArt.lua
        beyond = im[side].copy()
        if 'portraitSway' in A:  # the part that swings, behind the picture: LivingPortraits.lua
            a, w = A['portraitSway']
            full = 136 * q['ring']
            put_ = [cx + (w['x'] - .5) * full * Z, cy + (w['y'] - .5) * full * Z, w['w'] * full * Z, w['h'] * full * Z]
            paint(im, a[:128], *put_)
        put(A['portraitRing'], 136 * q['ring'])
        beside(im, beyond, side)
        if with_dragon:  # its shadow: UnitArt:Shade
            shade = shared('DragonGlow')[..., 3:]
            paint(im, np.concatenate([shade * 0] * 3 + [shade], -1), cx - 95 * Z, cy - 71.5 * Z, 184 * Z, 184 * Z, alpha=.6)
    put(turn(A['minimapSmoke'], 360 * time * q['speed'] / 29, True), 110 * fit, q['add'], .6 * k)
    im[keep] = free
    g = np.mgrid[-1:1:160j, -1:1:160j]
    r = np.hypot(*g)
    # A helmet and shoulders stand in for the live player model.
    head = Image.new('RGB', (160, 160), '#283352')
    drawing = ImageDraw.Draw(head)
    drawing.ellipse((14, 108, 146, 173), '#55141c', '#e7cc88', width=4)
    drawing.ellipse((35, 18, 125, 139), '#23232c', '#9c773e', width=5)
    drawing.pieslice((35, 18, 125, 137), 180, 360, '#7590a6', '#e7cc88', width=5)
    drawing.polygon([(76, 19), (84, 19), (96, 130), (80, 146), (64, 130)], '#d8b15d')
    for eye in (58, 102):
        drawing.ellipse((eye - 7, 86, eye + 7, 91), '#ff6b22')
    face = np.asarray(head.convert('RGBA'), np.float32) / 255
    put(face * (r < .98)[..., None], 60)
    rim = np.dstack([np.full_like(r, .62), np.full_like(r, .5), np.full_like(r, .28), np.ones_like(r)]) * ((r > .84) & (r < .98))[..., None]
    put(rim.astype(np.float32), 70)
    power = (.86, .06, .04) if rage else (.1, .25, .7)
    for dy, h, col in ((46, 15, (.1, .55, .12)), (61, 10, power)):
        im[int(y + dy * Z):int(y + (dy + h) * Z), int(x + 87 * Z):int(x + 211 * Z)] = col
    area = im[int(y + 29 * Z):int(y + 45 * Z), int(x + 87 * Z):int(x + 211 * Z)]
    name = image(area)
    ImageDraw.Draw(name).text((62 * Z, 8 * Z), 'Mira', fill=(255, 210, 60), font=font('GameFontNormal', Z), anchor='mm')
    area[:] = np.asarray(name, np.float32) / 255
    if with_dragon:
        paint(im, dragon(), cx - 67 * Z, cy - 45 * Z, 128 * Z, 128 * Z)
        paint(im, A['portraitDress'], cx - 81 * Z, cy - 59 * Z, 128 * Z, 128 * Z)  # DRESS_SHIFT in Portrait.lua
    put(np.dstack([.16 * (r < 1), .13 * (r < 1), .1 * (r < 1), r < 1]).astype(np.float32), 32, dx=-23, dy=29)  # level


AMBER, RANKS = (1, .75, .28), dict(rare=(.72, .84, 1), elite=(1, .72, .2), boss=(1, .14, .08))  # TargetArt.lua


@lru_cache
def monster(key):
    A = {k: np.asarray(Image.open(ROOT / f).convert('RGBA'), np.float32) / 255 for k, f in monsters.files(key).items()}
    for a in A.values():
        a[..., :3] *= a[..., 3:]
    return dict(dict.fromkeys(monsters.SMOKE, np.zeros((256, 512, 4), np.float32)), **A, style=monsters.STYLES[key])


@lru_cache(None)
def resource(name):
    path = ROOT / f'Media/Resources/{name}.tga'
    return np.asarray(Image.open(path).convert('RGBA'), np.float32) / 255 if path.exists() else None


def combo(im, tid, x, y, full=3, most=5, Z=Z):
    """The row of combo points of Resources.lua. x, y: top left of TargetFrame."""
    a = resource(f'Point_{tid}')
    for i in range(most):
        half = a[:, :128] if i < full else a[:, 128:]
        paint(im, half, x + (38 + i * dict(ROGUE_COMBAT=21, DRUID_BALANCE=22, ROGUE_ASSASSINATION=19.5, ROGUE_DEFAULT=19.5).get(tid, 18) - 13) * Z, y + (9.7 - 13) * Z, 26 * Z, 26 * Z)


def target(im, tid, x, y, time=9, Z=Z, calm=False, rank=None):
    """The target frame as in TargetArt.lua. x, y: top left of TargetFrame.
    tid: a theme for another player or MONSTER_<look>, calm: a neutral one, rank: with a dragon."""
    if tid.startswith('MONSTER_'):
        key = tid[8:]
        A, c = monster(key), AMBER if calm else [float(v) for v in light(monsters.LOOKS[key])]
    else:
        i = next(i for i, t in enumerate(load()) if t.id == tid)
        A, c = art(i), [float(v) for v in light(load()[i])]
    fit = 1.27 if rank else 1
    k = 58 / 60
    cx, cy = x + 181.25 * Z, y + 50 * Z
    put = lambda a, size, add=False, alpha=1: paint(im, a, cx - size * k * Z / 2, cy - size * k * Z / 2, size * k * Z, size * k * Z, add=add, alpha=alpha)
    aura(im, A, c, x + 18.6 * Z, y + 21.1 * Z, 151.4 * Z, 52.9 * Z, .4, border=.36, Z=Z, flanks=40, right=False)
    im[int(y + 23.5 * Z):int(y + 71.6 * Z), int(x + 21 * Z):int(x + 162 * Z)] = (.55, .47, .33)
    im[int(y + 25.5 * Z):int(y + 69.6 * Z), int(x + 23 * Z):int(x + 162 * Z)] = (.10, .09, .08)
    q = A['style']
    s = .78 * q['smoke']
    keep = np.s_[int(y + 23.5 * Z):int(y + 71.6 * Z), int(x + 21 * Z):int(x + 168 * Z)]
    free = im[keep].copy()
    put(turn(A['minimapSmoke'], 360 * time * q['speed'] / 46), 98 * fit, q['add'], s)
    side = np.s_[max(int(cy - 67 * Z), 0):int(cy + 67 * Z), max(int(cx - 200 * Z), 0):int(cx - q.get('reach', 38) * k * fit * Z)]
    beyond = im[side].copy()
    put(A['portraitRing'][:, ::-1], 136 * A['style'].get('ring', 1) * fit)
    beside(im, beyond, side, True)
    put(turn(A['minimapSmoke'], 360 * time * q['speed'] / 29, True), 110 * fit, q['add'], .6 * s)
    im[keep] = free
    if rank:
        d = dragon()[:, ::-1]
        lum = d[..., :3].mean(2, keepdims=True)
        glow = np.dstack([lum * np.array(RANKS[rank], np.float32), d[..., 3:]])
        for angle in np.arange(8) * (np.pi / 4):
            paint(im, glow, cx + (2 * np.cos(angle) - 61) * Z, cy + (2 * np.sin(angle) - 45) * Z, 128 * Z, 128 * Z, add=True, alpha=.4)
    r = np.hypot(*np.mgrid[-1:1:160j, -1:1:160j])
    put(np.dstack([.16 * (r < .98), .18 * (r < .98), .24 * (r < .98), r < .98]).astype(np.float32), 60)
    put((np.dstack([np.full_like(r, .62), np.full_like(r, .5), np.full_like(r, .28), np.ones_like(r)]) * ((r > .84) & (r < .98))[..., None]).astype(np.float32), 70)
    for dy, h, col in ((42, 15, (.1, .55, .12)), (57.5, 10, (.1, .25, .7))):
        im[int(y + dy * Z):int(y + (dy + h) * Z), int(x + 24 * Z):int(x + 145 * Z)] = col
    if rank:
        paint(im, d if rank != 'rare' else np.dstack([lum.repeat(3, 2), d[..., 3:]]), cx - 64 * Z, cy - 64 * Z, 128 * Z, 128 * Z)


def zoo(out):
    """Every look of a target frame, neutral ones in the last two rows, and the three ranks."""
    Z = 2.6
    looks = [(k, False, None) for k in monsters.LOOKS] + [('BEAST', True, None)] + [('DRAGONKIN', False, r) for r in RANKS]
    im = ground(int(3 * 270 * Z), int(5 * 128 * Z))
    for n, (key, calm, rank) in enumerate(looks):
        target(im, 'MONSTER_' + key, (22 + n % 3 * 270) * Z, (14 + n // 3 * 128) * Z, Z=Z, calm=calm, rank=rank)
    image(im).save(out / 'monsters.png')


STAT = '''
local measure = ...
local list, region = {}, {}
region.__index = function(_, k) return rawget(region, k) or k:match("^%u") and function() end or nil end
region.shown = false
function CreateFrame() return setmetatable({}, region) end
local function add(kind) return function(self, _, _, font) local t = setmetatable({kind=kind, parent=self, font=font}, region); list[#list+1] = t; return t end end
region.CreateFontString, region.CreateTexture = add("text"), add("card")
function region:SetFontObject(f) self.font = f end
function region:SetJustifyH(v) self.align = v end
function region:SetWidth(v) self.w = v end
function region:SetSize(w, h) self.w, self.h = w, h end
function region:SetHeight(v) self.h = v end
function region:SetText(v) self.text = tostring(v) end
function region:SetTexture(v) self.path = v end
function region:SetTexCoord(...) self.coords = {...} end
function region:SetPoint(point, a, b, x, y) self.point = point if y then self.x, self.y = x, -y elseif b then self.x, self.y = a, -b end end
function region:SetTextColor(...) self.color = {...} end
region.SetColorTexture = region.SetTextColor
function region:Show() self.shown = true end
function region:Hide() self.shown = false end
function region:GetStringHeight() return measure(self.text, self.font, self.w) end
local old = CreateFrame
function CreateFrame(_, _, parent) local b = old(); b.kind, b.parent = "button", parent; list[#list+1] = b; return b end
return list
'''


def wrap(text, name, width, Z=Z):
    f, lines = font(name, Z), ['']  # measured at the size it is drawn
    for word in text.split(' '):
        q = (lines[-1] + ' ' + word).strip()
        if f.getlength(q) <= width * Z:
            lines[-1] = q
        else:
            lines.append(word)
    return [l for l in lines if l]


PAGES = ('StatPriority', 'PvpPage', 'GoldPage', 'XpPage', 'GearPage', 'EnchantPage', 'QuestPage', 'ProfessionPage')
TABS = ('PvE', 'PvP', 'Gold', 'XP', 'Gear', 'Enchants', 'Quests', 'Skills')
TAB_ROW = 47              # height of the two rows of tabs with their gaps


def places():
    """Column, row and width of the tabs, as in SpecWindow.lua."""
    words, each, all_ = [font('GameFontNormal').getlength(s) for s in TABS], -(-len(TABS) // 2), WINDOW - 2 * RIM + 3
    for i, word in enumerate(words):
        row = words[i // each * each:][:each]
        extra = (all_ - sum(w + 3 for w in row)) / len(row)
        yield sum(w + extra + 3 for w in row[:i % each]), i // each * 23, word + extra


# A session, and earlier ones, to look at
SESSION = '''
local ns = ...
GetTime, GetRealZoneText = function() return 0 end, function() return "Tanaris" end
function ns:Money(v) local g, s = math.floor(v / 10000), math.floor(v / 100) % 100 return g > 0 and ("%dg %ds"):format(g, s) or ("%ds %dc"):format(s, v % 100) end
ns.Themes = {GetActive=function() return ns.theme end}
C_MajorFactions = {GetMajorFactionProgressionInfo=function() return {renownLevel=4, renownReputationEarned=1900, renownLevelThreshold=4000, maxLevel=14} end}
UnitXP, UnitXPMax, GetXPExhaustion = function() return 21400 end, function() return 48600 end, function() return 9200 end
GetProfessions = function() return 1, 2, 5, 4, 3 end
GetProfessionInfo = function(i)
    local s = ({{"Alchemy", 300, 300, 171}, {"Tailoring", 268, 300, 197}, {"Cooking", 75, 75}, {"Fishing", 212, 225}, {"First Aid", 88, 150}})[i]
    return s[1], "icon", s[2], s[3], 1, 0, s[4] or i
end
local goods = {[2447]={9, "Peacebloom", 10}, [2450]={9, "Briarthorn", 25}, [2770]={7, "Copper Ore", 5}, [2771]={7, "Tin Ore", 25}, [2835]={7, "Rough Stone", 2}, [774]={11, "Malachite", 7}, [2592]={5, "Wool Cloth", 33},
    [13444]={0, "Major Mana Potion", 0}, [13452]={0, "Elixir of the Mongoose", 0}, [14046]={0, "Runecloth Bag", 0}, [10050]={0, "Mageweave Bag", 0}}
local prices = {[13444]=21500, [13463]=4200, [13467]=3500, [13452]=38000, [13465]=5200, [13466]=9800, [14046]=68000, [14048]=8000, [8170]=2400,
    [10050]=22500, [4339]=3900}
if ns.drawn == "ProfessionPage" then C_Item = {GetItemInfoInstant=function(id) return id, "", "", "", 1, 7, goods[id][1] end,
    GetItemInfo=function(id) if not goods[id] then return end return goods[id][2], nil, nil, nil, nil, nil, nil, nil, nil, nil, goods[id][3] end} end
if ns.Professions then
    GetServerTime = function() return 0 end
    IsPlayerSpell = function(id) return id == 17580 or id == 12065 or id == 18405 end
    Auctionator = {API={v1={GetAuctionPriceByItemID=function(_, id) return prices[id] end}}}
    C_Spell = {GetSpellName=function(id) return id == 18560 and "Mooncloth" or "?" end}
    ns.Supplies:OnInitialize({crafts=true})
    ns.Supplies:SetEnabled(true)
    ns.Professions:OnInitialize({skills=true, gold=true, gather=true, note=true})
    ns.Professions:SetEnabled(true)
end
ns.character = {crafts={transmute={ready=0, spell=17187, told=true}, [18560]={ready=223200, spell=18560}}, gather={time=1730, gained=121, running=true, items={[2447]=14, [2450]=9, [2770]=38, [2771]=17, [2835]=22, [774]=4, [2592]=17}}, xp={time=2530, gained=18900, kills={310, 295, 330}, running=true}, honor={time=2530, gained=4180, kills=61, points=2300, running=true},
    matches={{map="wsg", result="won", honor=812, kills=23, deaths=4, seconds=1150}, {map="av", result="lost", honor=640, kills=31, deaths=7, seconds=1630}, {map="ds", result="won", honor=905, kills=19, deaths=5, seconds=940}}, gold={session={time=2530, coins=214300, items=163200, zones={}, running=true}, history={
    {zone="Tanaris", time=3700, coins=300000, items=190000}, {zone="Un'Goro Crater", time=5400, coins=310000, items=260000}, {zone="Felwood", time=1900, coins=60000, items=90000}}}}
'''


def stats(t, page=0, Z=Z, level=60):
    """What a page of the window shows for a character of that level: a list of pieces and the height."""
    rt = lua51.LuaRuntime(unpack_returned_tuples=True)
    items = rt.eval('function(s, m) return assert(loadstring(s))(m) end')(STAT, lambda s, f, w: len(wrap(s, f, w, Z)) * (FONTS[f] + 2))
    rt.globals().UnitLevel = lambda *a: level
    ns = rt.table(Stats=rt.table(), slot=rt.table(override='AUTO', variants=rt.table()), state=rt.table(), Readable=lambda *a: True)
    ns.Components = rt.table(Register=lambda *a: None)
    ns.Read = rt.eval('function(fn, ...) if fn then return fn(...) end end')
    side = ('Alliance', 'NightElf') if t.token in ('PALADIN', 'DRUID', 'HUNTER') else ('Horde', 'Scourge')
    rt.globals().UnitFactionGroup = lambda *a: side[0]
    rt.globals().UnitRace = lambda *a: side
    ns.SpecWindow = rt.table(CONTENT=WINDOW - 2 * RIM, db=rt.table(gearMode='pve', gearStage='first', gearGoal=False), RegisterModule=lambda *a: None)
    load_ = rt.eval('function(s, n, ns) assert(loadstring(s, n))("PythonUI", ns) end')
    load_((ROOT / 'Core/Locale.lua').read_text('utf-8'), 'Locale', ns)
    for f in (f'Data/{t.token.title()}', 'Data/Reasons', 'Data/Pvp', 'Data/Gold', 'Data/Gear', 'Data/Leveling', 'Data/Enchants', 'Data/Quests', 'StatPriority', 'Pages', 'GoldTracker', 'XpTracker', 'Battle', 'HonorTracker', 'GearPage', 'EnchantPage', 'QuestPage', 'GoldGoal', 'Runs', 'Gather', 'Data/Recipes', 'GoldCrafts', 'Professions', 'Data/Supplies', 'ReadyList', 'Supplies'):
        load_((ROOT / f'Modules/{f}.lua').read_text('utf-8'), f, ns)
    s, ns.drawn = ns[PAGES[page]], PAGES[page]
    colors = rt.table(**{k: rt.table(*(float(v) for v in (light(t) if k == 'accent' else rgb(t.colors[k]))), 1.0) for k in ('accent', 'text')})
    s.Create(s, rt.eval('CreateFrame()'))
    colors.glow = colors.accent
    ns.theme = rt.table(colors=colors, textures=rt.table(windowHeader='windowHeader'))
    rt.eval('function(s, ns) assert(loadstring(s))(ns) end')(SESSION, ns)
    s.ApplyTheme(s, ns.theme)
    for e in ns.Stats[t.token][t.key].values():
        if e.minLevel == 60:
            ns.slot.variants[t.key + ':60'] = e.variant
            break
    s.Refresh(s, t.token, t.key)
    panel = {'XpPage': ns.XpTracker, 'PvpPage': ns.HonorTracker, 'ProfessionPage': ns.Gather}.get(PAGES[page], ns.GoldTracker).panel
    for q in items.values():
        if panel and q.parent is not None and rt.eval('rawequal')(q.parent, panel) and q.x is not None:
            q.shown = True  # its points count from the middle
            q.x, q.y = q.x + (panel.w / 2 - q.w / 2 if q.point == 'TOP' else 0), panel.y + (-q.y if q.point == 'TOP' and q.y < 0 else q.y)
            q.align = 'CENTER'
            q.color = q.color or (rt.table(1, .82, 0, 1) if q.font == 'GameFontNormal' else rt.table(1, 1, 1, 1))
    return [q for q in items.values() if q.shown is True and q.x is not None], s.y


def rt_part(q):
    """The ground of a small button, with the place of the button."""
    q.ground.x, q.ground.y, q.ground.w, q.ground.h = q.x, q.y, q.w, q.h
    return q.ground


def window(im, A, t, x, y, limit=230, page=0, Z=Z, minimized=False, level=60):
    """The stat window at x, y (pixels). limit: height of the visible part in units."""
    c = [float(v) for v in light(t)]
    pieces, total = ([], 0) if minimized else stats(t, page, Z, level)
    view = min(limit, total)
    h = 35 if minimized else 37 + TAB_ROW + view + RIM + 3
    if not minimized:
        aura(im, A, c, x + 14 * Z, y + 14 * Z, (WINDOW - 28) * Z, (h - 28) * Z, .45, Z=Z)
        nine(im, A['windowPanel'], 48, x, y, WINDOW * Z, h * Z, .5 * Z)
    paint(im, A['windowHeader'], x, y + 2 * Z, WINDOW * Z, 31 * Z)
    # Limit temporary surfaces to the visible window, even at 4K.
    a = slice(int(y), int(y + (35 if minimized else 37 + TAB_ROW + view) * Z))
    b = slice(int(x), int(x + WINDOW * Z))
    clip = a, b
    layer = im[clip].copy()
    x, y = x - b.start, y - a.start
    x0, y0 = x + RIM * Z, y + (37 + TAB_ROW) * Z
    spots = [] if minimized else list(places())
    for i, (at, row, width) in enumerate(spots):
        at, ty = x0 + at * Z, y + (37 + row) * Z
        for a, b, k in ((ty, ty + 20 * Z, .3 if i == page else .08), (ty + 18 * Z, ty + 20 * Z, 1 if i == page else .25)):
            q = slice(int(a), int(b)), slice(int(at), int(at + width * Z))
            layer[q] = layer[q] * (1 - k) + np.array(c) * k
    for q in pieces:
        if q.path == 'windowHeader':
            u, v = q.coords[1], q.coords[2]
            paint(layer, A['windowHeader'], x0 + q.x * Z, y0 + q.y * Z, q.w * Z, q.h * Z, (u, 0, u, 1, v, 0, v, 1))
        elif q.kind == 'card' and not q.color:
            paint(layer, ability(int(q.y) % 24), x0 + q.x * Z, y0 + q.y * Z, q.w * Z, q.h * Z)
        elif q.kind == 'card' or q.ground:
            q = q if q.color else rt_part(q)
            col = list(q.color.values())
            a, b = slice(int(y0 + q.y * Z), int(y0 + (q.y + q.h) * Z)), slice(int(x0 + q.x * Z), int(x0 + (q.x + q.w) * Z))
            layer[a, b] = layer[a, b] * (1 - col[3]) + np.array(col[:3]) * col[3]
        elif q.kind == 'button' and q.text:
            a, b = slice(int(y0 + q.y * Z), int(y0 + (q.y + q.h) * Z)), slice(int(x0 + q.x * Z), int(x0 + (q.x + q.w) * Z))
            layer[a, b] = (.35, .06, .05)
    p = image(layer)
    d = ImageDraw.Draw(p)
    for q in pieces:
        if q.label:
            col = tuple(int(255 * v) for v in list(q.label.color.values())[:3])
            d.text((x0 + (q.x + q.w / 2) * Z, y0 + (q.y + q.h / 2) * Z), q.label.text, fill=col, font=font('GameFontHighlightSmall', Z), anchor='mm')
        elif q.kind == 'button' and q.text:
            d.text((x0 + (q.x + q.w / 2) * Z, y0 + (q.y + 10) * Z), q.text, fill=(255, 210, 60), font=font('GameFontNormal', Z), anchor='mm')
        if q.kind != 'text':
            continue
        col = list(q.color.values())
        fill = tuple(int(255 * v * col[3]) for v in col[:3])
        for i, line in enumerate(wrap(q.text, q.font, q.w, Z)):
            f = font(q.font, Z)
            assert f.getlength(line) <= q.w * Z * 1.04 or ' ' not in line, line
            px = x0 + (q.x + (q.w - f.getlength(line) / Z) / 2 * (q.align == 'CENTER')) * Z
            py = y0 + (q.y + i * (FONTS[q.font] + 2)) * Z
            d.text((px + 1, py + 1), line, fill=(0, 0, 0), font=f)
            d.text((px, py), line, fill=fill, font=f)
    for i, (at, row, width) in enumerate(spots):
        col = c if i == page else rgb(t.colors['text'])
        d.text((x0 + (at + width / 2) * Z, y + (47 + row) * Z), TABS[i], fill=tuple(int(255 * v) for v in col), font=font('GameFontNormal', Z), anchor='mm')
    name = ' '.join(t.name.split())
    d.text((x + WINDOW * Z / 2, y + 17.5 * Z), name, fill=tuple(int(255 * v) for v in rgb(t.colors['text'])), font=font('GameFontNormal', Z), anchor='mm')
    d.rectangle([x + 202 * Z, y + 9.5 * Z, x + 218 * Z, y + 25.5 * Z], fill=(60, 48, 20), outline=(220, 180, 70), width=2)
    d.line([x + 206 * Z, y + 17.5 * Z, x + 214 * Z, y + 17.5 * Z], fill=(255, 225, 110), width=3)
    if minimized:
        d.line([x + 210 * Z, y + 13.5 * Z, x + 210 * Z, y + 21.5 * Z], fill=(255, 225, 110), width=3)
    im[clip] = np.asarray(p, np.float32) / 255
    if total > view:
        y0 += clip[0].start
        x0 += clip[1].start
        s = view * view / total
        im[int(y0):int(y0 + s * Z), int(x0 + (WINDOW - 2 * RIM - 3) * Z):int(x0 + (WINDOW - 2 * RIM) * Z)] = c
    return h


def hud(tid, opened=False, size=(W, H), ui_scale=1, with_dragon=True, other='DRUID_RESTORATION', level=60):
    W, H = size
    Z = H / 768 * ui_scale
    i = next(i for i, t in enumerate(load()) if t.id == tid)
    t, A = load()[i], grown(i, level)
    c = [float(v) for v in light(t)]
    im = ground(W, H)
    portrait(im, A, c, 43 * Z, 43 * Z, with_dragon=with_dragon, Z=Z, rage=t.token == 'WARRIOR')
    target(im, other, 290 * Z, 45 * Z, Z=Z)
    if t.token in ('ROGUE', 'DRUID'):
        combo(im, tid, 290 * Z, 45 * Z, Z=Z)
    if t.token == 'WARLOCK':
        a = resource(f'Point_{tid}')[:, :128]
        paint(im, a, (43 + 213) * Z, (43 + 73) * Z, 30 * Z, 30 * Z)
    window(im, A, t, 4 * Z, 164 * Z, Z=Z)
    # main bars
    ox, oy = W / 2 - 281 * Z, H - 43 * Z
    _, (draw,) = layout([(x, y, (n * PITCH - 2) * k, (r * PITCH - 2) * k) for x, y, n, r, k in STACK], [2.0], 1, dict(hideGround=opened), A['style'])
    for _, key, x, y, w, h, coords, fade, add in draw:
        if key == 'barCaps' and A['figure'] < 1:  # smaller at the same place: the end of the bar and the middle of its height
            s, end = A['figure'], x + w * (236 / 256 if x < 0 else 20 / 256)
            x, y, w, h = end - (end - x) * s, y - h * (1 - s) / 2, w * s, h * s
        paint(im, A[key], ox + x * Z, oy - y * Z, w * Z, h * Z, coords, fade, key in ('barSmoke', 'barGlow'), add)
    if opened:
        A = dict(A, buttonBackdrop=np.zeros((2, 2, 4), np.float32))
    for r in range(3):
        for n in range(12):
            button(im, A, ox + (n * PITCH + 22.5) * Z, oy - (r * 51 + 22.5) * Z, n + r, Z, binding=r == 0)
    # experience bar above them
    x, y, w = W / 2 - 281 * Z, H - 43 * Z - 200 * Z, 562 * Z
    aura(im, A, c, x - Z, y - Z, w + 2 * Z, 13 * Z, .42, Z=Z)
    edge(im, A, x - Z, y - Z, w + 2 * Z, 13 * Z, .36, Z=Z)
    im[int(y):int(y + 11 * Z), int(x):int(x + w)] = .03
    im[int(y):int(y + 11 * Z), int(x):int(x + w * .6)] = (.42, .1, .5)
    # Fit the detached bars between the minimap and bags.
    k = min(.8, (H / Z - 500) / (12 * PITCH - 2))
    x, y, h = W - 118 * Z, 365 * Z, (12 * PITCH - 2) * k * Z
    aura(im, A, c, x, y, 92 * k * Z, h, .62, Z=Z)
    edge(im, A, x, y, 92 * k * Z, h, .9 * k, Z=Z, ground=not opened)
    for b in range(2):
        for n in range(12):
            button(im, A, x + (b * PITCH + 22.5) * k * Z, y + (n * PITCH + 22.5) * k * Z, n + b, Z, None, k)
    # chat
    x, y, w, h = 43 * Z, H - 153 * Z, 265 * Z, 120 * Z
    aura(im, A, c, x - 2.5 * Z, y - 2.5 * Z, w + 5 * Z, h + 5 * Z, .5, border=.4, Z=Z)
    view = im[int(y):int(y + h), int(x):int(x + w)]
    view[:] = view * .45
    p = image(view)
    d = ImageDraw.Draw(p)
    for n, s in enumerate(('[1. General] Mira: LFM Uldaman, need a healer', '[Guild] Torben: gz on level 40!', '[Party] Sella: ready when you are', 'You receive loot: [Dragon Scale]x2')):
        d.text((8 * Z, (8 + n * 17) * Z), s, fill=((230, 180, 180), (70, 230, 90), (150, 160, 255), (60, 200, 60))[n], font=font('GameFontNormal', Z))
    view[:] = np.asarray(p, np.float32) / 255
    # damage meter, as in Meters.lua: around the rows and the title of 20 units above them
    x, y, w, h = W - 352 * Z, H - 345 * Z, 200 * Z, 130 * Z
    aura(im, A, c, x - 2.5 * Z, y - 2.5 * Z, w + 5 * Z, h + 5 * Z, .5, border=.4, Z=Z, flanks=46)
    view = im[int(y):int(y + h), int(x):int(x + w)]
    view[:] = view * .35
    rows = (('Mira', 1, (.25, .78, .92)), ('Torben', .82, (.78, .61, .43)), ('Sella', .66, (1, .96, .41)), ('Orik', .5, (.96, .55, .73)), ('Vessa', .31, (.53, .53, .93)))
    for n, (_, part, col) in enumerate(rows):
        view[int((22 + n * 21) * Z):int((41 + n * 21) * Z), :int(w * part)] = np.array(col) * .75
    p = image(view)
    d = ImageDraw.Draw(p)
    d.text((6 * Z, 4 * Z), 'Damage Done', fill=(255, 255, 255), font=font('GameFontNormal', Z))
    for n, (name, part, _) in enumerate(rows):
        d.text((6 * Z, (25 + n * 21) * Z), f'{n + 1}. {name}', fill=(255, 255, 255), font=font('GameFontNormal', Z))
        d.text((w - 6 * Z, (25 + n * 21) * Z), f'{part * 412:.1f}', fill=(255, 255, 255), font=font('GameFontNormal', Z), anchor='ra')
    view[:] = np.asarray(p, np.float32) / 255
    # bags and menu
    x, y = W - 226 * Z, H - 109 * Z
    aura(im, A, c, x - 3 * Z, y - 3 * Z, 211 * Z, 51 * Z, .55, True, Z=Z)
    for n in range(5):
        button(im, A, x + (n * 41 + 20) * Z, y + 22.5 * Z, n * 2, Z, None, .85)
    x, y = W - 281 * Z, H - 51 * Z
    aura(im, A, c, x - 3 * Z, y - 2 * Z, 255 * Z, 44 * Z, .55, True, Z=Z)
    for n in range(10):
        bx = x + n * 25 * Z
        im[int(y + 7 * Z):int(y + 33 * Z), int(bx + 5 * Z):int(bx + 23 * Z)] = .12 + .05 * (n % 3)
        nine(im, A['buttonBorder'], 40, bx + 2 * Z, y + 2 * Z, 24 * Z, 36 * Z, 30 / 128 * Z)
    # minimap
    size = 198 * Z * 512 / 368
    m = size * CROWN
    cx, cy = W - m / 2 - 4 * Z, m / 2
    minimap(im, A, cx - size / 2, cy - size / 2, size, 9, c)
    return image(im)


def castbar(im, A, t, x, y, part=.62, Z=Z, name='Shadowstrike'):
    """CastBar.lua around the free bar of 208 x 11 units with its name below. x, y: top left of the bar."""
    c = [float(v) for v in light(t)]
    X, Y, w, h = x - 3 * Z, y - 3 * Z, 214 * Z, 29 * Z
    aura(im, A, c, X, Y, w, h, .42, Z=Z)
    im[int(Y + Z):int(Y + h - Z), int(X + Z):int(X + w - Z)] = im[int(Y + Z):int(Y + h - Z), int(X + Z):int(X + w - Z)] * .12 + (.03 + .05 * np.array(rgb(t.colors['primary']))) * .88
    o = (30 - A['style'].get('rim', 0)) * .36 * Z
    nine(im, A['frameBorder'], 48, X - o, Y - o, w + 2 * o, h + 2 * o, .36 * Z)
    for side in (0, 1):
        cx = X + w + 12 * Z if side else X - 12 * Z
        paint(im, A['minimapFlanks'][:, side * 256:(side + 1) * 256], cx - 20 * Z, Y + h / 2 - 20 * Z, 40 * Z, 40 * Z)
    im[int(y):int(y + 11 * Z), int(x):int(x + 208 * Z)] = .06
    n = int(11 * Z)
    fill = np.asarray(Image.fromarray(np.uint8(resource(f'Cast_{t.id}') * 255)).resize((int(208 * Z), n), Image.LANCZOS), np.float32) / 255
    im[int(y):int(y) + n, int(x):int(x) + int(208 * part * Z)] = fill[:, :int(208 * part * Z), :3]
    im[int(y - Z):int(y + 12 * Z), int(x + (208 * part - 1) * Z):int(x + (208 * part + 1) * Z)] = 1
    p = image(im)
    d = ImageDraw.Draw(p)
    d.text((x + 104 * Z, y + 18 * Z), name, fill='white', font=font('GameFontHighlightSmall', Z), anchor='mm')
    d.text((x + 251 * Z, y + 5.5 * Z), '1.2', fill='white', font=font('GameFontNormalLarge', Z), anchor='lm', stroke_width=1, stroke_fill='black')
    im[:] = np.asarray(p, np.float32) / 255


def targetcast(im, tid, x, y, part=.6, Z=Z, name='Shadow Bolt', shield=False):
    """TargetCast.lua around the bar of 150 x 10 units below a target frame. x, y: top left of the bar."""
    if tid.startswith('MONSTER_'):
        t = monsters.LOOKS[tid[8:]]
        A = monster(tid[8:])
    else:
        i = next(i for i, t in enumerate(load()) if t.id == tid)
        t, A = load()[i], art(i)
    c = [float(v) for v in light(t)]
    X, Y, w, h = x - 3 * Z, y - 3 * Z, 156 * Z, 28 * Z
    aura(im, A, c, X, Y, w, h, .36, Z=Z)
    q = slice(int(Y + Z), int(Y + h - Z)), slice(int(X + Z), int(X + w - Z))
    im[q] = im[q] * .12 + (.03 + .05 * np.array(rgb(t.colors['primary']))) * .88
    o = (30 - A['style'].get('rim', 0)) * .32 * Z
    nine(im, A['frameBorder'], 48, X - o, Y - o, w + 2 * o, h + 2 * o, .32 * Z)
    paint(im, A['minimapFlanks'][:, 256:], X + (156 + 12 - 16) * Z, Y + h / 2 - 16 * Z, 32 * Z, 32 * Z)
    im[int(y):int(y + 10 * Z), int(x):int(x + 150 * Z)] = .06
    n = int(10 * Z)
    shade = (.62 + .38 * np.sin(np.linspace(.25, 2.6, n)))[:, None, None]
    im[int(y):int(y) + n, int(x):int(x + 150 * part * Z)] = shade * np.array((.6, .6, .6) if shield else (1, .72, .1))
    im[int(y - 2 * Z):int(y + 12 * Z), int(x + (150 * part - 1) * Z):int(x + (150 * part + 1) * Z)] = 1
    paint(im, ability(5), x - 22 * Z, y + 0 * Z, 20 * Z, 20 * Z)
    p = image(im)
    ImageDraw.Draw(p).text((x + 75 * Z, y + 16 * Z), name, fill='white', font=font('GameFontHighlightSmall', Z), anchor='mm')
    im[:] = np.asarray(p, np.float32) / 255


def enemies(out):
    """Target frames with their cast bars."""
    z = 2.6
    looks = (('WARLOCK_DESTRUCTION', 'Chaos Bolt'), ('MAGE_FROST', 'Frostbolt'), ('PRIEST_HOLY', 'Greater Heal'), ('DRUID_BALANCE', 'Starfire'), ('SHAMAN_ELEMENTAL', 'Lightning Bolt'),
             ('ROGUE_SUBTLETY', 'Bandage'), ('WARRIOR_FURY', 'Slam'), ('MONSTER_DEMON', 'Shadow Bolt'), ('MONSTER_UNDEAD', 'Frost Nova'))
    im = ground(int(3 * 262 * z), int(3 * 142 * z))
    for n, (tid, name) in enumerate(looks):
        x, y = (18 + n % 3 * 262) * z, (12 + n // 3 * 142) * z
        target(im, tid, x, y, Z=z)
        targetcast(im, tid, x + 43 * z, y + 95 * z, .35 + .07 * n, Z=z, name=name)
    image(im).save(out / 'enemies.png')


def ornaments(im, a, x, y, w, h, k, out, low):
    """FitWrap in Windows.lua. low: first texture pixel that is drawn, out: units outside of the window."""
    c, d, first, last = 48 * k, (out + 48) * k, 128 / 512, 384 / 512
    lo, hi = low / 512, 1 - low / 512
    def put(px, py, pw, ph, l, r, t, b): paint(im, a, x + px, y + py, pw, ph, (l, t, l, b, r, t, r, b))
    for px, l, r in ((-out * k, lo, first), (w - c, last, hi)):
        put(px, -out * k, d, d, l, r, lo, first)
        put(px, h - c, d, d, l, r, last, hi)
        n = max(1, round((h - 2 * c) / (256 * k)))
        for i in range(n):
            put(px, c + i * (h - 2 * c) / n, d, (h - 2 * c) / n, l, r, first, last)
    n = max(1, round((w - 2 * c) / (256 * k)))
    for i in range(n):
        put(c + i * (w - 2 * c) / n, -out * k, (w - 2 * c) / n, d, first, last, lo, first)
        put(c + i * (w - 2 * c) / n, h - c, (w - 2 * c) / n, d, first, last, last, hi)


def scores(out):
    """The scoreboard of a battleground with the score at the top of the screen. All names are made up."""
    z, looks = 1.0, ('ROGUE_SUBTLETY', 'PALADIN_HOLY', 'DRUID_BALANCE', 'WARLOCK_DESTRUCTION')
    im = ground(2 * 1160, 2 * 640)
    rows = [('Moonpetal', 0), ('Grimtusk', 1), ('Aldermere', 0), ('Zul\'kari', 1), ('Brightanvil', 0), ('Thornhoof', 1), ('Silverquill', 0), ('Duskmaw', 1), ('Oakenheart', 0), ('Rotgut', 1), ('Stormlatch', 0), ('Embertotem', 1)]
    for n, tid in enumerate(looks):
        i = next(i for i, t in enumerate(load()) if t.id == tid)
        A, ox, oy = art(i), n % 2 * 1160 + 68, n // 2 * 640 + 165
        c, w, h = A['light'], 1019, 420
        x = ox + 5
        ornaments(im, A['windowWrap'], x, oy, w, h, .5, 80, 0)
        for side in range(2):
            paint(im, A['minimapFlanks'][:, side * 256:(side + 1) * 256], (x + w + 10 if side else x - 10) - 30, oy + h + 5 - 30, 60, 60)
        im[oy:oy + h, x:x + w] = .03
        calm = (.25, .25, .25, .75, .75, .25, .75, .75)
        paint(im, A['windowPanel'], x, oy, w, 21, (.25, .4, .25, .5, .75, .4, .75, .5))
        paint(im, A['windowPanel'], ox + 8, oy + 23, 1016, 392, calm)
        paint(im, A['windowCrest'], ox + 516 - 93, oy + 219 - 93, 186, 186, alpha=.22)
        paint(im, np.array([[[*c, 0.]]], np.float32), ox + 8, oy + 23, 1016, 392, fade=('VERTICAL', 0, .07), add=True)
        im[oy + 26:oy + 76, ox + 11:ox + 1020] = np.array(c) * .16
        for k, (_, team) in enumerate(rows):
            im[oy + 78 + k * 16:oy + 93 + k * 16, ox + 12:ox + 990] = im[oy + 78 + k * 16:oy + 93 + k * 16, ox + 12:ox + 990] * .55 + np.array(((.05, .12, .3), (.3, .05, .04))[team]) * .45
        ornaments(im, A['windowWrap'], x, oy, w, h, .5, 6, 74)
        paint(im, A['windowCrest'], x + w / 2 - 36, oy - 24 - 36, 72, 72)
        # The score: 232 x 55 units and a row of flags below
        sx, sy, sw, sh = ox + 512 - 134, oy - 150, 268, 74
        aura(im, A, c, sx, sy, sw, sh, .36, Z=1)
        paint(im, A['windowPanel'], sx, sy, sw, sh, calm, alpha=.72)
        aura(im, dict(A, barSmoke=np.zeros_like(A['barSmoke'])), c, sx, sy, sw, sh, .36, border=.36, Z=1, flanks=38)
        for side, (col, part) in enumerate((((.1, .3, .8), .62), ((.75, .1, .08), .48))):
            bx = sx + 134 + (7 if side else -99)
            im[sy + 13:sy + 35, bx:bx + 92] = .05
            f = int(92 * part)
            im[sy + 13:sy + 35, bx + (92 - f if side else 0):bx + (92 if side else f)] = col
        p = image(im)
        d = ImageDraw.Draw(p)
        say = lambda tx, ty, s, col='white', a='mm', f=12: d.text((tx, ty), s, fill=col, font=ImageFont.load_default(f), anchor=a, stroke_width=1, stroke_fill=(0, 0, 0))
        say(ox + 512, oy + 11, 'Arathi Basin', (255, 209, 0))
        say(sx + 134 - 53, sy + 24, '1240 / 2000', f=11)
        say(sx + 134 + 53, sy + 24, '960 / 2000', f=11)
        say(sx + 134, sy + 52, 'Bases 3 : 2', f=11)
        for k, s in enumerate(('Name', 'Killing Blows', 'Honorable Kills', 'Deaths', 'Bases Assaulted', 'Honor')):
            say(ox + (60 if not k else 200 + k * 130), oy + 51, s, (255, 209, 0))
        for k, (name, team) in enumerate(rows):
            say(ox + 40, oy + 86 + k * 16, name, ((130, 190, 255), (255, 120, 100))[team], 'lm')
            for q in range(1, 6):
                say(ox + 200 + q * 130, oy + 86 + k * 16, str((k * 7 + q * 5) % (9 * q + 2) + (90 if q == 5 else 0)))
        im = np.asarray(p, np.float32).copy() / 255
        im = im[..., :3]
    image(im).save(out / 'scores.png')


def summary(out):
    """MatchSummary.lua in four looks, with the numbers of its example."""
    code = (ROOT / 'Modules/MatchSummary.lua').read_text('utf-8')
    column, side = map(int, re.search(r'COLUMN, SIDE = (\d+), (\d+)', code).groups())
    Z, w, h = 2, 5 * column + 2 * side, int(re.search(r'\+ 2 \* SIDE, (\d+)', code)[1])
    im = ground(2 * 1280, 2 * 330)
    looks = ('ROGUE_SUBTLETY', 'PRIEST_HOLY', 'DRUID_BALANCE', 'WARLOCK_DESTRUCTION')
    for n, tid in enumerate(looks):
        A, ox, oy = art(next(i for i, t in enumerate(load()) if t.id == tid)), n % 2 * 1280 + 640 - w, n // 2 * 330 + 165 - h
        c, W, H = A['light'], w * Z, h * Z
        aura(im, A, c, ox, oy, W, H, .36, Z=Z)
        paint(im, A['windowPanel'], ox, oy, W, H, (.25, .25, .25, .75, .75, .25, .75, .75), alpha=.86)
        ornaments(im, A['windowWrap'], ox, oy, W, H, .2 * Z, 80, 0)
        for s in range(2):
            paint(im, A['minimapFlanks'][:, s * 256:(s + 1) * 256], (ox + W if s else ox) - 23 * Z, oy + H / 2 - 23 * Z, 46 * Z, 46 * Z)
        p = image(im)
        d = ImageDraw.Draw(p)
        gold = tuple(int(255 * v) for v in c)
        say = lambda x, y, s, f, col: d.text((ox + x * Z, oy + y * Z), s, fill=col, font=font(f, Z), anchor='mt')
        say(w / 2, 11, 'Victory  \u00b7  Arathi Basin  \u00b7  18:24', 'GameFontNormal', (115, 255, 115))
        for i, (name, value, place) in enumerate((('Honor', '486', ''), ('Kills', '31', '#3 of 15'), ('Deaths', '4', ''), ('Damage', '48.3k', '#2 of 15'), ('Healing', '6,120', '#6 of 15'))):
            x = side + (i + .5) * column
            say(x, 32, value, 'GameFontHighlightLarge', 'white')
            say(x, 52, name, 'GameFontNormalSmall', gold)
            say(x, 66, place, 'GameFontHighlightSmall', (191, 191, 191))
        d.text((ox + W - 15 * Z, oy + 15 * Z), 'x', fill=(255, 209, 0), font=font('GameFontNormalLarge', Z), anchor='mm')
        im = np.asarray(p, np.float32)[..., :3].copy() / 255
    image(im).save(out / 'summary.png')


FRAMES = """
local locale, code, setup, open = ...
local ns, made = { Neutral = {} }, {}
assert(loadstring(locale))("PythonUI", ns)
local object = {}
object.__index = function(_, k) return object[k] or function() end end
local function make(kind, parent, font)
    local o = setmetatable({ kind = kind, parent = parent, font = font, x = 0, y = 0, shown = true, color = {} }, object)
    made[#made + 1] = o
    o.id = #made -- the same frame is another object in Python each time
    return o
end
function CreateFrame(kind, _, parent, template) return make(template and kind or "Frame", parent) end
function object:CreateTexture(_, layer) return make(layer == "HIGHLIGHT" and "Hover" or "Texture", self) end
function object:SetColorTexture(...) self.fill = { ... } end
function object:SetTexture(path) self.path = path end
function object:CreateFontString(_, _, font) return make("Text", self, font) end
function object:SetPoint(point, x, y, ...)
    if type(x) == "table" then x, y = ... end -- a frame and its point come first
    self.point, self.x, self.y = point, x or 0, -(y or 0)
end
function object:SetSize(w, h) self.w, self.h = w, h end
function object:SetWidth(w) self.w = w end
function object:SetHeight(h) self.h = h end
function object:GetHeight() return self.h end
function object:Hide() self.shown = false end
function object:Show() self.shown = true end
function object:SetFontObject(font) self.font = font end
function object:SetVertexColor(r) self.dim = r end
function object:SetText(t) self.text = t end
function object:SetJustifyH(a) self.align = a end
function object:SetTextColor(...) self.color = { ... } end
function object:SetShown(v) self.shown = v and true or false end
function object:SetEnabled(v) self.off = not v end
object.SetFrameLevel, object.GetFrameLevel = function() end, function() return 1 end
object.GetFontString = false
UIParent = make("Frame")
ns.Themes = { GetActive = function() return { colors = { accent = COLOR }, textures = {} } end }
assert(loadstring(setup))(ns)
assert(loadstring(code))("PythonUI", ns)
assert(loadstring(open))(ns)
for _, o in ipairs(made) do setmetatable(o, nil) end
return made
"""


PROFILES = """
local ns = ...
RAID_CLASS_COLORS = { MAGE = { r = .25, g = .78, b = .92 }, DRUID = { r = 1, g = .49, b = .04 } }
local sets = { ["Battlegrounds"] = {}, ["Calm raid"] = {}, ["Questing"] = {} }
ns.Profiles = { KINDS = { "world", "dungeon", "battle" }, Names = function() return { "Battlegrounds", "Calm raid", "Questing" } end,
    Characters = function() return { { name = "Aelin", class = "MAGE", character = {} }, { name = "Thornhoof", class = "DRUID", character = {} } } end,
    Own = function() return { auto = true, dungeon = "Calm raid", battle = "Battlegrounds", undo = {} } end,
    Has = function(_, n) return sets[n] ~= nil end, List = function() return sets end, Clean = function() end, Capture = function() end, Same = function() return true end }
""", """
local ns = ...
ns.ProfileWindow.pick = { name = "Calm raid" }
ns.ProfileWindow:Open()
ns.ProfileWindow.name.text, ns.ProfileWindow.code.text = "Calm raid", "PUI1:3f09a1c7:q1YqSy0qzszPU7KqVkrOz0vLTFeyMtBRSs7PS8tMV7Iy1FFKSixJVLIy0lFKzkjMy0vN"
ns.ProfileWindow.message.text = "Loaded: Calm raid"
"""

DUNGEON = """
local ns = ...
ITEM_QUALITY_COLORS = { [3] = { r = 0, g = .44, b = .87 } }
C_Item = { GetItemIconByID = function(item) return "Ability" .. item end }
InCombatLockdown = function() end
UIParent.GetSize = function() return 1920, 1080 end
function ns:Readable() return true end
ns.Battle = { Read = function(fn, ...) return fn and fn(...) end }
ns.TrackerParts = { clock = function(s) return ("%d:%02d"):format(math.floor(s / 60), s % 60) end }
ns.Components = { Register = function() end }
ns.Dungeon = { Count = function(self)
    local killed = 0
    for _, boss in ipairs(self.run.bosses) do if boss.killed then killed = killed + 1 end end
    return killed, #self.run.bosses
end }
""", """
local ns = ...
local w = ns.DungeonWindow
local db = {}
for key, value in pairs(w.defaults) do db[key] = value end
w:OnInitialize(db)
w:ApplyTheme({ colors = { accent = COLOR, text = { TEXT[1], TEXT[2], TEXT[3] } }, textures = {} }, "ROGUE", "SUBTLETY")
w:SetEnabled(true)
w:Example(true)
"""


def frames(tid, code, setup, opened):
    """Runs the code of a window with stand-ins for the frames of the game. Returns the window and all of them."""
    i, t = next((i, t) for i, t in enumerate(load()) if t.id == tid)
    rt = lua51.LuaRuntime()
    rt.execute('COLOR, TEXT = {%s}, {%s}' % tuple(', '.join(str(float(v)) for v in c) for c in (light(t), rgb(t.colors['text']))))
    read = lambda f: (ROOT / f).read_text('utf-8')
    items = list(rt.execute(FRAMES, read('Core/Locale.lua'), ' '.join(f'do {read("Modules/" + f)}\nend' for f in code.split('+')), setup, opened).values())
    return art(i), t, next(o for o in items if o.parent and o.parent.id == 1 and o.w), items


def written(p, items, root, ox, oy, Z):
    """Draws texts, buttons and plain surfaces of these frames. ox, oy: the window in pixels."""
    d = ImageDraw.Draw(p, 'RGBA')

    def place(o):
        if o.id == root.id:
            return ox, oy, root.w * Z, root.h * Z, True
        x, y, pw, ph, shown = place(o.parent)
        w, h, at = (o.w or pw / Z) * Z, (o.h or (13 if o.kind == 'Text' else ph / Z)) * Z, o.point or 'TOPLEFT'
        if o.kind == 'Text' and not o.w:
            w = d.textlength(o.text or '', font(o.font.replace('Disable', 'Highlight'), Z))
        x += o.x * Z + (0 if 'LEFT' in at else pw - w if 'RIGHT' in at else (pw - w) / 2)
        y += o.y * Z + (0 if 'TOP' in at else ph - h if 'BOTTOM' in at else (ph - h) / 2)
        return x, y, w, h, shown and o.shown is not False
    for o in sorted(items, key=lambda o: str(o.path).endswith('Check')):
        up = o
        while up is not None and up.id != root.id:
            up = up.parent
        if up is None or o.id == root.id:
            continue
        x, y, w, h, shown = place(o)
        if not shown:
            continue
        if o.kind == 'Texture' and o.fill and o.parent.id != root.id:
            d.rectangle((x, y, x + w - 1, y + h - 1), fill=tuple(int(255 * v) for v in o.fill.values()))
        elif o.kind == 'Texture' and str(o.path).startswith('Ability'):
            icon = image(ability(int(o.path[7:]) % 24) * (1, 1, 1, 1)).convert('RGB').resize((int(w), int(h)))
            p.paste(icon.point(lambda v: int(v * (o.dim or 1))), (int(x), int(y)))
        elif o.kind == 'Texture' and 'CheckBox' in str(o.path):
            if 'Up' in o.path:
                d.rounded_rectangle((x + 8, y + 8, x + 36, y + 36), 5, fill=(20, 20, 22), outline=(150, 135, 105), width=3)
            else:
                d.line((x + 13, y + 20, x + 20, y + 29, x + 35, y + 6), fill=(255, 209, 0), width=6)
        elif o.kind in ('Button', 'EditBox'):
            d.rounded_rectangle((x, y, x + w, y + h), 6, fill=(8, 8, 10, 230) if o.kind == 'EditBox' else (58, 52, 50, 255) if o.off else (128, 22, 14, 255), outline=(130, 115, 90, 255), width=2)
            f, name = font('GameFontNormal', Z), o.text or ''
            while d.textlength(name, f) > w - 12:
                name = name[:-1]
            left = o.kind == 'EditBox'
            d.text((x + 10 if left else x + w / 2, y + h / 2), name, fill='white' if left else (130, 130, 130) if o.off else (255, 209, 0), font=f, anchor='lm' if left else 'mm')
        elif o.kind == 'Text' and o.text:
            col = [int(255 * v) for v in o.color.values()][:3] or ([255, 209, 0] if 'Normal' in o.font else [130, 130, 130] if 'Disable' in o.font else [255] * 3)
            f, lines = font(o.font.replace('Disable', 'Highlight'), Z), ['']
            for word in o.text.split():
                if d.textlength(lines[-1] + word, f) > w:
                    lines.append('')
                lines[-1] += word + ' '
            top = 'TOP' in (o.point or 'TOPLEFT')
            side = {'CENTER': 'm', 'RIGHT': 'r'}.get(o.align, 'l')
            for n, line in enumerate(lines):
                d.text((x + {'m': w / 2, 'r': w, 'l': 0}[side], y + n * 13 * Z if top else y + h / 2), line.strip(), fill=tuple(col), font=f, anchor=side + ('t' if top else 'm'))


def profiles(out):
    """ProfileWindow.lua itself."""
    Z = 2
    A, t, root, items = frames('MAGE_FROST', 'ProfileWindow.lua', *PROFILES)
    W, H, ox, oy = root.w * Z, root.h * Z, 100, 80
    im = ground(int(W) + 200, int(H) + 160)
    aura(im, A, A['light'], ox, oy, W, H, .36, Z=Z)
    paint(im, A['windowPanel'], ox, oy, W, H, (.25, .25, .25, .75, .75, .25, .75, .75), alpha=.97)
    ornaments(im, A['windowWrap'], ox, oy, W, H, .2 * Z, 90, 0)
    p = image(im).convert('RGB')
    written(p, items, root, ox, oy, Z)
    p.save(out / 'profiles.png')


def dungeon(out):
    """DungeonWindow.lua itself, with its example in four looks."""
    Z, looks = 2, ('ROGUE_SUBTLETY', 'PRIEST_HOLY', 'DRUID_BALANCE', 'WARLOCK_DESTRUCTION')
    all = [frames(tid, 'DungeonWindow.lua', *DUNGEON) for tid in looks]
    w, h = all[0][2].w, all[0][2].h
    im = ground(4 * (w + 40) * Z + 40 * Z, int((h + 80) * Z))
    for n, (A, t, root, items) in enumerate(all):
        x, y = (40 + n * (w + 40)) * Z, 40 * Z
        aura(im, A, A['light'], x + 14 * Z, y + 14 * Z, (w - 28) * Z, (h - 28) * Z, .35, Z=Z)
        nine(im, A['windowPanel'], 48, x, y, w * Z, h * Z, .5 * Z)
        paint(im, A['windowHeader'], x, y + 2 * Z, w * Z, 31 * Z)
    p = image(im).convert('RGB')
    for n, (A, t, root, items) in enumerate(all):
        written(p, items, root, (40 + n * (w + 40)) * Z, 40 * Z, Z)
    p.save(out / 'dungeon.png')


RUN = """
local ns = ...
UIParent.GetSize = function() return 1920, 1080 end
C_Timer = { After = function() end }
function ns:Readable() return true end
function ns:Money(v) return v >= 10000 and ("%dg %ds"):format(v / 10000, v / 100 % 100) or ("%ds"):format(v / 100) end
ns.Battle = { Read = function() end }
ns.TrackerParts = { clock = function(s) return ("%d:%02d"):format(math.floor(s / 60), s % 60) end }
ns.Runs = { Short = function(_, v) v = math.floor(v + .5) return v >= 10000 and ("%.1fk"):format(v / 1000) or v >= 1000 and ("%d,%03d"):format(v / 1000, v % 1000) or tostring(v) end }
ns.XpTracker = { Level = function() return {} end }
ns.Components = { Register = function() end }
""", """
local ns = ...
local s, db = ns.RunSummary, {}
for key, value in pairs(s.defaults) do db[key] = value end
s:OnInitialize(db)
s:ApplyTheme({ colors = { accent = COLOR }, textures = {} })
s:SetEnabled(true)
s:Example()
s.ground.shown = false
"""

READY = """
local ns = ...
C_Timer = { After = function() end }
local make = CreateFrame
function CreateFrame(...)
    local f = make(...)
    f.CreateAnimationGroup = function()
        local g = setmetatable({}, { __index = function() return function() end end })
        g.CreateAnimation = function() return setmetatable({}, { __index = function() return function() end end }) end
        return g
    end
    return f
end
ns.Skin = { Color = function() return unpack(COLOR) end, Texture = function() end, Clamp = function(v) return v end }
ns.Plaque = { New = function(parent) return { frame = make("Frame", parent), Paint = function() end, SetShown = function() end } end }
""", """
local ns = ...
local L, n = ns.L, ns.Notice
n:Create()
n.text.GetStringHeight = function() return 3 * 13 end
n:Show(L.readyTitle, "", { "Ability4", "Ability8", "Ability15" }, { top = 150, scale = 1 })
n.text.shown = false
"""


def run(out):
    """RunSummary.lua itself with its example in four looks, and Notice.lua with the lines of the ready list."""
    Z, looks = 2, {'ROGUE_SUBTLETY': 'Instant Poison (off hand)', 'PRIEST_HOLY': 'Power Word: Fortitude', 'DRUID_BALANCE': 'Mark of the Wild', 'WARLOCK_DESTRUCTION': 'Demon Armor'}
    im = ground(2 * 1280, 2 * 660)
    spots = []
    for n, tid in enumerate(looks):
        for part, (code, setup, opened) in enumerate((('RunSummary.lua', *RUN), ('../Skins/Notice.lua', *READY))):
            A, t, root, items = frames(tid, code, setup, opened)
            W, H = root.w * Z, root.h * Z
            ox, oy = n % 2 * 1280 + 640 - W / 2, n // 2 * 660 + (40 if part == 0 else 340)
            aura(im, A, A['light'], ox, oy, W, H, .36, Z=Z)
            paint(im, A['windowPanel'], ox, oy, W, H, (.25, .25, .25, .75, .75, .25, .75, .75), alpha=.94 if part else .86)
            ornaments(im, A['windowWrap'], ox, oy, W, H, .2 * Z, 80, 0)
            if not part:
                for s in range(2):
                    paint(im, A['minimapFlanks'][:, s * 256:(s + 1) * 256], (ox + W if s else ox) - 23 * Z, oy + H / 2 - 23 * Z, 46 * Z, 46 * Z)
            spots.append((items, root, ox, oy, part, looks[tid]))
    p = image(im).convert('RGB')
    d = ImageDraw.Draw(p)
    pieces, gear, buffs, bags = re.findall(r'ready(?:Gear|Pieces|Buffs|Bags) = "([^"]+)"', (ROOT / 'Core/Locale.lua').read_text('utf-8'))
    for items, root, ox, oy, part, missing in spots:
        written(p, items, root, ox, oy, Z)
        if not part:
            d.text((ox + (root.w - 15) * Z, oy + 15 * Z), 'x', fill=(255, 209, 0), font=font('GameFontNormalLarge', Z), anchor='mm')
        for k, line in enumerate((gear % (pieces % 2, 12), buffs % missing, bags % 3) if part else ()):
            d.text((ox + root.w * Z / 2, oy + (84 + 13 * k) * Z), line, fill='white', font=font('GameFontHighlight', Z), anchor='mt')
    p.save(out / 'run.png')


NEWS = """
local ns = ...
local make = CreateFrame
function CreateFrame(...)
    local f = make(...)
    f.CreateAnimationGroup = function()
        local g = setmetatable({}, { __index = function() return function() end end })
        g.CreateAnimation = function() return setmetatable({}, { __index = function() return function() end end }) end
        return g
    end
    f.SetAlpha, f.SetScale = function() end, function() end
    return f
end
UIParent.GetHeight = function() return 768 end
C_Timer, C_Item = { After = function() end }, {}
InCombatLockdown, UnitAffectingCombat, GetTime = function() end, function() end, function() return 0 end
function ns:Readable() return true end
function ns:Growing() return false end
function ns:RunOutOfCombat(_, fn) fn() end
ns.database = {}
ns.Themes.GetActive = function() return { colors = { glow = COLOR, accent = COLOR, text = TEXT }, textures = {} } end
local on = { enabled = true, blink = true, motion = true }
ns.Components = { Register = function() end, byID = { living = { db = on }, moments = { db = on } } }
ns.Skin = { Color = function() return unpack(COLOR) end, Texture = function() end, Clamp = function(v) return v end,
    NewMover = function(m) m.Update, m.Arrange, m.Placed, m.Actions = function() end, function() end, function() return true end, function() end return m end }
ns.Plaque = { New = function(parent) return { frame = make("Frame", parent), Paint = function() end, SetShown = function() end } end }
"""


def news(out):
    """Welcome.lua and Skins/Moments.lua themselves, in different looks."""
    Z, im, spots = 2, ground(2 * 1180, 2 * 480), []
    shows = [('PRIEST_DISCIPLINE', 'Setup.lua+Welcome.lua', '(...).Welcome:Open()', 70, 90)]
    for n, tid in enumerate(('ROGUE_SUBTLETY', 'MAGE_FIRE', 'WARLOCK_AFFLICTION', 'PALADIN_HOLY')):
        play = f'local m, db = (...).Moments, {{}} for k, v in pairs(m.defaults) do db[k] = v end m:OnInitialize(db) m:ApplyTheme({{ textures = {{}} }}) m:SetEnabled(true) m.example = {n} m:Example()'
        shows.append((tid, '../Skins/Moments.lua', play, 700, 50 + n * 108))
    for tid, code, opened, x, y in shows:
        A, t, root, items = frames(tid, code, NEWS, opened)
        ox, oy, W, H = x * Z, y * Z, root.w * Z, root.h * Z
        big = 'Welcome' in code
        k, crest = (.26, 74) if big else (.2, 54)
        aura(im, A, A['light'], ox, oy, W, H, .3 if big else .4, Z=Z)
        paint(im, A['windowPanel'], ox, oy, W, H, (.25, .25, .25, .75, .75, .25, .75, .75), alpha=.96)
        if not big:
            s = root.h * .8 * Z
            paint(im, A['windowCrest'], ox + W - s - 6, oy + H - s - 6, s, s, alpha=.2)
        ornaments(im, A['windowWrap'], ox, oy, W, H, k * Z, 80, 0)
        paint(im, A['windowCrest'], ox + W / 2 - crest * Z / 2, oy - .38 * crest * Z - crest * Z / 2, crest * Z, crest * Z)
        for s in range(0 if big else 2):
            paint(im, A['minimapFlanks'][:, s * 256:(s + 1) * 256], (ox + W + 12 * Z if s else ox - 12 * Z) - 23 * Z, oy + H / 2 - 23 * Z, 46 * Z, 46 * Z)
        if 'example = 1 ' in opened:
            paint(im, ability(4), ox + 18 * Z, oy + H / 2 - 17 * Z, 38 * Z, 38 * Z)
            paint(im, A['buttonBorder'], ox + 13.6 * Z, oy + H / 2 - 21.4 * Z, 46.8 * Z, 46.8 * Z)
        spots.append((items, root, ox, oy))
    p = image(im).convert('RGB')
    for items, root, ox, oy in spots:
        written(p, items, root, ox, oy, Z)
    p.save(out / 'news.png')


def stun(im, A, t, cx, cy, size, wide, high, border, smoke_, side, Z, words=('Stunned', '4.2 seconds')):
    """Combat.lua around the stun alert of the game, whose texts have 22 and 20 units. wide: None fits to the words."""
    k = size * Z
    fonts = [font('GameFontNormal', n * k / FONTS['GameFontNormal']) for n in (22, 20)]
    length = max(f.getlength(s) for f, s in zip(fonts, words)) / k
    w, h = (wide or length + 54 + 24) * k, high * k
    x, y = cx - w / 2, cy - h / 2
    aura(im, A, A['light'], x, y, w, h, smoke_, Z=k)
    paint(im, A['windowPanel'], x, y, w, h, (.25, .35, .25, .65, .75, .35, .75, .65))
    o = (30 - A['style'].get('rim', 0)) * border * k
    nine(im, A['frameBorder'], 48, x - o, y - o, w + 2 * o, h + 2 * o, border * k)
    for s in range(2):
        paint(im, A['minimapFlanks'][:, s * 256:(s + 1) * 256], (x + w + 12 * k if s else x - 12 * k) - side * k / 2, cy - side * k / 2, side * k, side * k)
    ix = cx - (6 + length) / 2 * k
    paint(im, ability(9), ix - 24 * k, cy - 24 * k, 48 * k, 48 * k)
    paint(im, A['buttonBorder'], ix - 29.5 * k, cy - 29.5 * k, 59 * k, 59 * k)
    p = image(im)
    d = ImageDraw.Draw(p)
    for f, s, dy, col in zip(fonts, words, (-11, 12), ((255, 209, 0), 'white')):
        px = cx + (27 - length / 2) * k
        d.text((px + 2, cy + dy * k + 2), s, fill='black', font=f, anchor='lm')
        d.text((px, cy + dy * k), s, fill=col, font=f, anchor='lm')
    im[:] = np.asarray(p, np.float32) / 255


def signals(out):
    """The stun alert before and after 1.9.2, and the big icon of a long cooldown, at 1080p."""
    im = ground(1440, 900)
    for n, tid in enumerate(('ROGUE_SUBTLETY', 'PALADIN_HOLY', 'DRUID_FERAL')):
        i = next(i for i, t in enumerate(load()) if t.id == tid)
        t, A = load()[i], dict(art(i))
        A['light'] = [float(v) for v in light(t)]
        y = 190 + n * 270
        stun(im, A, t, 330, y, 1, 284, 70, .42, .5, 38, Z)
        stun(im, A, t, 800, y, .7, None, 60, .34, .34, 26, Z)
        s = 56 * Z
        paint(im, A['buttonGlow'], 1210 - s * .75, y - s * .75, s * 1.5, s * 1.5, alpha=.5)
        paint(im, ability(3 + 4 * n), 1210 - s / 2, y - s / 2, s, s)
        paint(im, A['buttonBorder'], 1210 - s * 64 / 104, y - s * 64 / 104, s * 128 / 104, s * 128 / 104)
    p = image(im).convert('RGB')
    d = ImageDraw.Draw(p)
    for x, s in ((330, 'Before'), (800, 'Now'), (1210, 'New: long cooldown ready')):
        d.text((x, 45), s, fill='white', font=font('GameFontNormalLarge', 1.6), anchor='mm', stroke_width=2, stroke_fill='black')
    p.save(out / 'signals.png')


WHEEL = {k: float(eval(v)) for k, v in re.findall(r'^local (OPENING|CROWN) = ([\d.]+)', (ROOT / 'Skins/Wheel.lua').read_text('utf-8'), re.M)}
EMBLEM, EMBLEM_X = map(float, re.search(r'EMBLEM, EMBLEM_X = ([\d.]+), ([\d.]+)', (ROOT / 'Skins/Wheel.lua').read_text('utf-8')).groups())


def wheel(im, A, t, cx, cy, Z=Z, time=9):
    """Wheel.lua behind a plain stand-in for the wheel of the game. cx, cy: its middle."""
    c = [float(v) for v in light(t)]
    q, size = A['style'], WHEEL['OPENING'] * 512 / 368
    def put(a, k, add=False, alpha=1, dx=0):
        s = size * k * Z
        paint(im, a, cx - s / 2 + dx * size * Z, cy - s / 2, s, s, add=add, alpha=alpha)
    k = .62 * q['smoke']
    put(A['minimapCrown'], WHEEL['CROWN'])
    put(turn(A['minimapSmoke'], 360 * time * q['speed'] / 80), 1, q['add'], k)
    put(A['minimapRing'], 1)
    put(turn(A['minimapSmoke'], 360 * time * q['speed'] / 47, True), 1, q['add'], .55 * k)
    put(A['minimapOrnament'], 1)
    for side in (0, 1):
        put(A['minimapFlanks'][:, side * 256:(side + 1) * 256], EMBLEM / size, dx=EMBLEM_X if side else -EMBLEM_X)
    y, x = np.mgrid[0:im.shape[0], 0:im.shape[1]]
    r, a = np.hypot(x - cx, y - cy) / Z, np.degrees(np.arctan2(cy - y, x - cx)) % 360
    disc = np.clip(233 - r, 0, 1) * np.clip(r - 62, 0, 1)
    line = abs((a + 22.5) % 45 - 0) * np.pi / 180 * r < 1.2
    im[:] = im * (1 - .86 * disc[..., None]) + (np.array((.09, .085, .08)) * .86 + .1 * line[..., None]) * disc[..., None]
    pick = disc * (abs(a - 90) < 22.5)
    im[:] = np.clip(im + (pick * (.12 + .5 * np.exp(-(233 - r).clip(0) / 18)))[..., None] * np.array(c), 0, 1)
    aura(im, A, c, cx - 66 * Z, cy - 327 * Z, 132 * Z, 34 * Z, .3, True, Z=Z)
    p = image(im)
    d = ImageDraw.Draw(p)
    names = ('Map', 'Character', 'Spellbook', 'Bags', 'Quests', 'Social', 'Talents', 'Game Menu')
    for n, name in enumerate(names):
        g = np.radians(n * 45)
        px, py = cx + 145 * np.cos(g) * Z, cy - 145 * np.sin(g) * Z
        d.ellipse((px - 24 * Z, py - 24 * Z, px + 24 * Z, py + 24 * Z), fill=(70, 62, 52), outline=(190, 160, 100), width=3)
        d.text((px, py + 34 * Z), name, fill=(255, 210, 60), font=font('GameFontNormal', Z), anchor='mm')
    d.text((cx, cy - 310 * Z), 'Main Menu', fill=tuple(int(255 * v) for v in rgb(t.colors['text'])), font=font('GameFontNormalLarge', Z), anchor='mm')
    im[:] = np.asarray(p, np.float32) / 255


def cast(tid):
    i = next(i for i, t in enumerate(load()) if t.id == tid)
    t, A, z = load()[i], art(i), 2.4
    im = ground(1720, 1010)
    castbar(im, A, t, 130, 110, Z=z)
    for n in range(12):
        x, y = 90 + n % 6 * 118, 330 + n // 6 * 130
        button(im, A, x, y, n, z, 'buttonHover' if n in (1, 4) else 'checked' if n == 8 else 'buttonPressed' if n == 10 else None, binding=True)
    wheel(im, A, t, 1230, 505, Z=1.3)
    return image(im)


QUALITY = [(.62, .62, .62), (1, 1, 1), (.12, 1, 0), (0, .44, .87), (.64, .21, .93), (1, .5, 0)]
GOLD = (1, .82, .25)


def decorate(im, A, x, y, size, quality, flash, Z):
    """The icon of an item as in Skins/Loot.lua. x, y: its top left corner."""
    cx, cy = x + size * Z / 2, y + size * Z / 2
    put = lambda a, k, add=False, alpha=1: paint(im, a, cx - k * size * Z / 2, cy - k * size * Z / 2, k * size * Z, k * size * Z, add=add, alpha=alpha)
    if quality > 1:
        put(tint(shared('ButtonDepth')[:, :256], QUALITY[quality]), 1.48, True, .9)
    put(ability(quality + int(y) % 5), 1)
    put(A['buttonBorder'], 128 / 104)
    if flash:
        put(A['buttonGlow'], 1.5, True, flash)


def loot(out, ids):
    """For each theme all five windows: loot, need and greed, results, controller list, master looter.
    The flash at its brightest. Letters and circles stand in for the game's own buttons."""
    Z = 1.7
    WIDE, HIGH = 1470, 400
    im = ground(int(WIDE * Z), int(HIGH * Z * len(ids)))
    words = []

    def text(s, x, y, col, size=12, anchor='la'):
        words.append((s, x, y, col, size, anchor))

    def frame(A, c, x, y, w, h, smoke, outset):
        aura(im, A, c, (x - outset) * Z, (y - outset) * Z, (w + 2 * outset) * Z, (h + 2 * outset) * Z, smoke, plate=True, border=.36, Z=Z)

    def card(q, x, y, w, h):
        area = im[int(y * Z):int((y + h) * Z), int(x * Z):int((x + w) * Z)]
        area[:] = area * .6 + np.array(QUALITY[q], np.float32) * .07

    def disc(name, x, y, col, size=32):
        r = np.hypot(*np.mgrid[-1:1:64j, -1:1:64j])
        paint(im, np.dstack([(r < .7) * v for v in col] + [r < .7]).astype(np.float32), x * Z, y * Z, size * Z, size * Z)
        text(name, x + size / 2, y + size / 2, (0, 0, 0), anchor='mm')

    def roll(A, x, y, item, spots):
        name, q, hint, col, flash, best = item
        decorate(im, A, (x + 10) * Z, (y + 11) * Z, 34, q, flash, Z)
        for part, (bx, by) in spots.items():
            if part == best:
                paint(im, tint(shared('Halo'), col), (x + bx - 15) * Z, (y + by - 15) * Z, 62 * Z, 62 * Z, add=True, alpha=1 if part == 'need' else .6)
            disc(part[0].upper(), x + bx, y + by, dict(need=(.9, .75, .5), greed=GOLD).get(part, (.8, .2, .15)))
        for right, colour in ((193, (0, 0, 0)), (140, (.75, .7, .1))):
            im[int((y + 57) * Z):int((y + 65) * Z), int((x + 3) * Z):int((x + right) * Z)] = colour
        lines = wrap(name, 'GameFontNormal', 125, Z)
        for j, line in enumerate(lines):
            text(line, x + 60, y + 30 + (j - (len(lines) - 1) / 2) * 12, QUALITY[q], anchor='lm')
        text(hint, x + 60, y + 50, col, 10, 'lm')

    for n, tid in enumerate(ids):
        i = next(i for i, t in enumerate(load()) if t.id == tid)
        A, c, top = art(i), [float(v) for v in light(load()[i])], HIGH * n + 28
        # Loot
        x, rows = 30, [('Truefaith Gloves', 4, 'Upgrade', c, 1), ('Archivist Cape', 3, 'On your gear list', c, .6),
                       ('Green Lens', 2, 'o Sells for 1g 20s', GOLD, 0), ('Runecloth', 1, 'Common', (1, 1, 1), 0)]
        frame(A, c, x, top, 220, 243, .5, 2)
        text('Items', x + 110, top + 11, GOLD, anchor='mm')
        for k, (name, q, hint, col, flash) in enumerate(rows):
            rx, ry = x + 10, top + 28 + 48 * k
            card(q, rx, ry, 200, 46)
            decorate(im, A, (rx + 5) * Z, (ry + 4) * Z, 37, q, flash, Z)
            text(name, rx + 50, ry + 14, QUALITY[q])
            text(hint, rx + 196, ry + 2, col, 9, 'ra')
        # Need and greed
        rolls = [('Truefaith Vestments of the Owl', 4, 'Upgrade', c, 1, 'need'), ('Cadaverous Belt', 3, 'o Greed: sells for 1g 20s', GOLD, 0, 'greed'),
                 ('Green Lens of Healing', 2, 'Upgrade at level 24', c, .6, None)]
        for k, item in enumerate(rolls):
            y = top + 6 + 100 * k
            frame(A, c, 300, y, 277, 67, .42, 4)
            roll(A, 300, y, item, dict(need=(202, 7), greed=(202, 34), Pass=(240, 5)))
        # Results of the rolls
        x = 630
        frame(A, c, x, top, 261, 330, .6, 2)
        text('Loot Rolls', x + 130, top + 11, GOLD, anchor='mm')
        for k, (name, q, winner) in enumerate((('Truefaith Vestments', 4, 'Mira 94'), ('Cadaverous Belt', 3, 'Toran 61'), ('Green Lens', 2, 'Mira 12'))):
            rx, ry = x + 16, top + 96 + 64 * k
            card(q, rx, ry, 218, 58)
            decorate(im, A, (rx + 6) * Z, (ry + 5) * Z, 48, q, 0, Z)
            text(name, rx + 60, ry + 8, QUALITY[q])
            text(winner, rx + 211, ry + 38, (.3, 1, .3), 12, 'ra')
        # List of the controller
        x = 940
        frame(A, c, x, top, 300, 45 + 75 * 3, .6, 2)
        text('Loot Rolls', x + 150, top + 11, GOLD, anchor='mm')
        for k, item in enumerate(rolls):
            rx, ry = x + 11, top + 31 + 75 * k
            im[int(ry * Z):int((ry + 67) * Z), int(rx * Z):int((rx + 277) * Z)] *= .65
            roll(A, rx, ry, item, dict(need=(216, 34), greed=(198, 7), Pass=(242, 7)))
        # Master looter
        x = 1250 + 20
        frame(A, c, x, top, 180, 63 + 23 * 5, .5, 2)
        decorate(im, A, (x + 14) * Z, (top + 29) * Z, 28, 4, 0, Z)
        text('Truefaith Vestments', x + 50, top + 43, QUALITY[4], 10, 'lm')
        for k, name in enumerate(('Mira', 'Toran', 'Selwyn', 'Brakka', 'Ondre')):
            text(name, x + 18, top + 73 + 23 * k, (1, .96, .41), 12, 'lm')
    pic = image(im)
    d = ImageDraw.Draw(pic)
    for s, x, y, col, size, anchor in words:
        d.text((x * Z, y * Z), s, fill=tuple(int(255 * v) for v in col), font=ImageFont.load_default(size * Z), anchor=anchor, stroke_width=1, stroke_fill='black')
    pic.save(out / 'loot.png')


def pages(out, ids):
    """All pages of the window, long enough to read all of the text."""
    im = ground(len(PAGES) * len(ids) * 370, 1130)
    for n, tid in enumerate(ids):
        tid, _, level = tid.partition('@')
        i = next(i for i, t in enumerate(load()) if t.id == tid)
        for page in range(len(PAGES)):
            window(im, art(i), load()[i], (len(PAGES) * n + page) * 370 + 10, 8, 700, page, level=int(level or 60))
    image(im).save(out / 'pages.png')


def job(a):
    if a[1:] == ('enemies',):
        return enemies(a[0])
    if a[1:] == ('scores',):
        return scores(a[0])
    if a[1:] == ('summary',):
        return summary(a[0])
    if a[1:] == ('profiles',):
        return profiles(a[0])
    if a[1:] == ('dungeon',):
        return dungeon(a[0])
    if a[1:] == ('run',):
        return run(a[0])
    if a[1:] == ('news',):
        return news(a[0])
    if a[1:] == ('signals',):
        return signals(a[0])
    if len(a) == 1:
        return zoo(*a)
    if len(a) == 4:
        return loot(*a[:2])
    if a[1:] == ('cast',):
        return cast(a[0][0]).save(a[0][1] / f'{a[0][0]}_cast.png')
    if len(a) == 2:
        return pages(*a)
    tid, out, opened = a
    im = hud(tid, opened)
    im.save(out / f'{tid}{"_open" if opened else ""}.png')


if __name__ == '__main__':
    args = sys.argv[1:]
    opened = '--open' in args
    args = [a for a in args if not a.startswith('--')]
    out = Path(args[0])
    out.mkdir(parents=True, exist_ok=True)
    ids = args[1:] or [t.id for t in load() if t.key != 'DEFAULT']
    with ProcessPoolExecutor(min(WORKERS, 8)) as p:
        list(p.map(job, [(out, ids, 0, 0)] if '--loot' in sys.argv else [(out, 'enemies')] if '--enemies' in sys.argv else [(out, 'scores')] if '--scores' in sys.argv else [(out, 'summary')] if '--summary' in sys.argv else [(out, 'profiles')] if '--profiles' in sys.argv else [(out, 'dungeon')] if '--dungeon' in sys.argv else [(out, 'run')] if '--run' in sys.argv else [(out, 'signals')] if '--signals' in sys.argv else [(out, 'news')] if '--news' in sys.argv else [(out,)] if '--monsters' in sys.argv else [((i, out), 'cast') for i in ids] if '--cast' in sys.argv else [(out, ids)] if '--pages' in sys.argv else [(i, out, opened) for i in ids]))
