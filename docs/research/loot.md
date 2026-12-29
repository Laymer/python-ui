# Loot hints

How `PythonUI/Modules/Upgrade.lua` decides, and where its numbers come from.

## Sources

- Stats of an item: `C_Item.GetItemStats`, for the item and for what is worn. The enchant of the worn item is left out.
- Order of the stats: the lists in `PythonUI/Modules/Data/`, from the guides named in [stat priorities](ws1-stat-priorities.md). The list of the player's level is used, and the variant chosen in the window. Restoration Shaman has no list for leveling and uses the one for level 60.
- Can it be worn: `C_PlayerInfo.CanUseItem`, plus a table of the armor and weapons of each class.
- Price: what a vendor pays, from `C_Item.GetItemInfo`.

## Weights

These are our own estimate, not from a guide or a simulation. The guides only give an order.

- The first stat of a list counts fully, the one at place *n* counts `1 / (1 + 0.25 (n - 1))`. Stats that suit the role but are not listed count 0.35.
- `WORTH` in the file makes stats comparable: one percent of critical strike or hit is about twelve points of a main stat, one point of attack power half a point.
- Hit is not capped: the addon does not know how much hit the rest of the gear gives.

## When it speaks

- **Upgrade**: at least a tenth better than the worn item, and at least one point. An empty place counts as nothing.
- **Greed**: not better in any way that counts, or not for this class at all.
- In between, silence.
- Rings and one-handed weapons are compared with the weaker of the two. A two-hander is compared with both hands together. One hand against a worn two-hander is not judged.
- Not judged: trinkets, relics, replacing an item with a special effect, a dagger against another weapon in a rogue's main hand, armor lighter than the class should wear, two-handers for Protection.
- Set bonuses are not counted.
