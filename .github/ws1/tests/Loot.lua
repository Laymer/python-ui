-- The loot windows: art, one hint for each item, buttons, options and going back to Blizzard's look.
local c, ns = ...
local kept = {CreateFrame=CreateFrame, UIParent=UIParent, Enum=Enum, UnitLevel=UnitLevel}
local object = {}
object.__index = function(_, k) return object[k] or type(k) == "string" and k:match("^%u%l+%u") and k:match("^[SCERP]") and function() end or nil end
local function new(parent, more)
    local f = setmetatable({parent=parent, shown=true, alpha=1, level=(parent and parent.level or 1) + 1, scripts={}}, object)
    for k, v in pairs(more or {}) do f[k] = v end
    return f
end
local drawn = {}
function object:CreateTexture() local t = new(self); drawn[#drawn + 1] = t; return t end
object.CreateFontString, object.CreateAnimationGroup, object.CreateAnimation = object.CreateTexture, object.CreateTexture, object.CreateTexture
function object:SetSize(v) self.w = v end
function object:SetPoint(_, to) self.at = to end
function object:Show() self.shown = true end
function object:Hide() self.shown = false end
function object:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
function object:IsShown() return self.shown end
function object:Play() self.playing = true end
function object:Stop() self.playing = false end
function object:IsPlaying() return self.playing or false end
function object:SetAlpha(v) self.alpha = v end
function object:GetAlpha() return self.alpha end
function object:SetText(v) self.text = v end
function object:SetTexture(v) self.path = v end
function object:SetVertexColor(...) self.color = {...} end
function object:GetFrameLevel() return self.level end
function object:SetFrameLevel(v) assert(v >= 0); self.level = v end
function object:GetParent() return self.parent end
function object:GetSize() return 200, 60 end
function object:GetEffectiveScale() return 1 end
function object:GetCenter() end
function object:GetWidth() return 1000 end
function object:GetHeight() return 800 end
function object:IsProtected() return false end
function object:HookScript(name, fn) self.scripts[name] = fn end
function object:SetScript(name, fn) self.scripts[name] = fn end
object.GetNumPoints = nil
local made = {}
CreateFrame, UIParent = function(_, _, parent) local f = new(parent); made[#made+1] = f; return f end, new()
Enum = {UITextureSliceMode={Stretched=0}}
CreateColor = function(...) return {...} end
ITEM_QUALITY_COLORS = {[2]={r=0, g=1, b=0}, [4]={r=0.6, g=0.2, b=0.9}}

-- The game's windows
local function panel(more)
    local w = new(UIParent, {NineSlice=new(), Bg=new(), rows={}})
    w.ScrollBox = {Update=function() end, ForEachFrame=function(_, fn) for _, row in ipairs(w.rows) do fn(row) end end}
    for k, v in pairs(more or {}) do w[k] = v end
    return w
end
LootFrame, GroupLootHistoryFrame, GamepadGroupLootRollFrame = panel({selectedQuality=4}), panel(), panel()
MasterLooterFrame = new(LootFrame, {NineSlice=new(), Bg=new(), TopTileStreaks=new()})
MasterLooterFrame.Item = new(MasterLooterFrame, {Icon=new(), IconBorder=new()})
local function rollWindow(id)
    return new(UIParent, {rollID=id, Background=new(), Border=new(), Name=new(), IconFrame=new(nil, {Border=new()}),
        LootButtonContainer={NeedButton=new(), GreedButton=new()}})
end
GroupLootFrame1, GroupLootFrame2 = rollWindow(1), rollWindow(2)
GroupLootFrame2.shown = false
GroupLootFrame_SetupItemDisplay = function() end
MasterLooterFrame_Show = function() end
GroupLootContainer_Update = function() end
AlertFrame = new(UIParent, {alertFrameSubSystems={}, UpdateAnchors=function() end})
local hooks = {}
hooksecurefunc = function(on, name, fn)
    if type(on) == "string" then hooks[on] = name else hooks[on] = fn end
end
local function row(slot, isItem)
    return new(nil, {Item=new(nil, {IconBorder=new()}), NameFrame=new(), BorderFrame=new(), QualityText=isItem and new() or nil,
        GetSlotIndex=function() return slot end, GetQuality=function() return 4 end})
end
LootFrame.rows = {row(1, true), row(2, true), row(3, false)}
GroupLootHistoryFrame.rows = {new(nil, {Item=new(nil, {IconBorder=new()}), BackgroundArtFrame={NameFrame=new(), BorderFrame=new()}, dropInfo={itemHyperlink="a"}}), new()}
local count, rolls = 1, {need=true, greed=true, transmog=false}
GetLootSlotLink = function(slot) return slot < 3 and "loot" .. slot or nil end
GetLootSlotInfo = function() return 1, "x", count end
GetLootRollItemLink = function(id) return "roll" .. id end
GetLootRollItemInfo = function() return 1, "x", count, 4, false, rolls.need, rolls.greed, false, 0, 0, 0, 0, rolls.transmog end
RollOnLoot = function() error("it must never roll") end
LootSlot = RollOnLoot
C_Item = {GetItemInfo=function() return "x", "x", 2 end}

local part
local verdicts, asked = {}, nil
local world = setmetatable({Components={Register=function(_, it) part = it end}}, {__index=ns})
function world:RunOutOfCombat(_, fn) fn() end
function world:JudgeLoot(link, class, key, level) asked = {class, key, level}; local v = verdicts[link]; if v == "wait" then return nil, true end return v end
for _, file in ipairs({"Util", "Movers", "Smoke", "Outline", "Aura", "Loot"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", world) end
local theme = {name="x", colors={accent={1, 0, 0, 1}, glow={0.1, 0.2, 0.3, 1}}, textures={frameBorder="f", barPlate="p", barSmoke="s", buttonBorder="b", buttonGlow="g"}}
local db = {}
for k, v in pairs(part.defaults) do db[k] = v end
part:OnInitialize(db)
part:SetScale(1)
part:SetEnabled(true)
part:ApplyTheme(theme, "MAGE", "FROST")
c:flush()
local events for _, f in ipairs(made) do if f.scripts.OnEvent then events = f end end
local function textOf(host) -- the only text we made
    return host.ours and host.ours.text
end
-- Find what is ours by watching what a window creates
local function watch(host)
    local made = {}
    host.CreateTexture = function(self) local t = new(self); made[#made+1] = t; return t end
    host.CreateFontString = function(self) local t = new(self); self.ours = t; return t end
    return made
end

-- Blizzard's own art is out of sight, texts stay.
for _, w in ipairs({LootFrame, GroupLootHistoryFrame, GamepadGroupLootRollFrame, MasterLooterFrame}) do
    assert(w.NineSlice.alpha == 0 and w.Bg.alpha == 0)
end
assert(MasterLooterFrame.TopTileStreaks.alpha == 0 and GroupLootFrame1.Background.alpha == 0 and GroupLootFrame1.Name.alpha == 1)
assert(asked[1] == "MAGE" and asked[2] == "FROST" and asked[3] == 60)

local won = GroupLootHistoryFrame.rows[1]
assert(won.Item.IconBorder.alpha == 0 and won.BackgroundArtFrame.BorderFrame.alpha == 0 and won.BackgroundArtFrame.NameFrame.alpha == 0.5)

-- One hint for each kind
local a, b = row(1, true), row(2, true)
local mine = watch(a) watch(b)
LootFrame.rows = {a, b, row(3, false)}
verdicts = {loot1={kind="upgrade"}, loot2={kind="sell", price=600}}
count = 3
hooks[LootFrame.ScrollBox]()
c:flush()
assert(textOf(a) == "Upgrade" and a.ours and a.QualityText.alpha == 0 and a.NameFrame.alpha == 0.5 and a.Item.IconBorder.alpha == 0 and a.BorderFrame.alpha == 0)
assert(textOf(b):find("Sells for 18s", 1, true) and b.QualityText.alpha == 0)
assert(mine[1].shown and mine[1].color[1] == 0.6) -- the light of an epic item
verdicts = {loot1={kind="later", level=24}, loot2={kind="list"}}
hooks[LootFrame.ScrollBox]()
c:flush()
assert(textOf(a) == "Upgrade at level 24" and textOf(b) == "On your gear list")
verdicts = {}
events.scripts.OnEvent(events, "LOOT_SLOT_CHANGED")
c:flush()
assert(textOf(a) == "" and a.QualityText.alpha == 1)

-- A row in the controller's list gets a dark card, and no frame of its own.
local listed = rollWindow(8)
watch(listed)
listed.rollListFrame = GamepadGroupLootRollFrame
hooks.GroupLootFrame_SetupItemDisplay(listed)
for _, f in ipairs(made) do assert(f.parent ~= listed or not f.scripts.OnSizeChanged) end
assert(listed.Background.alpha == 0 and listed.Border.alpha == 0 and textOf(listed) == "")

-- Need and greed
local w = rollWindow(7)
watch(w)
drawn = {}
verdicts.roll7 = {kind="upgrade"}
hooks.GroupLootFrame_SetupItemDisplay(w)
local need, greed, swell
for _, t in ipairs(drawn) do -- two rings each: a steady one and a paler one that swells
    if t.path and t.path:find("RollNeed.tga", 1, true) then need, swell = need or t, t elseif t.path and t.path:find("RollGreed.tga", 1, true) then greed = greed or t end
end
assert(swell ~= need and swell.shown and swell.color[1] > need.color[1] and need.alpha == 1)
assert(need.w == 48 and greed.w == 48 and need.at == w.LootButtonContainer.NeedButton and greed.at == w.LootButtonContainer.GreedButton) -- each around its own button
assert(textOf(w) == "Upgrade" and need.shown and not greed.shown and need.color[1] == 0.1)
rolls.need = false
hooks.GroupLootFrame_SetupItemDisplay(w)
assert(textOf(w) == "Upgrade" and not need.shown and not swell.shown) -- the game does not allow it
rolls.need, count = true, 1
verdicts.roll7 = {kind="sell", price=12000}
hooks.GroupLootFrame_SetupItemDisplay(w)
assert(textOf(w):find("Greed: sells for 1g 20s", 1, true) and greed.shown and not need.shown and greed.color[1] == 1)
rolls.transmog = true
hooks.GroupLootFrame_SetupItemDisplay(w)
assert(textOf(w):find("Sells for 1g 20s", 1, true) and not greed.shown)
rolls.transmog = false
verdicts.roll7 = nil -- the window is used again for something else
hooks.GroupLootFrame_SetupItemDisplay(w)
assert(textOf(w) == "" and not greed.shown and not need.shown)

-- Loading items are asked for again, others are not.
local function rowsAsked(success) asked = nil; events.scripts.OnEvent(events, "GET_ITEM_INFO_RECEIVED", 1, success); c:flush(); return asked ~= nil end
assert(not rowsAsked())
verdicts = {loot1="wait"}
hooks[LootFrame.ScrollBox]()
c:flush()
assert(rowsAsked(true) and not rowsAsked(false)) -- one that cannot be loaded would be asked for without an end
verdicts = {loot1={kind="upgrade"}, loot2={kind="sell", price=600}, roll1={kind="upgrade"}}

-- Options
local function again() part:ApplyTheme(theme, "MAGE", "FROST"); c:flush() end
db.upgrades = false again()
assert(textOf(a) == "" and textOf(b):find("Sells"))
db.upgrades, db.greed = true, false again()
assert(textOf(a) == "Upgrade" and textOf(b) == "")
db.greed, db.art = true, false again()
assert(textOf(a) == "Upgrade" and LootFrame.NineSlice.alpha == 1 and a.NameFrame.alpha == 1 and a.Item.IconBorder.alpha == 1 and GroupLootFrame1.Background.alpha == 1 and not mine[1].shown)
db.art = true again()
assert(LootFrame.NineSlice.alpha == 0 and mine[1].shown)
hooks.MasterLooterFrame_Show()
assert(MasterLooterFrame.Item.IconBorder.alpha == 0)

-- The roll windows: where the game puts them, until the player drags one.
local function sized(f, w, h, x, y) f.GetWidth, f.GetHeight, f.GetCenter = function() return w end, function() return h end, function() return x, y end end
sized(UIParent, 1000, 800)
local places = {}
for i, window in ipairs({GroupLootFrame1, GroupLootFrame2}) do
    window.ClearAllPoints = function() places[window] = nil end
    window.SetPoint = function(_, point, to, at, x, y) places[window] = {to=to, at=at, y=y} end
    sized(window, 277, 67, 500, 150 + 100 * i)
end
GroupLootContainer = {rollFrames={GroupLootFrame1, GroupLootFrame2}, reservedSize=100}
local anchor, grips = nil, {}
for _, f in ipairs(made) do
    if f.parent == GroupLootFrame1 or f.parent == GroupLootFrame2 then if f.scripts.OnDragStart then grips[f.parent] = f end end
end
local grip, second = grips[GroupLootFrame1], grips[GroupLootFrame2]
assert(grip and second and grip.level == GroupLootFrame1.level, "buttons and icon stay above it")
local update = assert(hooks.GroupLootContainer_Update)
update()
assert(next(places) == nil, "never touched before a drag")
for _, f in ipairs(made) do if f.parent == UIParent and not anchor and not f.scripts.OnEvent and not f.scripts.OnSizeChanged and f.StartMoving then anchor = f end end
local at, moving
anchor.SetPoint = function(_, _, _, _, x, y) at = {x, y} end
anchor.StartMoving, anchor.StopMovingOrSizing = function() moving = true end, function() moving = false end
db.movable = false grip.scripts.OnDragStart() assert(not moving)
db.movable = true second.scripts.OnDragStart() -- the upper one of two
assert(moving and at[1] == 500 and at[2] == 250 and places[GroupLootFrame1].to == anchor and places[GroupLootFrame1].y == 0 and places[GroupLootFrame2].y == 100)
sized(anchor, 277, 67, 300, 600)
second.scripts.OnDragStop()
assert(not moving and db.position.x == .3 and db.position.y == .75 and places[GroupLootFrame2].y == -100, "in the upper half they stack downwards")
places = {} at = nil
update() -- the next roll
assert(at[1] == 300 and at[2] == 600 and places[GroupLootFrame1].to == anchor)
grip.scripts.OnDragStart() sized(anchor, 277, 67, 700, 200) grip.scripts.OnHide() -- the roll ends while it is being dragged
assert(not moving and db.position.x == .7 and places[GroupLootFrame2].y == 100)
part:SetEnabled(false) c:flush()
assert(places[GroupLootFrame1].to == GroupLootContainer and places[GroupLootFrame2].y == 150)
part:SetEnabled(true) c:flush()
assert(places[GroupLootFrame1].to == anchor)
-- Without a roll: an example to drag, and the way back
local show, reset = part.actions[1].run, part.actions[2].run
GroupLootContainer.rollFrames = {}
show()
local example for _, f in ipairs(made) do if f.parent == anchor and f.done then example = f end end
assert(example.shown)
example.handle.scripts.OnDragStart() assert(moving)
sized(anchor, 277, 67, 100, 100) example.handle.scripts.OnDragStop()
assert(not moving and db.position.x == .1 and example.shown)
example.done.scripts.OnClick() assert(not example.shown)
show() GroupLootContainer.rollFrames = {GroupLootFrame1} update()
assert(not example.shown and places[GroupLootFrame1].to == anchor, "a real roll takes its place")
reset()
assert(db.position == nil and places[GroupLootFrame1].to == GroupLootContainer and places[GroupLootFrame1].y == 50)
places = {} update() assert(next(places) == nil)
db.position = {x="left", y=5} update() assert(next(places) == nil, "broken saved data")
db.position, GroupLootContainer = nil, nil

-- The loot window: dragged by its title. The game places it again whenever it opens.
local function anchorOf(window) -- from its handle
    for _, f in ipairs(made) do if f.parent == window and f.scripts.OnDragStart then return f end end
end
local title, underMouse, spot = assert(anchorOf(LootFrame)), false, nil
GetCVarBool = function(name) assert(name == "lootUnderMouse") return underMouse end
LootFrame.GetLeft, LootFrame.GetTop = function() return 100 end, function() return 600 end
LootFrame.ClearAllPointsBase = function() spot = nil end
LootFrame.SetPointBase = function(_, point, to) spot = {point, to} hooks[LootFrame]() end -- never without an end
LootFrame.SetPoint = function() error("the Edit Mode must not hear of it") end
hooks[LootFrame]() assert(spot == nil)
title.scripts.OnDragStart()
local lootAnchor = spot[2]
assert(spot[1] == "TOPLEFT" and lootAnchor ~= anchor)
sized(lootAnchor, 220, 290, 250, 400) title.scripts.OnDragStop()
assert(db.lootPosition.x == .25 and db.lootPosition.y == .5 and db.position == nil)
spot = nil hooks[LootFrame]() assert(spot[2] == lootAnchor)
underMouse, spot = true, nil hooks[LootFrame]() assert(spot == nil, "a loot window at the mouse stays there")
underMouse = false
EditModeManagerFrame = {IsEditModeActive=function() return true end}
hooks[LootFrame]() assert(spot == nil)
EditModeManagerFrame = nil
InputUtil = {IsGamepadUIEnabled=function() return true end}
hooks[LootFrame]() assert(spot == nil)
InputUtil = nil
LootFrame.IsProtected, c.combat = function() return true end, true
hooks[LootFrame]() assert(spot == nil)
LootFrame.IsProtected, c.combat = nil, false
assert(#part.actions == 6)
part.actions[4].run() assert(db.lootPosition == nil)
hooks[LootFrame]() assert(spot == nil)

-- Messages: one stack through all systems, dragged at any of them
local function message(height)
    local f = new(UIParent)
    f.GetSize, f.GetCenter = function() return 276, height end, function() return 500, 200 end
    f.ClearAllPoints = function() places[f] = nil end
    f.SetPoint = function(_, point, to, at, _, y) places[f] = {point=point, to=to, at=at, y=y} end
    return f
end
local one, two, three = message(88), message(60), message(88)
local function system(list)
    return {alertFramePool={EnumerateActive=function() local i = 0 return function() i = i + 1 return list[i] end end}}
end
AlertFrame.alertFrameSubSystems = {{anchorFrame=GroupLootContainer}, system({one, two}), system({}), system({three})}
places = {} hooks[AlertFrame]()
assert(next(places) == nil and one.scripts.OnDragStart and three.scripts.OnHide)
two.scripts.OnDragStart()
local stack = places[one].to
assert(places[one].point == "BOTTOM" and places[one].at == "BOTTOM" and places[two].to == one and places[two].at == "TOP" and places[two].y == 10 and places[three].to == two)
sized(stack, 276, 88, 500, 600) two.scripts.OnDragStop()
assert(db.alertPosition.y == .75 and places[one].point == "TOP" and places[two].at == "BOTTOM" and places[two].y == -10)
places = {} hooks[AlertFrame]() assert(places[three].to == two and places[one].to == stack)
one.scripts.OnDragStart() one.scripts.OnHide() assert(not part.dragged and db.alertPosition.x == .5)
db.movable = false db.alertPosition = nil one.scripts.OnDragStart() one.scripts.OnDragStop() assert(db.alertPosition == nil)
db.movable, db.alertPosition = true, {x=.5, y=.2}
part.actions[5].run() -- there are real ones, but it shows until they move
part.actions[6].run()
assert(db.alertPosition == nil and places[one].to == AlertFrame and places[one].at == "TOP" and places[two].to == one)
AlertFrame.alertFrameSubSystems = {} GetCVarBool = nil

-- Off: as if we had never been there, and the hooks stay quiet.
part:SetEnabled(false)
c:flush()
assert(LootFrame.NineSlice.alpha == 1 and a.QualityText.alpha == 1 and textOf(a) == "" and not mine[1].shown)
assert(MasterLooterFrame.Item.IconBorder.alpha == 1 and GroupLootFrame1.IconFrame.Border.alpha == 1)
hooks.GroupLootFrame_SetupItemDisplay(w)
assert(textOf(w) == "")
part:SetEnabled(true)
c:flush()
assert(textOf(a) == "Upgrade")
for name in ("LootFrame GroupLootHistoryFrame GamepadGroupLootRollFrame MasterLooterFrame GroupLootFrame1 GroupLootFrame2 GroupLootFrame_SetupItemDisplay GroupLootContainer_Update AlertFrame MasterLooterFrame_Show hooksecurefunc GetLootSlotLink GetLootSlotInfo GetLootRollItemLink GetLootRollItemInfo RollOnLoot LootSlot C_Item ITEM_QUALITY_COLORS CreateColor"):gmatch("%S+") do _G[name] = nil end
for name, value in pairs(kept) do _G[name] = value end
c.timers = {}
