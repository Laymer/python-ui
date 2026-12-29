"""Release regression checks. Run with the pinned artwork environment after validate.py."""
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

import numpy as np
from scipy import ndimage as ndi

import build
from pyart import crownforged, dress
from validate import decode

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

    def test_isolation(self):
        # Freeze the 0.5.0 inputs outside this release's allowlist, including all defaults.
        # 1.0.0 packed every file with build.pack, which moves no color by more than 3 of 255 steps.
        # 1.0.1 softened the bright themes: SOFTER and calm_pulse in themes/styles.py.
        media = {p.relative_to(ROOT) for p in (ROOT / 'Media').rglob('*.tga')}
        media = {p for p in media if p.parts[1] not in ('Monsters', 'Resources')}  # new in 0.9.0 and 1.4.0
        media = {p for p in media if p.name not in ('PortraitDress.tga', 'WindowCrest.tga', 'WindowWrap.tga', 'SlotFrame.tga')}  # newer than the source
        self.assertEqual(len(media), 798)
        media.remove(Path('Media/Shared/SmokeFill.tga'))  # new in 1.2.9
        media.remove(Path('Media/Shared/DragonGlow.tga'))  # new in 1.2.6
        media.remove(Path('Media/Shared/ButtonDepth.tga'))  # new in 0.8.0
        media = {p for p in media if p.name != 'ButtonHover.tga'}  # a ring since 0.9.5
        self.assertEqual(len(media - TARGETS), 696)
        untouched = {'PythonUI/' + p.as_posix(): (ROOT / p).read_bytes() for p in media - TARGETS}
        self.assertEqual(digest(untouched), '37d7c765ae48e7dcc0b2cff1f4b36758cb848e9e19f0b5bd36073f9a14cf5307')
        regs = {}
        for file in (ROOT / 'Themes').glob('*.lua'):
            for block in re.findall(rb'ns.Themes:Register\(.*?\n}\)', file.read_bytes(), re.S):
                key = '_'.join(re.findall(r'"(\w+)"', block.decode().splitlines()[0]))
                self.assertNotIn(key, regs)
                regs[key] = re.sub(rb' +(portraitDress|windowCrest|windowWrap|slotFrame) = .*\n', b'', block)  # newer than the source
        self.assertEqual(len(regs), 36)
        for key in IDS:
            del regs[key]
        self.assertEqual(digest(regs), '0f1ea92049e59a7addd3e2de1014d2282585c9dc8330f17b8ffc3ad4c75c2c62')
        self.assertEqual((ROOT / 'Themes/Warrior.lua').read_bytes(), build.lua(build.load(['warrior'])).encode())

    def test_edges(self):
        for path in sorted(TARGETS):
            with self.subTest(path=path):
                file = ROOT / path
                self.assertEqual(file.read_bytes()[2], 10)  # RLE true color
                a = decode(file)
                alpha = a[..., 3]
                self.assertFalse(((alpha > 0) & (alpha < 8/255)).any())
                # Low alpha must be removed before filling the transparent margin.
                dist, (y, x) = ndi.distance_transform_edt(alpha == 0, return_indices=True)
                margin = (dist > 0) & (dist < dress.MARGIN)
                self.assertTrue(np.array_equal(a[margin, :3], a[y[margin], x[margin], :3]))
                self.assertFalse(a[dist >= dress.MARGIN, :3].any())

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
            self.assertTrue((out / want).read_bytes() == (ROOT / want).read_bytes())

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
                for path in sorted(TARGETS):
                    self.assertTrue((out / path).read_bytes() == (ROOT / path).read_bytes(), str(path))


if __name__ == '__main__':
    unittest.main()
