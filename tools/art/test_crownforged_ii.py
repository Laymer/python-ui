"""Crownforged II source and export checks, against a build of its own: the Warriors in the addon wear newer art since
2.0. test_crownforged.py also builds twice."""
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

import numpy as np
from PIL import Image

import build
from pyart import crownforged_ii as art, kit, pad
import scene
from test_crownforged import IDS, ROOT, digest
from validate import decode

FLANK_X = .475  # where the side pieces of this art stood before 2.0; validate.py checks the ones in the addon


class CrownforgedII(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.work = TemporaryDirectory()
        cls.built = Path(cls.work.name)
        subprocess.run([sys.executable, build.__file__, '--out', cls.built, *(a for tid in IDS for a in ('--theme', tid))], check=True)

    @classmethod
    def tearDownClass(cls):
        cls.work.cleanup()

    def test_sources(self):
        # Layers/ in the supplied archive at 8868e20, independent of manifest claims.
        sources = {p.relative_to(art.ROOT).as_posix(): p.read_bytes() for p in art.ROOT.rglob('*.png')}
        self.assertEqual(digest(sources), '54344edd5c58398b12eaf09345dcd8db0b3148f9c794ffde868698e7e23fa02e')
        index = art.index()
        self.assertCountEqual(index, IDS)
        for tid, layers in index.items():
            self.assertEqual(len(layers), 15)
            for group in art.GROUPS:
                for key, pixels in art.load(tid, group).items():
                    with Image.open(art.ROOT / layers[key]['path']) as image:
                        np.testing.assert_array_equal(pixels, np.asarray(image, np.float32) / 255)

    def test_invalid_inputs(self):
        manifest = json.loads((art.ROOT / 'manifest.json').read_text())
        first, *rest = manifest['layers']
        with TemporaryDirectory() as work:
            root = Path(work)
            file = root / 'manifest.json'
            for layers in (rest, [first, first, *rest], [dict(first, width=1), *rest],
                           [dict(first, theme='WARRIOR_DEFAULT'), *rest], [dict(first, runtime='wrong'), *rest]):
                file.write_text(json.dumps(dict(manifest, layers=layers)))
                with self.assertRaises(ValueError):
                    art.index(root)

            file.write_text(json.dumps(manifest))
            entry = next(layer for layer in manifest['layers'] if layer['key'] == 'portraitRing')
            png = root / entry['path']
            png.parent.mkdir(parents=True)
            with self.assertRaises(FileNotFoundError):
                art.load(entry['theme'], 'portrait', root)
            Image.new('RGBA', (1, 1)).save(png)
            with self.assertRaises(ValueError):  # checksum
                art.load(entry['theme'], 'portrait', root)
            entry['sha256'] = sha256(png.read_bytes()).hexdigest()
            file.write_text(json.dumps(manifest))
            with self.assertRaises(ValueError):  # bad canvas even with a matching checksum
                art.load(entry['theme'], 'portrait', root)

    def test_minimap_bounds(self):
        # Minimap.lua keeps this much room on screen, measured from the ring center.
        lua = (ROOT / 'Skins/Minimap.lua').read_text()
        reach = float(re.search(r'CROWN_REACH = ([\d.]+)', lua)[1]) / 2
        for tid in IDS:
            with self.subTest(theme=tid):
                folder = self.built / build.folder(build.themes_by_id()[tid])
                y, x = np.nonzero(decode(folder / 'MinimapCrown.tga')[..., 3])
                x, y = x - 255.5, y - 255.5
                self.assertGreaterEqual(np.hypot(x, y).min(), 174)
                self.assertLessEqual(np.maximum(abs(x), abs(y)).max() * scene.CROWN / 512, reach)
                flanks = decode(folder / 'MinimapFlanks.tga')[..., 3]
                for side, cell in zip((-1, 1), np.hsplit(flanks, 2)):
                    y, x = np.nonzero(cell)
                    x = side * FLANK_X + (x - 127.5) * scene.FLANK / 256
                    y = (y - 127.5) * scene.FLANK / 256
                    self.assertLessEqual(np.maximum(abs(x), abs(y)).max(), reach)
                    self.assertGreaterEqual(np.hypot(x, y).min() * 512, 184)

    def test_export(self):
        # Start from the original aligned PNGs, bypassing the Warrior renderer.
        for tid, layers in art.index().items():
            theme = build.themes_by_id()[tid]
            expected = {}
            for key, layer in layers.items():
                with Image.open(art.ROOT / layer['path']) as image:
                    expected[key] = np.asarray(image, np.float32) / 255
                if key in ('minimapCrown', 'minimapFlanks'):
                    expected[key] = art.fit_minimap(key, expected[key])
            border = expected['buttonBorder']
            glow = kit.glow(theme, border)
            buttons = pad.buttons(border, glow)
            buttons[:, 126:130, 3] = 0
            expected.update(buttonHover=kit.hover(theme, border), buttonPressed=kit.pressed(theme, border),
                            buttonGlow=glow, padButton=buttons,
                            padWrap=pad.wrap(theme, expected['barBack'], expected['barFront']))
            for key, pixels in expected.items():
                with self.subTest(theme=tid, key=key):
                    pixels[..., 3][pixels[..., 3] < 8 / 255] = 0
                    data = build.tga(build.soften(kit.bleed(pixels), build.SOFTER.get(tid, 0)))
                    path = self.built / build.folder(theme) / (build.cap(key) + '.tga')
                    self.assertTrue(path.read_bytes() == data, str(path))


if __name__ == '__main__':
    unittest.main()
