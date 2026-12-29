-- Raid frames and the ready check.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[CreateFrame UIParent Enum CreateColor C_Timer InCombatLockdown UnitExists UnitIsPlayer UnitClass UnitIsConnected UnitIsDeadOrGhost
    UnitIsUnit UnitName IsInRaid GetReadyCheckStatus RAID_CLASS_COLORS ReadyCheckListenerFrame CompactPartyFrame CompactRaidGroup1 CompactRaidGroup2
    CompactRaidFrame1 CompactRaidFrame2 EventRegistry]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] end
local made, combat, timers = {}, false, {}
function object:SetDesaturated(v) assert(type(v) == "boolean") self.gray = v end
function object:GetHeight() return self.h end
function object:SetWidth(w) self.w = w end
function object:SetText(t) self.text = t end
function object:GetStringHeight() local n = 1 for _ in (self.text or ""):gmatch("\n") do n = n + 1 end return 14 * n end
function object:CreateFontString() return new(self, "text") end
function object:SetScale(v) self.scale = v end
CreateFrame = function(kind, _, parent) local f = new(parent, kind) made[#made + 1] = f return f end
UIParent, Enum = new(nil, "Frame"), {UITextureSliceMode={Stretched=0}}
CreateColor = function(...) return {...} end
C_Timer = {After=function(seconds, fn) timers[#timers + 1] = {seconds, fn} end}
InCombatLockdown = function() return combat end
local function flush() local due = timers timers = {} for _, t in ipairs(due) do t[2]() end end

local units, raid = {}, true
local function flag(name, default) return function(unit) local u = units[unit] if u and u[name] ~= nil then return u[name] end return default end end
UnitExists = function(unit) return units[unit] ~= nil end
UnitIsPlayer, UnitIsConnected, UnitIsDeadOrGhost = flag("player", true), flag("on", true), flag("dead", false)
UnitClass = function(unit) return "", units[unit] and units[unit].class end
UnitName, UnitIsUnit = flag("name"), function(a, b) return units[a] ~= nil and units[a] == units[b] end
IsInRaid = function() return raid end

local parts, waiting = {}, {}
local themes = {}
local function theme(class)
    themes[class] = themes[class] or {colors={glow={1, 0, 0, 1}, primary={0, 0, 0, 1}}, style={smoke=.8, speed=1, sway=1, low=.3, high=.6, seconds=3},
        textures={frameBorder=class .. "Border", windowCrest=class .. "Crest", windowPanel="p", windowWrap="w"}}
    return themes[class]
end
local ns = {L=(function() local l = {} assert(loadfile("PythonUI/Core/Locale.lua"))("PythonUI", l) return l.L end)(),
    Components={Register=function(_, it) parts[it.id] = it end}, Classes={MAGE={}, WARRIOR={}, DRUID={}},
    Themes={Get=function(_, class) return class == "DRUID" and {textures={}, colors={}} or theme(class) end, GetActive=function() return theme("MAGE") end},
    RunOutOfCombat=function(_, key, fn) if combat then waiting[key] = fn else fn() end end,
    Try=function(_, _, fn, ...) fn(...) end}
for _, file in ipairs({"Util", "Borders", "Smoke", "Outline", "Aura", "Plaque"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
ns.Skin.Yes = function(v) return not ns.Skin.IsSecret(v) and v and true or false end
for _, file in ipairs({"Raid", "ReadyCheck"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end

---------------------------------------------------------------------------
-- Raid frames
---------------------------------------------------------------------------
local function host(unit) local f = new(UIParent, "Button") f:SetSize(72, 36) f.unit = unit return f end
local function frames(...) local list = {} for i, unit in ipairs({...}) do list[i] = host(unit) end return {memberUnitFrames=list} end
CompactRaidGroup1 = frames("raid1", "raid2", "raid3", false, "raid5")
CompactPartyFrame = frames("player", "party1")
CompactRaidFrame1 = host("raid1target")
units = {raid1={class="MAGE"}, raid2={class="WARRIOR", dead=true}, raid3={class=c.secret}, raid5={class="DRUID"}, player={class="MAGE"},
    party1={class="WARRIOR", player=false}, raid1target={class="MAGE"}}
local part = parts.raid
local db = {}
for k, v in pairs(part.defaults) do db[k] = v end
part:OnInitialize(db) part:SetScale(1) part:SetEnabled(true) part:ApplyTheme()
local function art(f) return f.textures end
local function visible(f) local n = 0 for _, t in ipairs(art(f)) do if t.shown then n = n + 1 end end return n end
local one, two = unpack(CompactRaidGroup1.memberUnitFrames)
assert(visible(one) == 9 and art(one)[1].path == "MAGEBorder" and art(one)[9].path == "MAGECrest" and not art(one)[1].gray)
assert(visible(two) == 9 and art(two)[1].path == "WARRIORBorder" and art(two)[1].gray and art(two)[1].color[1] < 1)
for i = 3, 5 do assert(visible(CompactRaidGroup1.memberUnitFrames[i]) == 0, i) end -- hidden class, nobody, a theme without a border
assert(visible(CompactPartyFrame.memberUnitFrames[1]) == 9 and visible(CompactPartyFrame.memberUnitFrames[2]) == 0 and visible(CompactRaidFrame1) == 0)
-- Below the red frame of aggro (ARTWORK 0), and never larger than the button
for _, t in ipairs(art(one)) do assert(t.layer == "ARTWORK" and t.sub < 0) end
assert(art(one)[9].w <= 36 and art(one)[1].points.TOPLEFT[2] > -6)
local function fire(event, ...) for _, f in ipairs(made) do if f.events[event] then f.scripts.OnEvent(f, event, ...) end end end
-- Dead and alive again, only his frame changes
units.raid2.dead = false fire("UNIT_FLAGS", c.secret) assert(art(two)[1].gray)
fire("UNIT_FLAGS", "raid2") assert(not art(two)[1].gray)
units.raid1.on = false fire("UNIT_CONNECTION", "raid1") assert(art(one)[1].gray)
units.raid1.on = true fire("UNIT_CONNECTION", "raid1")
-- In a fight the game hands a frame to somebody else, and makes a new group.
combat = true
units.raid1 = {class="WARRIOR"}
CompactRaidGroup2 = frames("raid1")
for _ = 1, 5 do fire("GROUP_ROSTER_UPDATE") end
assert(#timers == 1) flush()
assert(art(one)[1].path == "WARRIORBorder" and #art(CompactRaidGroup2.memberUnitFrames[1]) == 0)
combat = false waiting["raid.layout"]()
assert(visible(CompactRaidGroup2.memberUnitFrames[1]) == 9)
-- Somebody comes or goes: whoever stays is not painted again, unless the frame has another height.
do
    local set, painted = object.SetTexture, 0
    function object:SetTexture(...) painted = painted + 1 return set(self, ...) end
    fire("GROUP_ROSTER_UPDATE") flush() assert(painted == 0, painted)
    one:SetSize(72, 20) fire("GROUP_ROSTER_UPDATE") flush() assert(painted == 9 and art(one)[9].h == 14)
    one:SetSize(72, 36) fire("GROUP_ROSTER_UPDATE") flush()
    object.SetTexture = set
end
one:Hide() one.unit = nil one:Show() assert(visible(one) == 0)
one.unit = "raid1" one:Hide() one:Show() assert(visible(one) == 9)
-- Hidden in fights between players, emblem off, everything off
part:SetBorderAlpha(0) for _, t in ipairs(art(one)) do assert(t.alpha == 0) end
part:SetBorderAlpha(1)
db.emblem = false part:SetScale(1) assert(visible(one) == 8)
part:SetEnabled(false) assert(visible(one) == 0 and visible(two) == 0)
fire("GROUP_ROSTER_UPDATE") flush() assert(visible(one) == 0)
timers = {}

---------------------------------------------------------------------------
-- Ready check
---------------------------------------------------------------------------
local check = parts.readyCheck
local options = {enabled=true, scale=1}
RAID_CLASS_COLORS = {WARRIOR={r=1, g=0, b=0}}
ReadyCheckListenerFrame = new(UIParent, "Frame")
units = {raid1={name="Anna", class="MAGE"}, raid2={name="Ben", class="WARRIOR"}, raid3={name="Cora", class="DRUID"}}
units.party9 = units.raid3
local status = {raid1="ready", raid2="waiting", raid3="waiting"}
GetReadyCheckStatus = function(unit) return status[unit] end
check:OnInitialize(options) check:SetScale(1) check:SetEnabled(true) check:SetEnabled(true) check:ApplyTheme()
local before = #made
fire("READY_CHECK_CONFIRM", "raid2", true) fire("READY_CHECK_FINISHED", false) assert(#made == before)
fire("READY_CHECK", c.secret, 30)
local root = made[before + 1]
assert(root.shown and root.points.TOP[1] == ReadyCheckListenerFrame and #timers == 1)
check:SetEnabled(false) assert(not root.shown) check:SetEnabled(true)
-- The words: first the title, then the text
local wrote = {}
function object:SetText(t) wrote[#wrote + 1] = t self.text = t end
local function last() return wrote[#wrote - 1], wrote[#wrote] end
fire("READY_CHECK", "Anna", 30)
local t, s = last() assert(t == "Ready: 1 of 3" and s == "Waiting for: |cffff0000Ben|r, Cora", s)
fire("READY_CHECK_CONFIRM", "raid2", false) t, s = last()
assert(t == "Ready: 1 of 3" and s == "Not ready: |cffff0000Ben|r\nWaiting for: Cora", s)
fire("READY_CHECK_CONFIRM", c.secret, true) fire("READY_CHECK_CONFIRM", "raid2", c.secret)
t, s = last() assert(s:find("Not ready", 1, true))
fire("READY_CHECK_FINISHED", false) t, s = last()
assert(s == "Not ready: |cffff0000Ben|r\nNo answer: Cora" and root.shown)
timers[#timers][2]() assert(not root.shown)
-- The game names a member by another unit; all ready
fire("READY_CHECK", "Anna", 30) fire("READY_CHECK_CONFIRM", "party9", true) fire("READY_CHECK_CONFIRM", "raid2", true)
t, s = last() assert(t == ns.L.readyAll and s == "")
fire("READY_CHECK_FINISHED", false) assert(root.shown)
-- The timer of the first check does not hide the second one.
local old = timers[#timers][2]
fire("READY_CHECK", "Anna", 30) old() assert(root.shown)
fire("READY_CHECK_FINISHED", true) assert(not root.shown)
fire("READY_CHECK", "Anna", 30) fire("GROUP_LEFT") assert(not root.shown)
-- Forty people, of whom many do not answer
units, status = {}, {}
for i = 1, 40 do units["raid" .. i], status["raid" .. i] = {name="N" .. i, class="MAGE"}, i <= 10 and "ready" or "waiting" end
fire("READY_CHECK", "N1", 30) t, s = last()
assert(t == "Ready: 10 of 40" and s:find("N20 and 20 more$"))
fire("GROUP_LEFT")
-- The game tells nothing: nothing is shown.
status = setmetatable({}, {__index=function() return c.secret end})
fire("READY_CHECK", "N1", 30) assert(not root.shown)
raid, units, status = false, {player={name="Me", class="MAGE"}, party1={name="Ben", class="WARRIOR"}}, {player="ready", party1="waiting"}
fire("READY_CHECK", "Me", 30) t, s = last() assert(t == "Ready: 1 of 2" and s == "Waiting for: |cffff0000Ben|r")
check:SetEnabled(false) fire("READY_CHECK", "Me", 30) assert(not root.shown)
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
