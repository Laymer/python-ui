# Art pipeline

    python3 -m venv --without-pip .venv
    pip --python .venv/bin/python install -r requirements.txt
    .venv/bin/python build.py            # writes PythonUI/Media and PythonUI/Themes
    .venv/bin/python validate.py         # exit code 1 if anything is wrong
    .venv/bin/python sheet.py out/b      # preview sheets, including 1080p sizes and color blindness

- `themes/<class>.py` is the only place to edit a theme. The Lua files in `PythonUI/Themes/` are generated.
- `pyart/` holds shapes, renderer, motifs and the ten-texture kit.
- `preview.py shapes DIR` draws quick silhouettes without building the addon.
- Fixed seeds make builds repeatable. See `PROVENANCE.md` for the origin of the art.
