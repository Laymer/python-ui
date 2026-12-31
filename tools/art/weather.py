"""Real smoke, fog, fire, snow, sparks, dust, rain, light, lightning, leaves and feathers for the way home.

    weather.py [NAME ...]    writes Media/Shared/Air<Name>.blp

Nothing here is drawn by hand or taken from a photo: smoke and fog are carried through a turbulent flow and lit through their
own thickness, the flames are noise that
rises and burns out, the lightning branches at random. The files are BLP2 with DXT
compression, the format of the game itself: a quarter of the size of a TGA.
"""
import struct
import sys
import time
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from io import BytesIO
from pathlib import Path

import numpy as np
import scipy.ndimage as ndi
from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / 'PythonUI'
SIZE = 512


def blp(a, alpha=True, small=False):
    """RGBA 0..1 as BLP2: DXT5 with alpha, DXT1 without. small: with its smaller copies, for what is drawn smaller than it is."""
    im = Image.fromarray((np.asarray(a).clip(0, 1) * 255 + .5).astype(np.uint8), 'RGBA')
    if not alpha: im.putalpha(255)
    w, h = im.size
    offset, sizes, data = [], [], b''
    while True:
        b = BytesIO()
        x, y = im.size
        pad = Image.new('RGBA', (max(4, x), max(4, y)))
        pad.paste(im.resize(pad.size) if pad.size != im.size else im)
        pad.save(b, 'DDS', pixel_format='DXT5' if alpha else 'DXT1')
        raw = b.getvalue()[128:]
        offset.append(1172 + len(data)), sizes.append(len(raw))
        data += raw
        if not small or x == y == 1 or len(sizes) == 16: break
        im = im.resize((max(1, x // 2), max(1, y // 2)), Image.BOX)
    fill = [0] * (16 - len(sizes))
    head = struct.pack('<4sI4B2I', b'BLP2', 1, 2, 8 if alpha else 0, 7 if alpha else 0, int(small), w, h)
    return head + struct.pack('<16I', *offset, *fill) + struct.pack('<16I', *sizes, *fill) + bytes(1024) + data


def raw(v):
    """White with that opacity as BLP2 without compression, for fine light next to the dark, which DXT turns into small squares."""
    a = (np.asarray(v).clip(0, 1) * 255 + .5).astype(np.uint8)
    data = np.dstack([np.full_like(a, 255)] * 3 + [a]).tobytes()
    head = struct.pack('<4sI4B2I', b'BLP2', 1, 3, 8, 8, 0, a.shape[1], a.shape[0])
    return head + struct.pack('<16I', 1172, *[0] * 15) + struct.pack('<16I', len(data), *[0] * 15) + bytes(1024) + data


def opened(path):
    """A BLP as an RGBA picture. Pillow does not know the ones without compression."""
    b = Path(path).read_bytes()
    if b[8] != 3: return Image.open(path).convert('RGBA')
    w, h = struct.unpack('<2I', b[12:20])
    return Image.frombytes('RGBA', (w, h), b[1172:1172 + w * h * 4], 'raw', 'BGRA')


def noise(size, waves, seed, falloff=.5, octaves=6):
    """Smooth noise that repeats at its edges, -1 to 1."""
    rng, out, k, all_ = np.random.default_rng(seed), np.zeros((size, size), np.float32), 1., 0.
    for _ in range(octaves):
        if waves > size // 3: break
        g = rng.uniform(-1, 1, (waves, waves)).astype(np.float32)
        at = np.arange(size) * waves / size
        out += k * ndi.map_coordinates(g, np.meshgrid(at, at, indexing='ij'), order=3, mode='grid-wrap')
        all_ += k
        k, waves = k * falloff, waves * 2
    return out / all_


def take(a, y, x, order=1): return ndi.map_coordinates(a, [y, x], order=order, mode='grid-wrap')


def drift(size, steps, force, waves, seed, swirl=0, falloff=.55):
    """Where each point came from after so long in a turbulent flow. The flow has no sources: it only folds and curls, and that
    is what makes smoke look like smoke."""
    y, x = np.mgrid[:size, :size].astype(np.float32)
    flows = []
    for i in range(2):
        p = noise(size, waves, seed + i, falloff, 5)
        flows.append((np.roll(p, -1, 1) - np.roll(p, 1, 1), np.roll(p, 1, 0) - np.roll(p, -1, 0)))
    unit = force * size / 512 / np.std(flows[0][0])
    c = size / 2
    for i in range(steps):
        k = i / steps
        vy = (1 - k) * take(flows[0][0], y, x) + k * take(flows[1][0], y, x)
        vx = (1 - k) * take(flows[0][1], y, x) + k * take(flows[1][1], y, x)
        y, x = y - vy * unit, x - vx * unit
        if swirl:
            r = np.hypot(y - c, x - c) / size
            a = swirl / steps * np.clip((.18 / np.maximum(r, .05)) ** 1.3, 0, 2.6)
            s, co, dy, dx = np.sin(a), np.cos(a), y - c, x - c
            y, x = c + dy * co - dx * s, c + dy * s + dx * co
    return y, x


def lit(thick, depth, soft, ambient):
    """Light from the upper left that gets weaker on its way through the smoke, and the shape of its surface."""
    way = np.zeros_like(thick)
    blur = ndi.gaussian_filter(thick, soft, mode='wrap')
    for i in range(1, 15):
        s = i * depth
        way += np.roll(blur, (int(s), int(s * .7)), (0, 1))
    shade = np.exp(-way / 14 * 2.6)
    gy, gx = np.gradient(ndi.gaussian_filter(thick, soft * .6, mode='wrap'))
    form = np.clip(.5 + (gy * .8 + gx * .6) * 24, 0, 1)
    fine = np.clip(.5 + (thick - ndi.gaussian_filter(thick, 12, mode='wrap')) * 1.1, 0, 1)
    return np.clip(ambient + (1 - ambient) * (shade * .55 + form * .35 + fine * .25) * 1.05, 0, 1)


def ring(size):
    y, x = (np.mgrid[:size, :size] + .5) / size - .5
    return np.hypot(x, y)


def halve(a): return a.reshape(a.shape[0] // 2, 2, a.shape[1] // 2, 2, *a.shape[2:]).mean((1, 3))


def white(a): return np.dstack([np.ones_like(a)] * 3 + [a])  # only its opacity counts: DXT5 keeps that smooth, colors it does not


@lru_cache
def cloud(kind):
    """What winds around an empty middle: how much covers the ground, and how much of that is lit."""
    n, thin = SIZE * 2, kind == 'Fog'
    y, x = drift(n, 30, 2.2, 3, 41, swirl=1.7, falloff=.45) if thin else drift(n, 34, 2.1, 4, 7, swirl=2.1, falloff=.42)
    big = take(noise(n, 3 if thin else 4, 51 if thin else 21, .5, 4 if thin else 3), y, x)
    r = ring(n)
    if thin:  # wide soft banks with torn edges
        thick = np.clip(.45 + 1.0 * big + .42 * take(noise(n, 8, 52, .55, 5), y, x), 0, 1.3)
        thick = thick * np.clip((r - .11 - .04 * big) / .16, 0, 1) ** 1.3 * np.clip((.49 - r) / .24, 0, 1) ** 1.1
        cover, shine = 1 - np.exp(-thick * 1.35), lit(thick, 8, 7, .45)
    else:  # round clouds with folds between them
        puffs = np.abs(take(noise(n, 6, 22, .5, 4), y, x)) * 2.6
        thick = np.clip(.3 + 1.15 * big + .62 * puffs + .12 * take(noise(n, 18, 23, .5, 3), y, x), 0, 1.4)
        edge = np.clip((r - .115 - .03 * big) / .11, 0, 1) ** 1.4 * np.clip((.49 - r + .05 * big) / .2, 0, 1) ** 1.2
        thick = thick * edge * np.clip((.495 - r) / .04, 0, 1)
        cover, shine = 1 - np.exp(-thick * 2.1), lit(thick, 7, 6, .1)
    return cover, ndi.gaussian_filter(cover * shine, 1.1)


def smoke(): return blp(white(halve(cloud('Smoke')[0])))
def smoke_light(): return blp(white(cloud('Smoke')[1]))
def fog(): return blp(white(halve(cloud('Fog')[0])))
def fog_light(): return blp(white(cloud('Fog')[1]))


def fire():
    """Sixteen moments of a fire: tongues of flame that rise, part and burn out. It repeats in time and from left to right."""
    n, keep = 512, 16
    wide, fine, bend = (noise(n, k, seed, .5, o) for k, seed, o in ((4, 71, 5), (9, 72, 4), (3, 73, 3)))
    y, x = np.mgrid[:n, :n].astype(np.float32)
    h = 1 - y / n  # above the ground
    out = []
    for i in range(keep):
        t = i / keep * n
        sway = take(bend, y * .5 + t, x) * 60 * h + take(wide, y * .8 + t, x + 90) * 34 * h  # higher up it moves more
        rise = .5 + .5 * (.72 * take(wide, y * .42 + t, x + sway) + .5 * take(fine, y * .5 + t * 2, x + sway * 1.3)) * 1.7
        tongues = np.zeros_like(h)
        for at, high, half in ((.08, .80, .105), (.27, .58, .085), (.43, .95, .12), (.62, .66, .09), (.79, .86, .11), (.93, .5, .08)):
            d = np.abs((x + sway * 1.15) / n - at + .5) % 1
            d = np.abs(d - .5) / half
            beat = 1 + .1 * np.sin(2 * np.pi * (i / keep + at * 3))
            up = h / (high * beat)
            body = 1.12 - d * (.62 + 1.1 * up) - up ** 1.5  # wide at the ground, pointed at the top
            tongues = np.maximum(tongues, body)
        ground = np.clip(1 - h / .16, 0, 1) * .8
        heat = np.clip(np.maximum(tongues, ground) * 1.05 + (rise - .62) * (.35 + 1.25 * h) , 0, 1.25)
        heat = heat * np.clip((1 - h) / .1, 0, 1) * np.clip(np.maximum(tongues, ground) * 5, 0, 1)
        a = ndi.gaussian_filter(heat, 1.2, mode=('constant', 'wrap'))
        out.append(np.dstack([np.clip(1.25 * a ** 1.15, 0, 1), np.clip(.95 * a ** 2.5, 0, 1), np.clip(.62 * a ** 6, 0, 1), np.ones_like(a)]))
    return blp(np.vstack([np.hstack(out[i:i + 4]) for i in range(0, keep, 4)]), False)


def scatter(size, count, seed, draw):
    """Small things all over a picture that repeats at its edges. draw(rng) gives a small picture for each."""
    rng, out = np.random.default_rng(seed), np.zeros((size, size), np.float32)
    for _ in range(count):
        a = draw(rng)
        h, w = a.shape
        yy, xx = (rng.integers(size) + np.arange(h)) % size, (rng.integers(size) + np.arange(w)) % size
        out[np.ix_(yy, xx)] = np.maximum(out[np.ix_(yy, xx)], a)
    return out


def snow():
    """Falling snow: small sharp flakes, clumps, and a few near ones out of focus."""
    def flake(rng):
        size = 1.6 + 9 * rng.random() ** 4
        m = int(size * 3) + 4
        y, x = np.mgrid[-m:m + 1, -m:m + 1].astype(np.float32)
        a, wide = np.arctan2(y, x), size * (1 + .07 * np.sin(4 * np.arctan2(y, x) + rng.uniform(0, 7)) + .05 * np.sin(7 * np.arctan2(y, x) + rng.uniform(0, 7)))
        r = np.hypot(x, y * rng.uniform(.8, 1.2)) / wide
        near = size > 5
        return (np.clip((1.15 - r) / (.55 if near else .8), 0, 1) ** 1.2 * (.42 if near else rng.uniform(.5, 1))).astype(np.float32)
    v = ndi.gaussian_filter(scatter(SIZE * 2, 620, 5, flake), .6, mode='wrap')
    return one(v)


def one(v): return blp(white(np.asarray(v, np.float32)))  # it is added to what is behind it


def embers():
    """Sparks above a fire: short bent streaks with a hot end."""
    def spark(rng):
        m = 68
        y, x = np.mgrid[-m:m + 1, -m:m + 1].astype(np.float32)
        out, long, bend, a, w = np.zeros_like(x), rng.uniform(6, 48), rng.uniform(-.025, .025), rng.uniform(-.7, .7), rng.uniform(2.2, 4.2)
        for t in np.linspace(0, 1, 34):
            py, px = -t * long, bend * (t * long) ** 2
            py, px = py * np.cos(a) - px * np.sin(a), py * np.sin(a) + px * np.cos(a)
            r2 = (y - py) ** 2 + (x - px) ** 2
            out = np.maximum(out, t ** 1.4 * np.exp(-r2 / (w * (.5 + .5 * t)) ** 2) + .16 * t * np.exp(-r2 / (w * 5) ** 2))
        return out * rng.uniform(.4, 1)
    return raw(halve(scatter(SIZE * 2, 46, 8, spark)))


def dust():
    """Dust in the light: specks, most of them out of focus."""
    def speck(rng):
        size = 2.6 + 12 * rng.random() ** 3
        m = int(size * 2.4) + 3
        y, x = np.mgrid[-m:m + 1, -m:m + 1].astype(np.float32)
        r = np.hypot(x, y) / size
        disc = np.clip((1.1 - r) / .35, 0, 1) * (.75 + .25 * np.clip(r, 0, 1) ** 4)  # a lens draws a brighter edge
        return (disc if size > 6 else np.exp(-r ** 2 * 1.5)) * (rng.uniform(.1, .3) if size > 6 else rng.uniform(.4, 1))
    return one(halve(scatter(SIZE * 2, 90, 12, speck)))


def rain():
    """Soft rain: thin long drops, a little slanted."""
    def drop(rng):
        long, w = rng.uniform(40, 140), rng.uniform(2, 3.6)
        h = int(long) + 6
        y, x = np.mgrid[:h, -16:17].astype(np.float32)
        t = np.clip((y - 3) / long, 0, 1)
        return np.exp(-((x - (t - .5) * long * .06) / w) ** 2) * np.sin(np.pi * t ** 1.8) * rng.uniform(.2, .85)
    return one(halve(scatter(SIZE * 2, 130, 15, drop)))


def light():
    """Beams of light that fall through haze from above."""
    n = SIZE * 2
    y, x = (np.mgrid[:n, :n] + .5) / n
    a = np.arctan2(x - .32, y + .42)
    line = np.interp(((a * 3.4) % 1) * n, np.arange(n), ndi.gaussian_filter1d(noise(n, 7, 61, .5, 4)[0], 8, mode='wrap'))
    thin = np.interp(((a * 3.4 + .5) % 1) * n, np.arange(n), ndi.gaussian_filter1d(noise(n, 19, 62, .5, 3)[3], 6, mode='wrap'))
    v = np.clip(.18 + 1.1 * line + .45 * thin, 0, 1) ** 1.4
    haze = .72 + .5 * noise(n, 4, 63, .5, 5)
    v = v * haze * np.clip(1.15 - y * .95, 0, 1) ** 1.3 * np.clip(np.minimum(x, 1 - x) / .12, 0, 1)
    return one(halve(v))


def bolts():
    """Four strokes of lightning, each in a quarter of the picture."""
    rng, out = np.random.default_rng(19), np.zeros((SIZE * 2, SIZE * 2), np.float32)
    n = SIZE * 2

    def path(y0, x0, y1, x1, rough):
        p = [(y0, x0), (y1, x1)]
        while len(p) < 130:
            q = [p[0]]
            for a, b in zip(p, p[1:]):
                long = np.hypot(b[0] - a[0], b[1] - a[1])
                q += [((a[0] + b[0]) / 2 + rng.normal() * long * rough * .4, (a[1] + b[1]) / 2 + rng.normal() * long * rough), b]
            p = q
        return p

    def draw(p, power, left, right):
        for i, (a, b) in enumerate(zip(p, p[1:])):
            k = power * (1 - .55 * i / len(p))
            for t in np.linspace(0, 1, max(2, int(np.hypot(b[0] - a[0], b[1] - a[1])))):
                yy, xx = int(a[0] + (b[0] - a[0]) * t), int(a[1] + (b[1] - a[1]) * t)
                xx = int(right - 2 - abs((xx - left) % (2 * (right - left)) - (right - left)) * .98)  # it turns back at the edge of its quarter
                if 4 < yy < n - 4: out[yy, xx] = max(out[yy, xx], k)

    for i in range(4):
        left = i * n // 4
        inside = left + 20, left + n // 4 - 20
        trunk = path(20, left + 128 + rng.uniform(-30, 30), n * rng.uniform(.75, .95), left + 128 + rng.uniform(-45, 45), .09)
        draw(trunk, 1, *inside)
        for _ in range(7):
            s = trunk[rng.integers(10, len(trunk) - 20)]
            draw(path(*s, s[0] + rng.uniform(70, 260), s[1] + rng.choice((-1, 1)) * rng.uniform(40, 110), .2), rng.uniform(.25, .55), *inside)
    v = np.clip(ndi.gaussian_filter(out, 1.8) * 6.4, 0, 1) + np.clip(ndi.gaussian_filter(out, 5) * 5, 0, .5) + np.clip(ndi.gaussian_filter(out, 17) * 7, 0, .22)
    x = (np.arange(n) % (n // 4)) / (n // 4)
    return raw(halve(v * np.clip(np.minimum(x, 1 - x) / .1, 0, 1)))


def leaf(rng, shape, colors, size=512):
    """A fallen leaf: its blade bends and folds, veins run through it, and its color is uneven."""
    y, x = (np.mgrid[:size, :size] + .5) / size * 2 - 1
    x = x - .13 * np.sin(y * 2.3 + rng.uniform(-1, 1))  # it is bent
    t = np.clip((y + .82) / 1.5, 0, 1)
    width = shape[0] * np.sin(np.pi * t ** shape[1]) ** shape[2]
    teeth = 1 + .05 * np.abs(((t * 15) % 1) - .5) * 2 + .06 * np.interp(t, np.linspace(0, 1, size), noise(size, 9, int(rng.integers(999)))[0])
    d = np.abs(x) / np.maximum(width * teeth, 1e-3)
    inside = np.clip((1 - d) * np.maximum(width, .02) * size / 3, 0, 1) * ((t > 0) & (t < 1))
    side = (t * 8.5 - np.abs(x) / np.maximum(shape[0], .1) * 2.3 * -1) % 1
    vein = np.exp(-(np.minimum(side, 1 - side) / .055) ** 2) * np.clip(1 - d, 0, 1) ** .4 * .6 + np.exp(-(x / .016) ** 2)
    n1, n2 = noise(size, 4, int(rng.integers(999))), noise(size, 22, int(rng.integers(999)), .6)
    mix = np.clip(.5 + .9 * n1 + .5 * (d - .5), 0, 1)[..., None]
    c = np.array(colors[0]) * (1 - mix) + np.array(colors[1]) * mix
    fold = .82 + .3 * np.where(x < 0, 1, -.35) * (1 - d.clip(0, 1) * .5) + .16 * n2 - .10 * np.cos((side - .5) * 2 * np.pi) * np.clip(1 - d, 0, 1)
    c = c * fold[..., None] * (1 + .35 * vein[..., None])
    stalk = np.clip(1.6 - np.abs(x - .02) / .012, 0, 1) * ((y > .66) & (y < .95))
    a = np.maximum(inside, stalk)
    return np.dstack([np.where(stalk[..., None] > inside[..., None], np.array(colors[1]) * .55, c), a])


def feather(rng, colors, size=512):
    """A feather: a thin shaft and fine barbs that part here and there."""
    y, x = (np.mgrid[:size, :size] + .5) / size * 2 - 1
    x = x - .16 * (y + .2) ** 2 + .05
    t = np.clip((y + .9) / 1.45, 0, 1)
    width = np.where(x < 0, .17, .26) * np.sin(np.pi * np.clip(t, 0, 1) ** .72) ** .6
    along = t * 60 + np.abs(x) * 46  # the barbs run up and out
    gaps = np.interp(np.floor(along) % 90, np.arange(90), rng.uniform(.8, 1.06, 90))
    split = np.interp(along % 90, np.arange(90), (rng.random(90) > .93) * .35)
    d = np.abs(x) / np.maximum(width * gaps * (1 - split), 1e-3)
    inside = np.clip((1 - d) * np.maximum(width, .01) * size / 4, 0, 1) * ((t > 0) & (t < 1))
    barb = .78 + .22 * np.cos(along * 2 * np.pi) + .12 * noise(size, 6, int(rng.integers(999)))
    c = (np.array(colors[0]) * (1 - t[..., None] * .5) + np.array(colors[1]) * t[..., None] * .5) * (barb * np.where(x < 0, .8, 1.08))[..., None]
    shaft = np.clip(1.5 - np.abs(x) / .011, 0, 1) * ((y > -.86) & (y < .93))
    a = np.maximum(inside * .96, shaft)
    return np.dstack([np.where(shaft[..., None] > .3, np.array(colors[2]), c), a])


def things():
    """Eight cells: green, orange, red-brown and withered leaf, petal, white, golden and black feather."""
    rng = np.random.default_rng(27)
    cells = [leaf(rng, (.42, .8, .8), ((.20, .36, .09), (.42, .52, .16))), leaf(rng, (.46, .72, .85), ((.74, .33, .06), (.86, .56, .14))),
             leaf(rng, (.38, .85, .75), ((.52, .13, .05), (.70, .30, .10))), leaf(rng, (.36, .8, .9), ((.36, .24, .12), (.55, .40, .20))),
             leaf(rng, (.40, 1.2, .62), ((.93, .62, .74), (.98, .86, .90))), feather(rng, ((.96, .96, .98), (.74, .77, .84), (.9, .88, .82))),
             feather(rng, ((.92, .72, .32), (.66, .42, .12), (.95, .85, .6))), feather(rng, ((.13, .13, .17), (.05, .05, .07), (.22, .22, .27)))]
    cells = [np.stack([ndi.affine_transform(c[..., k], np.eye(2) / .7, 256 - 256 / .7, order=1) for k in range(4)], 2) for c in cells]  # room to turn
    out = np.vstack([np.hstack(cells[:4]), np.hstack(cells[4:])])
    a = out[..., 3:]
    small = halve(np.dstack([out[..., :3] * a, a]))
    return blp(np.dstack([np.where(small[..., 3:] > .01, small[..., :3] / np.maximum(small[..., 3:], .01), ndi.uniform_filter(small[..., :3], (17, 17, 1))), small[..., 3]]), small=True)


NAMES = {'Smoke': smoke, 'SmokeLight': smoke_light, 'Fog': fog, 'FogLight': fog_light, 'Fire': fire, 'Snow': snow, 'Embers': embers, 'Dust': dust, 'Rain': rain, 'Light': light, 'Bolts': bolts, 'Things': things}


def job(name):
    (ROOT / f'Media/Shared/Air{name}.blp').write_bytes(NAMES[name]())


if __name__ == '__main__':
    t0, names = time.time(), sys.argv[1:] or list(NAMES)
    with ProcessPoolExecutor(5) as pool: list(pool.map(job, names))
    print(f'{len(names)} pictures in {time.time() - t0:.0f}s')
