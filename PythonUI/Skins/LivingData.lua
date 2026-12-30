-- Made by put.py of the art: where the large eyes are, and what moves on the figures at both ends of the action bar.
-- Every number is a part of the size of its picture. Key: the picture below it. Living.lua draws it.
local _, ns = ...

ns.LivingData = {
	["Interface/AddOns/PythonUI/Media/Druid/Balance/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Druid/Balance/EyeLids.tga", x = 0.4414, y = 0.2734, size = 0.5, top = 0, bottom = 1,
	},
	["Interface/AddOns/PythonUI/Media/Druid/Feral/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Druid/Feral/EyeLids.tga", x = 0.4414, y = 0.1562, size = 0.5, top = 0, bottom = 0.5,
		picture = "Interface/AddOns/PythonUI/Media/Druid/Feral/Living.tga",
		{ x = 0.3828, y = 0.7031, w = 0.3281, h = 0.3281, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.1328, dy = -0.0234, time = 8, peak = 0.5 },
		{ x = 0.6719, y = 0.7188, w = 0.3281, h = 0.3281, left = 0.75, right = 1, up = 0, down = 0.5, dx = -0.1328, dy = -0.0312, time = 8, delay = 3.6, peak = 0.5 },
	},
	["Interface/AddOns/PythonUI/Media/Druid/Feral/MinimapCrest.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Druid/Feral/EyeLids.tga", x = 0.375, y = 0.0176, size = 0.25, top = 0.5, bottom = 1,
	},
	["Interface/AddOns/PythonUI/Media/Druid/Restoration/BarCaps.tga"] = {
		picture = "Interface/AddOns/PythonUI/Media/Druid/Restoration/Living.tga",
		{ x = 0.373, y = 0.3418, w = 0.1289, h = 0.1289, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0625, dy = 0.3281, spin = 150, time = 7, wait = 2, peak = 0.95 },
		{ x = 0.7461, y = 0.3555, w = 0.1172, h = 0.1172, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0781, dy = 0.3438, spin = -170, time = 7.6, delay = 3, wait = 2, peak = 0.95 },
		{ x = 0.5723, y = 0.3379, w = 0.1055, h = 0.1055, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.1016, dy = 0.375, spin = 140, time = 7, delay = 6, wait = 2, peak = 0.95 },
	},
	["Interface/AddOns/PythonUI/Media/Mage/Fire/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Mage/Fire/EyeLids.tga", x = 0.3125, y = 0.1172, size = 0.5, top = 0, bottom = 1,
		picture = "Interface/AddOns/PythonUI/Media/Mage/Fire/Living.tga",
		{ x = 0.5156, y = 0.1641, w = 0.1406, h = 0.1406, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0312, dy = -0.1719, spin = 25, time = 3.4, wait = 1.8, peak = 0.95 },
		{ x = 0.7637, y = 0.2246, w = 0.1289, h = 0.1289, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0391, dy = -0.1875, spin = -25, time = 3.8, delay = 1.2, wait = 1.8, peak = 0.95 },
		{ x = 0.6621, y = 0.5996, w = 0.1289, h = 0.1289, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0625, dy = -0.1953, spin = 20, time = 3.8, delay = 2.6, wait = 1.8, peak = 0.9 },
		{ x = 0.4023, y = 0.707, w = 0.1172, h = 0.1172, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0234, dy = -0.1562, spin = -20, time = 3.4, delay = 3.6, wait = 1.8, peak = 0.9 },
	},
	["Interface/AddOns/PythonUI/Media/Mage/Frost/BarCaps.tga"] = {
		picture = "Interface/AddOns/PythonUI/Media/Mage/Frost/Living.tga",
		{ x = 0.3848, y = 0.0801, w = 0.1055, h = 0.1055, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0312, dy = 0.4688, spin = 90, time = 8, wait = 0.6, peak = 0.9 },
		{ x = 0.5371, y = 0.0215, w = 0.082, h = 0.082, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0312, dy = 0.5078, spin = -90, time = 9, delay = 2.4, wait = 0.6, peak = 0.85 },
		{ x = 0.7422, y = 0.0469, w = 0.0938, h = 0.0938, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0391, dy = 0.4688, spin = 80, time = 8.4, delay = 4.4, wait = 0.6, peak = 0.9 },
		{ x = 0.8535, y = 0.1348, w = 0.1055, h = 0.1055, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0391, dy = 0.4297, spin = -80, time = 8, delay = 6.4, wait = 0.6, peak = 0.9 },
	},
	["Interface/AddOns/PythonUI/Media/Paladin/Protection/WindowCrest.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Paladin/Protection/EyeLids.tga", x = 0.25, y = 0.25, size = 0.5, top = 0, bottom = 1,
	},
	["Interface/AddOns/PythonUI/Media/Paladin/Retribution/BarCaps.tga"] = {
		picture = "Interface/AddOns/PythonUI/Media/Paladin/Retribution/Living.tga",
		{ x = 0.3125, y = 0.3984, w = 0.1406, h = 0.1406, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0547, dy = 0.3594, spin = 110, time = 7, wait = 2, peak = 0.95 },
		{ x = 0.8418, y = 0.4199, w = 0.1289, h = 0.1289, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0547, dy = 0.3516, spin = -120, time = 7.4, delay = 3.4, wait = 2, peak = 0.95 },
	},
	["Interface/AddOns/PythonUI/Media/Priest/Shadow/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Priest/Shadow/EyeLids.tga", x = 0.4297, y = 0.2344, size = 0.5, top = 0, bottom = 1,
		picture = "Interface/AddOns/PythonUI/Media/Priest/Shadow/Living.tga",
		{ x = 0.4922, y = 0.5781, w = 0.375, h = 0.375, left = 0.75, right = 1, up = 0, down = 0.5, dy = -0.0781, time = 7, wait = 1, peak = 0.5 },
	},
	["Interface/AddOns/PythonUI/Media/Rogue/Assassination/BarCaps.tga"] = {
		picture = "Interface/AddOns/PythonUI/Media/Rogue/Assassination/Living.tga",
		{ x = 0.4766, y = 0.6562, w = 0.1406, h = 0.1406, left = 0.5, right = 0.75, up = 0, down = 0.5, dy = 0.1406, time = 2.6, wait = 5.4, peak = 0.95 },
		{ x = 0.5762, y = 0.7207, w = 0.1523, h = 0.1523, left = 0.5, right = 0.75, up = 0, down = 0.5, dy = 0.1328, time = 2.6, delay = 2.7, wait = 5.4, peak = 0.95 },
		{ x = 0.7188, y = 0.6406, w = 0.1406, h = 0.1406, left = 0.5, right = 0.75, up = 0, down = 0.5, dy = 0.1484, time = 2.6, delay = 5.2, wait = 5.4, peak = 0.95 },
	},
	["Interface/AddOns/PythonUI/Media/Rogue/Combat/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Rogue/Combat/EyeLids.tga", x = 0.4414, y = 0.2734, size = 0.5, top = 0, bottom = 1,
	},
	["Interface/AddOns/PythonUI/Media/Rogue/Subtlety/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Rogue/Subtlety/EyeLids.tga", x = 0.3125, y = 0, size = 0.5, top = 0, bottom = 1,
		picture = "Interface/AddOns/PythonUI/Media/Rogue/Subtlety/Living.tga",
		{ x = 0.6895, y = 0.6895, w = 0.1523, h = 0.1523, left = 0.5, right = 0.75, up = 0.5, down = 1, dx = -0.0859, dy = 0.1328, spin = -120, time = 6, delay = 1, wait = 7, peak = 0.9 },
		{ x = 0.5215, y = 0.623, w = 0.1289, h = 0.1289, left = 0.5, right = 0.75, up = 0.5, down = 1, dx = -0.1016, dy = 0.2188, spin = 140, time = 7, delay = 6.5, wait = 6, peak = 0.9 },
		{ x = 0.3984, y = 0.5742, w = 0.2969, h = 0.2969, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0391, dy = -0.1719, spin = 20, time = 7, wait = 1, peak = 0.75 },
		{ x = 0.7344, y = 0.6016, w = 0.2812, h = 0.2812, left = 0.75, right = 1, up = 0, down = 0.5, dx = 0.0312, dy = -0.1797, spin = -20, time = 7, delay = 2.6, wait = 1, peak = 0.7 },
		{ x = 0.582, y = 0.1367, w = 0.2734, h = 0.2734, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0234, dy = -0.1328, spin = 15, time = 7, delay = 4.4, wait = 1, peak = 0.7 },
		{ x = 0.6094, y = 0.6836, w = 0.3125, h = 0.3125, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0547, dy = -0.1016, spin = -15, time = 7, delay = 5.6, wait = 1, peak = 0.65 },
	},
	["Interface/AddOns/PythonUI/Media/Shaman/Elemental/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Shaman/Elemental/EyeLids.tga", x = 0.4297, y = 0.1953, size = 0.5, top = 0, bottom = 1,
		picture = "Interface/AddOns/PythonUI/Media/Shaman/Elemental/Living.tga",
		{ x = 0.3242, y = 0.3711, w = 0.3516, h = 0.3516, left = 0.5, right = 0.75, up = 0, down = 0.5, time = 0.9, delay = 0.1, wait = 6.6, peak = 0.5 },
		{ x = 0.6719, y = 0.375, w = 0.3281, h = 0.3281, left = 0.5, right = 0.75, up = 0, down = 0.5, time = 0.9, delay = 3.7, wait = 6.6, peak = 0.5 },
		{ x = 0.5, y = 0.7031, w = 0.375, h = 0.375, left = 0.5, right = 0.75, up = 0, down = 0.5, time = 1.2, delay = 6, wait = 6.3, peak = 0.4 },
	},
	["Interface/AddOns/PythonUI/Media/Shaman/Enhancement/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Shaman/Enhancement/EyeLids.tga", x = 0.4297, y = 0.3516, size = 0.5, top = 0, bottom = 1,
	},
	["Interface/AddOns/PythonUI/Media/Shaman/Restoration/BarCaps.tga"] = {
		picture = "Interface/AddOns/PythonUI/Media/Shaman/Restoration/Living.tga",
		{ x = 0.5117, y = 0.7461, w = 0.1172, h = 0.1172, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0234, dy = -0.25, time = 5.4, wait = 1.4, peak = 0.85 },
		{ x = 0.7441, y = 0.7441, w = 0.1055, h = 0.1055, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0312, dy = -0.2734, time = 5.8, delay = 2, wait = 1.4, peak = 0.85 },
		{ x = 0.6523, y = 0.7227, w = 0.0859, h = 0.0859, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0156, dy = -0.2422, time = 5.2, delay = 4, wait = 1.4, peak = 0.8 },
		{ x = 0.4141, y = 0.3945, w = 0.1172, h = 0.1172, left = 0.75, right = 1, up = 0, down = 0.5, dy = 0.1562, time = 2.4, delay = 1, wait = 5, peak = 0.9 },
		{ x = 0.8281, y = 0.3945, w = 0.1172, h = 0.1172, left = 0.75, right = 1, up = 0, down = 0.5, dy = 0.1562, time = 2.4, delay = 4.6, wait = 5, peak = 0.9 },
	},
	["Interface/AddOns/PythonUI/Media/Warlock/Affliction/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Warlock/Affliction/EyeLids.tga", x = 0.4102, y = 0.0781, size = 0.5, top = 0, bottom = 0.5,
		picture = "Interface/AddOns/PythonUI/Media/Warlock/Affliction/Living.tga",
		{ x = 0.2754, y = 0.7441, w = 0.1992, h = 0.1992, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0703, dy = -0.2734, spin = 12, time = 7, wait = 2.4, peak = 0.75 },
		{ x = 0.7793, y = 0.459, w = 0.1758, h = 0.1758, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0625, dy = -0.2578, spin = -12, time = 7, delay = 3.4, wait = 2.4, peak = 0.7 },
		{ x = 0.5273, y = 0.8242, w = 0.1641, h = 0.1641, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0625, dy = -0.2344, spin = 10, time = 7, delay = 6, wait = 2.4, peak = 0.7 },
	},
	["Interface/AddOns/PythonUI/Media/Warlock/Affliction/MinimapCrest.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Warlock/Affliction/EyeLids.tga", x = 0.375, y = 0.0273, size = 0.25, top = 0.5, bottom = 1,
	},
	["Interface/AddOns/PythonUI/Media/Warlock/Demonology/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Warlock/Demonology/EyeLids.tga", x = 0.4297, y = 0.2344, size = 0.5, top = 0, bottom = 1,
		picture = "Interface/AddOns/PythonUI/Media/Warlock/Demonology/Living.tga",
		{ x = 0.3887, y = 0.6777, w = 0.1289, h = 0.1289, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0234, dy = -0.2188, spin = 20, time = 3.8, wait = 2.2, peak = 0.9 },
		{ x = 0.6289, y = 0.7852, w = 0.1172, h = 0.1172, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0156, dy = -0.1562, spin = -20, time = 3.6, delay = 1.8, wait = 2.2, peak = 0.85 },
		{ x = 0.8418, y = 0.6621, w = 0.1289, h = 0.1289, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = 0.0234, dy = -0.2266, spin = 20, time = 3.8, delay = 3.4, wait = 2.2, peak = 0.9 },
	},
	["Interface/AddOns/PythonUI/Media/Warlock/Destruction/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Warlock/Destruction/EyeLids.tga", x = 0.4297, y = 0.1172, size = 0.5, top = 0, bottom = 0.5,
	},
	["Interface/AddOns/PythonUI/Media/Warlock/Destruction/MinimapFlanks.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Warlock/Destruction/EyeLids.tga", x = 0.207, y = 0.125, size = 0.5, top = 0.5, bottom = 1,
	},
	["Interface/AddOns/PythonUI/Media/Warrior/Arms/BarCaps.tga"] = {
		lids = "Interface/AddOns/PythonUI/Media/Warrior/Arms/EyeLids.tga", x = 0.4414, y = 0.3906, size = 0.5, top = 0, bottom = 1,
	},
	["Interface/AddOns/PythonUI/Media/Warrior/Fury/BarCaps.tga"] = {
		picture = "Interface/AddOns/PythonUI/Media/Warrior/Fury/Living.tga",
		{ x = 0.4102, y = 0.293, w = 0.1172, h = 0.1172, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0859, dy = -0.1328, spin = 30, time = 3, delay = 0.4, wait = 2.8, peak = 0.9 },
		{ x = 0.5273, y = 0.707, w = 0.1172, h = 0.1172, left = 0.5, right = 0.75, up = 0, down = 0.5, dx = -0.0547, dy = -0.1719, spin = -30, time = 3.2, delay = 2.4, wait = 2.6, peak = 0.9 },
	},
}
