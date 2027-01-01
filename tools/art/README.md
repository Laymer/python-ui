# Art pipeline

    python3 -m venv --without-pip .venv
    pip --python .venv/bin/python install -r requirements.txt
    .venv/bin/python build.py --theme ROGUE_DEFAULT   # writes one class default into PythonUI/Media
    .venv/bin/python build.py --out out/1.x           # the art of 1.x, elsewhere
    .venv/bin/python validate.py         # exit code 1 if anything is wrong
    .venv/bin/python sheet.py out/b      # preview sheets, including 1080p sizes and color blindness

**The 27 specializations wear the art of 2.0.** Its recipes and the order of the steps are in [sources/2.0](sources/2.0/README.md); `build.py` refuses to write over it. `test_art.py` compares every picture and theme file in the addon with the approved ones. The class defaults, the enemies and the shared pictures still come from the files below, and the recipes of 2.0 use the same `pyart`.

- `resources.py [NAME ...]` draws the class resources, the pattern on the power bar and the fill of the cast bar, `soften.py` the softness that all pictures share.
- `themes/wraps.py` holds the art around the action bar and the minimap, one recipe per theme. The same recipe draws both, and `pyart/wrap.py` reuses its parts for the outer minimap art and the portrait ring. `pyart/wrap.py` describes how the bar texture is cut and repeated.
- `themes/<class>.py` holds colors, button frames and emblems. The Lua files in `PythonUI/Themes/` are generated.
- `themes/styles.py` says what the effects of each theme look like and how they move.
- `themes/dragons.py` says what the dragon of the Mytikas addon wears around the player's portrait, one recipe per theme, with the parts in `pyart/dress.py`. Previews show a stand-in for the dragon. `PYTHONUI_DRAGON=<picture>` makes `hud.py` use another one.
- `pyart/` holds shapes, renderer, motifs and the texture kit.
- `scene.py DIR [THEME_ID ...]` draws moving previews. It runs the addon's own `BarWrap.lua`, so layout mistakes show up here.
- `hud.py DIR [--open] [THEME_ID ...]` draws the whole interface with the text of the stat window, from the addon's own Lua files.
- `monsters.py [LOOK ...]` draws the target frames of enemies from the same parts and writes `PythonUI/Media/Monsters` and `PythonUI/Skins/MonsterThemes.lua`. `hud.py DIR --monsters` shows them all.
- `homeward.py` draws the portal that closes over the screen while the hearthstone is cast, the wreath of each specialization around it, and the sign of the hearth in it.
- `weather.py [NAME ...]` makes the air of the hearthstone effect: smoke, fog, fire, snow, embers, dust, rain, light, lightning, leaves and feathers, as BLP files.
- `controller.py DIR [THEME_ID ...]` draws the controller bars. `pyart/pad.py` bends their art from the bar and button art of each theme.
- `preview.py shapes DIR` draws quick silhouettes without building the addon.
- Fixed seeds make builds repeatable. See `PROVENANCE.md` for the origin of the art.

## 3.0: carved frames and the book

`forged/` draws every frame of 3.0 as a height map with light from the upper left. `looks.py` has material and colors of each specialization, `pieces.py` the parts, `rims.py` the button borders, `fit.py` keeps every opening free, `air.py` the drifting smoke, `put.py` copies the result into the addon. `legend/` draws the pictures of the book: `scenes.py OUT [NAMES]` the landscapes, `cards.py OUT [NAMES]` cards, paper and signs.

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

[Source details](PROVENANCE.md) describe the generations of Warrior art. The Warriors of the addon wear the 2.0 art, so both tests now check the supplied sources, malformed inputs, derived textures, minimap bounds and repeatable builds in a folder of their own.

`review.py` draws the three Warriors by default. It runs the Lua layout code and renders synthetic gameplay at 1920 × 1080, 2560 × 1440 and 3840 × 2160 at 0.64, 0.8 and 1.0 UI scale. Each theme also gets focused component views, an optional dragon example and a motion GIF. These simulations cannot check client texture loading, taint or compatibility with other addons.
