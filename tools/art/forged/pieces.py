"""All pictures of the interface in the carved style, each with the size and the openings that the addon expects.

    python pieces.py OLD OUT [LOOK ...]     OLD: Media folder of version 2.7.5, whose figures are cast anew
    git archive v2.7.5 PythonUI/Media | tar x -C <folder>  gives it
"""
import colorsys
import os
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
import air
import kit
import fit
from build import tga
from kit import BODY, HOLE, JEWEL, METAL, Forge, finish, over, recast, sm
from looks import LOOKS, SNOW, STONE, VINES, light
from motif import KIND
from plain import pattern
from pyart import pad
from pyart.wrap import ICON
from rims import rim, round_

kit.motif = lambda look, u, v: pattern(look, KIND, u, v)  # a band is named by the look, not by the motif
PX = 2.2
HW, HH = 164.5, 47.0
OWN_CREST = {'MAGE_ARCANE', 'PRIEST_SHADOW', 'WARLOCK_AFFLICTION'}  # their old medallions looked like others
folder = lambda i: ('Monsters/' if i.startswith('MONSTER') else '') + (lambda a, b: b.title() if a == 'MONSTER' else f'{a.title()}/{b.title()}')(*i.split('_', 1))
CELLS = {'ROGUE_SUBTLETY': 10}  # so many cells of the pattern in the part that repeats: feathers fit five times
DARKER = {'WARLOCK_AFFLICTION': .62, 'PRIEST_SHADOW': .88}  # figures in the color of the night
OLD_HUE = {'WARRIOR_ARMS': .72, 'PALADIN_PROTECTION': .61}  # the old color that turns into the new one, if it is not the strongest


def load(old, look, name):
    p = Path(old) / folder(look) / f'{name}.tga'
    return np.asarray(Image.open(p).convert('RGBA'), np.float32) / 255 if p.exists() else None


def main_hue(a):
    """The strongest color of a picture"""
    rgb = a[a[..., 3] > .5][:, :3]
    if not len(rgb): return None
    hi, lo = rgb.max(1), rgb.min(1); s = (hi - lo) * (hi > .15); hsv = np.asarray(Image.fromarray((rgb[None] * 255).astype(np.uint8)).convert('HSV'))[0, :, 0]
    return np.argmax(ndi.gaussian_filter1d(np.bincount(hsv, s, 256), 6, mode='wrap')) / 256


def rehue(a, old, new, near=.13):
    """Turns one color of a picture into another; other colors, such as gold beside blue, stay."""
    if old is None: return a
    hsv = np.asarray(Image.fromarray((a[..., :3].clip(0, 1) * 255).astype(np.uint8)).convert('HSV'), np.float32) / 255
    h, s, _ = colorsys.rgb_to_hsv(*new); d = (hsv[..., 0] - old + .5) % 1 - .5; k = sm((near - np.abs(d)) / .05)[..., None]
    b = np.dstack([(h + d * .5) % 1, np.clip(hsv[..., 1] * (.55 + .5 * s), 0, 1), hsv[..., 2]]); b = np.asarray(Image.fromarray((b * 255).astype(np.uint8), 'HSV').convert('RGB'), np.float32) / 255
    return np.concatenate([a[..., :3] * (1 - k) + b * k, a[..., 3:]], 2)


class Look:
    def __init__(s, name, old):
        s.id, s.old, s.look = name, old, LOOKS[name]; s.kind, s.base, s.metal, s.jewel = s.look[:4]
        s.seed = zlib.crc32(name.encode()) % 997; s.vines = VINES.get(name); s.snow = name in SNOW
        for n in ('BarCaps', 'PortraitRing'):
            a = load(old, name, n)
            if a is not None: s.hue = OLD_HUE.get(name, main_hue(a)); break

    def F(s, w, h, z, k, **kw): f = Forge(w, h, z, s.look, s.seed + k, **kw); f.rng = np.random.default_rng(s.seed + k); return f
    def done(s, f, shadow=.5): return f.shade(s.vines[0] if s.vines else (.2, .4, .2), shadow)
    def grown(s, f, *lines):
        if s.vines:
            for p in lines: f.vine(p, f.rng, *s.vines[1:])

    def cast(s, name, z, keep=.46, lift=9., hue=True):
        a = load(s.old, s.id, name)
        if a is None: return None
        # soft haze of the old picture stays out: only the figure itself is cast
        a = a.copy()
        if name != 'PortraitDress' or (a[..., 3] > .5).mean() > .06: a[..., 3] = np.where(a[..., 3] < .66, a[..., 3] * sm((a[..., 3] - .36) / .28), a[..., 3])
        a = recast(rehue(a, s.hue, s.jewel) if hue else a, s.look, z, s.seed, lift, keep, s.jewel); a[..., :3] *= DARKER.get(s.id, 1); return a

    def tinted(s, name):
        """A picture of light, in the new color"""
        a = load(s.old, s.id, name)
        if a is None: return None
        lum = a[..., :3].max(2, keepdims=True); top = max(float(lum.max()), .1); j = np.array(s.jewel, np.float32); j = j / j.max()
        return np.concatenate([j * lum + (1 - j) * np.clip(lum / top - .75, 0, 1) * lum * 1.6, a[..., 3:]], 2)

    # --- the action bar ------------------------------------------------------------------------------------
    def bar(s):
        f = s.F(1024, 512, PX, 1, tile=(235, 47), joint=47); top, low = -HH - 20.5, HH + 11
        f.body(-HW - 6, top, HW + 6, low, 6, 4)
        for y, w in ((top + 2.6, 1.7), (-HH - 1.4, 1.9), (HH + 1.6, 1.9), (low - 2.2, 1.4)): f.bar(-HW - 6, y, HW + 6, y, w, 5.8)
        f.frieze(-HW - 1, top + 4.6, HW + 1, -HH - 3.6, s.id, 235 / CELLS.get(s.id, 12))
        for x in (-1, 1): f.pillar(x * (HW + 10.5), -HH - 15, HH + 11, 13)
        q = f.box(-HW, -HH, HW, HH, 0); on = (abs(f.X[q]) < HW) & (abs(f.Y[q]) < HH); f.a[q] = np.where(on, 1.5, f.a[q]); f.m[q] = np.where(on, HOLE, f.m[q])
        s.grown(f, *[[(x * 186, -26), (x * 185, -58), (x * 166, -70), (x * 121, -69)] for x in (-1, 1)], *[[(x * 184, 27), (x * 185, 57), (x * 150, 61), (x * 120, 59)] for x in (-1, 1)])
        if s.snow:
            r = np.random.default_rng(3); x = -117.
            while x < 116:
                q_ = r.integers(1 << 30); [f.icicles(x + k * 235, x + k * 235 + .1, low - 1, np.random.default_rng(q_), .8) for k in (-1, 0, 1) if abs(x + k * 235) < HW + 15]; x += r.uniform(3, 11)
            f.snow(-HW - 14, HW + 14, top + 1.5, 6)
        back = s.done(f); f = s.F(1024, 512, PX, 2, tile=(235, 47)); f.rail(-HW + 1.1, -HH + 1.1, HW - 1.1, HH - 1.1, 1.35, 6, 2.5)
        return dict(BarBack=back, BarFront=s.done(f, .4))

    def caps(s):
        a = s.cast('BarCaps', PX, .50, 11.)
        if a is None: return {}
        f = s.F(512, 256, PX, 3)
        for side in (0, 1):
            half = a[:, side * 256:side * 256 + 256, 3]; rows = np.where((half > .5).sum(1) > 3)[0]; foot = min(rows.max(), 231); cols = np.where((half[max(foot - 26, 0):foot + 1] > .5).any(0))[0]
            c = (cols.min() + cols.max()) / 2 + side * 256; x, y = (c - 256) / PX, (foot - 128) / PX
            w = 25; room = (ICON - 20) / PX - 7; w = min(w, (116.3 - 5 + room) / 2); x = np.clip(x, -116.3 + w + 5, room - w) if side == 0 else np.clip(x, w - room, 116.3 - w - 5)
            f.body(x - w, y - 4, x + w, y + 3.5, 8, 2, .6, joint=0); f.body(x - w - 3.5, y + 1.5, x + w + 3.5, y + 9, 6, 2, .6, joint=0); f.bar(x - w + 1, y - 2.4, x + w - 1, y - 2.4, 1.2, 8)
            for k in (-1, 0, 1): f.carve(x + k * 13, y + 5.6, 2.7, s.seed + k + side * 3, .7)
        return dict(BarCaps=over(s.done(f), a))

    def plate(s):
        f = s.F(512, 128, 2, 4); f.n0 *= .5; f.body(-120, -24, 120, 24, 6, 3, .5, joint=0)
        s.sunk(f, -114, -18, 114, 18); f.rail(-115.4, -19.4, 115.4, 19.4, 1.7, 5.6, 2)
        return dict(BarPlate=s.done(f, .4))

    def sunk(s, f, x0, y0, x1, y1, tone=.42, deep=2.2):
        tone *= min(1, .52 / max(s.base))  # light texts stand on it
        q = f.box(x0, y0, x1, y1, 0); d = np.minimum(np.minimum(f.X[q] - x0, x1 - f.X[q]), np.minimum(f.Y[q] - y0, y1 - f.Y[q])); on = d > 0
        f.a[q] = np.where(on, deep + 1.6 * (1 - sm(d / 2)) + .4 * f.n1[q] + .25 * f.n2[q], f.a[q]); f.m[q] = np.where(on, BODY, f.m[q]); f.tone[q] = np.where(on, tone, f.tone[q])
        if s.kind == 'wood': f.dark = getattr(f, 'dark', np.zeros_like(f.a)); f.dark[q] = np.where(on, 1 - tone, f.dark[q])
        f.up[q] = np.where(on, False, f.up[q]); f.u[q] = np.where(on, f.X[q], f.u[q]); f.v[q] = np.where(on, f.Y[q], f.v[q])

    # --- buttons -------------------------------------------------------------------------------------------
    def buttons(s):
        f = s.F(128, 128, PX, 5); rim(s, f, 0)
        g = s.F(128, 128, PX, 6); g.body(-24.6, -24.6, 24.6, 24.6, 5, 3, .5, joint=0); s.sunk(g, -23, -23, 23, 23, .34)
        q = g.box(-19, -19, 19, 19, 0); m = kit.motif(s.id, g.X[q] / 15 / 3.24, g.Y[q] / 15) * (np.hypot(g.X[q], g.Y[q]) < 18) * (abs(g.X[q]) < 23); g.a[q] += 1.7 * m
        out = dict(ButtonBorder=s.done(f, .45), ButtonBackdrop=s.done(g, 0))
        for n in ('ButtonGlow', 'ButtonHover', 'ButtonPressed'): out[n] = s.tinted(n)
        return out

    # --- frames --------------------------------------------------------------------------------------------
    def frame(s):
        z = 2.6; o, wide = 34.4, 6.3; f = s.F(256, 256, z, 7); f.n1 *= .5; f.n2 *= .6; f.fine *= .6
        f.frame(-o, -o, o, o, wide, 5, .5, joint=0); f.rail(-o - .9, -o - .9, o + .9, o + .9, 1.25, 5.2, 1.5); f.rail(-o - wide + .9, -o - wide + .9, o + wide - .9, o + wide - .9, 1., 4.8, 2.5)
        for x in (-1, 1):
            for y in (-1, 1): s.corner(f, x * (o + wide), y * (o + wide), -x, -y, 10.5)
        if s.snow: f.snow(-o - 5, o + 5, -o - wide + .6, 2.6)
        border = s.done(f, .45)
        ground = np.array(s.base, np.float32); ground = ground / max(ground.max(), .1) * .085 + .012; tone = (1 + .35 * f.n0 + .22 * f.n1)[..., None]
        inside = ((abs(f.X) < o + 2) & (abs(f.Y) < o + 2)).astype(np.float32); edge = sm(np.minimum(o - abs(f.X), o - abs(f.Y)) / 7)[..., None]
        panel = finish(np.maximum(ground * tone * (.55 + .45 * edge), 0), inside, 256, 256, f.Z, 0); panel[..., 3] *= .97
        return dict(FrameBorder=border, WindowPanel=over(panel, border))

    def corner(s, f, x, y, sx, sy, a):
        """A fitting of metal on a corner, with its point outside"""
        q = f.box(x - a - 5, y - a - 5, x + a + 5, y + a + 5); u, v = (f.X[q] - x) * sx, (f.Y[q] - y) * sy
        d = np.minimum(np.minimum(u + 1.6, v + 1.6), np.minimum(a * 1.32 - (u + v) * .72, np.minimum(a - u, a - v))); k = np.clip(np.minimum(6.8 - u, 6.8 - v) + 0, None, None)
        d = np.minimum(d, np.maximum(6.9 * a / 10.5 - u, 6.9 * a / 10.5 - v)); f.put(q, 6.4 + 1.6 * sm(d / 1.4) + f.n1[q] * .5 + f.n2[q] * .3, d > 0, METAL)
        c = 3. * a / 10.5; f.stud(x + sx * c, y + sy * c, 1.9 * a / 10.5, 7.8, 6)
        for i, j in ((a - 2.2, c), (c, a - 2.2)): f.stud(x + sx * i, y + sy * j, 1.05 * a / 10.5, 7.6)

    def window(s):
        t = 256 / PX; o, wide = 77.4, 18.; f = s.F(512, 512, PX, 8, tile=(t, t), joint=t / 3); f.frame(-o, -o, o, o, wide, 6)
        for d, w in ((1.4, 1.7), (4.6, 1.), (wide - 1.6, 1.7)): f.rail(-o - d, -o - d, o + d, o + d, w, 5.8, 2)
        a, b = o + 6.2, o + wide - 3.6; c = t / (5 if s.id in CELLS else 8)
        f.frieze(-o, -b, o, -a, s.id, c); f.frieze(-o, a, o, b, s.id, c); f.frieze(-b, -o, -a, o, s.id, c, True); f.frieze(a, -o, b, o, s.id, c, True, -1)
        for x in (-1, 1):
            for y in (-1, 1): s.corner(f, x * (o + wide), y * (o + wide), -x, -y, 22); f.gem(x * (o + 11.2), y * (o + 11.2), 4.2, 8)
        e = o + wide
        s.grown(f, *[[(x * e, -62), (x * (e + 1), -e), (x * 62, -e - 1)] for x in (-1, 1)], [(-e, 62), (-e - 1, e), (-62, e + 1)], [(e, 62), (e + 1, e), (62, e + 1)])
        if s.snow: f.snow(-e - 3, e + 3, -e + 1.4, 5)
        return dict(WindowWrap=s.done(f))

    def header(s):
        f = s.F(512, 64, 2, 9); f.body(-121, -9.8, 121, 9.8, 5, 4, .5, joint=0); s.sunk(f, -108, -6.6, 108, 6.6, .36); f.rail(-109, -7.6, 109, 7.6, 1.3, 5.4, 2); f.rail(-120.6, -9.6, 120.6, 9.6, 1., 4.8, 3)
        for x in (-1, 1): f.gem(x * 114.6, 0, 3.1, 6)
        return dict(WindowHeader=s.done(f, .4))

    def crest(s):
        f = s.F(256, 256, 2, 10); q = f.box(-30, -30, 30, 30); R = np.hypot(f.X[q], f.Y[q]); on = R < 29; f.a[q] = np.where(on, 1.5, f.a[q]); f.m[q] = np.where(on, BODY, f.m[q]); f.tone[q] = np.where(on, .3, f.tone[q])
        f.u[q] = np.where(on, f.X[q], 0); f.v[q] = np.where(on, f.Y[q], 0)
        f.ring(0, 0, 26, 42, 6.5, n=12); f.hoop(0, 0, 27.2, 1.8, 6.4); f.hoop(0, 0, 41, 1.4, 5.4)
        (f.rope(0, 0, 30.6, 1.1, 6.4, 90) if s.kind == 'wood' else f.beads(0, 0, 30.5, .95, 6.6, 96) if s.kind == STONE else f.hoop(0, 0, 30.4, .9, 6.4))
        f.ringfrieze(0, 0, 32.4, 39.2, s.id, 4, .20)
        for k in range(4): f.gem(np.sin(k * np.pi / 2) * 35.8, -np.cos(k * np.pi / 2) * 35.8, 2.9, 7.2)
        old = load(s.old, s.id, 'WindowCrest')
        if s.id in OWN_CREST or old is None: f.relief(q, R < 25.4, 25.4 - R, kit.motif(s.id, f.X[q] / 19.5 / 3.24, f.Y[q] / 19.5) * (R < 23.5), 1.6, 5.4); return dict(WindowCrest=s.done(f))
        y, x = np.mgrid[:256, :256] - 127.5; r = np.hypot(x, y); lum = old[..., :3].max(2); a = old.copy(); a[..., 3] *= (r < 49) * sm((lum - .16) / .12)
        a[..., 3] = ndi.gaussian_filter(ndi.binary_fill_holes(ndi.binary_opening(a[..., 3] > .5)).astype(np.float32), .6)
        return dict(WindowCrest=over(s.done(f), recast(rehue(a, s.hue, s.jewel), s.look, 2, s.seed, 5, .62, s.jewel)))

    def slot(s):
        z = 2.; o, wide = 35.1, 8.2; f = s.F(256, 256, z, 11); f.frame(-o, -o, o, o, wide, 5.5, .8, joint=0); f.rail(-o - 1.1, -o - 1.1, o + 1.1, o + 1.1, 1.5, 5.6, 1.5); f.rail(-o - wide + .9, -o - wide + .9, o + wide - .9, o + wide - .9, 1.1, 5, 2.5)
        for x in (-1, 1):
            for y in (-1, 1): s.corner(f, x * (o + wide), y * (o + wide), -x, -y, 12)
            f.gem(x * (o + 4.6), 0, 3.4, 6.6)
        e = o + wide; s.grown(f, [(-e, 10), (-e, -e), (-8, -e - .5)], [(e, -8), (e, e), (6, e + .5)])
        if s.snow: f.snow(-e, e, -e + 1, 3.2)
        return dict(SlotFrame=s.done(f, .45))

    # --- round ones ----------------------------------------------------------------------------------------
    def minimap(s):
        f = s.F(512, 512, PX, 12); r = 83.6; f.ring(0, 0, r + .5, r + 28, 6.5); f.hoop(0, 0, r + 1.6, 2.4, 6.6); f.hoop(0, 0, r + 27, 1.8, 5.4)
        if s.kind == 'wood': f.rope(0, 0, r + 5.6, 1.9, 6.2, 150); f.rope(0, 0, r + 24, 1.6, 6., 176)
        elif s.kind == 'iron': f.hoop(0, 0, r + 5.4, 1.1, 6.4); f.hoop(0, 0, r + 24.2, 1.1, 6.2)
        else: f.beads(0, 0, r + 5.5, 1.35, 6.4, 164); f.hoop(0, 0, r + 24.1, 1.2, 6.2)
        f.ringfrieze(0, 0, r + 7.9, r + 22.4, s.id, 6, .165)
        for k in range(4):
            for o in (-.135, .135): f.strap(0, 0, r + 3, r + 27, k * np.pi / 2 + o, 2.6)
            f.gem(np.sin(k * np.pi / 2) * (r + 15), -np.cos(k * np.pi / 2) * (r + 15), 6., 7)
        arc = lambda a, b, e=r + 27.5: [(e * np.sin(t), -e * np.cos(t)) for t in np.linspace(a, b, 26)]; s.grown(f, arc(3.5, 4.5), arc(2.75, 1.8), arc(-.35, -1.1), arc(.35, 1.05))
        if s.snow: f.icicles(-66, 66, lambda x: np.sqrt((r + 27) ** 2 - x * x), f.rng, .32)
        g = s.F(512, 512, PX, 13); g.hoop(0, 0, r + 1.9, 1.5, 6)
        out = dict(MinimapRing=s.done(f), MinimapOrnament=s.done(g, .45))
        for n, k in (('MinimapCrown', .5), ('MinimapCrest', .55), ('MinimapFlanks', .52)): out[n] = s.cast(n, 2.6, k, 7)
        out['MinimapSigils'] = s.tinted('MinimapSigils'); return out

    def small(s):
        f = s.F(256, 256, 2, 14); r = 39.; f.ring(0, 0, r - .4, r + 15.4, 7, n=14); f.hoop(0, 0, r + .8, 1.9, 7); f.hoop(0, 0, r + 14.4, 1.5, 6)
        (f.rope(0, 0, r + 3.8, 1.1, 6.6, 104) if s.kind == 'wood' else f.beads(0, 0, r + 3.7, .95, 6.9, 112) if s.kind == STONE else f.hoop(0, 0, r + 3.6, .9, 6.6))
        f.ringfrieze(0, 0, r + 5.6, r + 12.6, s.id, 5, .13)
        for k in range(4): f.gem(np.sin(k * np.pi / 2) * (r + 9), -np.cos(k * np.pi / 2) * (r + 9), 2.7, 7.4)
        return dict(PortraitSmall=s.done(f, .45))

    def portrait(s):
        out = {}
        for n in ('', '1', '20', '40'):
            a = s.cast('PortraitRing' + n, 1.6 if n else 3.2, .46, 9)
            if a is not None:
                p = a.shape[0]; z = p / 160.; f = s.F(p, p, z, 15); r = 88.5 / 512 * 160 * (512 / 448 if n in ('1', '20') else 1)  # these two are drawn smaller by the addon
                if 'DEFAULT' in s.id and 'MONSTER' not in s.id: f.ring(0, 0, r + .5, r + 17, 6.5, n=0); f.hoop(0, 0, r + 15.6, 1.2, 6.4)
                f.hoop(0, 0, r + .9, 1.5, 8); (f.rope(0, 0, r + 3.4, .95, 7.4, 76) if s.kind == 'wood' else f.beads(0, 0, r + 3.3, .82, 7.6, 84) if s.kind == STONE else f.hoop(0, 0, r + 3.1, .7, 7.4))
                b = s.done(f, .4); out['PortraitRing' + n] = over(b, a) if 'DEFAULT' in s.id and 'MONSTER' not in s.id else over(a, b)
            d = s.cast('PortraitDress' + n, 1.6, .44, 8)
            if d is not None: out['PortraitDress' + n] = d
        for n in ('Living', 'PortraitLiving'): out[n] = s.cast(n, 2.4, .52, 6)
        out['EyeLids'] = s.cast('EyeLids', 2.2, .50, 4); return out

    def pads(s):
        """The round button on the left, on the right its light when it is pressed or ready"""
        f = s.F(256, 128, PX, 16); round_(s, f, (63.5 - 128) / PX); a = s.done(f, .45); glow = s.tinted('PadButton')
        if glow is not None: a[:, 128:] = glow[:, 128:]
        return dict(PadButton=a, PadWrap=s.padwrap())

    def padwrap(s):
        """A slim rim close to the eight buttons. The groups of the game stand side by side: a wider one runs into its neighbor."""
        z = 1.6; f = s.F(512, 256, z, 17); d = pad.field(f.X, f.Y).astype(np.float32) + 1.6; wide = 4.4; all_ = (slice(None), slice(None)); k = np.minimum(d, wide - d) + f.rough * .12 * f.n1
        f._body(all_, np.where(d > 0, k, -1), f.X, d, False, 5, 0, f.rough * .4)
        for at, w in ((.7, .8), (wide - .9, 1.05)): f.rod(all_, d - at, w, 5.6)
        for x in (pad.WAIST[0] - 6 * n for n in range(-1, 2)) if s.id.split('_')[1] in LONG else (pad.WAIST[0],):   # a jewel or three where both halves meet
            y = np.linspace(8, 40, 400); y = y[np.argmin(np.abs(pad.field(np.full(400, float(x)), y) + 1.6 - wide / 2))]
            for v in (-y, y): f.stud(x, v, 2.5 if x == pad.WAIST[0] else 1.8, 6.4); f.stud(x, v, 1.6 if x == pad.WAIST[0] else 1.1, 8.2, JEWEL)
        return s.done(f, .4)

    def smoke(s): return air.pictures(s.id, s.look, s.seed, load(s.old, s.id, 'MinimapSmoke'))

    GROUPS = 'smoke bar caps plate buttons frame window header crest slot minimap small portrait pads'.split()

    def all(s, groups=None):
        if s.id.startswith('MONSTER'): groups = [g for g in groups or s.GROUPS if g in ('smoke', 'frame', 'small', 'portrait', 'minimap')]
        have = {p.stem for p in (Path(s.old) / folder(s.id)).glob('*.tga')}; out = {}
        for g in s.GROUPS if groups is None else groups: out.update({k: v for k, v in getattr(s, g)().items() if v is not None and k in have})
        return out


LONG = {'ARMS', 'HOLY', 'BEASTMASTERY', 'ASSASSINATION', 'DISCIPLINE', 'ELEMENTAL', 'ARCANE', 'AFFLICTION', 'BALANCE'}
LIGHTS = {'ButtonGlow', 'ButtonHover', 'ButtonPressed', 'MinimapSigils'}  # no stone or metal


def job(a):
    old, out, look, groups = a; d = Path(out) / folder(look); d.mkdir(parents=True, exist_ok=True)
    for name, picture in Look(look, old).all(groups).items():
        picture = fit.fit(name, picture, look)
        if name not in LIGHTS: picture[..., :3] *= light(look)
        (d / f'{name}.tga').write_bytes(tga(picture))
    return look


if __name__ == '__main__':
    old, out, *only = sys.argv[1:]; groups = [g[1:] for g in only if g[0] == '+'] or None; only = [g for g in only if g[0] != '+'] or list(LOOKS)
    with ProcessPoolExecutor(min(len(only), int(os.environ.get('WORKERS', 10)))) as pool:
        for done in pool.map(job, [(old, out, i, groups) for i in only]): print(done, flush=True)
