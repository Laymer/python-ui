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
function object:CreateTexture() return new(self) end
object.CreateFontString, object.CreateAnimationGroup, object.CreateAnimation = object.CreateTexture, object.CreateTexture, object.CreateTexture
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
for _, file in ipairs({"Util", "Smoke", "Outline", "Aura", "Loot"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", world) end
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
local lights = watch(w)
verdicts.roll7 = {kind="upgrade"}
hooks.GroupLootFrame_SetupItemDisplay(w)
local need, greed = lights[2], lights[3]
assert(textOf(w) == "Upgrade" and need.shown and not greed.shown and need.color[1] == 0.1)
rolls.need = false
hooks.GroupLootFrame_SetupItemDisplay(w)
assert(textOf(w) == "Upgrade" and not need.shown) -- the game does not allow it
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
local function rowsAsked() asked = nil; events.scripts.OnEvent(events, "GET_ITEM_INFO_RECEIVED"); c:flush(); return asked ~= nil end
assert(not rowsAsked())
verdicts = {loot1="wait"}
hooks[LootFrame.ScrollBox]()
c:flush()
assert(rowsAsked())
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
for name in ("LootFrame GroupLootHistoryFrame GamepadGroupLootRollFrame MasterLooterFrame GroupLootFrame1 GroupLootFrame2 GroupLootFrame_SetupItemDisplay MasterLooterFrame_Show hooksecurefunc GetLootSlotLink GetLootSlotInfo GetLootRollItemLink GetLootRollItemInfo RollOnLoot LootSlot C_Item ITEM_QUALITY_COLORS CreateColor"):gmatch("%S+") do _G[name] = nil end
for name, value in pairs(kept) do _G[name] = value end
c.timers = {}
