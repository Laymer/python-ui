"""The art in the addon is exactly the approved art. test_art.py, and test_art.py --write after new art was approved."""
from hashlib import sha256
from pathlib import Path
import sys

from build import ROOT

LIST = Path(__file__).parent / 'sources/2.0/approved.sha256'


def found():
    files = [*ROOT.rglob('*.tga'), *ROOT.rglob('*.blp'), *(ROOT / 'Themes').glob('*'), ROOT / 'Skins/MonsterThemes.lua', ROOT / 'Skins/LivingData.lua']
    text = lambda p: p.read_bytes() if p.suffix in ('.tga', '.blp') else p.read_bytes().replace(b'\r\n', b'\n')
    return {p.relative_to(ROOT).as_posix(): sha256(text(p)).hexdigest() for p in files}


if __name__ == '__main__':
    now = found()
    if '--write' in sys.argv:
        LIST.write_text(''.join(f'{v}  {k}\n' for k, v in sorted(now.items())), 'utf-8', newline='\n')
        print(f'{len(now)} files written down')
        sys.exit()
    known = {name: v for v, name in (line.split('  ', 1) for line in LIST.read_text('utf-8').splitlines())}
    bad = [f'{word}: {name}' for word, names in (
        ('missing', known.keys() - now.keys()), ('not approved', now.keys() - known.keys()),
        ('changed', {k for k in known.keys() & now.keys() if known[k] != now[k]})) for name in sorted(names)]
    print('\n'.join(bad[:40]) or f'{len(now)} files are the approved ones.')
    sys.exit(bool(bad))
