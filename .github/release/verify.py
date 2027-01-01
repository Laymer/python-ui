"""Check an installation ZIP against its commit. Run from the repository root."""
import hashlib
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
import zipfile


RESOURCES = {'Totems.tga', 'RollNeed.tga', 'RollGreed.tga'}
POINTS = {'ROGUE', 'DRUID', 'WARLOCK'}  # combo points and soul shards

BOOK = {'Card1', 'Card2', 'Card3', 'Card4', 'CardBack', 'Paper', 'Leather', 'Patch', 'Ribbon'}


def git(*args):
    return subprocess.check_output(['git', *args], text=True).strip()


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def check_install(root, version):
    toc = root / 'PythonUI.toc'
    lines = toc.read_text().splitlines()
    for key, value in [('Version', version), ('Interface', '16001'), ('SavedVariables', 'PythonUIDB')]:
        prefix = f'## {key}: '
        require([s for s in lines if s.startswith(prefix)] == [prefix + value], f'Unexpected TOC {key}')

    files = {toc}
    for path in (s for s in lines if s and not s.startswith('#')):
        xml = root / path
        require(xml.suffix == '.xml', f'Unexpected manifest {path}')
        files.add(xml)
        for node in ET.parse(xml).getroot():
            script = xml.parent / node.attrib['file']
            require(script.suffix == '.lua', f'Unexpected script {script}')
            files.add(script)

    textures = set()
    for script in files:
        if script.suffix == '.lua':
            code = script.read_text().replace('\\\\', '/')
            textures.update(root / name for name in re.findall(r'"Interface/AddOns/PythonUI/(Media/[^"%]+\.(?:tga|blp))"', code))  # %s: a pattern
            if script.name == 'LegendData.lua':  # the pictures of the book, Skins/LegendBook.lua and LegendCard.lua
                book = set(re.findall(r'picture = "(\w+)"', code)) | {'Sign' + s for s in re.findall(r'sign = "(\w+)"', code)}
                textures.update(root / f'Media/Legend/{name}.blp' for name in book | BOOK)
            if script.parent.name == 'Skins' and not script.name.startswith('Legend'):
                textures.update(root / ('Media/Resources' if name in RESOURCES else 'Media/Shared') / name for name in re.findall(r'"(\w+\.(?:tga|blp))"', code))
            if script.parent.name == 'Themes':  # Skins/Resources.lua puts these names together
                for owner, key in re.findall(r'ns\.Themes:Register\("(\w+)", "(\w+)"', code):
                    textures.add(root / f'Media/Resources/Power_{owner}_{key}.tga')
                    if key != 'DEFAULT':
                        textures.add(root / f'Media/Resources/Cast_{owner}_{key}.tga')
                        textures.update(root / f'Media/{owner.title()}/{key.title()}/Portrait{part}{level}.tga' for part in ('Ring', 'Dress', 'Clasp') for level in ('', 1, 20, 40))
                    if owner in POINTS:
                        textures.add(root / f'Media/Resources/Point_{owner}_{key}.tga')
    actual = {p for p in root.rglob('*') if p.is_file()}
    require(actual == files | textures, f'Unexpected or missing installation files: {actual ^ (files | textures)}')
    require(len(textures) == 1635, f'Unexpected texture count {len(textures)}')


def verify(path, ref):
    name = re.fullmatch(r'PythonUI-(\d+\.\d+\.\d+)\.zip', path.name)
    require(name, 'Expected PythonUI-VERSION.zip')
    commit = git('rev-parse', '--verify', f'{ref}^{{commit}}')
    blobs, dirs = {}, set()
    for entry in git('ls-tree', '-r', commit, '--', 'PythonUI/').splitlines():
        mode, kind, oid, filename = entry.split(maxsplit=3)
        require(mode in ('100644', '100755') and kind == 'blob', f'Unexpected entry {filename}')
        blobs[filename] = oid
        dirs.update(f'{p}/' for p in Path(filename).parents if p != Path('.'))

    with zipfile.ZipFile(path) as archive, tempfile.TemporaryDirectory() as tmp:
        require(archive.comment == commit.encode(), 'ZIP commit mismatch')
        names = archive.namelist()
        require(set(names) == set(blobs) | dirs and len(names) == len(set(names)), 'ZIP inventory differs from Git')
        for filename, oid in blobs.items():
            data = archive.read(filename)  # includes the CRC check
            blob = f'blob {len(data)}\0'.encode() + data
            require(hashlib.sha1(blob).hexdigest() == oid, f'Changed file {filename}')
        archive.extractall(tmp)
        check_install(Path(tmp) / 'PythonUI', name[1])
    print(f'{commit} · {len(blobs)} files · {path.stat().st_size} bytes')
    print(f'{hashlib.sha256(path.read_bytes()).hexdigest()}  {path.name}')


if __name__ == '__main__':
    verify(Path(sys.argv[1]), sys.argv[2] if len(sys.argv) > 2 else 'HEAD')
