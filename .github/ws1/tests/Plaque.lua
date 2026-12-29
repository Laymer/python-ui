-- The chat text bar and the tooltips: designs, what they hide, and that everything comes back.
local c = ...
local object, new, frames = dofile(".github/ws1/fixtures/Objects.lua")
local names = {"CreateFrame", "CreateColor", "hooksecurefunc", "InCombatLockdown", "UIParent", "C_AddOns", "CHAT_FRAMES", "ChatFrameUtil", "ChattynatorHyperlinkHandler",
    "ChatFrame1EditBox", "ChatFrame2EditBox", "GameTooltip", "ShoppingTooltip1", "print"}
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
CreateFrame = function(_, _, parent) local f = new(parent); frames[#frames+1] = f; return f end
CreateColor = function(...) return {...} end
hooksecurefunc = function(target, method, hook)
    local original = assert(target[method])
    target[method] = function(...) original(...); hook(...) end
end
InCombatLockdown = function() return false end
local loaded = {}
C_AddOns = {IsAddOnLoaded=function(name) return loaded[name] or false end, GetAddOnMetadata=function(name) return name end}
UIParent = new()
local parts, ns = {}, {Components={}}
function ns.Components:Register(part) parts[part.id] = part end
function ns:RunOutOfCombat(_, fn) fn() end
for _, file in ipairs({"Util", "Borders", "Smoke", "Outline", "Aura", "Plaque", "ChatBar", "Tooltip"}) do
    assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns)
end
local theme = {colors={glow={.9, .1, .2, 1}}, textures={}}
for _, key in ipairs({"frameBorder", "windowWrap", "windowCrest", "windowPanel", "barSmoke", "minimapFlanks"}) do theme.textures[key] = key end
local function start(part)
    local db, keys = {}, {}
    for key, value in pairs(part.defaults) do db[key] = value end
    for _, option in ipairs(part.options) do assert(db[option.key] ~= nil, option.key .. " has no default"); keys[option.key] = option end
    -- Each design sets the same switches, all of them exist, and a new player starts with a design as it is.
    local count = 0
    for _, choice in ipairs(keys.design.choices) do
        count = count + 1
        for key, value in pairs(keys.design.presets[choice.value]) do assert(keys[key].type == "toggle" and type(value) == "boolean") end
    end
    assert(count == 4)
    for key, value in pairs(keys.design.presets[db.design]) do assert(db[key] == value, key .. " differs from the design") end
    part:OnInitialize(db)
    part:SetScale(1)
    part:SetEnabled(true)
    part:ApplyTheme(theme)
    return db, function(design)
        db.design = design
        for key, value in pairs(keys.design.presets[design]) do db[key] = value end
        part:ApplyTheme(theme)
    end
end
local function find(root, path)
    local list = {}
    for _, f in ipairs(frames) do
        local parent = f
        while parent and parent ~= root do parent = parent.parent end
        if parent then for _, t in ipairs(f.textures) do if t.path == path and t:IsVisible() then list[#list+1] = t end end end
    end
    return list
end
local function resize(root, w, h)
    for _, f in ipairs(frames) do
        if f.parent == root then f.w, f.h = w, h; if f.scripts.OnSizeChanged then f.scripts.OnSizeChanged(f) end end
    end
end

-- Chat. Without any window nothing happens.
CHAT_FRAMES, ChatFrameUtil, ChattynatorHyperlinkHandler, ChatFrame1EditBox, ChatFrame2EditBox = nil, nil, nil, nil, nil
local db, choose = start(parts.chatBar)
assert(#frames == 0)
local function editbox(name)
    local box = new()
    box.name, box.insets, box.font = name, {15 + 40, 13, 0, 0}, {"font", 14, ""}
    for _, piece in ipairs({"Left", "Right", "Mid", "FocusLeft", "FocusRight", "FocusMid"}) do _G[name .. piece] = new(box) end
    box.header, box.headerSuffix = new(box), new(box)
    box.headerSuffix.shown = false
    for _, text in ipairs({box.header, box.headerSuffix}) do
        text.font = {"font", 14, ""}
        function text:GetWidth() return 40 * self.font[2] / 14 end
    end
    function box:SetTextInsets(...) self.insets = {...} end
    function box:GetTextInsets() return unpack(self.insets) end
    function box:HasFocus() return self.focus or false end
    function box:UpdateHeader()
        self.header.ink = {1, .5, .25}
        self:SetTextInsets(15 + self.header:GetWidth(), 13, 0, 0)
        self:SetTextColor(1, .5, .25)
        _G[name .. "FocusLeft"].alpha = 1 -- setting a color may show it again
    end
    _G[name] = box
    return box
end
CHAT_FRAMES = {"ChatFrame1", "ChatFrame2"}
local box, second = editbox("ChatFrame1EditBox"), nil
box:UpdateHeader()
parts.chatBar:ApplyTheme(theme)
resize(box, 422, 24)
local ground = find(box, "plain")[1]
assert(ground and ground.parent.parent == box and ground.parent.level < box.level, "the art covers the text")
assert(ChatFrame1EditBoxLeft.alpha == 0 and ChatFrame1EditBoxFocusLeft.alpha == 0)
box:UpdateHeader()
assert(ChatFrame1EditBoxFocusLeft.alpha == 0 and box.ink[2] == .5 and box.insets[1] == 55 and box.font[2] == 14)
-- One piece of the theme's smoke is inside of the bar, the others are around it.
assert(#find(box, "frameBorder") == 8 and #find(box, "windowWrap") == 0 and #find(box, "minimapFlanks") == 2 and #find(box, "barSmoke") == 1)
choose("ornate")
assert(#find(box, "frameBorder") == 0 and #find(box, "windowWrap") >= 8 and #find(box, "minimapFlanks") == 0)
for _, t in ipairs(find(box, "windowWrap")) do assert(t.w > 0 and t.h > 0 and t.coords[1] < t.coords[2] and t.coords[3] < t.coords[4]) end
local count, pieces = #frames, #find(box, "windowWrap")
choose("royal")
assert(#find(box, "barSmoke") > 1 and #find(box, "minimapFlanks") == 2 and #find(box, "windowWrap") == pieces and #frames == count, "a second pass creates nothing")
choose("slim")
assert(#find(box, "frameBorder") == 8 and #find(box, "minimapFlanks") == 0)

-- A light only while the player types.
-- Smoke in the color of the theme drifts through the bar, behind the text, and never leaves it.
local FILL = "Interface\\AddOns\\PythonUI\\Media\\Shared\\SmokeFill.tga"
local haze = find(box, FILL)
local art = find(box, "plain")[1].parent
assert(#haze == 2 and haze[1].color[1] > 5 * haze[1].color[2] and haze[2].color[1] < haze[1].color[1] / 5)
for _, t in ipairs({haze[1], haze[2], find(box, "barSmoke")[1]}) do
    assert(t.layer == "BACKGROUND" and t.points.ALL[1] == art and t.color[4] > 0 and t.color[4] <= 1 and not t.gradient and not t.animated)
end
-- A dark veil lies between the smoke and the text, strongest in the middle, and is never animated.
local WHITE = "Interface\\Buttons\\WHITE8X8"
local veil = find(box, WHITE)
assert(#veil == 3)
for _, t in ipairs(veil) do
    assert(t.layer == "BACKGROUND" and t.parent == art and t.gradient and not t.animated)
    for _, smoke in ipairs({haze[1], haze[2], find(box, "barSmoke")[1]}) do assert(t.sub > smoke.sub, "the smoke covers its veil") end
end
local mover
for _, f in ipairs(frames) do if f.parent == art and f.scripts.OnUpdate then assert(not mover); mover = f end end
local before = {haze[1].coords[1], haze[2].coords[1]}
mover.scripts.OnUpdate(mover, 1)
assert(haze[1].coords[1] ~= before[1] and haze[2].coords[1] ~= before[2])
for _ = 1, 500 do mover.scripts.OnUpdate(mover, 1.7) end
for _, t in ipairs(haze) do local a = t.coords; assert(a[1] >= 0 and a[1] < 1 and a[2] > a[1] and a[4] > a[3]) end
-- As fine in a short bar as in a long one
local span = haze[1].coords[2] - haze[1].coords[1]
resize(box, 211, 24)
assert(math.abs(haze[1].coords[2] - haze[1].coords[1] - span / 2) < .001)
resize(box, c.secret, c.secret) -- keeps what it had
assert(math.abs(haze[1].coords[2] - haze[1].coords[1] - span / 2) < .001)
resize(box, 422, 24)
db.motion = false
parts.chatBar:ApplyTheme(theme)
assert(not mover.scripts.OnUpdate and #find(box, FILL) == 2, "it stands still")
local smoky = find(box, "plain")[1].plain[1]
db.motion, db.haze = true, false
parts.chatBar:ApplyTheme(theme)
assert(not mover.scripts.OnUpdate and #find(box, FILL) == 0 and #find(box, "barSmoke") == 0 and smoky < find(box, "plain")[1].plain[1])

-- Without the smoke the ground is one plain color of the theme, dark enough for white text, and nothing else lies on it.
local function lit() return find(box, "plain")[1].plain[1] > .3 end
local plain = find(box, "plain")[1].plain
assert(plain[1] > 5 * plain[2] and plain[1] < .4 and plain[4] == 1 and #find(box, "Interface\\Buttons\\WHITE8X8") == 0)
assert(not lit())
box.focus = true; box.scripts.OnEditFocusGained(box); assert(lit())
box.focus = false; box.scripts.OnEditFocusLost(box); assert(not lit())
db.glow, box.focus = false, true; box.scripts.OnEditFocusGained(box); assert(not lit())
db.glow, box.focus = true, false

-- Text: size, the room for the channel in front of it, and its color.
db.textSize, db.textColor = 1.25, "white"
parts.chatBar:ApplyTheme(theme)
local wide = 40 * 18 / 14
assert(box.font[2] == 18 and box.header.font[2] == 18 and math.abs(box.insets[1] - 15 - wide) < .01 and box.ink[2] == 1)
box:UpdateHeader()
assert(box.font[2] == 18 and math.abs(box.insets[1] - 15 - wide) < .01 and box.ink[2] == 1 and box.header.ink[2] == .5, "not larger every time")
box.font, box.header.font = {"font", 20, ""}, {"font", 20, ""} -- the chat addon has chosen another size
box:UpdateHeader()
assert(box.font[2] == 25)
db.textColor = "theme"
parts.chatBar:ApplyTheme(theme)
assert(box.ink[1] > .9 and box.ink[2] > .5 and box.ink[2] < .7)
db.textSize, db.textColor = 1, "channel"
parts.chatBar:ApplyTheme(theme)
assert(box.font[2] == 20 and box.header.font[2] == 20 and box.ink[2] == .5)
local width = box.header.GetWidth
box.header.GetWidth = function() return c.secret end -- a name that may not be read
db.textSize = 1.2
parts.chatBar:ApplyTheme(theme)
assert(box.font[2] == 24)
box.header.GetWidth = width

-- A whisper opens another window.
second = editbox("ChatFrame2EditBox")
ChatFrameUtil = {ActivateChat=function() end}
parts.chatBar:ApplyTheme(theme)
local third = editbox("ChatFrame3EditBox")
CHAT_FRAMES[3] = "ChatFrame3"
ChatFrameUtil.ActivateChat(third)
assert(#find(second, "plain") == 1 and #find(third, "plain") == 1)

-- Off: everything as it was.
parts.chatBar:SetEnabled(false)
assert(#find(box, "plain") == 0 and ChatFrame1EditBoxLeft.alpha == 1 and box.font[2] == 20 and box.header.font[2] == 20)
box:UpdateHeader()
assert(ChatFrame1EditBoxFocusLeft.alpha == 1 and box.font[2] == 20, "hooks must rest while it is off")

-- Chattynator: only its one box, and its own ground goes.
ChattynatorHyperlinkHandler = new()
box.background = new(box)
local fresh = editbox("ChatFrame4EditBox")
CHAT_FRAMES[4] = "ChatFrame4"
parts.chatBar:SetEnabled(true)
assert(box.background.alpha == 0 and #find(box, "plain") == 1 and #find(fresh, "plain") == 0)
parts.chatBar:ApplyTheme({colors={}, textures={}})
assert(box.background.alpha == 1 and #find(box, "plain") == 0)

-- Tooltips
local function tooltip(worn)
    local tip = new()
    tip.shown, tip.NineSlice = false, new(tip)
    if worn then tip.CompareHeader = new(tip) else tip.StatusBar = new(tip); tip.StatusBar.shown = false end
    return tip
end
GameTooltip, ShoppingTooltip1 = tooltip(), tooltip(true)
local tip, worn = GameTooltip, ShoppingTooltip1
db, choose = start(parts.tooltip)
tip:Show(); worn:Show()
resize(tip, 200, 120); resize(worn, 200, 120)
assert(tip.NineSlice.alpha == 0 and #find(tip, "windowPanel") == 1 and #find(tip, "frameBorder") == 8 and #find(tip, "windowCrest") == 1)
local art = find(tip, "windowPanel")[1].parent
assert(art.level < tip.level)
local bottom = art.points.BOTTOMRIGHT[3]
tip.StatusBar:Show()
assert(art.points.BOTTOMRIGHT[3] == bottom - 9, "the health bar lies inside")
tip.StatusBar:Hide()
assert(art.points.BOTTOMRIGHT[3] == bottom)
tip.level = 40; tip:Hide(); tip:Show()
assert(art.level == 39 and find(tip, "windowPanel")[1].layer == "BACKGROUND")
choose("royal")
assert(#find(tip, "windowCrest") == 2 and #find(worn, "windowCrest") == 1 and #find(tip, "windowWrap") >= 8, "no crest on the label of worn gear")
-- A size that may not be read: the hollow border needs none.
resize(tip, c.secret, c.secret)
assert(#find(tip, "windowWrap") == 0 and #find(tip, "frameBorder") == 8)
resize(tip, 90, 26)
assert(#find(tip, "windowWrap") >= 8)
-- A fight against players leaves tooltips alone.
for _, owner in ipairs(ns.Borders.owners) do
    local frame = owner.frame
    while frame.parent do frame = frame.parent end
    assert(frame ~= tip and frame ~= worn)
end
parts.tooltip:SetEnabled(false)
assert(tip.NineSlice.alpha == 1 and #find(tip, "windowPanel") == 0)
local said = 0
print = function() said = said + 1 end
loaded.TipTac = true
parts.tooltip:SetEnabled(true)
parts.tooltip:ApplyTheme(theme)
assert(tip.NineSlice.alpha == 1 and #find(tip, "windowPanel") == 0 and said == 1)
for _, name in ipairs(names) do _G[name] = kept[name] end
