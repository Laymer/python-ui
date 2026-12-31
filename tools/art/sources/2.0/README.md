# The art of 2.0

The 27 specializations, all of it drawn by the code in this folder with the parts of `tools/art/pyart`. No pictures are read: no photos, no pictures of the game or of other addons, no generated images. The themes without a specialization (`DEFAULT`) still come from `build.py`.

Each class has a folder with the file that starts it, and copies of the older files it draws parts from. The copies differ on purpose: later classes changed shared parts, and the finished art of the earlier ones had to stay the same.

| Folder | Start | Folder | Start | Folder | Start |
|---|---|---|---|---|---|
| `r27` | `rogue27.py` | `m20` | `mage20.py` | `w20` | `warlock20.py` |
| `d20` | `druid20.py` | `p20` | `priest20.py` | `s20` | `shaman20.py` |
| `h20` | `hunter20.py` | `l20` | `paladin20.py` | `v32` | `warrior32.py` |

Steps, from the root of the repository. `PIECES` is a folder for finished pictures, with one folder for each theme such as `ROGUE_COMBAT`.

1. In `edge`, `ROOT=<repository> python run.py r27 ROGUE_COMBAT bar ring crown small smoke caps signs window portrait`: bars, buttons, frames and minimap, into `r27/media_f`. Copy them to `PIECES`. Warriors: in `v32`, `python make.py <repository> "$PIECES"`.
2. `python tools/art/sources/2.0/distinct/render.py . r27 "$PIECES"`: portraits, side pieces, badges and headers, which show another design than the action bar.
3. `python tools/art/sources/2.0/distinct/armor.py . "$PIECES"`: the armor of the dragon. `enamel.py` tones down the round controller buttons.
4. `python tools/art/sources/2.0/distinct/put20.py . "$PIECES" r27`: into the addon, with the theme file.
5. `python tools/art/sources/2.0/distinct/soften_all.py`: softens every picture. It starts from the hard pictures in commit `e85b192`, so running it twice changes nothing. New pictures after that: `clean/put.py "$PIECES" DRUID_FERAL` softens them on their way into the addon. The frames of Feral, Beast Mastery, Arms and Fury came in like this.
6. `python tools/art/sources/2.0/clean/clean.py`: takes every glow out, darkens the smoke, calms bright whites and leaves one ring at the minimap. It starts from the commit named as `BASE`: commit new pictures first and name that commit. `clean/gap.py` draws the mask that keeps art off the bars of a frame, and `edge/fit.py` holds the size of each figure at the action bar.
7. `python tools/art/sources/2.0/distinct/raven.py . "$PIECES"`: the ravens of Subtlety. `clean/bold.py` and `living/put.py` bring them into the addon.
8. `python tools/art/sources/2.0/clean/dim.py`: the last step, makes bright looks 15 to 20 % darker. It starts from the commit named as `BASE` as well: commit new pictures first and name that commit.
7. `PIECES=... python tools/art/sources/2.0/living/put.py`: eyelids, slow movements and `Skins/LivingData.lua`.
   Then, in each class folder: `python ../grow/grow.py ../../../../.. d20` draws the smaller rings and the lighter armor for level 1, 20 and 40. `python tools/art/sources/2.0/clean/defaults.py` darkens the haze of the looks without a specialization.
   **The last look (instead of the softening of step 5):** `python tools/art/sources/2.0/clean/bold.py "$PIECES"` takes the pieces as they were drawn, removes only the light around them and gives them sharp lines, stronger colors and a fuller ring at the minimap. Run it before `living/put.py` and `grow.py`. `python tools/art/sources/2.0/flow/flow.py` draws the current around the bars; its strength and speed are in `themes/styles.py`. `python tools/art/monsters.py` writes the frames of enemies, drawn in `enemies.py`.
   **The frame around the portrait** comes from `python tools/art/sources/2.0/frames/put.py` and replaces what `grow.py` and the steps before it make for it: `frames.py` has the design and the lore of each specialization, `rich.py` the light, metal and engraving. It also writes the small rings, the pieces that drift and swing, and `Skins/LivingPortraits.lua`. Run it last.
8. `python tools/art/resources.py`: class resources and the fills of the cast bar.
   **The armor of the dragon** comes from `python tools/art/sources/2.0/frames/meld.py` and replaces `armor.py` and the armor of `grow.py`: it takes the light, metals and stones of the frame around the portrait. It also writes `PortraitClasp*.tga`, the masks for what of that frame lies in front of the dragon. Run it after `put.py` of the frames; it dims by itself.
9. `python tools/art/validate.py`, then `python tools/art/test_art.py --write` once the new art is approved.
