-- Another player's specialization, and the target frame that wears its art.
local c, ns = ...
local kept = {C_Traits=C_Traits, UnitGUID=UnitGUID, UnitClass=UnitClass, CreateFrame=CreateFrame, Constants=Constants, Enum=Enum, CreateColor=CreateColor, UIParent=UIParent}
local class = ns.Classes.ROGUE

-- Three trees side by side, 5 columns each.
local spent, tree, valid = {5, 11, 35}, class.tree, true
Constants = {TraitConsts={INSPECT_TRAIT_CONFIG_ID=-1}}
local function use(shape)
    C_Traits = {
        HasValidInspectData=function() return valid end,
        GetConfigInfo=function(id) assert(id == -1); return {ID=id, treeIDs={tree}} end,
        GetTreeNodes=function() local t = {} for i = 1, 15 do t[i] = i end return t end,
        GetNodeInfo=function(_, i)
            local block, column = math.floor((i - 1) / 5), (i - 1) % 5
            local group = shape == "groups" and class[3 - block].group or shape == "hidden" and c.secret or nil
            return {groupIDs=group and {5, group}, posX=shape == "one" and i * 450 or 1020 + block * 4000 + column * 450, activeRank=column == 1 and spent[block + 1] or 0, ranksPurchased=shape == "secret" and c.secret or 0}
        end,
    }
end
use()
assert(ns:ReadInspected("ROGUE") == class[3].key)
-- The group of a talent counts more than its place, and a hidden group falls back on the place.
use("groups") assert(ns:ReadInspected("ROGUE") == class[1].key)
use("hidden") assert(ns:ReadInspected("ROGUE") == class[3].key)
use()
spent = {31, 20, 0}
assert(ns:ReadInspected("ROGUE") == class[1].key)
spent = {20, 20, 11}
assert(ns:ReadInspected("ROGUE") == "DEFAULT")
spent = {0, 0, 0}
assert(ns:ReadInspected("ROGUE") == "DEFAULT")
spent = {5, 11, 35}
valid = false
assert(not ns:ReadInspected("ROGUE"))
valid, tree = true, -5
assert(not ns:ReadInspected("ROGUE"))
tree = class.tree
use("one") assert(not ns:ReadInspected("ROGUE"))
use("secret") assert(not ns:ReadInspected("ROGUE"))
assert(not ns:ReadInspected("DEATHKNIGHT") and not ns:ReadInspected(nil))
use()

local object = {}
object.__index = object
local function new(parent) return setmetatable({parent=parent, shown=true, level=1, points={}, scripts={}, textures={}}, object) end
for name in ([[EnableMouse SetAllPoints SetBlendMode SetLooping SetSmoothing SetFromAlpha SetToAlpha SetDuration SetOrigin
    SetDegrees SetVertexColor SetTextureSliceMargins SetTextureSliceMode SetGradient SetAlpha RegisterEvent SetFrameStrata]]):gmatch("%S+") do
    object[name] = function() end
end
function object:SetVertexColor(...) self.color = {...} end
function object:CreateMaskTexture() self.masks = (self.masks or 0) + 1 return setmetatable({points={}}, object) end
function object:AddMaskTexture() self.masked = (self.masked or 0) + 1 end
function object:CreateTexture() local t = new(self); self.textures[#self.textures+1] = t; return t end
function object:CreateAnimationGroup() local g = new(self); self.pulse = self.pulse or g; return g end
function object:CreateAnimation() return new(self) end
function object:Play() self.playing = true end
function object:Stop() self.playing = false end
function object:IsPlaying() return self.playing end
function object:Show() self.shown = true end
function object:SetDesaturated() end
function object:SetAtlas(atlas) self.atlas = atlas end
function object:GetAtlas() return self.atlas end
function object:GetTexCoord() return 0, 1, 0, 1 end
function object:Hide() self.shown = false end
function object:SetShown(v) assert(type(v) == "boolean"); self.shown = v end
function object:IsShown() return self.shown end
function object:IsVisible() return self.shown end
function object:GetParent() return self.parent end
function object:SetFrameLevel(v) self.level = v end
function object:GetFrameLevel() return self.level end
function object:SetScale() end
function object:GetEffectiveScale() return 1 end
function object:GetRect() return 0, 0, 150, 53 end
function object:GetSize() return 150, 53 end
function object:SetSize(w, h) assert(w > 0 and h > 0); self.w, self.h = w, h end
function object:SetTexture(path) self.path = path end
function object:SetTexCoord(...) self.coords = {...} end
function object:SetScript(name, fn) self.scripts[name] = fn end
function object:HookScript(name, fn) self.scripts[name] = fn end
function object:ClearAllPoints() self.points = {} end
function object:SetPoint(point, to, _, x, y) self.points[point] = {x, y, to} end
local made = {}
CreateFrame = function(_, _, parent) assert(not c.combat, "frame made in combat"); local f = new(parent); made[#made+1] = f; return f end
CreateColor = function(...) return {...} end
UIParent, Enum = new(), {UITextureSliceMode={Stretched=0}}

-- The world: who is targeted, who can be inspected
local unit, asked = {}, 0
local clock = 100
GetTime = function() return clock end
UnitGUID = function() return unit.guid end
UnitClass = function() return "", unit.class end
UnitIsPlayer = function() return unit.player end
UnitIsUnit = function(a, b) if b == "player" then return unit.own or false end return a == b end
CanInspect = function() return unit.near or false end
NotifyInspect = function() asked = asked + 1 end
TargetFrame = new()
TargetFrame.TargetFrameContainer = new(TargetFrame)
local dragon = new(TargetFrame)
dragon.shown, dragon.atlas = false, "gold"
TargetFrame.TargetFrameContainer.BossPortraitFrameTexture = dragon
local hooks = {}
TargetFrame.CheckClassification, TargetFrame.CheckFaction = function() end, function() end
hooksecurefunc = function(on, name, fn) assert(on == TargetFrame); hooks[name] = fn end
UnitExists = function() return unit.guid ~= nil end
UnitCanAttack = function(a, b) assert(a == "player" and b == "target"); return unit.fight or false end
UnitPlayerControlled = function() return unit.pet or false end
UnitReaction = function(a, b) assert(a == "target" and b == "player"); return unit.reaction end
UnitCreatureType = function() return "Localized", unit.kind end
UnitClassification = function() return unit.rank or "normal" end
UnitIsBossMob = function() return unit.boss or false end

local parts, queue = {}, {}
local themes = {}
for _, key in ipairs({"DEFAULT", "ASSASSINATION", "COMBAT", "SUBTLETY"}) do
    themes[key] = {name=key, colors={accent={1, 0, 0, 1}}, textures={portraitRing=key, frameBorder="b" .. key, minimapSmoke="s", minimapFlanks="f", barSmoke="s"}}
end
local own = {name="own", colors=themes.DEFAULT.colors, textures={portraitRing="own"}}
local art = setmetatable({Components={Register=function(_, part) parts[part.id] = part end}, Classes=ns.Classes,
    Inspect=setmetatable({known={}}, {__index=ns.Inspect}),
    Themes={Get=function(_, token, key) assert(token == "ROGUE"); return themes[key] end, GetActive=function() return own, "ROGUE", "COMBAT" end},
}, {__index=ns})
ns.Inspect.known = art.Inspect.known
function art:RunOutOfCombat(key, fn) if c.combat then queue[key] = fn else fn() end end
for _, file in ipairs({"Util", "Smoke", "Aura", "UnitArt", "MonsterThemes", "UnitThemes", "TargetArt"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", art) end
local part = parts.targetFrame
local db = {}
for key, value in pairs(part.defaults) do db[key] = value end
part:OnInitialize(db)
part:SetScale(1)
part:SetEnabled(true)
part:ApplyTheme(own)
local frame, events
for _, f in ipairs(made) do
    if f.parent == TargetFrame then frame = f end
    if f.scripts.OnEvent then events = f end
end
assert(frame and events and not frame.shown)
local function ring() for _, t in ipairs(frame.textures) do if t.path and (themes[t.path] or t.path == "own") then return t end end end
-- Runs what is due now, for some rounds. Returns how many timers are left.
local function rounds(n)
    for _ = 1, n do
        local due = c.timers
        c.timers = {}
        for _, timer in ipairs(due) do timer[2]() end
    end
    return #c.timers
end
local function target(who)
    unit = who
    clock = clock + 10
    events.scripts.OnEvent(events, "PLAYER_TARGET_CHANGED")
end

-- A player out of reach shows the art of the class, also in combat. It is looked at again,
-- in case that player comes closer.
c.combat = true
target({guid="a", class="ROGUE", player=true})
assert(frame.shown and ring().path == "DEFAULT" and ring().coords[1] == 1)
assert(ring().points.CENTER[1] == 181.25 and ring().points.CENTER[2] == -50)
assert(rounds(9) == 1 and asked == 0)
-- Close by: asked at once and only once, answered, remembered. No wrong art until the answer is there.
target({guid="b", class="ROGUE", player=true, near=true})
assert(asked == 1 and not frame.shown)
events.scripts.OnEvent(events, "INSPECT_READY", "a") -- somebody else's answer
events.scripts.OnEvent(events, "INSPECT_READY", c.secret)
assert(not frame.shown)
events.scripts.OnEvent(events, "INSPECT_READY", "b")
assert(frame.shown and ring().path == class[3].key)
rounds(3)
assert(asked == 1)
target({guid="b", class="ROGUE", player=true, near=true})
assert(frame.shown and ring().path == class[3].key)
rounds(3)
assert(asked == 1)
-- The player's own inspection is left alone.
InspectFrame = new()
target({guid="d", class="ROGUE", player=true, near=true})
assert(frame.shown and ring().path == "DEFAULT" and rounds(9) == 1 and asked == 1)
InspectFrame = nil
-- No answer: the art of the class after a moment, a few questions, then silence.
target({guid="e", class="ROGUE", player=true, near=true})
assert(asked == 2 and not frame.shown)
rounds(1)
assert(frame.shown and ring().path == "DEFAULT")
assert(rounds(9) == 0 and asked == 6)
-- Running through targets: the game is not asked again right away, and a new target makes the question void.
target({guid="g", class="ROGUE", player=true, near=true})
assert(asked == 7)
clock = clock - 10
target({guid="h", class="ROGUE", player=true, near=true})
assert(asked == 7 and not frame.shown)
target({guid="b", class="ROGUE", player=true, near=true})
rounds(3)
assert(asked == 7)

-- A player who is attacked flashes, a creature does not.
local status
UnitThreatSituation = function(who) assert(who == "target") return status end
local pulse
for _, t in ipairs(frame.textures) do if t.path and t.path:find("Halo") then pulse = t.pulse end end
local function threat(value) status = value frame.scripts.OnEvent(frame, "UNIT_THREAT_SITUATION_UPDATE", "target") return pulse.playing or false end
assert(pulse and not threat(1) and threat(2) and threat(3) and not threat(c.secret) and threat(3))
target({guid="wolf", kind=1, reaction=2, player=false, fight=true})
assert(not pulse.playing and not threat(3))
target({guid="b", class="ROGUE", player=true, near=true})
assert(pulse.playing)
db.aggro = false assert(not threat(3))
db.aggro = true assert(threat(3) and not threat(nil))
UnitThreatSituation = nil

-- An enemy that cannot be inspected gives the specialization away: by spells and by buffs of its own.
local oldSpell, oldAuras, oldSecrets = C_Spell, C_UnitAuras, C_Secrets
local spells = {[14177]="Cold Blood", [14278]="Ghostly Strike", [16511]="Hemorrhage", [17348]="Hemorrhage", [13877]="Blade Flurry", [12294]="Mortal Strike", [1752]="Sinister Strike"}
C_Spell = {GetSpellName=function(id) return spells[id] end}
C_Secrets = nil
local buffs = {}
C_UnitAuras = {GetAuraDataByIndex=function(who, i, filter) assert(who == "target" and filter == "HELPFUL"); return buffs[i] end}
local function cast(who, id) events.scripts.OnEvent(events, "UNIT_SPELLCAST_SUCCEEDED", who, "cast", id) end
target({guid="foe", class="ROGUE", player=true})
assert(ring().path == "DEFAULT")
for _, id in ipairs({1752, 12294, 999}) do cast("target", id) end -- for all, of another class, unknown
cast("target", c.secret) cast(c.secret, 14177)
assert(ring().path == "DEFAULT")
cast("target", 14177)
assert(ring().path == "ASSASSINATION")
cast("target", 17348) -- a higher rank of a deeper talent
assert(ring().path == "SUBTLETY")
cast("target", 14177)
assert(ring().path == "SUBTLETY")
cast("target", 13877) -- as deep in another tree: nobody can tell
assert(ring().path == "DEFAULT")
unit = {guid="other", class="ROGUE", player=true}
cast("nameplate1", 16511) -- somebody else: remembered for later
assert(ring().path == "DEFAULT")
target({guid="other", class="ROGUE", player=true})
assert(ring().path == "SUBTLETY")
unit.player = false
cast("target", 13877)
assert(art.Inspect.seen.other.COMBAT == nil)
buffs = {{spellId=c.secret}, {spellId=13877, sourceUnit="party1"}, {spellId=1752, sourceUnit="target"}}
target({guid="calm", class="ROGUE", player=true})
assert(ring().path == "DEFAULT")
buffs[4] = {spellId=13877, sourceUnit="target"}
target({guid="calm", class="ROGUE", player=true})
assert(ring().path == "COMBAT")
buffs = {c.secret}
target({guid="b", class="ROGUE", player=true})
cast("target", 13877) -- an inspection knows better
assert(ring().path == class[3].key)
C_UnitAuras.GetAuraDataByIndex = function() error("restricted") end
target({guid="b", class="ROGUE", player=true})
C_Spell, C_UnitAuras, C_Secrets = oldSpell, oldAuras, oldSecrets
c.combat = false
-- Creatures and characters of the game wear the look of their type, also in combat. Pets keep Blizzard's.
local function look() return ring() and ring().shown and ring().path:match("Monsters\\(%w+)\\PortraitRing") end
ring = function() for _, t in ipairs(frame.textures) do if t.coords and t.coords[1] == 1 and t.coords[2] == 0 and t.path and not t.path:find("Smoke") and t.path ~= "s" then return t end end end
local function monster(who)
    who.guid, who.player, who.fight = who.guid or "m", false, who.fight == nil or who.fight
    target(who)
    return frame.shown and look()
end
c.combat = true
for id, name in ipairs({"Beast", "Dragonkin", "Demon", "Elemental", "Giant", "Undead", "Humanoid", "Critter", "Mechanical", "Default", "Default"}) do
    assert(monster({kind=id, reaction=2}) == name, name)
end
assert(monster({kind=c.secret, reaction=2}) == "Default" and monster({kind=1, reaction=c.secret}) == "Beast")
local function light() for _, t in ipairs(frame.textures) do if t.path and t.path:find("Halo") then return t.color end end end
assert(monster({kind=1, reaction=2}) == "Beast")
local red = light()
assert(monster({kind=1, reaction=4}) == "Beast" and light()[3] == 0.28 and light()[1] ~= red[2])
assert(monster({kind=7, reaction=4}) == "Neutral" and monster({kind=8, reaction=4}) == "Critter")
unit.reaction = 2 -- it has been attacked
hooks.CheckFaction()
assert(look() == "Critter")
-- Friendly ones: the goblin on the wharf, a guard, a horse. Their light is green, amber for neutral ones.
assert(monster({kind=7, reaction=4, fight=false}) == "Neutral" and light()[1] == 1 and light()[3] == 0.28)
assert(monster({kind=7, reaction=5, fight=false}) == "Neutral" and light()[2] == 0.92)
assert(monster({kind=1, reaction=8, fight=false}) == "Beast" and light()[2] == 0.92)
assert(monster({kind=8, reaction=5, fight=false}) == "Critter" and monster({kind=10, reaction=5, fight=false}) == "Default")
assert(monster({kind=7, fight=false}) == "Neutral" and monster({kind=7, reaction=2, fight=false}) == "Humanoid")
assert(monster({kind=7, fight=c.secret, reaction=c.secret}) == "Humanoid")
assert(not monster({kind=1, reaction=2, pet=true}) and not monster({kind=1, reaction=5, fight=false, pet=true}))
-- The dragon: outlined by rank, and the art grows around it.
local rim for _, f in ipairs(made) do if f.parent == frame and #f.textures == 8 then rim = f end end
local size
local function rank(who)
    who.kind, who.reaction = 7, 2
    monster(who)
    size = ring().w
    return rim.shown and rim.textures[1].color
end
assert(not rank({}))
local plain = size
-- The smallest creatures have no mana bar: the frame ends below their health.
local box for _, f in ipairs(made) do if f.parent == frame and f.points.BOTTOMRIGHT then box = f end end
assert(box.points.BOTTOMRIGHT[2] == -75.3)
rank({rank="minus"})
assert(box.points.BOTTOMRIGHT[2] == -55.3 and box.points.TOPLEFT[2] == -22.6)
rank({rank=c.secret})
assert(box.points.BOTTOMRIGHT[2] == -75.3)
dragon.shown = true
assert(rank({rank="rare"})[3] == 1 and rim.textures[1].atlas == "gold" and math.abs(size / plain - 1.27) < 0.001)
assert(rank({rank="rareelite"})[3] == 1 and rank({rank="elite"})[3] == 0.2 and rank({rank="elite", boss=true})[2] == 0.14)
assert(rank({rank="worldboss"})[2] == 0.14 and not rank({rank=c.secret}))
db.dragon = false
assert(not rank({rank="elite"}) and size > plain)
db.dragon = true
-- Blizzard shows and hides its dragon after the event.
dragon.shown = false
rank({rank="elite"})
assert(size == plain)
dragon.shown = true
hooks.CheckClassification()
assert(rim.shown and ring().w > plain)
target({guid="b", class="ROGUE", player=true})
dragon.shown = false
hooks.CheckClassification()
assert(not rim.shown and math.abs(ring().w * 1.324 - plain) < 0.01) -- the art of an enemy reaches further out
c.combat = false
db.monsters = false
assert(not monster({kind=1, reaction=2}))
db.monsters = true
-- Nobody and unreadable players keep Blizzard's look. Oneself wears the own theme.
target({}) assert(not frame.shown)
target({guid="b", class="ROGUE", player=c.secret}) assert(not frame.shown)
-- An enemy in a battleground: the game hides the class, but draws with it. Only a texture may take such a text.
do
    local oldIs, known = issecretvalue, setmetatable({}, {__mode="k"})
    local meta = {__eq=function() error("compared") end, __index=function() error("read") end, __len=function() error("read") end}
    local function secret(text) local s = newproxy(true) local m = getmetatable(s) for k, v in pairs(meta) do m[k] = v end
        m.__concat = function(a, b) return secret((known[a] or a) .. (known[b] or b)) end known[s] = text return s end
    issecretvalue = function(v) return type(v) == "userdata" and known[v] ~= nil or oldIs(v) end
    C_ClassColor = {GetClassColor=function(v) assert(known[v]); return {r=secret("r"), g=secret("g"), b=secret("b")} end}
    c.combat = true
    local function drawn(class)
        local n, halo = 0
        for _, f in ipairs(made) do for _, t in ipairs(f.textures) do
            local path = known[t.path]
            if path then assert(path:find("Media\\" .. class .. "\\Default\\%w+%.tga$"), path); n = n + 1 end
            if f == frame and type(t.path) == "string" and t.path:find("Halo") then halo = t end
        end end
        return n, known[halo.color[1]]
    end
    local hidden = secret("SHAMAN")
    target({guid=secret("guid"), class=hidden, player=true})
    local n, light = drawn("SHAMAN")
    assert(frame.shown and n >= 11 and light == "r", n) -- the ring, two smokes and the eight pieces of the border at least
    target({guid=secret("guid"), class=secret("MAGE"), player=true})
    assert(drawn("MAGE") == n)
    -- Somebody else: nothing of it stays.
    target({guid="wolf", kind=1, reaction=2, player=false, fight=true})
    n, light = drawn("MAGE") assert(n == 0 and not light and look() == "Beast")
    target({guid="b", class="ROGUE", player=true})
    n, light = drawn("MAGE") assert(n == 0 and not light and ring().path == class[3].key)
    -- A game that does not even draw with it: the plain look of an enemy, no error.
    target({guid=c.secret, class=c.secret, player=true}) assert(frame.shown and look() == "Humanoid")
    C_ClassColor, issecretvalue, c.combat = nil, oldIs, false
end
target({guid=c.secret, class="ROGUE", player=true}) assert(frame.shown and ring().path == "DEFAULT")
target({guid="player1", class="ROGUE", player=true, own=true}) assert(frame.shown and ring().path == "own")
rounds(3)
assert(asked == 7)
target({guid="b", class="ROGUE", player=true})
db.ornament = false
part:ApplyTheme(own)
assert(not ring().shown)
part:SetEnabled(false) assert(not frame.shown)
part:SetEnabled(true) assert(frame.shown)
c.timers = {}
for name in ("UnitExists UnitCanAttack UnitPlayerControlled UnitReaction UnitCreatureType UnitClassification UnitIsBossMob hooksecurefunc UnitIsPlayer UnitIsUnit CanInspect NotifyInspect GetTime TargetFrame"):gmatch("%S+") do _G[name] = nil end
for name in ("C_Traits UnitGUID UnitClass CreateFrame Constants Enum CreateColor UIParent"):gmatch("%S+") do _G[name] = kept[name] end
