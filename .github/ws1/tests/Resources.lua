-- Combo points, totems, the relief on the power bar and the soul shards.
local c = ...
local object = {}
object.__index = object
local function new(parent) return setmetatable({parent=parent, shown=true, level=4, w=20, h=20, alpha=1, art="game", coords={0, 1, 0, 1}, color={1, 1, 1, 1},
    grey=false, blend="BLEND", events={}, scripts={}, made={}}, object) end
for name in ("EnableMouse SetAllPoints ClearAllPoints"):gmatch("%S+") do object[name] = function() end end
function object:SetPoint(...) self.point = {...} end
function object:GetScale() return self.scale or 1 end
function object:CreateTexture() local t = new(self); self.made[#self.made + 1] = t; return t end
object.CreateFontString = object.CreateTexture
function object:SetScript(name, fn) self.scripts[name] = fn end
function object:RegisterEvent(name) self.events[name] = true end
function object:UnregisterAllEvents() self.events = {} end
function object:SetFrameLevel(v) self.level = v end
function object:GetFrameLevel() return self.level end
function object:Show() self.shown = true end
function object:Hide() self.shown = false end
function object:IsShown() return self.shown end
function object:SetAlpha(v) self.alpha = v end
function object:GetAlpha() return self.alpha end
function object:GetAtlas() return self.art end
function object:SetAtlas(v) self.art, self.path = v, nil end
function object:SetTexture(v) self.path, self.art = v, nil end
function object:GetTexture() return self.path end
function object:SetTexCoord(...) self.coords = {...} end
function object:GetTexCoord() return unpack(self.coords) end
function object:SetSize(w, h) self.w, self.h = w, h end
function object:GetSize() return self.w, self.h end
function object:SetBlendMode(v) self.blend = v end
function object:GetBlendMode() return self.blend end
function object:SetDesaturated(v) self.grey = v end
function object:IsDesaturated() return self.grey end
function object:SetVertexColor(...) self.color = {...} end
function object:GetVertexColor() return unpack(self.color) end
function object:SetText(v) self.text = v end
function object:SetTextColor(...) self.color = {...} end
function object:SetMinMaxValues(...) self.range = {...} end
function object:GetMinMaxValues() return unpack(self.range) end
function object:SetValue(v) self.value = v end
function object:GetValue() return self.value end
function object:SetStatusBarTexture(v) self.fill = self.fill or new(self); self.fill.path = v end
function object:GetStatusBarTexture() return self.fill end
function object:SetDrawLayer(...) self.layer = {...} end
function object:AddMaskTexture(v) assert(not self.mask, "masked twice") self.mask = v end

local kept, frames = {}, {}
local names = {"CreateFrame", "hooksecurefunc", "ComboFrame", "TargetFrame", "TotemFrame", "PlayerFrame", "C_Item"}
for _, name in ipairs(names) do kept[name] = _G[name] end
CreateFrame = function(kind, _, parent) local f = new(parent); f.kind = kind; frames[#frames + 1] = f; return f end
hooksecurefunc = function(target, method, hook)
    local original = assert(target[method])
    target[method] = function(...) original(...); hook(...) end
end
local part, ns = nil, {Components={}, Neutral={}}
function ns.Components:Register(p) part = p end
function ns:RunOutOfCombat(_, fn) fn() end
function ns:Readable(v) return v ~= c.secret end
ComboFrame, TargetFrame, TotemFrame, PlayerFrame, C_Item = nil, nil, nil, nil, nil
for _, file in ipairs({"Util", "Resources"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local db = {}
for key, value in pairs(part.defaults) do db[key] = value end
for _, option in ipairs(part.options) do assert(db[option.key] ~= nil, option.key) end
local theme = {colors={glow={.9, .1, .2, 1}}, textures={}}
part:OnInitialize(db)
part:SetScale(1)
part:SetEnabled(true)
part:ApplyTheme(theme, "ROGUE", "SUBTLETY") -- without the frames nothing happens
assert(#frames == 0)

local points = {}
for i = 1, 5 do
    points[i] = new()
    for _, name in ipairs({"BGShadow", "BGActive", "BGInactive", "BGGlow", "IconUncharged", "FXUncharged", "FrameGlow", "SlashFBUncharged"}) do points[i][name] = new() end
    points[i].IconUncharged.alpha = i > 3 and 0 or 1
end
ComboFrame = {ComboPoints=points}
local bar = new()
bar.range, bar.value, bar.ManaBarMask = {0, 100}, c.secret, new()
PlayerFrame = new()
PlayerFrame.PlayerFrameContent = {PlayerFrameContentMain={ManaBarArea={ManaBar=bar}}}
local MEDIA = "Interface\\AddOns\\PythonUI\\Media\\Resources\\"
local function there(path) local f = assert(io.open((path:gsub("Interface\\AddOns\\", ""):gsub("\\", "/")), "rb"), path) f:close() end
part:ApplyTheme(theme, "ROGUE", "SUBTLETY")
local p = points[4]
assert(p.IconUncharged.path == MEDIA .. "Point_ROGUE_SUBTLETY.tga" and p.IconUncharged.coords[1] == 0 and p.IconUncharged.w == 26)
assert(p.IconUncharged.alpha == 0 and points[1].IconUncharged.alpha == 1, "the game fades the points")
assert(p.BGInactive.coords[1] == .5 and p.BGActive.coords[1] == .5 and p.BGGlow.blend == "ADD" and p.BGShadow.alpha == 0)
assert(p.SlashFBUncharged.grey and p.SlashFBUncharged.color[1] == .9)

-- The relief follows the bar, also with values that may not be read.
local power = frames[1]
assert(#frames == 1 and power.kind == "StatusBar" and power.parent == bar and power.level == bar.level)
assert(power.value == c.secret and power.range[2] == 100 and power.fill.path == MEDIA .. "Power_ROGUE_SUBTLETY.tga" and power.fill.mask == bar.ManaBarMask)
bar:SetValue(40) bar:SetMinMaxValues(0, 110)
assert(power.value == 40 and power.range[2] == 110)
bar:SetValue(c.secret) assert(power.value == c.secret)
db.power = false part:SetEnabled(true) assert(not power.shown)
db.power = true part:SetEnabled(true) assert(power.shown and #frames == 1)

-- Off: every picture of the game is back.
db.points = false part:SetEnabled(true)
for _, name in ipairs({"BGActive", "BGInactive", "BGGlow", "IconUncharged", "FXUncharged", "FrameGlow"}) do
    local t = p[name]
    assert(t.art == "game" and t.path == nil and t.w == 20 and t.blend == "BLEND", name)
end
assert(p.BGShadow.alpha == 1 and not p.SlashFBUncharged.grey and p.SlashFBUncharged.color[1] == 1)
db.points = true

-- A row above the name of the target, in the size the game's own small points would not have
TargetFrame = new()
TargetFrame.spellbar = {AdjustPosition=function() end}
function ComboFrame:LayoutPointsCircle() for i = 1, 5 do points[i].point = {"CENTER", self, "CENTER", i, i} end end
ComboFrame.maxComboPoints = 5
for i = 1, 5 do points[i].scale = .5 end
part:SetEnabled(true)
assert(p.IconUncharged.w == 52 and points[5].point[2] == TargetFrame and points[5].point[4] == 2 * 38 and points[1].point[4] == 2 * (38 + 4 * 18))
assert(math.abs(points[3].point[5] + 2 * 9.7) < .01, "they stand on the frame")
part:ApplyTheme(theme, "ROGUE", "COMBAT") assert(points[1].point[4] == 2 * (38 + 4 * 21), "coins are wider") part:ApplyTheme(theme, "ROGUE", "SUBTLETY")
part:SetScale(1.5) assert(points[5].point[4] == 2 * (38 + 6.5) and math.abs(points[3].point[5] - 2 * (-20 + 15.45)) < .01) part:SetScale(1)
ComboFrame:LayoutPointsCircle() assert(points[5].point[2] == TargetFrame, "the game places them again all the time")
TargetFrame.buffsOnTop = true ComboFrame:LayoutPointsCircle() assert(points[3].point[5] == -292, 'below the cast bar')
TargetFrame.haveToT = true TargetFrame.spellbar:AdjustPosition() assert(points[3].point[5] == -216, 'the cast bar has moved down')
TargetFrame.buffsOnTop = nil
db.points = false part:SetEnabled(true) assert(points[5].point[2] == ComboFrame, "back on the arc of the game")
ComboFrame:LayoutPointsCircle() assert(points[5].point[2] == ComboFrame)
db.points = true

-- Totems: rings in the order of the game's slots, painted again whenever the game updates them
local active = {}
TotemFrame = {totemPool={EnumerateActive=function() local i = 0 return function() i = i + 1 return active[i] end end}, Update=function() end}
local function totem(slot) local b = new(); b.slot, b.Border, b.Icon = slot, new(), new(); return b end
part:ApplyTheme(theme, "SHAMAN", "ELEMENTAL")
assert(p.IconUncharged.art == "game" and power.fill.path == MEDIA .. "Power_SHAMAN_ELEMENTAL.tga")
active = {totem(2), totem(4), totem(7)}
TotemFrame:Update()
local ring = active[1].made[1]
assert(ring.path == MEDIA .. "Totems.tga" and ring.coords[1] == .25 and ring.coords[2] == .5 and active[1].Border.alpha == 0)
assert(active[2].made[1].coords[1] == .75 and #active[3].made == 0 and active[3].Border.alpha == 1)
active[1].slot = 1 TotemFrame:Update() -- the pool hands the button to another totem
assert(#active[1].made == 1 and ring.coords[1] == 0)
part:SetEnabled(false)
assert(not ring.shown and active[1].Border.alpha == 1 and not power.shown)
part:SetEnabled(true) assert(ring.shown and active[1].Border.alpha == 0)
active = {}

-- Shards of a warlock
local count = 7
C_Item = {GetItemCount=function(id) assert(id == 6265) return count end}
part:ApplyTheme(theme, "WARLOCK", "AFFLICTION")
assert(not ring.shown)
local shard = frames[2]
local icon, number = shard.made[1], shard.made[2]
assert(icon.path == MEDIA .. "Point_WARLOCK_AFFLICTION.tga" and icon.coords[1] == 0 and number.text == 7 and shard.events.BAG_UPDATE_DELAYED)
count = 0 shard.scripts.OnEvent() assert(icon.coords[1] == .5 and number.text == 0)
count = c.secret shard.scripts.OnEvent() assert(number.text == 0)
part:ApplyTheme(ns.Neutral, "WARLOCK", "DEFAULT")
assert(not shard.shown and not next(shard.events) and not power.shown)

-- Every class and specialization has its pictures.
dofile_ns = {SayAll=function() end}
assert(loadfile("PythonUI/Core/ClassSpecs.lua"))("PythonUI", dofile_ns)
for class, specs in pairs(dofile_ns.Classes) do
    local keys = {"DEFAULT"}
    for _, spec in ipairs(specs) do keys[#keys + 1] = spec.key end
    for _, key in ipairs(keys) do
        if key ~= "DEFAULT" then there(MEDIA .. "Cast_" .. class .. "_" .. key .. ".tga") end
        there(MEDIA .. "Power_" .. class .. "_" .. key .. ".tga")
        if class == "ROGUE" or class == "DRUID" or class == "WARLOCK" then there(MEDIA .. "Point_" .. class .. "_" .. key .. ".tga") end
    end
end
for _, name in ipairs({"Totems", "RollNeed", "RollGreed"}) do there(MEDIA .. name .. ".tga") end
dofile_ns = nil
for _, name in ipairs(names) do _G[name] = kept[name] end
