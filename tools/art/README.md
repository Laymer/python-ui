# Art pipeline

    python3 -m venv --without-pip .venv
    pip --python .venv/bin/python install -r requirements.txt
    .venv/bin/python preview.py shapes out/a      # silhouettes and shaded rings

`pyart/` holds the shapes, renderer and motifs. `themes/<class>.py` defines each theme.
