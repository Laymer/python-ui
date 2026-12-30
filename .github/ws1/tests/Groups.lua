-- The small frames: party, pet, target of target. Also the focus frame, the questions about a group, options
-- that set others, and the brightness of the whole addon.
local c, ns = ...
local NAMES = [[CreateFrame CreateColor UIParent Enum UnitGUID UnitClass UnitExists UnitIsPlayer UnitIsUnit UnitIsConnected
    UnitIsDeadOrGhost UnitReaction UnitCanAttack UnitPlayerControlled UnitCreatureType UnitClassification UnitIsBossMob CanInspect
    NotifyInspect GetTime GetCVarBool hooksecurefunc EventRegistry EditModeManagerFrame PartyFrame PetFrame TargetFrame FocusFrame
    InspectFrame UnitThreatSituation]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] end

-- Frames that remember what was done to them. An unknown Set... or Clear... does nothing.
local object = {}
local made = {}
local meta = {__index=function(_, key)
    if object[key] then return object[key] end
    if type(key) == "string" and (key:find("^Set") or key:find("^Clear") or key:find("^Enable")) then return function() end end
end}
local function new(parent)
    local t = setmetatable({parent=parent, shown=true, level=parent and parent.level + 1 or 1, scripts={}, textures={}, events={}, points={}}, meta)
    made[#made + 1] = t
    return t
end
function object:CreateTexture() local t = new(self); self.textures[#self.textures + 1] = t; return t end
function object:CreateAnimationGroup() return new(self) end
function object:CreateMaskTexture() self.masks = (self.masks or 0) + 1 return new() end
function object:AddMaskTexture() self.masked = (self.masked or 0) + 1 end
function object:CreateAnimation() return new(self) end
function object:Play() self.playing = true end
function object:Stop() self.playing = false end
function object:IsPlaying() return self.playing or false end
function object:Show() self:SetShown(true) end
function object:Hide() self:SetShown(false) end
function object:SetShown(v)
    assert(type(v) == "boolean")
    local before = self.shown
    self.shown = v
    if v and not before and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function object:IsShown() return self.shown end
function object:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function object:GetParent() return self.parent end
function object:GetFrameLevel() return self.level end
function object:SetFrameLevel(v) assert(v >= 0); self.level = v end
function object:GetSize() return 90, 36 end
function object:GetEffectiveScale() return 1 end
function object:SetSize(w, h) assert(w > 0 and h > 0); self.w, self.h = w, h end
function object:SetPoint(point, _, _, x, y) self.points[point] = {x, y} end
function object:SetTexture(path) self.path = path end
function object:SetDesaturated(v) assert(type(v) == "boolean"); self.gray = v end
function object:SetAlpha(v) self.alpha = v end
function object:SetScript(name, fn) self.scripts[name] = fn end
function object:HookScript(name, fn)
    local before = self.scripts[name]
    self.scripts[name] = before and function(...) before(...) fn(...) end or fn
end
function object:RegisterEvent(event) self.events[event] = true end
function object:RegisterUnitEvent(event, unit) self.events[event] = unit end
CreateFrame = function(_, _, parent) assert(not c.combat, "frame made in combat"); return new(parent) end
CreateColor = function(...) return {...} end
UIParent, Enum = new(), {UITextureSliceMode={Stretched=0}}
local function fire(event, ...)
    for _, f in ipairs(made) do
        local wanted = f.events[event]
        if wanted and (wanted == true or wanted == ...) then f.scripts.OnEvent(f, event, ...) end
    end
end
local clock = 100
local function rounds(n)
    for _ = 1, n do
        local due = c.timers
        c.timers = {}
        clock = clock + 3
        for _, timer in ipairs(due) do timer[2]() end
    end
end

-- The world
local units = {}
local function get(field, default)
    return function(unit)
        local u = units[unit]
        if u and u[field] ~= nil then return u[field] end
        return default
    end
end
UnitExists = function(unit) return units[unit] ~= nil end
UnitGUID, UnitIsPlayer, UnitIsConnected, UnitIsDeadOrGhost = get("guid"), get("player", false), get("online", true), get("dead", false)
UnitClass = function(unit) return "", units[unit] and units[unit].class end
UnitIsUnit = function(a, b) return a == b or units[a] ~= nil and units[a] == units[b] end
UnitReaction, UnitCanAttack, UnitPlayerControlled = get("reaction", 5), function() return false end, get("pet", false)
UnitCreatureType = function(unit) return "", units[unit].kind end
UnitClassification, UnitIsBossMob = get("rank", "normal"), get("boss", false)
local asked = {}
CanInspect, NotifyInspect = get("near", false), function(unit) asked[#asked + 1] = unit end
GetTime = function() return clock end
local pets, editing, callbacks = false, false, {}
GetCVarBool = function(name) assert(name == "showPartyPets"); return pets end
EventRegistry = {RegisterCallback=function(_, event, fn) callbacks[event] = fn end}
EditModeManagerFrame = {IsEditModeActive=function() return editing end}
hooksecurefunc = function() end
local function host(parent) local f = new(parent); f.level = 5; f.shown = false; return f end
PartyFrame, PetFrame, TargetFrame, FocusFrame = new(), host(), new(), new()
TargetFrame.totFrame, FocusFrame.totFrame = host(TargetFrame), host(FocusFrame)
for _, f in ipairs({TargetFrame, FocusFrame}) do f.TargetFrameContainer = new(f) end

local themes, queue, parts = {}, {}, {}
local function theme(name)
    themes[name] = themes[name] or {name=name, colors={accent={1, 0, 0, 1}}, style={smoke=1, speed=1, sway=1, low=.4, high=.8, seconds=3},
        textures={portraitRing=name, frameBorder="border", minimapSmoke="smoke", minimapFlanks="flanks", barSmoke="flow"}}
    return themes[name]
end
local art = setmetatable({Components={Register=function(_, part) parts[part.id] = part end},
    Themes={Get=function(_, class, key) return theme(class .. "/" .. key) end, GetActive=function() return theme("own") end},
}, {__index=ns})
function ns:ReadInspected() return "HOLY" end
function art:RunOutOfCombat(key, fn) if c.combat then queue[key] = fn else fn() end end
local function drain() local due = queue; queue = {}; for _, fn in pairs(due) do fn() end end
for _, file in ipairs({"Util", "Smoke", "Aura", "UnitArt", "MonsterThemes", "UnitThemes", "TargetArt", "SmallArt"}) do
    assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", art)
end
-- All of them can be registered, and choosing a style sets the switches.
local saved = {}
for id, part in pairs(parts) do
    assert(ns.Components:Register(part), id)
    local entry = ns.Components.byID[id]
    entry.db = {}
    for key, option in pairs(entry.keys) do entry.db[key] = option.default end
    saved[id] = entry.db
end
local queued = 0
function ns:QueueRefresh() queued = queued + 1 end
local db = saved.party
assert(db.style == "medium" and db.ring and db.emblem and not db.smoke and saved.pet.style == "slim" and not saved.pet.ring)
ns.Components:Set("party", "style", "full")
assert(db.style == "full" and db.ring and db.emblem and db.smoke and db.glow == nil and db.motion and ns.Components.byID.party.dirty.theme)
ns.Components:Set("party", "style", "slim")
assert(not db.ring and not db.emblem and not db.smoke)
ns.Components:Set("party", "emblem", true)
assert(db.style == "slim" and db.emblem and not db.ring and queued == 3)
assert(not ns.Components:Set("party", "style", "huge") and not saved.pet.emblem)
db.emblem = false

local function start(id)
    local part = parts[id]
    part:OnInitialize(saved[id])
    part:SetScale(1)
    part:SetEnabled(true)
    part:ApplyTheme()
    return part
end
-- The art on a frame: its frame, ring, light, smoke and the box around the bars
local function on(frame)
    for _, f in ipairs(made) do
        if f.parent == frame and #f.textures >= 4 then
            local look = {frame=f}
            for _, t in ipairs(f.textures) do
                if t.path and themes[t.path] then look.ring = t elseif t.path and t.path:find("Halo") then look.halo = t
                elseif t.path == "smoke" then look.smoke = t end
            end
            for _, bars in ipairs(made) do if bars.parent == f and bars.points.BOTTOMRIGHT then look.bars = bars end end
            return look
        end
    end
end

---------------------------------------------------------------------------
-- Party. The game makes its frames only when they are shown for the first time.
---------------------------------------------------------------------------
local party = start("party")
assert(not on(PartyFrame) and callbacks["EditMode.Enter"] and callbacks["EditMode.Exit"])
local members = {}
for i = 1, 4 do members[i] = host(PartyFrame); members[i].layoutIndex = i; PartyFrame["MemberFrame" .. i] = members[i] end
units.player = {guid="me", class="MAGE", player=true}
units.party1 = {guid="p1", class="PRIEST", player=true, near=true}
units.party2 = {guid="p2", class="ROGUE", player=true}
c.combat = true
fire("GROUP_ROSTER_UPDATE") rounds(1)
assert(not on(members[1]))
c.combat = false drain()
for i = 1, 2 do members[i]:Show() end
local first, second = on(members[1]), on(members[2])
assert(first.frame.shown and first.ring.path == "PRIEST/DEFAULT" and second.ring.path == "ROGUE/DEFAULT")
assert(not on(members[3]).frame.shown)
-- Behind Blizzard's own art, around name and bars, slim: no light, it only flashes
assert(first.frame.level == 4 and first.bars.points.TOPLEFT[1] == 28 and first.bars.points.BOTTOMRIGHT[2] == -42.3)
assert(not first.ring.shown and not first.halo.shown and not first.smoke and math.abs(first.halo.w - 81.9) < .5)
-- Asked one after the other, only those nearby, and not again once known
rounds(4)
assert(asked[1] == "party1")
for _, unit in ipairs(asked) do assert(unit == "party1") end
fire("INSPECT_READY", "somebody") fire("INSPECT_READY", c.secret)
fire("INSPECT_READY", "p1")
assert(first.ring.path == "PRIEST/HOLY" and second.ring.path == "ROGUE/DEFAULT")
local count = #asked
rounds(6)
assert(#asked == count)
units.party2.near = true
rounds(20)
assert(#asked == count + 5 and asked[#asked] == "party2") -- no answer: it gives up
c.timers = {}
-- Dead, a ghost or offline: gray. Back again: as before.
for _, field in ipairs({"dead", "online"}) do
    units.party1[field] = field == "dead"
    fire(field == "dead" and "UNIT_HEALTH" or "UNIT_CONNECTION", "party1")
    assert(first.ring.gray and not first.halo.shown and first.frame.alpha == .7 and not second.ring.gray)
    units.party1[field] = nil
    fire("UNIT_HEALTH", "party1")
    assert(not first.ring.gray and first.frame.alpha == 1)
end
-- While raid frames take their place, health costs nothing; back on the screen, the frame knows.
PartyFrame.shown = false
units.party1.dead = true
fire("UNIT_HEALTH", "party1") assert(not first.ring.gray)
PartyFrame.shown = true
fire("UNIT_HEALTH", "party2") assert(not first.ring.gray) -- of somebody else
fire("UNIT_HEALTH", "party1") assert(first.ring.gray)
units.party1.dead = nil
fire("UNIT_HEALTH", "party1") assert(not first.ring.gray)
units.party1.online, units.party1.dead = c.secret, c.secret
fire("UNIT_HEALTH", "party1")
assert(first.frame.shown and not first.ring.gray)
units.party1.online, units.party1.dead = nil, nil
-- Whoever is attacked flashes, in combat too, and nobody else. Slim: also then. At all other times there is no light.
UnitThreatSituation = get("threat")
local function flashing(look) return look.halo.shown and look.halo.alarm() end
for _, look in ipairs({first, second}) do
    local pulse
    for _, t in ipairs(made) do if t.parent == look.halo and not pulse then pulse = t end end
    look.halo.alarm = function() return pulse.playing or false end
end
local function threat(unit, value) units[unit].threat = value fire("UNIT_THREAT_SITUATION_UPDATE", unit) end
c.combat = true
threat("party1", 1) assert(not flashing(first))
threat("party1", 3) assert(flashing(first) and not flashing(second))
threat("party2", 2) threat("party1", 0) assert(not flashing(first) and flashing(second))
threat("party2", c.secret) assert(not flashing(second))
threat("party1", 3)
c.combat = false
party:ApplyTheme()
assert(flashing(first) and not second.halo.shown)
threat("party1", nil) assert(not first.halo.shown and not flashing(first))
threat("party1", 3) assert(flashing(first))
units.party1.dead = true fire("UNIT_HEALTH", "party1") assert(not flashing(first) and not first.halo.shown)
units.party1.dead = nil fire("UNIT_HEALTH", "party1") assert(flashing(first))
db.aggro = false party:ApplyTheme() assert(not flashing(first) and not first.halo.shown)
db.aggro = true party:ApplyTheme() assert(flashing(first))
units.party1.threat = nil fire("PLAYER_REGEN_ENABLED") assert(not flashing(first))
-- In combat too: only our own pictures change.
c.combat = true
units.party1 = {guid="p5", class="WARRIOR", player=true}
fire("GROUP_ROSTER_UPDATE") rounds(1)
assert(first.ring.path == "WARRIOR/DEFAULT")
c.combat = false drain()
-- The game hands a frame another place.
members[1].layoutIndex, members[2].layoutIndex = 2, 1
fire("GROUP_ROSTER_UPDATE") rounds(1)
assert(first.ring.path == "ROGUE/DEFAULT" and second.ring.path == "WARRIOR/DEFAULT")
members[1].layoutIndex, members[2].layoutIndex = 1, 2
-- Whose look
db.whose = "mine" party:ApplyTheme()
assert(first.ring.path == "own" and second.ring.path == "own")
db.whose = "class" ns.Inspect.known.p5 = {key="ARMS", time=clock} party:ApplyTheme()
assert(first.ring.path == "WARRIOR/DEFAULT")
db.whose = "spec" party:ApplyTheme()
assert(first.ring.path == "WARRIOR/ARMS")
-- Full: ring and smoke, smaller next to pets
ns.Components:Set("party", "style", "full") party:ApplyTheme()
local look = on(members[1])
assert(look.ring.shown and look.smoke.shown and math.abs(look.ring.w - 85.7) < .5 and math.abs(look.halo.w - 81.9) < .5 and look.ring.masked == 2 and look.smoke.masked == 1)
pets = true fire("CVAR_UPDATE", "showPartyPets")
assert(math.abs(look.ring.w - 85.7 * .88) < .5)
ns.Components:Set("party", "style", "medium") party:ApplyTheme()
look = on(members[1])
assert(math.abs(look.ring.w - 85.7 * .88) < .5 and look.ring.shown and not look.smoke)
pets = false fire("CVAR_UPDATE", "showPartyPets")
assert(math.abs(look.ring.w - 85.7) < .5)
-- Large art of a specialization: small frames show the compact ring, which ends before the next frame begins.
local arms = theme("WARRIOR/ARMS")
themes.compact = arms -- so that on() finds the ring
arms.textures.portraitSmall, arms.style.ring = "compact", 1.324
party:ApplyTheme()
look = on(members[1])
assert(look.ring.path == "compact" and math.abs(look.ring.w - 85.7 * 1.324 * 288 / 512) < .5)
arms.textures.portraitSmall, arms.style.ring, themes.compact = nil, nil, nil
party:ApplyTheme()
assert(on(members[1]).ring.path == "WARRIOR/ARMS")
-- Alone in the Edit Mode: four examples. Afterwards nothing is left of them.
units.party1, units.party2 = nil, nil
party:ApplyTheme()
for i = 1, 4 do assert(not on(members[i]).frame.shown) end
editing = true callbacks["EditMode.Enter"]() rounds(1)
for i, name in ipairs({"WARRIOR/PROTECTION", "PRIEST/HOLY", "MAGE/FROST", "ROGUE/SUBTLETY"}) do
    assert(on(members[i]).frame.shown and on(members[i]).ring.path == name)
end
units.party1 = {guid="p1", class="PRIEST", player=true}
fire("GROUP_ROSTER_UPDATE") rounds(1)
assert(on(members[1]).ring.path == "PRIEST/HOLY" and on(members[2]).ring.path == "PRIEST/HOLY" and on(members[4]).ring.path == "ROGUE/SUBTLETY")
editing = false callbacks["EditMode.Exit"]() rounds(1)
assert(on(members[1]).frame.shown and not on(members[2]).frame.shown)
party:SetEnabled(false)
assert(not on(members[1]).frame.shown)
fire("UNIT_HEALTH", "party1")
assert(not on(members[1]).frame.shown)
c.timers = {}

---------------------------------------------------------------------------
-- Pet, focus, target of target
---------------------------------------------------------------------------
start("pet")
PetFrame:Show()
units.pet = {guid="pet", dead=false}
local pet = on(PetFrame)
assert(pet.frame.shown and pet.ring.path == "own" and pet.bars.points.TOPLEFT[1] == 27)
units.pet.dead = true fire("UNIT_HEALTH", "pet")
assert(pet.ring.gray)
units.pet.dead = false fire("UNIT_PET", "player")
assert(not pet.ring.gray)

start("targetFrame") start("focusFrame")
assert(not on(TargetFrame).frame.shown and not on(FocusFrame).frame.shown)
units.focus = {guid="f", class="PRIEST", player=true, near=true}
clock = clock + 10
fire("PLAYER_FOCUS_CHANGED")
assert(asked[#asked] == "focus" and not on(FocusFrame).frame.shown) -- no wrong art until the answer
units.target = {guid="t", class="ROGUE", player=true}
fire("PLAYER_TARGET_CHANGED")
assert(on(TargetFrame).frame.shown and on(TargetFrame).ring.path == "ROGUE/DEFAULT" and not on(FocusFrame).frame.shown)
fire("INSPECT_READY", "f")
assert(on(FocusFrame).frame.shown and on(FocusFrame).ring.path == "PRIEST/HOLY" and on(TargetFrame).ring.path == "ROGUE/DEFAULT")
units.focus = nil fire("PLAYER_FOCUS_CHANGED")
assert(not on(FocusFrame).frame.shown and on(TargetFrame).frame.shown)

-- The target of the target makes room for the ornaments, and goes back when they are off.
do
    local small, focus = TargetFrame.totFrame, FocusFrame.totFrame
    local moves = 0
    local function place(frame, host, x, y, scale)
        frame.at = {"TOPRIGHT", host, "BOTTOMRIGHT", x, y}
        frame.GetNumPoints = function() return 1 end
        frame.GetPoint = function(self) return unpack(self.at) end
        frame.SetPoint = function(self, ...) assert(not c.combat, "protected"); self.at = {...}; moves = moves + 1 end
        frame.GetWidth, frame.GetScale = function() return 120 end, function() return scale end
        host.GetWidth, host.GetHeight = function() return 232 end, function() return 100 end
    end
    local function at(frame, x, y) return math.abs(frame.at[4] - x) < .2 and math.abs(frame.at[5] - y) < .2 and frame.at[1] == "TOPRIGHT" and frame.at[3] == "BOTTOMRIGHT" end
    local hooked
    local before = hooksecurefunc
    hooksecurefunc = function(on, name, fn) if name == "SetSmallSize" then hooked = fn end end
    place(small, TargetFrame, 12, 10, 1)
    start("targetFrame")
    assert(at(small, 135, 22) and moves == 1, "left edge at 247, top at 78")
    start("targetFrame") assert(moves == 1, "it is there already")
    parts.targetFrame:SetScale(1.5) assert(at(small, 168.5, 22)) parts.targetFrame:SetScale(1)
    saved.targetFrame.ornament = false start("targetFrame") assert(at(small, 12, 10))
    saved.targetFrame.ornament = true start("targetFrame") assert(at(small, 135, 22))
    saved.targetFrame.room = false start("targetFrame") assert(at(small, 12, 10))
    saved.targetFrame.room = true
    parts.targetFrame:SetEnabled(false) assert(at(small, 12, 10))
    c.combat = true parts.targetFrame:SetEnabled(true) assert(at(small, 12, 10)) c.combat = false drain() assert(at(small, 135, 22))
    small.at = {"CENTER", UIParent, "CENTER", 5, 5} moves = 0 start("targetFrame") assert(moves == 0 and small.at[4] == 5, "another addon")
    -- The small focus frame: 0.75, and the frame below it 1.333 of that.
    FocusFrame.smallSize = true
    place(focus, FocusFrame, 20, 8, 1.333)
    start("focusFrame") assert(at(focus, 120 + 15 / 1.333, 22 / 1.333))
    saved.focusFrame.room = false start("focusFrame") assert(at(focus, 20, 8)) saved.focusFrame.room = true
    FocusFrame.smallSize = nil hooksecurefunc = before
end

start("targetOfTarget")
local tot = TargetFrame.totFrame
units.targettarget = units.player
tot:Show()
assert(on(tot).frame.shown and on(tot).ring.path == "own" and not on(FocusFrame.totFrame).frame.shown)
local tick
for _, f in ipairs(made) do if f.parent == tot and f.scripts.OnUpdate then tick = f end end
units.targettarget = {guid="wolf", kind=1, reaction=2}
tick.scripts.OnUpdate(tick, .1)
assert(on(tot).ring.path == "own")
tick.scripts.OnUpdate(tick, .15)
local function picture() for _, t in ipairs(on(tot).frame.textures) do if t.path and t.path:find("Portrait%a+%.tga") then return t.path end end end
assert(picture():find("Beast"))
units.targettarget = {guid="cat", kind=1, pet=true} -- pets keep Blizzard's look
tick.scripts.OnUpdate(tick, .25)
assert(not on(tot).frame.shown)

---------------------------------------------------------------------------
-- Brightness
---------------------------------------------------------------------------
local Skin, plain = art.Skin, theme("own")
assert(Skin.Style(plain) == plain.style)
ns.character = {}
queued = 0
ns:SetBrightness(.5)
assert(ns.character.brightness == .5 and queued == 1 and ns.Components.byID.pet.dirty.theme)
local dim = Skin.Style(plain)
assert(dim.smoke == .5 and dim.low == .2 and dim.high == .4 and dim.speed == 1 and plain.style.low == .4 and Skin.Style(plain) == dim)
ns:SetBrightness(1.25)
assert(Skin.Style(plain).high == 1 and Skin.Light(1) == 1 and Skin.Light(.4) == .5)
for _, wrong in ipairs({5, "1", .01, .52}) do ns:SetBrightness(wrong) end
assert(ns.brightness == 1.25 and queued == 2)
ns:SetBrightness(1)
assert(Skin.Style(plain) == plain.style)

c.timers = {}
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
