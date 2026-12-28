# Glade UI: how it skins bars and the minimap

- **Version:** 0.3.0 (`GladeUI.toc`), author Imatree1992, <https://www.twitch.tv/imatree1992>.
- **Source:** the installed folder, read only. File and line references point to that version.
- **Licence:** none is stated in its files, and none was found online. Python UI copies no code and no art from it.

## Architecture

| Finding | Source | Decision |
|---|---|---|
| Theme data is a table; each component looks up its texture through one function | `ClassTheme.lua:117-124` | Keep: data-driven lookup |
| "Automatic" means the player's class. There is no spec detection | `ClassTheme.lua:81,132` | Avoid |
| Modules cache texture paths, so a theme change calls `ReloadUI()` and is refused in combat | `ClassTheme.lua:64,138-148` | Avoid: switch live |
| Class and spec names steer the layout code | `ActionBar.lua:8-39`, `GladeUI.lua:14-40` | Avoid: only the art differs between themes |
| `pcall` around most work hides real errors | `ActionBar.lua:101,172,230,1666,1684`, `GladeUI.lua:218-248` | Avoid: guard known cases only |

## Action bars

| Finding | Source | Decision |
|---|---|---|
| One static border texture per button, `OVERLAY` sublevel -1, 1 unit outside the button | `AbilityBorders.lua:28-31` | Improve: every state gets art |
| Covers the eight normal bars and stance. Pet, totem and override buttons get no border | `AbilityBorders.lua:9,39-49` | Improve: all bars |
| Blizzard's own button border stays visible under the new one | `AbilityBorders.lua:22-38` | Improve: hide and restore it |
| Bar art is made of separate frames under `UIParent`, so secure buttons are never changed | `ActionBar.lua:121-129` | Keep: no change to secure frames |
| Art is placed in absolute screen coordinates computed from button rectangles | `ActionBar.lua:99-109,130-135,193-241` | Improve: anchor to the bar instead |
| Group frame of eight pieces with a flexible centre | `ActionBar.lua:242-275` | Improve: one nine-slice texture |
| Frame sides are only 2 to 5 units wide for the refined specs | `ActionBar.lua:251-255` | Improve: stronger plate |
| Layout returns immediately in combat, so art can be stale until combat ends | `ActionBar.lua:353-354,1664-1665` | Improve: art follows its bar without code |
| Layout requests are merged with a 0.15 s timer | `ActionBar.lua:1674-1679` | Keep: merge repeated requests |
| Native end caps are hidden, with their previous state remembered | `ActionBar.lua:164-179` | Keep the restore idea, but use alpha so Edit Mode stays in charge |

## Minimap

| Finding | Source | Decision |
|---|---|---|
| Hand-measured opening for almost every spec, because the art has no common geometry | `GladeUI.lua:18-40` | Avoid: fixed opening of 368 px in the contract |
| Ring size is computed from the live map size and scale | `GladeUI.lua:224-239` | Keep |
| Refit on map resize, UI scale, display size and Edit Mode layout events | `GladeUI.lua:243-248` | Keep |
| Border is parented to `UIParent` | `GladeUI.lua:42` | Avoid: it does not follow the map's visibility or alpha |
| For most themes the art is moved one strata below the map, behind Blizzard's frame | `GladeUI.lua:50-73` | Improve: ring above the map edge |
| Blizzard's compass frame stays visible, so two frames compete | `GladeUI.lua:41-79` | Improve: hide and restore it |
| Zone text, clock, tracking, mail, zoom and addon buttons are not themed | whole file | Improve |
| Own coordinate display | `GladeUI.lua:319-475` | Avoid: Blizzard already has one in Edit Mode |

## Why it is less pronounced

Measured from its textures (10 `AbilityBorder.tga`, 128x128):

- The border band is 6 px of 64 on nine of ten themes, about 2.2 UI units on a 45-unit button. Druid has 9 px, about 3.3 units.
- Borders cover about 17% of the canvas (Druid 23%).
- Mean brightness is 0.40 to 0.64, and saturation 0.17 to 0.58 (Druid 0.79). Many themes read as dark grey-brown at game size.
- States never change the art, so nothing moves or lights up.
- The minimap ring sits behind Blizzard's frame.

Python UI answers with a border of about 8 units, art for each state, a pulsing proc glow and a ring above the map edge.
