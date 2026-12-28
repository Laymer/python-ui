local _, ns = ...
local ring = [[Interface\Common\RingBorder]]
ns.Neutral = {
    name = "Neutral",
    colors = {
        primary = { .45, .52, .6, 1 },
        accent = { .96, .77, .44, 1 },
        background = { .07, .09, .12, .96 },
        text = { .96, .97, 1, 1 },
    },
    textures = {
        buttonBorder = [[Interface\Buttons\UI-Quickslot2]],
        buttonPressed = [[Interface\Buttons\UI-Quickslot-Depress]],
        buttonHover = [[Interface\Buttons\ButtonHilight-Square]],
        buttonGlow = [[Interface\Buttons\ButtonHilight-Square]],
        buttonBackdrop = [[Interface\Buttons\UI-Slot-Background]],
        barPlate = [[Interface\DialogFrame\UI-DialogBox-Background-Dark]],
        minimapRing = ring,
        minimapOrnament = ring,
        windowPanel = [[Interface\Tooltips\UI-Tooltip-Background]],
        windowHeader = [[Interface\Tooltips\UI-Tooltip-Background]],
    },
}
