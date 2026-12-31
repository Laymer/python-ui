-- Art around the damage meters and around the bars of the player frame, with its own frame stub.
local c = ...
local function near(a, b) return math.abs(a - b) < 0.01 end

local object = {}
object.__index = object
local function new(parent)
    return setmetatable({parent=parent, shown=true, level=1, scale=1, w=200, h=100, points={}, scripts={}, textures={}}, object)
end
for name in ([[EnableMouse SetBlendMode SetLooping SetSmoothing SetFromAlpha SetToAlpha SetDuration
    SetOrigin SetDegrees SetVertexColor SetDesaturated SetTextureSliceMargins SetTextureSliceMode SetGradient SetAlpha SetAtlas]]):gmatch("%S+") do
    object[name] = function() end
end
function object:CreateTexture(_, _, _, sub) local t = new(self); t.sub = sub; self.textures[#self.textures+1] = t; return t end
function object:SetAllPoints(to) self.all = to end
function object:CreateAnimationGroup() local g = new(self); self.groups = self.groups or {}; table.insert(self.groups, g); return g end
function object:RegisterEvent(event) self.events = self.events or {}; self.events[event] = true end
function object:RegisterUnitEvent(event, unit) self.events = self.events or {}; self.events[event] = unit end
function object:CreateMaskTexture() self.masks = (self.masks or 0) + 1 return new() end
function object:AddMaskTexture() self.masked = (self.masked or 0) + 1 end
function object:CreateAnimation() return new(self) end
function object:Play() self.playing = true end
function object:Stop() self.playing = false end
function object:IsPlaying() return self.playing end
function object:Show() self.shown = true end
function object:Hide() self.shown = false end
function object:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
function object:IsShown() return self.shown end
function object:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function object:GetParent() return self.parent end
function object:SetParent(v) self.parent = v end
function object:SetFrameStrata(v) self.strata = v end
function object:SetFixedFrameStrata(v) self.fixed = v end
function object:SetFrameLevel(v) self.level = v end
function object:GetFrameLevel() return self.level end
function object:SetScale(v) self.scale = v end
function object:GetEffectiveScale() return self.scale end
function object:GetRect() return unpack(self.rect, 1, 4) end
function object:GetSize() return self.w, self.h end
function object:GetHeight() return self.h end
function object:GetWidth() return self.w end
function object:GetAlpha() return self.alpha or 1 end
function object:GetObjectType() return "Texture" end
function object:GetAtlas() return self.atlas end
function object:GetTexCoord() return 0, 0, 0, 1, 1, 0, 1, 1 end
function object:GetTexture() return self.id or self.path end
function object:GetTextureFilePath() return self.path end
function object:SetSize(w, h) assert(w > 0 and h > 0); self.w, self.h = w, h end
function object:GetRegions() return unpack(self.textures) end
function object:SetTexture(path) self.path = path end
function object:SetTexCoord(...) self.coords = {...} end
function object:SetScript(name, fn) self.scripts[name] = fn end
function object:ClearAllPoints() self.points = {} end
function object:SetPoint(point, to, _, x, y) self.points[point] = {x, y, to} end

local kept = {CreateFrame=CreateFrame, CreateColor=CreateColor, UIParent=UIParent, Enum=Enum}
local frames = {}
CreateFrame = function(_, _, parent) local f = new(parent); frames[#frames+1] = f; return f end
CreateColor = function(...) return {...} end
UIParent, Enum = new(), {UITextureSliceMode={Stretched=0}}
local parts = {}
local ns = {Components={}}
function ns.Components:Register(part) parts[part.id] = part end
function ns:RunOutOfCombat(_, fn) fn() end
for _, file in ipairs({"Util", "Smoke", "Aura", "BarWrap", "UnitArt", "Portrait", "Meters"}) do
    assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns)
end
local theme = {colors={accent={1, 0, 0, 1}}, textures={}}
for _, key in ipairs({"frameBorder", "barSmoke", "minimapFlanks", "minimapSmoke", "portraitRing", "portraitDress"}) do theme.textures[key] = key end
local function start(part, extra)
    local db = {}
    for key, value in pairs(part.defaults) do db[key] = value end
    part:OnInitialize(db)
    part:SetScale(1)
    part:SetEnabled(true)
    part:ApplyTheme(theme)
    return db
end
-- An aura: the only frames of ours that follow their own size and carry a border.
local function auras(parent)
    local list = {}
    for _, f in ipairs(frames) do
        if f.scripts.OnSizeChanged and f:IsVisible() and (not parent or f.parent == parent) then list[#list+1] = f end
    end
    return list
end
local function has(frame, path)
    for _, f in ipairs(frames) do
        if f.parent == frame then
            for _, t in ipairs(f.textures) do if t.shown and t.path == path then return true, f end end
        end
    end
    return false
end

-- Meters: no window yet, none is needed.
local meters = parts.meters
local db = start(meters)
assert(#auras() == 0)
local watcher
for _, f in ipairs(frames) do if f.scripts.OnUpdate and not f.parent then watcher = f end end
local function look() watcher.scripts.OnUpdate(watcher, 1) end

local function window(x, y, w, h)
    local f = new(UIParent)
    f.rect = {x, y, w, h}
    return f
end
-- Details!: its title lies above the rows, or below them with the status bar.
local details = window(100, 100, 200, 120)
details.instance = {toolbar_side=1, show_statusbar=false}
details.titleBar = new(details)
details.titleBar.h = 20
DetailsBaseFrame1 = details
look()
local art = auras(details)
assert(#art == 1 and art[1].strata == "BACKGROUND" and art[1].fixed)
assert(near(art[1].points.TOPLEFT[1], -2.5) and near(art[1].points.TOPLEFT[2], 22.5) and near(art[1].points.BOTTOMRIGHT[2], -2.5))
assert(has(art[1], "frameBorder") and has(art[1], "minimapFlanks"))
details.instance = {toolbar_side=2, show_statusbar=true}
look()
assert(near(art[1].points.TOPLEFT[2], 2.5) and near(art[1].points.BOTTOMRIGHT[2], -36.5))
details.instance = {toolbar_side=1}
look()

-- Two windows side by side share one frame. One far away gets its own.
DetailsBaseFrame2 = window(302, 100, 200, 120)
DetailsBaseFrame2.instance = {toolbar_side=1}
DamageMeterSessionWindow1 = window(900, 100, 400, 200)
DamageMeterSessionWindow1.MinimizeContainer = new(DamageMeterSessionWindow1)
DamageMeterSessionWindow1.Header = new(DamageMeterSessionWindow1)
DamageMeterSessionWindow1.Header.rect = {900, 268, 400, 32}
look()
assert(#auras() == 2 and #auras(details) == 1 and near(art[1].points.BOTTOMRIGHT[1], 204.5))
local game = auras(DamageMeterSessionWindow1)[1]
assert(game.points.TOPLEFT[3] == DamageMeterSessionWindow1)
-- Folded to its title.
DamageMeterSessionWindow1.MinimizeContainer.shown = false
look()
assert(game.points.TOPLEFT[3] == DamageMeterSessionWindow1.Header)
-- A place that may not be read, a closed window.
DamageMeterSessionWindow1.Header.rect = {c.secret, c.secret, c.secret, c.secret}
DetailsBaseFrame2.shown = false
look()
assert(#auras() == 1 and near(art[1].points.BOTTOMRIGHT[1], 2.5))
-- Nothing moves: nothing is laid out again.
local count = 0
art[1].ClearAllPoints = function(self) count = count + 1; self.points = {} end
look() look()
assert(count == 0)
db.emblems = false
meters:ApplyTheme(theme)
assert(count == 1 and has(art[1], "frameBorder") and not has(art[1], "minimapFlanks"))

-- Thicker art: the frame, the emblems and the smoke grow, and it covers no more of the window.
local function flank() for _, f in ipairs(frames) do if f.parent == art[1] then for _, t in ipairs(f.textures) do if t.path == "minimapFlanks" then return t end end end end end
db.emblems = true
meters:SetScale(1.5)
local _, thick = has(art[1], "frameBorder")
assert(near(thick.points.TOPLEFT[1], -18) and near(thick.textures[1].w, 28.8) and near(flank().w, 69))
assert(near(art[1].points.TOPLEFT[1], -4.3) and near(art[1].points.BOTTOMRIGHT[1], 4.3))
meters:SetScale(1)
assert(near(art[1].points.TOPLEFT[1], -2.5) and near(thick.textures[1].w, 19.2) and near(flank().w, 46))
local function smoke() for _, t in ipairs(art[1].textures) do if t.shown and t.path == "barSmoke" then return true end end return false end
assert(smoke())
db.smoke = false
meters:ApplyTheme(theme)
assert(not smoke() and has(art[1], "frameBorder"))
db.smoke, db.emblems = true, false
meters:ApplyTheme(theme)

-- The rim of some themes lies further out: the frame moves in, so that it still touches the window.
local _, holder = has(art[1], "frameBorder")
assert(near(holder.points.TOPLEFT[1], -12) and holder.scale == 1)
-- Eight pieces from the picture, without the middle. Nothing is sliced by the game.
assert(#holder.textures == 8)
local corners, area = 0, 0
for _, t in ipairs(holder.textures) do
    area = area + (t.coords[2] - t.coords[1]) * (t.coords[4] - t.coords[3])
    if t.points.TOPLEFT and t.points.BOTTOMRIGHT then
        assert(t.points.TOPLEFT[3] ~= t.points.BOTTOMRIGHT[3])
    else
        corners = corners + 1
        assert(near(t.w, 19.2) and near(t.h, 19.2))
    end
end
assert(corners == 4 and near(area, 1 - .625 * .625))
theme.style = {smoke=1, speed=1, sway=1, low=.3, high=.5, seconds=3, rim=15}
meters:ApplyTheme(theme)
assert(near(holder.points.TOPLEFT[1], -6) and near(holder.points.BOTTOMRIGHT[1], 6))
theme.style = nil
meters:SetEnabled(false)
assert(#auras() == 0 and not watcher.shown)
meters:SetEnabled(true)
assert(#auras() == 1)
meters:ApplyTheme({colors={}, textures={}}) -- no theme of ours
assert(#auras() == 0)
DetailsBaseFrame1, DetailsBaseFrame2, DamageMeterSessionWindow1 = nil, nil, nil

-- The player frame: the art joins the portrait and lies behind the name and the bars.
PlayerFrame = new(UIParent)
PlayerFrame.level = 5
PlayerFrame.PlayerFrameContainer = new(PlayerFrame)
PlayerFrame.PlayerFrameContainer.level = 6
db = start(parts.portrait)
local own
for _, f in ipairs(frames) do if f.parent == PlayerFrame then own = f end end
local bars = auras(own)[1]
assert(bars and bars.strata == "BACKGROUND" and has(bars, "frameBorder") and has(bars, "minimapFlanks"))
assert(bars.points.TOPLEFT[1] < 87 and bars.points.BOTTOMRIGHT[1] > 211) -- around both bars
db.bars = false
parts.portrait:ApplyTheme(theme)
assert(#auras(own) == 0 and own.shown)

-- A dragon of Mytikas wears the decorations of the spec, any other one keeps the emblem.
local container = PlayerFrame.PlayerFrameContainer
local function look()
    own.scripts.OnUpdate(own, 1)
    local dress, emblem, outline = nil, false, 0
    for _, f in ipairs(frames) do
        if f:IsVisible() then
            for _, t in ipairs(f.textures) do
                if t.shown and t.path == "portraitDress" then dress = t end
                if t.shown and t.path == "minimapFlanks" and f.level == container.level + 1 then emblem = true end
                if t.shown and t.path == "dragon" then outline = outline + 1 end
            end
        end
    end
    local ring
    for _, t in ipairs(own.textures) do if t.path == theme.textures.portraitRing then ring = t end end
    assert(ring.shown == db.ornament and near(ring.w, 136 * (outline > 0 and 1.27 or dress and (db.ornament and 1.12 or 1.06) or ring.w / 136)))
    -- The light: round and behind the ring, or in the shape of a decorated dragon.
    local light
    for _, t in ipairs(own.textures) do if t.path and t.groups and #t.groups > 0 and (t.path:find("Halo") or t.path:find("DragonGlow")) then assert(not light) light = t end end
    local shade
    for _, t in ipairs(own.textures) do if t ~= light and t.shown and t.path and t.path:find("DragonGlow") then assert(not shade) shade = t end end
    assert((shade ~= nil) == (dress ~= nil and db.ornament), "a shadow on the ornaments only")
    if shade then assert(near(shade.w, 184) and near(shade.points.TOPLEFT[1], -28) and near(shade.points.TOPLEFT[2], 26.5)) end
    if dress and not db.ornament then
        local at = light.points.TOPLEFT
        assert(light.path:find("DragonGlow") and near(light.w, 184) and near(light.h, 184) and not light.points.CENTER)
        assert(near(at[1], -28) and near(at[2], 28) and at[3] == dress.points.TOPLEFT[3])
    else
        assert(light.path:find("Halo") and near(light.w / ring.w, 130 / 136) and light.points.CENTER[1] == 54 and not light.points.TOPLEFT)
    end
    return dress, emblem, outline
end

-- There is no steady light. It flashes only while a creature is attacking the player.
local status
UnitThreatSituation = function(unit) assert(unit == "player"); return status end
local function flashing()
    local on
    for _, t in ipairs(own.textures) do
        if t.path and t.groups and #t.groups > 0 and (t.path:find("Halo") or t.path:find("DragonGlow")) then on = t.groups[1].playing or false end
    end
    return on
end
local function threat(value, event)
    event = event or "UNIT_THREAT_SITUATION_UPDATE"
    assert(own.events[event])
    status = value
    own.scripts.OnEvent(own, event, "player")
    return flashing()
end
assert(db.motion and db.aggro and flashing() == false)
assert(not threat(0) and not threat(1) and threat(2) and threat(3) and not threat(nil))
assert(threat(3))
parts.portrait:ApplyTheme(theme)
assert(flashing(), "new art must not end the flash")
assert(not threat(nil, "PLAYER_REGEN_ENABLED") and not threat(c.secret))
db.motion = false -- a warning, not an ornament
parts.portrait:ApplyTheme(theme)
assert(threat(3))
db.motion, db.aggro = true, false
parts.portrait:ApplyTheme(theme)
assert(not flashing() and not threat(3))
db.aggro, status = true, nil
parts.portrait:ApplyTheme(theme)
UnitThreatSituation = nil

local function dragon(path, w, h)
    local t = container:CreateTexture()
    t.path, t.w, t.h = path, w, h
    return t
end
local dress, emblem = look()
assert(not dress and not emblem) -- no dragon, no decorations
local gold = dragon("Interface\\AddOns\\Mytikas\\Media\\rank-dragon-gold", 128, 128)
dress, emblem = look()
assert(dress and not emblem and dress.w == 128 and dress.h == 128)
assert(near(dress.points.TOPLEFT[1], -14) and near(dress.points.TOPLEFT[2], 14) and dress.points.TOPLEFT[3] == gold)
gold.shown = false -- another rank
local red = dragon("Interface/AddOns/Mytikas/Media/rank-dragon-red.tga", 128, 128)
dress = look()
assert(dress and dress.points.TOPLEFT[3] == red)
db.ornament = false
parts.portrait:ApplyTheme(theme)
assert(look()) -- the light has the shape of the dragon
db.ornament = true
parts.portrait:ApplyTheme(theme)
-- The crest and the boss of a specialization's frame lie over the dragon: its ring once more, in front, and a shadow.
local function clasp()
    look()
    local ring, shade
    for _, f in ipairs(frames) do
        if f:IsVisible() and f.level == container.level + 1 then
            for _, t in ipairs(f.textures) do
                if t.shown and t.path == "M/PortraitRing20.tga" then ring = t end
                if t.shown and t.path == "M/PortraitClasp20.tga" then shade = t end
            end
        end
    end
    assert((ring == nil) == (shade == nil))
    return ring, shade
end
assert(not clasp())
theme.textures.portraitRing, theme.textures.minimapCrest = "M/PortraitRing20.tga", "crest"
parts.portrait:ApplyTheme(theme)
local over, under = clasp()
assert(over.all.path == over.path and over.all ~= over and over.masked == 2 and over.sub > under.sub and under.masked == 1)
db.ornament = false parts.portrait:ApplyTheme(theme) assert(not clasp())
db.ornament = true parts.portrait:ApplyTheme(theme) assert(clasp())
red.shown = false assert(not clasp()) red.shown = true assert(clasp())
theme.textures.minimapCrest = nil parts.portrait:ApplyTheme(theme) assert(not clasp()) -- a look without a specialization
theme.textures.portraitRing = "portraitRing" parts.portrait:ApplyTheme(theme)
assert(look())
db.dress = false
parts.portrait:ApplyTheme(theme)
dress, emblem = look()
assert(not dress and emblem) -- as before
db.dress, db.dragon = true, false
parts.portrait:ApplyTheme(theme)
dress, emblem = look()
assert(dress and not emblem)
db.dragon = true
red.path = nil -- the client only knows a number
red.id = 123
parts.portrait:ApplyTheme(theme)
assert(not look())
Mytikas = {}
parts.portrait:ApplyTheme(theme)
assert(look())
red.atlas = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged"
parts.portrait:ApplyTheme(theme)
assert(not look())
red.shown = false
local other = dragon("dragon", 100, 95)
dress, emblem = look()
assert(not dress and emblem and select(3, look()) == 8) -- the outline
other.shown = false
dress, emblem = look()
assert(not dress and not emblem)
Mytikas = nil
PlayerFrame = nil
for name, value in pairs(kept) do _G[name] = value end
