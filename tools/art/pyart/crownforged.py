"""Reassemble Crownforged cutouts around live WoW content. Coordinates are texture pixels."""
from functools import lru_cache
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageOps
from scipy import ndimage as ndi

from themes.crownforged import arms, fury, protection
from . import kit, pad
from .render import rgb, to_image
from .wrap import HW, HH, PITCH, Slot, Window, half as smaller

ROOT = Path(__file__).resolve().parents[1] / 'sources/crownforged'
IDS = {'WARRIOR_ARMS': arms, 'WARRIOR_FURY': fury, 'WARRIOR_PROTECTION': protection}


def array(im):
    return np.asarray(im, np.float32) / 255


def resize(im, size):
    return im.convert('RGBa').resize(size, Image.Resampling.LANCZOS).convert('RGBA')


def stamp(dest, im, x, y, height, angle=0):
    """Place an ornament by its center, with uniform scale."""
    piece = resize(im, (round(im.width * height / im.height), round(height)))
    if angle:
        piece = piece.convert('RGBa').rotate(angle, Image.Resampling.BICUBIC, expand=True).convert('RGBA')
    dest.alpha_composite(piece, (round(x - piece.width / 2), round(y - piece.height / 2)))


def cut(im, points):
    mask = Image.new('L', (im.width * 4, im.height * 4))
    ImageDraw.Draw(mask).polygon([(4*x, 4*y) for x, y in points], fill=255)
    out = im.copy()
    out.putalpha(ImageChops.multiply(im.getchannel('A'), mask.resize(im.size, Image.Resampling.BOX)))
    return out.crop(out.getbbox())


def grid(n):
    y, x = np.mgrid[:n, :n] + .5 - n / 2
    return np.hypot(x, y), np.arctan2(x, -y)


def clear(im, opening):
    a = array(im)
    a[..., 3][grid(im.width)[0] < opening] = 0
    return a


@lru_cache
def source(tid):
    return Source(tid)


class Source:
    def __init__(self, tid):
        import resvg_py
        self.recipe = recipe = IDS[tid]
        layout = json.loads((ROOT / 'Layout.json').read_text())
        name = tid.split('_')[1].title()
        item, = [v for v in layout['items'] if v['specialization'] == name]
        p = item['portrait']
        self.cx, self.cy, self.radius = p['centerX'], p['centerY'], p['radius']
        if (item['theme'], item['class'], item['accent'][0], layout['width'], layout['height']) != (
                'Crownforged', 'Warrior', recipe.BUTTON_TINT, 416, 784):
            raise ValueError(f'Bad source metadata for {name}')

        def read(file):
            data = (ROOT / name / file).read_bytes()
            if sha256(data).hexdigest() != item['sha256'][file]:
                raise ValueError(f'Changed source {name}/{file}')
            return data

        ring = Image.open(BytesIO(read('Ring.png')))
        self.controls = Image.open(BytesIO(read('Controls.png')))
        if ring.size != (416, 416) or self.controls.size != (416, 368) or ring.mode != self.controls.mode or ring.mode != 'RGBA':
            raise ValueError(f'Invalid raster layers for {name}')
        svg = read('Sigil.svg').decode()
        self.sigil = Image.open(BytesIO(resvg_py.svg_to_bytes(svg_string=svg, zoom=3, skip_system_fonts=True))).convert('RGBA')
        self.crest, self.side, self.jewel = (cut(ring, points) for points in (recipe.CREST, recipe.SIDE, recipe.JEWEL))
        self.ring = array(ring.convert('RGBa'))
        self.slot = layout['icons'][recipe.SLOT]
        self.slot_y = self.slot['top'] - layout['rasterControls']['top']
        self.gem = cut(self.controls, [
            (149, 132), (171, 126), (196, 126), (208, 117), (220, 126), (245, 126),
            (267, 132), (222, 141), (217, 139), (208, 147), (198, 139), (194, 141)])
        self.tint = rgb(recipe.BUTTON_TINT)

    def metal(self, phase, depth):
        """Reflect an intact arc between fittings to replace the obscured rim."""
        lo, hi = self.recipe.RIM
        angle = np.deg2rad(lo + (hi - lo) * abs(phase % 2 - 1))
        radius = self.radius + 1 + np.clip(depth, 0, 1) * self.recipe.RIM_WIDTH
        uv = [self.cy - radius * np.cos(angle) - .5, self.cx + radius * np.sin(angle) - .5]
        a = np.stack([ndi.map_coordinates(c, uv, order=1) for c in self.ring.transpose(2, 0, 1)], -1)
        a[..., :3] /= np.maximum(a[..., 3:], .001)
        return a

    def rim(self, size, opening, width):
        r, angle = grid(size)
        d = r - opening
        a = self.metal(angle * 12 / np.pi, d / width)
        a[..., 3] *= np.clip(np.minimum(d, width - d) + .5, 0, 1)
        a[..., 3][d < 0] = 0
        return to_image(a)

    def portrait(self):
        im = self.rim(256, 58, 21)
        dx, y, height = self.recipe.PORTRAIT_SIDE
        for sign, side in ((-1, self.side), (1, ImageOps.mirror(self.side))):
            stamp(im, side, 128 + sign * dx, y, height)
        stamp(im, self.crest, 128, 37, 65)
        stamp(im, self.jewel, 128, 207, 48)
        return clear(im, 58)

    def map_ring(self):
        base = self.rim(512, 184, 45)
        trim = Image.new('RGBA', base.size)
        for deg in range(0, 360, 30):
            angle = np.deg2rad(deg)
            stamp(trim, self.gem, 256 + 207 * np.sin(angle), 256 - 207 * np.cos(angle),
                  31 if deg % 90 == 0 else 21, -deg)

        return dict(minimapRing=clear(base, 184), minimapOrnament=clear(trim, 184))

    def crown(self):
        im = self.rim(512, 174, 13)
        for deg in (-60, -30, 30, 60, 120, 150, 210, 240):
            angle = np.deg2rad(deg)
            stamp(im, self.gem, 256 + 185*np.sin(angle), 256 - 185*np.cos(angle), 22, -deg)
        stamp(im, self.crest, 256, 46, 81)
        stamp(im, self.jewel, 256, self.recipe.MAP_JEWEL_Y, 76)
        return clear(im, 174)

    def pair(self, flank):
        cell = Image.new('RGBA', (256, 256))
        if flank:
            stamp(cell, self.side, *self.recipe.MAP_FLANK)
        else:
            # Leave room for chat beside a three-row stack (caps grow by 40%).
            stamp(cell, self.side, *self.recipe.BAR_SIDE)
            stamp(cell, self.crest, 190, 131, self.recipe.BAR_CREST_HEIGHT)
        a = array(cell)
        return np.hstack([a, a[:, ::-1]])

    def signs(self):
        im = Image.new('RGBA', (256, 256))
        for deg in range(0, 360, 30):
            angle = np.deg2rad(deg)
            stamp(im, self.sigil, 128 + 111 * np.sin(angle), 128 - 111 * np.cos(angle), 17, -deg)
        a = clear(im, 88)
        a[..., 3] *= .52
        return a

    def button(self):
        # Keep the four slot corners intact while extending only the straight rails.
        x, y = self.slot['left'], self.slot_y
        well = resize(self.controls.crop((x, y, x+64, y+64)), (104, 104))
        back = Image.new('RGBA', (128, 128))
        back.paste(well, (12, 12))
        slot = self.controls.crop((x-14, y-14, x+78, y+78))
        im = Image.new('RGBA', (128, 128))
        for _ in range(4):
            im.paste(resize(slot.crop((0, 0, 14, 14)), (12, 12)))
            for start, stop, left, width in ((14, 36, 12, 45), (36, 56, 57, 14), (56, 78, 71, 45)):
                im.paste(resize(slot.crop((start, 0, stop, 14)), (width, 10)), (left, 2))
            im = im.transpose(Image.Transpose.ROTATE_90)
        a = array(im)
        # Temper the bright slot metal in the gemstone color.
        a[..., :3] *= .45 + .55 * self.tint
        a[..., :3] += .22 * self.tint * a[..., :3].max(-1, keepdims=True)
        a[:, :, :3] = a[:, :, :3].clip(0, 1)
        return a, array(back)

    def panel(self, key, margin):
        """Fit one original gilded corner into the fixed part of each nine-slice."""
        w, h = kit.SIZES[key]
        hollow = key == 'frameBorder'
        corner = resize(self.controls.crop((9, 118, 63, 172)), (margin, margin))
        a = array(corner)
        # Continue a single metal cross-section through the stretch cells.
        y, x = np.mgrid[:h, :w]
        v, u = np.minimum(y, h-1-y), np.minimum(x, w-1-x)
        out = a[np.minimum(v, margin-1), np.minimum(u, margin-1)]
        interior = np.minimum(u, v) > margin * .51
        out[interior] = (0, 0, 0, 0) if hollow else (*(.04 + self.tint * .05), .96)
        return out

    def header(self):
        im = Image.new('RGBA', (512, 64))
        rail = self.controls.crop((84, 125, 85, 140)).resize((462, 10))
        im.paste(rail, (25, 6))
        im.paste(ImageOps.flip(rail), (25, 48))
        im.paste(self.controls.crop((124, 170, 125, 202)).resize((462, 32)), (25, 16))
        stamp(im, self.sigil, 41, 32, 54)
        stamp(im, self.crest, 469, 32, 49)
        return array(im)

    def window(self):
        """The rim of the bar around a window (see Window in wrap.py), with gems, points and the weapons at its corners."""
        y, x = np.mgrid[:512, :512] + .5
        half, out = Window.HW, Window.OUT
        u, v = abs(x - 256) - half, abs(y - 256) - half
        d = np.maximum(u, v)
        phase = np.where(u > v, y - 256, x - 256) / 64  # repeats after 256 pixels
        rail = self.metal(phase * 2, (d + 8) / 32)
        rail[..., :3] *= .85
        rail[..., 3] *= np.clip(np.minimum(d + 8, 24 - d), 0, 1)
        im = Image.new('RGBA', (512, 512))
        stone = self.gem.crop((46, 0, 72, self.gem.height))  # without the rail to both sides
        for i in range(-2, 3):
            for a in range(0, 360, 90):
                t = np.deg2rad(a)
                cx, cy = i * 64, -half - 18
                if abs(cx) < half - 20:
                    stamp(im, stone, 256 + cx * np.cos(t) - cy * np.sin(t), 256 + cx * np.sin(t) + cy * np.cos(t), 30 if i % 2 else 42, -a)
        im.alpha_composite(to_image(rail))
        for i in range(-2, 3):
            for a in range(0, 360, 90):
                t = np.deg2rad(a)
                cx, cy = i * 64, -half - 8
                if abs(cx) < half - 20:
                    stamp(im, stone, 256 + cx * np.cos(t) - cy * np.sin(t), 256 + cx * np.sin(t) + cy * np.cos(t), 26, -a)
        for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):  # inside the corner pieces, which do not repeat
            side = self.side if sx < 0 else ImageOps.mirror(self.side)
            height = min(84, 84 * side.height / side.width)
            stamp(im, side, 256 + sx * (half + 8), 256 + sy * (half + 8), height)
        a = np.array(array(im))
        a[..., :3] *= .85
        a[..., 3] *= np.clip(d + 8, 0, 1) * np.clip((out - d) / 10, 0, 1)
        return a

    def slot_frame(self):
        """The same rim around one gear slot (see Slot in wrap.py): flat above and below, weapons to both sides."""
        y, x = np.mgrid[:512, :512] + .5
        half = Slot.HW
        u, v = abs(x - 256) - half, abs(y - 256) - half
        d = np.maximum(u, v)
        rail = self.metal(np.where(u > v, y - 256, x - 256) / 37, (d + 9) / 33)
        rail[..., 3] *= np.clip(np.minimum(d + 9, 24 - d), 0, 1)
        im = Image.new('RGBA', (512, 512))
        for sign, side in ((-1, self.side), (1, ImageOps.mirror(self.side))):
            stamp(im, side, 256 + sign * (half + 38), 256, min(190, 100 * side.height / side.width))
        im.alpha_composite(to_image(rail))
        for a in range(0, 360, 90):
            t = np.deg2rad(a)
            stamp(im, self.gem, 256 + (half + 8) * np.sin(t), 256 - (half + 8) * np.cos(t), 34, -a)
            t += np.pi / 4
            stamp(im, self.gem, 256 + (half + 4) * 2 ** .5 * np.sin(t), 256 - (half + 4) * 2 ** .5 * np.cos(t), 44, -a - 45)
        a = np.array(array(im))
        a[..., 3] *= np.clip(np.maximum(abs(x - 256), abs(y - 256)) - half + 26, 0, 1) * np.clip((Slot.NEAR - v) / 6, 0, 1) * np.clip((Slot.OUT - d) / 10, 0, 1)
        return smaller(a)

    def medallion(self):
        im = self.rim(256, 50, 22)
        r = grid(256)[0]
        disc = kit.flat(.03 + self.tint * .07, np.clip(56 - r, 0, 1))
        full = to_image(disc)
        full.alpha_composite(im)
        for sign, side in ((-1, self.side), (1, ImageOps.mirror(self.side))):
            stamp(full, side, 128 + sign * 74, 104, 78)
        stamp(full, self.crest, 128, 118, 104)
        stamp(full, self.jewel, 128, 200, 44)
        return array(full)

    def small(self, th):
        b, back = self.button()
        glow = kit.glow(th, b)
        rounds = pad.buttons(b, glow)
        rounds[:, 126:130, 3] = 0
        return dict(buttonBorder=b, buttonBackdrop=back, buttonHover=kit.hover(th, b),
                    buttonPressed=kit.pressed(th, b), buttonGlow=glow, padButton=rounds,
                    barPlate=self.panel('barPlate', 32), windowPanel=self.panel('windowPanel', 48),
                    frameBorder=self.panel('frameBorder', 48), windowHeader=self.header())

    def bar(self, th):
        y, x = np.mgrid[:512, :1024] + .5
        u, v = abs(x - 512) - HW, abs(y - 256) - HH
        d = np.maximum(u, v)
        back = kit.flat(.035 + self.tint * .055, np.clip(2 - d, 0, .94))
        # Fold the same rim around the bar. Both axes repeat at whole button pitches.
        phase = np.where(u > v, y-256, x-512) / PITCH
        rail = self.metal(phase * 4, (d + 6) / 23)
        rail[..., 3] *= np.clip(np.minimum(d+6, 17-d), 0, 1)
        im = to_image(rail)
        for i in range(-3, 4):
            for side in (-1, 1):
                stamp(im, self.gem, 512 + i*PITCH, 256 + side*(HH+8), 25, 180 if side > 0 else 0)
        for side in (-1, 1):
            for edge in (-1, 1):
                stamp(im, self.gem, 512 + side*(HW+4), 256 + edge*HH, 24, 45*side*edge)
        front = array(im)
        front[..., 3][d < -8] = 0
        return dict(barBack=back, barFront=front, padWrap=pad.wrap(th, back, front))


def render(th, wrap, group, kind):
    s = source(th.id)
    if group == 'smoke':
        textures = kit.render_group(th, wrap, group, kind)
    elif group == 'small':
        textures = s.small(th)
    elif group == 'ring':
        textures = s.map_ring()
    elif group == 'portrait':
        textures = dict(portraitRing=s.portrait())
    elif group == 'crown':
        textures = dict(minimapCrown=s.crown())
    elif group == 'caps':
        textures = dict(barCaps=s.pair(False), minimapFlanks=s.pair(True))
    elif group == 'window':
        textures = dict(windowWrap=s.window(), windowCrest=s.medallion(), slotFrame=s.slot_frame())
    elif group == 'signs':
        textures = dict(minimapSigils=s.signs())
    elif group == 'bar':
        textures = s.bar(th)
    else:
        raise ValueError(group)
    for k, a in textures.items():
        a[..., 3][a[..., 3] < 8/255] = 0
        textures[k] = kit.bleed(a)
    return textures
