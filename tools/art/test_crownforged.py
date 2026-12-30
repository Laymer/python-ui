"""Checks of the original Crownforged art and of the build with a filter. The Warriors wear newer art since 2.0
(sources/2.0); test_art.py checks the files in the addon. Run with the pinned artwork environment."""
from hashlib import sha256
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

import build
from pyart import crownforged

# Original aperture and accents from The-Armory/Art/Layout.json.
SOURCE = {
    'Arms': ((209, 246, 112), ['#ff983c', '#e63127']),
    'Fury': ((209, 246, 112), ['#ff3844', '#ff7f36']),
    'Protection': ((210, 245, 111), ['#3497ff', '#ffbe47']),
}
IDS = ['WARRIOR_' + name.upper() for name in SOURCE]
ROOT = build.ROOT
TARGETS = {Path('Media/Warrior') / spec / (build.cap(key) + '.tga') for spec in SOURCE for key in build.KEYS}


def digest(files):
    """sha256sum of a sorted sha256sum manifest, independent of checkout path."""
    data = ''.join(f'{sha256(blob).hexdigest()}  {name}\n' for name, blob in sorted(files.items()))
    return sha256(data.encode()).hexdigest()


class Crownforged(unittest.TestCase):
    def test_sources(self):
        layout = json.loads((crownforged.ROOT / 'Layout.json').read_text())
        self.assertEqual(set(crownforged.IDS), set(IDS))
        self.assertEqual((layout['units'], layout['width'], layout['height']), ('px', 416, 784))
        self.assertEqual(layout['ring'], dict(file='Ring.png', left=0, top=0, width=416, height=416))
        self.assertEqual(layout['rasterControls'], dict(file='Controls.png', left=0, top=416, width=416, height=368))
        self.assertEqual(layout['icons'], [dict(left=x, top=442, width=64, height=64) for x in (29, 127, 225, 323)])
        self.assertCountEqual([v['specialization'] for v in layout['items']], SOURCE)
        for item in layout['items']:
            spec = item['specialization']
            aperture, accents = SOURCE[spec]
            self.assertEqual(item['accent'], accents)
            src = crownforged.source('WARRIOR_' + spec.upper())  # also verifies the three checksums
            self.assertEqual((src.cx, src.cy, src.radius), aperture)
            self.assertEqual(src.ring.shape, (416, 416, 4))
            self.assertEqual(src.controls.size, (416, 368))
            self.assertIsNotNone(src.sigil.getbbox())

    def test_exact_filter(self):
        with TemporaryDirectory() as work:
            out = Path(work)
            cmd = [sys.executable, build.__file__, '--out', out, '--group', 'portrait', '--theme']
            rejected = subprocess.run([*cmd, 'WARRIOR'], capture_output=True)
            self.assertEqual(rejected.returncode, 2)
            self.assertEqual(list(out.iterdir()), [])
            subprocess.run([*cmd, 'WARRIOR_FURY'], check=True)
            want = Path('Media/Warrior/Fury/PortraitRing.tga')
            self.assertEqual([p.relative_to(out) for p in out.rglob('*') if p.is_file()], [want])

    def test_filtered_build(self):
        args = [arg for tid in IDS for arg in ('--theme', tid)]
        with TemporaryDirectory() as work:
            for run in ('first', 'repeat'):
                out = Path(work) / run
                sentinels = [Path(p) for p in ('Themes/Themes.xml', 'Themes/Warrior.lua',
                                              'Media/Warrior/Default/BarBack.tga', 'Media/Shared/Halo.tga')]
                for path in sentinels:
                    (out / path).parent.mkdir(parents=True, exist_ok=True)
                    (out / path).write_bytes(b'untouched')
                subprocess.run([sys.executable, build.__file__, '--out', out, *args], check=True)
                files = {p.relative_to(out) for p in out.rglob('*') if p.is_file()}
                self.assertEqual(files, TARGETS.union(sentinels))
                for path in sentinels:
                    self.assertEqual((out / path).read_bytes(), b'untouched')
            for path in sorted(TARGETS):  # the same picture every time
                self.assertTrue((Path(work) / 'first' / path).read_bytes() == (Path(work) / 'repeat' / path).read_bytes(), str(path))


if __name__ == '__main__':
    unittest.main()
