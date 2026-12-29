"""Crownforged II layers are already aligned to the runtime texture canvases."""
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
import re

import numpy as np
from PIL import Image

from .kit import SIZES

ROOT = Path(__file__).resolve().parents[1] / 'sources/crownforged-ii'
GROUPS = {
    'bar': ('barBack', 'barFront'),
    'ring': ('minimapRing', 'minimapOrnament'),
    'crown': ('minimapCrown',),
    'portrait': ('portraitRing',),
    'small': ('buttonBorder', 'windowPanel', 'frameBorder', 'windowHeader'),
    'caps': ('barCaps', 'minimapFlanks'),
    'window': ('windowWrap', 'windowCrest', 'slotFrame'),
}


def unique(pairs):
    fields = dict(pairs)
    if len(fields) != len(pairs):
        raise ValueError('Duplicate field in Crownforged II manifest')
    return fields


def index(root=ROOT):
    """Validate the entire mapping even when building just one group."""
    manifest = json.loads((root / 'manifest.json').read_text(), object_pairs_hook=unique)
    if (manifest.get('name'), manifest.get('revision'), manifest.get('format')) != (
            'Crownforged II', 1, 'sRGB RGBA8 PNG, straight alpha, top left'):
        raise ValueError('Invalid Crownforged II manifest')
    themes = {tid: {} for tid in ('WARRIOR_ARMS', 'WARRIOR_FURY', 'WARRIOR_PROTECTION')}
    keys = {k for group in GROUPS.values() for k in group}
    for entry in manifest.get('layers', []):
        tid, key = entry.get('theme'), entry.get('key')
        if tid not in themes or key not in keys or key in themes[tid]:
            raise ValueError(f'Unexpected or duplicate layer {tid}/{key}')
        spec, name = tid.split('_')[1].title(), key[0].upper() + key[1:]
        if (entry.get('path') != f'Layers/{spec}/{name}.png'
                or entry.get('runtime') != f'PythonUI/Media/Warrior/{spec}/{name}.tga'
                or (entry.get('width'), entry.get('height')) != SIZES[key]
                or not re.fullmatch('[0-9a-f]{64}', entry.get('sha256', ''))):
            raise ValueError(f'Invalid mapping for {tid}/{key}')
        themes[tid][key] = entry
    for tid, layers in themes.items():
        if missing := keys - layers.keys():
            raise ValueError(f'Missing layers for {tid}: {sorted(missing)}')
    return themes


def load(tid, group, root=ROOT):
    layers = index(root)
    if group not in GROUPS or tid not in layers:
        raise ValueError(f'Unknown Crownforged II group {tid}/{group}')
    textures = {}
    for key in GROUPS[group]:
        entry = layers[tid][key]
        path = root / entry['path']
        data = path.read_bytes()
        if sha256(data).hexdigest() != entry['sha256']:
            raise ValueError(f'Changed source {path}')
        with Image.open(BytesIO(data)) as im:
            # Pillow also decodes 16-bit RGBA as RGBA, so check the PNG bit depth.
            if im.format != 'PNG' or data[24] != 8 or im.mode != 'RGBA' or im.size != SIZES[key]:
                raise ValueError(f'Invalid raster layer {path}')
            textures[key] = np.asarray(im, np.float32) / 255
    return textures


def fit_minimap(key, pixels):
    """Keep the outer details inside Minimap.lua's screen-edge clamp without moving the map."""
    image = Image.fromarray((pixels * 255).round().astype(np.uint8))
    if key == 'minimapCrown':
        # The 1.122-wide crown has 1.088 ring widths on screen. Inset the
        # two tips by six pixels, leaving the central band and opening alone.
        for top, offset in ((0, 6), (456, 0)):
            strip = image.crop((0, top, 512, top + 56))
            image.paste((0, 0, 0, 0), (0, top, 512, top + 56))
            image.paste(strip.resize((512, 50), Image.Resampling.LANCZOS), (0, top + offset))
    elif key == 'minimapFlanks':
        # Side centers are at ±.475 and cells are .306 ring widths across.
        # In the right cell the map ends at x=31 and the screen at x=185.
        for left in (0, 256):
            cell = image.crop((left, 0, left + 256, 256))
            box = cell.getbbox()
            art = cell.crop(box)
            size = 148, round(148 * art.height / art.width)
            image.paste((0, 0, 0, 0), (left, 0, left + 256, 256))
            image.paste(art.resize(size, Image.Resampling.LANCZOS),
                        (left + (34 if left else 74), (256 - size[1]) // 2))
    else:
        raise ValueError(key)
    return np.asarray(image, np.float32) / 255
