-- Removable debuffs and own heals on the raid frames: which slots the container of the game gets, for whom, and that
-- nothing is made or moved in a fight.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[CreateFrame UIParent Enum C_Timer InCombatLockdown C_CurveUtil C_StringUtil C_SpellBook IsPlayerSpell EventRegistry AuraContainerSortMethod
    AuraContainerSortDirection CreateColor]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] _G[name] = nil end
local combat, timers, made, known = false, {}, {}, {}
for name in ("SetShadowOffset SetReverse SetDrawEdge SetDrawBling SetHideCountdownNumbers"):gmatch("%S+") do object[name] = function() end end
function object:SetScale(v) self.scale = v end
function object:CreateFontString() local t = new(self, "text") t.font = { "font", 10, "" } return t end
local Button = {}
function Button:SetIcon(texture) assert(texture.kind == "texture") self.icon = texture end
function Button:SetDurationCooldown(sweep) assert(sweep.kind == "Cooldown") self.sweep = sweep end
function Button:SetDurationText(text, options) assert(options.textFormatter and options.textColor) self.seconds = text end
function Button:SetApplicationCount(text) self.count = text end
local Container = {}
function Container:SetUnit(unit) self.unit = unit end
function Container:SetEditModePreviewEnabled(on) assert(on == false) end
function Container:AddAuraSlot(name, filter, options)
    assert(not combat and not self.slots[name] and options.sortMethod == 5 and options.sortDirection == 0)
    local button = new(self, "AuraButton")
    for key, fn in pairs(Button) do button[key] = fn end
    options.initializeFrame(button)
    self.slots[name] = { button = button, filter = filter, list = options.candidateFilters, on = true }
end
function Container:SetAuraSlotEnabled(name, on) assert(not combat) self.slots[name].on = on end
CreateFrame = function(kind, _, parent, template)
    assert(not combat, "a frame made in combat")
    local f = new(parent, kind) made[#made + 1] = f
    if kind == "AuraContainer" then assert(template == "CustomAuraContainerTemplate") f.slots = {} for key, fn in pairs(Container) do f[key] = fn end end
    return f
end
UIParent = new(nil, "Frame")
Enum = { LuaCurveType = { Step = 1 }, UITextureSliceMode = { Stretched = 0 }, DurationTextBindingProperty = { RemainingDuration = 0 } }
AuraContainerSortMethod, AuraContainerSortDirection = { ExpirationOnly = 5 }, { Normal = 0 }
CreateColor = function(...) return { ... } end
C_CurveUtil = { CreateColorCurve = function() return { SetType = function() end, AddPoint = function() end } end }
C_StringUtil = { CreateNumericRuleFormatter = function() return { SetBreakpoints = function() end } end }
C_SpellBook = { IsSpellKnown = function(id) return known[id] or false end }
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
InCombatLockdown = function() return combat end
local function flush() while #timers > 0 do table.remove(timers, 1)() end end

local parts, waiting, hosts = {}, {}, {}
local ns = { Components = { Register = function(_, it) parts[it.id] = it end }, Readable = function(_, v) return not rawequal(v, c.secret) end }
function ns:Try(_, fn, ...) local ok, message = pcall(fn, ...) if not ok then error(message, 0) end return ok end
function ns:RunOutOfCombat(key, fn) if combat then waiting[key] = fn else fn() end end
ns.RaidFrames = { Each = function(visit) for _, host in ipairs(hosts) do visit(host) end visit(false) end }
for _, file in ipairs({ "Util", "RaidAuras" }) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local function calm() combat = false local list = waiting waiting = {} for _, fn in pairs(list) do fn() end flush() end
local function host(unit) local h = new(UIParent, "Button") h.unit = unit h:SetSize(72, 36) hosts[#hosts + 1] = h return h end
local one, two, pet = host("raid1"), host("raid2"), host("raidpet1")
local function of(frame, slot) local found for _, f in ipairs(made) do if f.slots and f.parent == frame and f.shown and f.slots[slot] then found = f end end return found end

local D, H = parts.dispels, parts.ownHeals
for _, part in pairs(parts) do
    local db = {} for k, v in pairs(part.defaults) do db[k] = v end
    part:OnInitialize(db) part:SetScale(1) part:SetEnabled(true)
end
assert(#made <= 1) -- no class yet: only the frame for the events
-- Every spell of the data is a number, and each class has at most three places for its heals
for _, kinds in pairs(ns.RaidAuraData.REMOVE) do for kind, list in pairs(kinds) do assert(({ Magic = 1, Curse = 1, Poison = 1, Disease = 1 })[kind] and #list > 0) end end
for _, places in pairs(ns.RaidAuraData.HEALS) do assert(#places <= 3) for _, list in ipairs(places) do for _, id in ipairs(list) do assert(type(id) == "number") end end end

-- A priest who can take off magic only
known[527] = true
for _, part in pairs(parts) do part:ApplyTheme({}, "PRIEST", "HOLY") end flush()
local box = assert(of(one, "Magic"))
assert(box.unit == "raid1" and not box.slots.Disease and not box.slots.Curse and box.slots.Magic.list.includeDispelTypes.Magic and box.slots.Magic.filter == "HARMFUL")
assert(of(two, "Magic").unit == "raid2" and not of(pet, "Magic") and not of(pet, "heal1"))
local heals = assert(of(one, "heal1"))
assert(heals.slots.heal1.filter == "HELPFUL|PLAYER" and heals.slots.heal1.list.includeSpellIDs[139] and heals.slots.heal1.button.seconds and heals.slots.heal1.button.icon)
-- He learns another one: the same container gets one more slot
known[528] = true D:SetScale(1) assert(of(one, "Magic") == box and box.slots.Disease)
known[527] = nil D:SetScale(1) assert(box.slots.Magic.on == false and box.slots.Disease.on) known[527] = true D:SetScale(1) assert(box.slots.Magic.on)

-- In a fight somebody else stands in this frame: at once, without a new frame. A new frame waits.
combat = true one.unit = "raid7" local three = host("raid3")
local events for _, f in ipairs(made) do if f.events.GROUP_ROSTER_UPDATE then events = f end end
events.scripts.OnEvent(events, "GROUP_ROSTER_UPDATE") flush()
assert(box.unit == "raid7" and heals.unit == "raid7" and not of(three, "Magic"))
two.unit = nil events.scripts.OnEvent(events, "GROUP_ROSTER_UPDATE") flush() assert(not of(two, "Magic")) two.unit = "raid2"
calm() assert(of(three, "Magic") and of(two, "Magic"))
one.unit = c.secret events.scripts.OnEvent(events, "GROUP_ROSTER_UPDATE") flush() assert(not box.shown) one.unit = "raid1"

-- Another look: a new container, the old one stays hidden. Sizes: only the places
D.db.ring = false D:SetScale(1) flush() local plain = of(one, "Magic") assert(plain and plain ~= box and not box.shown)
H.db.numbers = false H:SetScale(1.5) flush() local bare = of(one, "heal1") assert(bare ~= heals and not bare.slots.heal1.button.seconds)
local at = bare.slots.heal1.button.points.ALL[1] assert(at.w == 22.5 and at.points.BOTTOMRIGHT)
H.db.corner = "BOTTOMLEFT" H:SetScale(1) assert(at.w == 15 and at.points.BOTTOMLEFT and at.points.BOTTOMLEFT[3] > 0 and not at.points.BOTTOMRIGHT)
-- Charges instead of seconds for a shield that lasts minutes; a class with nothing to show gets nothing
D:SetEnabled(false) H:SetEnabled(false) assert(not of(one, "Magic") and not of(one, "heal1"))
hosts = {} local fourth = host("party1") known = { [526] = true }
for _, part in pairs(parts) do part:ApplyTheme({}, "SHAMAN", "RESTORATION") end
D:SetEnabled(true) H:SetEnabled(true) flush()
assert(of(fourth, "Poison") and not of(fourth, "Magic") and of(fourth, "heal1").slots.heal1.button.count and not of(fourth, "heal1").slots.heal1.button.seconds)
hosts = {} local fifth = host("player") known = {}
for _, part in pairs(parts) do part:ApplyTheme({}, "ROGUE", "COMBAT") end flush() assert(not of(fifth, "Poison") and not of(fifth, "heal1"))
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
