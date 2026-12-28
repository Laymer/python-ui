# Controller bars of the game

WoW Forever has its own controller interface ([Blizzard's article](https://news.blizzard.com/en-us/article/24316974/explore-wow-forever-with-a-gamepad)). The facts below come from its source, `Blizzard_GamepadActionBars` and `Blizzard_Gamepad`, in the [mirror by Gethe at 2b3f093](https://github.com/Gethe/wow-ui-source/tree/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_GamepadActionBars). None of it was checked in the game.

| Fact | What the addon does |
|---|---|
| `GamepadMainActionBarFrame.PageUnit.actionBars` holds all groups: top, left, right, bottom, possess, stance, targeting, shortcuts | Skins every group with `actionButtons` |
| Buttons 1 to 4 are square (d-pad), 5 to 8 round (face buttons) | `buttonBorder` for the square ones, `padButton` for the round ones |
| A group is 208 × 68 at rest and 266 × 86 in use. The change happens in combat | The art is anchored to the group or resizes its own texture. No Blizzard frame is moved |
| `ShowHighlight` and `HideHighlight` set the group's frame level to 5 and 4 | The art sits two levels lower, below the buttons of all groups |
| `SetShapeToSquare` and `SetShapeToCircle` reset the button art on every change | Hooked, to color the states again |
| The frames exist from login, also without a controller | Nothing is created until `InputUtil.IsGamepadUIEnabled()` is true |
| `GamepadPersistentInputLegend` lists the buttons in the upper left corner, up to 193 units tall | The stat window opens below it |
