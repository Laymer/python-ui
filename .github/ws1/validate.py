"""Run from the worktree root. Use --stage to prepare isolated client copies."""
import argparse
import datetime
from pathlib import Path
import shutil
import subprocess
import xml.etree.ElementTree as ET

root = Path("PythonUI")
suite = Path(".github/ws1")
parser = argparse.ArgumentParser()
parser.add_argument("--stage", type=Path)
args = parser.parse_args()
toc = (root / "PythonUI.toc").read_text().splitlines()
assert "## Interface: 16001" in toc and "## SavedVariables: PythonUIDB" in toc
assert [x for x in toc if x and not x.startswith("#")] == [
    f"{p}/{p}.xml" for p in ("Core", "Themes", "Skins", "Modules")
]
files = []
for folder in ("Core", "Modules"):
    manifest = root / folder / f"{folder}.xml"
    files.extend(manifest.parent / item.attrib["file"] for item in ET.parse(manifest).getroot())
    owned = list(manifest.parent.rglob("*.lua"))
    assert sorted(owned) == sorted(p for p in files if manifest.parent in p.parents)
skins = [p for f in ("Skins", "Themes") for p in (root / f).rglob("*.lua")]
for path in files + skins + list(suite.rglob("*.lua")):
    subprocess.run(["luac5.1", "-p", path], check=True)
result = subprocess.run(["lua5.1", suite / "run.lua", *files], text=True, stdout=subprocess.PIPE)
for line in result.stdout.splitlines():
    if line.startswith("DATE "):
        datetime.date.fromisoformat(line[5:])
    else:
        print(line)
result.check_returncode()
if args.stage:
    target = args.stage.resolve()
    assert not target.is_relative_to(Path.cwd()) and "_forever_" not in target.parts
    for name in ("standalone", "qa"):
        dest = target / name / "PythonUI"
        for path in [root / "PythonUI.toc", *files, root / "Core/Core.xml", root / "Modules/Modules.xml"]:
            out = dest / path.relative_to(root)
            out.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, out)
        if name == "qa":
            for folder in ("Themes", "Skins"):
                scripts = '<Script file="QA.lua"/>' if folder == "Skins" else ""
                (dest / folder).mkdir(exist_ok=True)
                (dest / folder / f"{folder}.xml").write_text(
                    f'<Ui xmlns="http://www.blizzard.com/wow/ui/">{scripts}</Ui>\n')
            shutil.copyfile(suite / "fixtures/QA.lua", dest / "Skins/QA.lua")
        print(dest)
