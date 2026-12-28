# Glade UI: visual language and assets (Workstream 3)

Analyzed: the installed copy in `_forever_/Interface/AddOns/GladeUI`, read-only.

- **Version:** 0.3.0 (`GladeUI.toc`), 0.3.0-rc.1 (`README.txt`). Interface 16001.
- **Author:** Imatree1992, https://www.twitch.tv/imatree1992
- **Licence:** none found in the installed files or in one web search. Nothing may be copied. Python UI uses no Glade UI code or art.
- **Read for this note:** `ClassTheme.lua`, `GladeUI.lua` and `AbilityBorders.lua` in full, `ActionBar.lua` lines 1-330, `ExperienceBar.lua` in part, all text files, the headers of all 847 TGA files, and the minimap and ability border art of all 27 specs. Other Lua files were not reviewed.

## Findings

| Finding | Evidence | Python UI |
|---|---|---|
| 37 themes, including all 27 specs and a separate Bear theme | `ClassTheme.lua:20-62` | Improve |
| Auto mode picks by class; a spec theme must be chosen by hand | `ClassTheme.lua:81` | Avoid |
| Modules cache texture paths, so each change calls `ReloadUI()` | `ClassTheme.lua:64, 148` | Avoid: static data, live switching |
| Fixed file names inside one folder per theme | `ClassTheme.lua:120-123` | Keep |
| Users can switch components separately and mix themes | `ClassTheme.lua:83-110` | Idea for later |
| Each minimap frame has its own opening; code holds measured centers and radii | `GladeUI.lua:18-40` | Avoid: one validated opening |
| Many `if` branches per theme name in layout code | `GladeUI.lua:22-40`, `ActionBar.lua:9-39` | Avoid: identical geometry for all themes |
| One ability border per theme; that module has no hover, press or glow art | `AbilityBorders.lua:8, 28-31` | Improve |
| Some art is reused under several names or across themes (47 duplicate groups) | MD5 of all TGA files | Avoid |

## Visual language

- Dense, painted fantasy frames: carved gold or iron, wings, feathers, gems, skulls, banners, flowers, candles.
- Nearly every ring uses one template: a round band, left/right symmetry, a gem at the top and another at the bottom. Theme objects hang on the sides.
- The minimap carries almost all of the identity. Ability borders are thin rounded lines.

## Where the identities are weak

- **Ability borders:** the three specs share an identical outline in 6 of 9 classes (Warrior, Paladin, Hunter, Priest, Shaman, Mage). Druid, Rogue and Warlock differ partly. Across the 28 themes compared (27 specs plus Bear), 214 of 378 pairs overlap by more than 90%.
- **Minimap frames:** Demonology and Destruction overlap 97%, Discipline and Shadow 94%, Balance and Feral 88%. The Mage frames overlap 80-83%.
- **Color:** many frames share the same brown-gold band, so themes separate mostly by accent color.

Method: alpha above 100 of 255, sampled at 128x128, intersection over union. Whole-image overlap includes the shared ring, so it overstates similarity a little.

## Assets

- 847 TGA files, 368 MB on disk. All are 32-bit, power-of-two, bottom-left origin. 789 use RLE; 58 are uncompressed.
- `MinimapFrame` 1024x1024; `AbilityBorder` 128x128; `CastBarFrame` 1024x256 to 2048x512; `ExperienceBar` 1024x32.
- **Python UI:** RLE everywhere, 512x512 rings, under 64 MB in total.
