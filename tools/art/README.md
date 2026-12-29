# Art pipeline

    python3 -m venv --without-pip .venv
    pip --python .venv/bin/python install -r requirements.txt
    .venv/bin/python build.py            # writes PythonUI/Media and PythonUI/Themes
    .venv/bin/python validate.py         # exit code 1 if anything is wrong
    .venv/bin/python sheet.py out/b      # preview sheets, including 1080p sizes and color blindness

- `themes/wraps.py` holds the art around the action bar and the minimap, one recipe per theme. The same recipe draws both, and `pyart/wrap.py` reuses its parts for the outer minimap art and the portrait ring. `pyart/wrap.py` describes how the bar texture is cut and repeated.
- `themes/<class>.py` holds colors, button frames and emblems. The Lua files in `PythonUI/Themes/` are generated.
- `themes/styles.py` says what the effects of each theme look like and how they move.
- `themes/dragons.py` says what the dragon of the Mytikas addon wears around the player's portrait, one recipe per theme, with the parts in `pyart/dress.py`. Previews show a stand-in for the dragon. `PYTHONUI_DRAGON=<picture>` makes `hud.py` use another one.
- `pyart/` holds shapes, renderer, motifs and the texture kit.
- `scene.py DIR [THEME_ID ...]` draws moving previews. It runs the addon's own `BarWrap.lua`, so layout mistakes show up here.
- `hud.py DIR [--open] [THEME_ID ...]` draws the whole interface with the text of the stat window, from the addon's own Lua files.
- `monsters.py [LOOK ...]` draws the target frames of enemies from the same parts and writes `PythonUI/Media/Monsters` and `PythonUI/Skins/MonsterThemes.lua`. `hud.py DIR --monsters` shows them all.
- `controller.py DIR [THEME_ID ...]` draws the controller bars. `pyart/pad.py` bends their art from the bar and button art of each theme.
- `preview.py shapes DIR` draws quick silhouettes without building the addon.
- Fixed seeds make builds repeatable. See `PROVENANCE.md` for the origin of the art.

## Crownforged II

Run these commands from `tools/art` with the pinned environment above.

```sh
.venv/bin/python build.py --out out/warriors --theme WARRIOR_ARMS --theme WARRIOR_FURY --theme WARRIOR_PROTECTION
.venv/bin/python build.py --out out/class warrior
.venv/bin/python validate.py
.venv/bin/python test_crownforged.py
.venv/bin/python test_crownforged_ii.py
.venv/bin/python review.py out/review
```

Repeat `--theme` for exact IDs. It writes only the selected textures and works with `--group`. The class command also writes registrations, shared assets and XML. To check a candidate outside the tree, copy the complete addon to a scratch directory, overlay the selected textures and generated Warrior.lua, then pass the scratch addon directory to `validate.py`.

[Source details](PROVENANCE.md) describe both generations of Warrior art. The original tests retain the historical source and isolation checks and compare two independent builds of the 78 Warrior specialization textures against the installation. The Crownforged II tests check the supplied layers, malformed inputs, derived textures and minimap bounds. They freeze 972 texture files and all theme registrations against 1.5.0, including the two Fury smoke textures used by Dragonkin.

`review.py` draws the three Warriors by default. It runs the Lua layout code and renders synthetic gameplay at 1920 × 1080, 2560 × 1440 and 3840 × 2160 at 0.64, 0.8 and 1.0 UI scale. Each theme also gets focused component views, an optional dragon example and a motion GIF. These simulations cannot check client texture loading, taint or compatibility with other addons.
