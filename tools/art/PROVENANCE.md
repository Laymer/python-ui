# Art provenance

The supplied **The Armory** collection is the source of the three Crownforged Warrior specializations. The original copies are under `The-Armory/Art` in the author's workspace. Regeneration needs only the following subset in [sources/crownforged](sources/crownforged).

- For each of Arms, Fury and Protection, `Ring.png` and `Controls.png` come from `01-Crownforged/Warrior-<spec>/`. The two RGBA layers contain the metalwork, weapons, heraldry, jewelry, slot frames and panel corners.
- `Sigil.svg` comes from `Heroes/Warrior-<spec>/`. The build rasterizes it offline with resvg.
- `Layout.json` retains canvas, layer, slot and Warrior placement data from the collection's layout. Each item also records SHA-256 checksums of the three original files.

The [recipes](themes/crownforged) trace the crest, left flank and jewel separately. The [converter](pyart/crownforged.py) samples a clean arc of each rim, reflects it around the openings, and seats the cutouts at a uniform scale. It samples the same metal along the bar rails, bends the result around controller groups, and uses the original controls for slot frames, dark wells and panel edges. The existing effects code generates smoke, interaction states and glows. Final masks reserve live content, then edge colors spread into transparent pixels before RLE TGA export.

The reference board and complete frames guided the visual review. The collection's gallery, example portraits, ability icons and sample text are excluded from the build. Synthetic icons, terrain, text and portrait placeholders in the review images are for offline inspection only.

The frames around the windows (`WindowWrap.tga`) and the medallions on top of them (`WindowCrest.tga`) are drawn by the same procedural recipes as the art around the action bars. For the three Crownforged Warriors they are assembled from the same sources as the rest of their art.

The decorations for the portrait dragon (`PortraitDress.tga`) are procedural for all 36 themes, also for the Crownforged Warriors. They are drawn to fit the outline of the dragon in the separate Mytikas addon. That picture is neither part of this repository nor of the addon; previews show a simple stand-in.

The patterns on the power bar, the combo points, soul shards and totem rings and the light around the need and greed buttons (`Media/Resources`, drawn by `resources.py`) are procedural for all 36 themes. The two lights follow the outline of the buttons of the game; no picture of the game is part of them.

All 33 other themes, the eleven looks of enemies in the target frame (`monsters.py`) and the four shared textures retain their procedural artwork from the shape and material recipes in this directory. The installation ZIP contains only the runtime addon, including finished TGA files.
