# Art provenance

## The art of 2.0

All pictures of the 27 specializations are drawn by code, from the recipes in [sources/2.0](sources/2.0/README.md) with the shapes and materials of `pyart`. Weapons, animals, buildings and signs follow the lore of Warcraft and are drawn from scratch. No picture of the game, of another addon or of the supplied Crownforged collections is read, and nothing was made with an image generator. The eyelids and moving parts (`EyeLids.tga`, `Living.tga`), the class resources and the fills of the cast bar (`Cast_*.tga`) are drawn the same way.

The sections below describe the art up to 1.9. Of it, the addon still contains the class defaults, the enemies and the shared pictures. The Crownforged art of the three Warriors stays here as a source and is no longer part of the addon.

## Crownforged II (1.6.0)

The [supplied artwork](https://github.com/Laymer/python-ui/tree/8868e208bb20a8202415d20285613beff3a7bb4b) comes from `art/crownforged-ii`. The SHA-256 of `Crownforged-II.zip` is `5a40265633712001f8c02834edcde3b99638f882cb82cea4dbac1ae20fc034e6`. The [manifest](sources/crownforged-ii/manifest.json) retains the revision, reference commit, original paths, sizes, runtime keys and SHA-256 hashes for all 45 unmodified PNG layers. The masters and presentation materials stay on the artwork branch.

The [loader](pyart/crownforged_ii.py) reads the aligned RGBA canvases with straight alpha and a top-left origin. Each specialization uses 15 supplied layers. The border drives hover, press, glow and the split controller atlas. The two bar layers drive the controller wrap. The original button backdrop, bar plate, sigils, both smoke textures and dragon dressing keep their existing recipes. The exporter applies the alpha cutoff, edge bleed, theme softening, packing and 32-bit RLE TGA encoding.

**Minimap fit.** At the edge of the screen, `Minimap.lua` reserves 1.088 ring widths for outer art. The supplied flanks and crown tips exceeded that space. The exporter fits each flank proportionally to 148 pixels within its 256-pixel cell and insets the outer 56-pixel crown strips by six pixels. The center, map opening, frame placement and Lua scale stay fixed. [Compare the raw export above with the fitted export below](preview/crownforged-ii/minimap-fit.png).

## Original Crownforged

The supplied **The Armory** collection is the source of the original three Crownforged Warrior specializations. The original copies are under `The-Armory/Art` in the author's workspace. Regeneration needs only the following subset in [sources/crownforged](sources/crownforged).

- For each of Arms, Fury and Protection, `Ring.png` and `Controls.png` come from `01-Crownforged/Warrior-<spec>/`. The two RGBA layers contain the metalwork, weapons, heraldry, jewelry, slot frames and panel corners.
- `Sigil.svg` comes from `Heroes/Warrior-<spec>/`. The build rasterizes it offline with resvg.
- `Layout.json` retains canvas, layer, slot and Warrior placement data from the collection's layout. Each item also records SHA-256 checksums of the three original files.

The [recipes](themes/crownforged) trace the crest, left flank and jewel separately. The [converter](pyart/crownforged.py) samples a clean arc of each rim, reflects it around the openings, and seats the cutouts at a uniform scale. It samples the same metal along the bar rails, bends the result around controller groups, and uses the original controls for slot frames, dark wells and panel edges. The existing effects code generates smoke, interaction states and glows. Final masks reserve live content, then edge colors spread into transparent pixels before RLE TGA export.

The reference board and complete frames guided the visual review. The collection's gallery, example portraits, ability icons and sample text are excluded from the build. Synthetic icons, terrain, text and portrait placeholders in the review images are for offline inspection only.

## Shared and procedural art

Outside the three Warrior specializations, the frames around the windows (`WindowWrap.tga`) and the medallions on top of them (`WindowCrest.tga`) are drawn by the same procedural recipes as the art around the action bars.

The decorations for the portrait dragon (`PortraitDress.tga`) are procedural for all 36 themes. They are drawn to fit the outline of the dragon in the separate Mytikas addon. That picture is neither part of this repository nor of the addon; previews show a simple stand-in.

The patterns on the power bar, the combo points, soul shards and totem rings and the light around the need and greed buttons (`Media/Resources`, drawn by `resources.py`) are procedural for all 36 themes. The two lights follow the outline of the buttons of the game; no picture of the game is part of them.

All 33 other themes, the eleven looks of enemies in the target frame (`monsters.py`) and the six shared textures retain their procedural artwork from the shape and material recipes in this directory. The installation ZIP contains only the runtime addon, including finished TGA files.

The shapes, portal and air of the hearthstone effect (`Media/Shared/Sign*` and `Fold*`, drawn by `homeward.py`, and `Media/Shared/Air*`, simulated by `weather.py`; no photos) are procedural for all 27 specializations.
