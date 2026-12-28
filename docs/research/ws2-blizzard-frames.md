# Blizzard frames used by the skins

Source: `Gethe/wow-ui-source`, branch `forever`, commit `2b3f09328bec9bc7ccc08aa3a15090d0307d86ac`, which matches client build 1.60.1.71619. Nothing here is copied code. "Unverified" marks what only the game can prove.

## Rules for our code
1. **Never write a field on a Blizzard frame.** Keep state in weak tables.
2. **Never parent anything to a bar or to `MinimapCluster`.** Both are `ResizeLayoutFrame`s: `Layout()` measures every direct child and region.
3. **Protected in combat** (marked `IsProtectedFunction`): `Show`, `Hide`, `SetShown`, `SetParent`, `SetScale`, `SetFrameLevel`, `SetFrameStrata`, `EnableMouse`, `SetEnabled`. Texture calls and frame `SetAlpha` are not.
4. **Hook the button, not the mixin.** Mixin methods are copied onto each frame at creation.
5. **Do not call `UpdateHotkeys`, `Update` or `UpdateAction`.** They write fields, so calling them from an addon taints the button. `UpdateButtonArt` writes none.
6. **Never read cooldown, charge or count values.** They can be secret.

## Buttons
- 45x45 (`ActionButtonTemplate`), or 30x30 (`SmallActionButtonTemplate`: pet, stance, possess, flyout). Totem buttons are 30x30.
- `UpdateButtonArt` (`Mainline/ActionButtonOverrides.lua`) re-sets the normal and pushed atlas, size and draw layer. Edit Mode's "hide bar art" triggers it.
- `Update` (`Shared/ActionButton.lua:571`) shows or hides `icon`, so a hidden icon means an empty slot. It also runs after every page, form or stealth change.
- `UpdateUsable` (`:721`) colours the icon: white, blue for no mana, grey for unusable.
- `ActionButton_UpdateRangeIndicator` (`:1289`) is global and shared with the pet bar.
- `UpdateFlash` (`:1314`) sets the checked texture's alpha to 0.5 or 1.
- `UpdateHotkeys` (`:1222`) resizes and re-anchors the keybind text.
- `ActionButtonSpellAlertManager` (`Shared/ActionButtonSpellAlerts.lua`) creates `button.SpellActivationAlert` on first use. Its animations control the alpha of its textures, not of the frame.

## Bars
- `actionButtons[i].container` is a plain frame that Edit Mode scales. On bars with spacers, container 1 stays shown when slot 1 is empty. Stance, pet and possess bars are the exception.
- End caps are separate Edit Mode systems (`Camelot/MainMenuBarEndCaps.lua`), 154x95. `UpdateEndCaps` re-sets their atlas, so they are hidden by alpha.
- Dividers come from frame pools on `MainActionBar` and are rebuilt in `UpdateDividers`.

## Minimap
- `Minimap` is 198x198, anchored to the centre of `MinimapCluster.MinimapContainer`, which Edit Mode scales.
- `UpdateMinimapConfig` (`Camelot/Minimap.lua`) re-sets the compass atlas when "rotate minimap" changes. In rotated mode the compass texture is only the north pointer.
- `OnButtonStateChanged` re-sets the atlas of the zone, tracking and calendar buttons, so those are recoloured or covered, not retextured.
- The day/night dial (`Camelot/Diel.lua`) is re-placed after every `SetEditModeScale`.
- The clock belongs to `Blizzard_TimeManager`, which loads on demand.

## Unverified until tested in-game
- Whether any per-button hook leaves taint in combat.
- Whether hiding the compass texture by alpha interacts with the engine's rotation.
- The visible radius of Blizzard's map mask compared with the 368 px ring opening.
