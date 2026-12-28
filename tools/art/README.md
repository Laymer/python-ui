# Art pipeline

    python3 -m venv --without-pip .venv
    pip --python .venv/bin/python install -r requirements.txt
    .venv/bin/python build.py            # writes PythonUI/Media and PythonUI/Themes
    .venv/bin/python validate.py         # exit code 1 if anything is wrong
    .venv/bin/python sheet.py out/b      # preview sheets, including 1080p sizes and color blindness

- `themes/wraps.py` holds the art around the action bar and the minimap, one recipe per theme. The same recipe draws both, and `pyart/wrap.py` reuses its parts for the outer minimap art and the portrait ring. `pyart/wrap.py` describes how the bar texture is cut and repeated.
- `themes/<class>.py` holds colors, button frames and emblems. The Lua files in `PythonUI/Themes/` are generated.
- `themes/styles.py` says what the effects of each theme look like and how they move.
- `pyart/` holds shapes, renderer, motifs and the texture kit.
- `scene.py DIR [THEME_ID ...]` draws moving previews. It runs the addon's own `BarWrap.lua`, so layout mistakes show up here.
- `hud.py DIR [--open] [THEME_ID ...]` draws the whole interface with the text of the stat window, from the addon's own Lua files.
- `controller.py DIR [THEME_ID ...]` draws the controller bars. `pyart/pad.py` bends their art from the bar and button art of each theme.
- `preview.py shapes DIR` draws quick silhouettes without building the addon.
- Fixed seeds make builds repeatable. See `PROVENANCE.md` for the origin of the art.
