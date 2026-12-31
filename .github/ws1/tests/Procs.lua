-- Proc timers: at most one for each place, the one that ends first, nothing of ours touches a locked button.
local c = ...
local object, new = dofile(".github/ws1/fixtures/Objects.lua")
local NAMES = [[CreateFrame UIParent Enum C_Timer InCombatLockdown C_CurveUtil C_StringUtil C_Secrets C_Spell MainActionBar PetActionBar StanceBar MultiBarBottomLeft
    PlayerCastingBarFrame EventRegistry AuraContainerSortMethod AuraContainerSortDirection CreateColor hooksecurefunc]]
local kept = {}
for name in NAMES:gmatch("%S+") do kept[name] = _G[name] _G[name] = nil end
local locked, combat, timers, said, made = false, false, {}, {}, {}
for name in ([[SetScaleFrom SetScaleTo SetShadowOffset SetJustifyH SetWordWrap SetStatusBarColor SetMovable SetClampedToScreen StartMoving StopMovingOrSizing
    RegisterForDrag SetMinMaxValues SetValue]]):gmatch("%S+") do object[name] = function() end end
function object:SetHeight(h) self.h = h end
function object:SetWidth(w) self.w = w end
function object:GetHeight() return self.h end
function object:SetText(t) self.text = t end
function object:SetScale(s) self.scale = s end
function object:CreateFontString() local t = new(self, "text") t.font = {"font", 10, ""} return t end
function object:SetStatusBarTexture(path) self.fill = self.fill or new(self, "texture") self.fill.path = path end
function object:GetStatusBarTexture() return self.fill end
function object:RegisterUnitEvent(event) self.events[event] = true end
function object:GetRect() local r = self.rect if r then return r[1], r[2], r[3], r[4] end end
-- Everything that hangs on a button is out of reach while the game keeps effects secret.
local function guard(region) while region do if region.born then assert(not locked, "a locked button was touched") end region = region.parent end end
for name, fn in pairs(object) do
    if type(fn) == "function" and name:match("^[SC]%u?%l") and name ~= "CreateAnimation" then object[name] = function(self, ...) guard(self) return fn(self, ...) end end
end

-- The container of the game, as strict as it is
local function inside(region, button) while region do if region == button then return true end region = region.parent end end
local Button = {}
for name, kind in pairs({SetIcon="texture", SetSpellName="text", SetApplicationCount="text", SetDurationBar="StatusBar", SetDurationText="text"}) do
    Button[name] = function(self, region, options)
        guard(self)
        assert(region.kind == kind and region ~= self and inside(region, self), name)
        assert(options == nil or type(options) == "table")
        self[name] = nil
        self.shows = self.shows or {} self.shows[name] = {region, options}
    end
end
function Button:AddAuraShownAnimation(group) assert(inside(group, self)) self.pop = group end
local Container = {}
function Container:SetUnit(unit) self.unit = unit end
function Container:SetEditModePreviewEnabled(on) assert(on == false) end
function Container:UpdateAllAuras() self.looks = (self.looks or 0) + 1 end
local function check(filters)
    assert(type(filters.includeSpellIDs) == "table" and filters.maxDuration == 60)
    for spell, yes in pairs(filters.includeSpellIDs) do assert(type(spell) == "number" and yes == true) end
end
function Container:AddAuraSlot(name, filter, options)
    assert(not self.slots[name] and (filter == "HELPFUL|PLAYER" or filter == "HARMFUL|PLAYER" or filter == "HELPFUL"))
    assert(options.sortMethod == 5 and options.sortDirection == 0) check(options.candidateFilters)
    local button = new(self, "AuraButton")
    for key, fn in pairs(Button) do button[key] = fn end
    options.initializeFrame(button)
    button.born = true
    self.slots[name] = {button=button, filter=filter, list=options.candidateFilters.includeSpellIDs}
    return button
end
function Container:SetAuraSlotCandidateFilters(name, filters) check(filters) self.slots[name].list = filters.includeSpellIDs self.changed = (self.changed or 0) + 1 end
CreateFrame = function(kind, _, parent, template)
    assert(not combat, "a frame made in combat")
    local f = new(parent, kind) made[#made + 1] = f
    if kind == "AuraContainer" then assert(template == "CustomAuraContainerTemplate") f.slots = {} for key, fn in pairs(Container) do f[key] = fn end end
    return f
end
UIParent = new(nil, "Frame") UIParent:SetSize(1000, 600)
Enum = {LuaCurveType={Step=1}, UITextureSliceMode={Stretched=0}, StatusBarTimerDirection={ElapsedTime=0, RemainingTime=1}, DurationTextBindingProperty={RemainingDuration=0}}
C_Timer = {After=function(_, fn) timers[#timers + 1] = fn end}
InCombatLockdown = function() return combat end
C_Secrets = {ShouldAurasBeSecret=function() return locked end}
CreateColor = function(...) return {...} end
local curve, rules
C_CurveUtil = {CreateColorCurve=function() curve = {points={}, SetType=function(_, t) assert(t == 1) end, AddPoint=function(self, x, color) self.points[#self.points + 1] = {x, color} end} return curve end}
C_StringUtil = {CreateNumericRuleFormatter=function() rules = {SetBreakpoints=function(self, list) self.list = list end} return rules end}
AuraContainerSortDirection = {Normal=0}
MainActionBar, PetActionBar = new(UIParent, "Frame"), new(UIParent, "Frame")
MainActionBar.rect = {200, 20, 562, 45} PetActionBar.rect = {220, 68, 300, 30} PetActionBar.shown = false
MainActionBar.actionButtons = {{container=new(UIParent, "Frame")}}
C_Spell = {GetSpellName=function(id) return "spell " .. id end, GetSpellTexture=function(id) return id end}
local function flush() while #timers > 0 do table.remove(timers, 1)() end end

local part
local ns = {Say=function(text) return text end, Neutral={}, L={procsOff="off", battlePreview="example", reset="reset"}, Components={Register=function(_, it) part = it end}, BarWrap={IsActive=function() return true end},
    RunOutOfCombat=function(_, _, fn) if not combat then fn() end end, Report=function(_, a, b) said[#said + 1] = b or a end}
function ns:Try(_, fn, ...) local ok, message = pcall(fn, ...) if not ok then error(message, 0) end return ok end
function ns.BarWrap.ScreenRect(bar) local x, y, w, h = bar:GetRect() if x then return {x, y, x + w, y + h} end end
for _, file in ipairs({"Util", "Movers", "ProcData", "Procs"}) do assert(loadfile("PythonUI/Skins/" .. file .. ".lua"))("PythonUI", ns) end
local theme = {textures={frameBorder="f", buttonBorder="b"}, colors={glow={1, 0, 0}, primary={1, 0, 0}, text={1, 1, 1}}}
local db = {}
for k, v in pairs(part.defaults) do db[k] = v end
for _, option in ipairs(part.options) do assert(part.defaults[option.key] ~= nil) end
local function containers() local all = {} for _, f in ipairs(made) do if f.slots then all[f.unit] = f end end return all end
local function slot(unit, name) local it = containers()[unit] return it and it.slots[name] end
local function count(list) local n = 0 for _ in pairs(list) do n = n + 1 end return n end

-- An older or newer game without the template: nothing, and no error
part:OnInitialize(db) part:SetEnabled(true) part:SetScale(1) part:ApplyTheme({textures={}, colors={}}, "ROGUE", "SUBTLETY") flush()
assert(#made == 0)
AuraContainerSortMethod = {ExpirationOnly=5}

part:ApplyTheme(theme, "ROGUE", "SUBTLETY") flush()
local all = containers()
assert(all.player and all.target and not all.pet)
local own, enemy, gear = slot("player", "own"), slot("target", "enemy"), slot("player", "gear")
assert(own.filter == "HELPFUL|PLAYER" and enemy.filter == "HARMFUL|PLAYER")
assert(own.list[1329326] and own.list[14143] and not own.list[13750] and not own.list[17352]) -- not the short abilities of another specialization
assert(enemy.list[16511] and enemy.list[1316709] and gear.list[17352] and gear.list[16939] and gear.list[20007])
assert(not slot("player", "own2") and not slot("player", "gear2") and not slot("target", "enemy2")) -- three at most, no empty buttons beside them
-- The game writes seconds: red and with tenths at the end
assert(rules.list[1].threshold == 0 and rules.list[1].format == "%.1f" and rules.list[2].threshold == 3 and rules.list[2].format == "%.0f" and rules.list[2].step == 1)
assert(curve.points[1][1] == 0 and curve.points[1][2][2] < 0.5 and curve.points[2][1] == 3 and curve.points[2][2][2] == 1)
local shows = own.button.shows
assert(shows.SetDurationBar[2].direction == 1 and shows.SetDurationText[2].textFormatter == rules and own.button.pop and shows.SetIcon and shows.SetApplicationCount)
assert(shows.SetDurationBar[1].fill.path:find("Cast_ROGUE_SUBTLETY.tga", 1, true))

-- Each place is fixed, side by side and as wide as the bar
local spots = {own.button.points.ALL[1], enemy.button.points.ALL[1], gear.button.points.ALL[1]}
local root = spots[1].parent
assert(math.abs(root.w - 562) < 0.01 and root.h == 26)
local function left(i) return spots[i].points.BOTTOMLEFT[2] end
assert(left(1) == 0 and math.abs(left(2) - spots[1].w - 8) < 0.01 and math.abs(left(3) + spots[3].w - 562) < 0.01)
assert(root.points.BOTTOM[1] == MainActionBar and root.points.BOTTOM[2] == 0 and root.points.BOTTOM[3] == 20)
-- The pet bar stands there: the row goes on top of it, also in a fight, and comes down again
combat, locked = true, true
PetActionBar:Show() flush() assert(root.points.BOTTOM[3] == 68 + 30 - 65 + 20)
PetActionBar:Hide() flush() assert(root.points.BOTTOM[3] == 20)
combat, locked = false, false
local middle, width, bottom = part.Above({0, 0, 100, 40}, {{120, 0, 200, 90}, {0, 200, 100, 240}, {0, 40, 40, 70}, {0, 72, 90, 95}}, 5, 26)
assert(middle == 50 and width == 100 and bottom == 100) -- not beside it, not far above, two on each other
PlayerCastingBarFrame = new(UIParent, "Frame") PlayerCastingBarFrame.shown, PlayerCastingBarFrame.rect = false, {380, 75, 208, 12}
part:SetScale(1) flush() assert(root.points.BOTTOM[3] == 87 - 65 + 20) PlayerCastingBarFrame = nil

-- Another target, in a fight: the game looks again
local events for _, f in ipairs(made) do if f.events.PLAYER_TARGET_CHANGED then events = f end end
combat, locked = true, true events.scripts.OnEvent(events, "PLAYER_TARGET_CHANGED") assert(all.target.looks == 1) combat = false
-- A new look while the game has locked its buttons waits. Lists may change.
part:ApplyTheme(theme, "ROGUE", "COMBAT") flush()
assert(slot("player", "own").list[13750] and slot("player", "own").list[1310703] and shows.SetDurationBar[1].fill.path:find("SUBTLETY"))
locked = false events.scripts.OnEvent(events, "PLAYER_REGEN_ENABLED") flush() assert(shows.SetDurationBar[1].fill.path:find("Cast_ROGUE_COMBAT.tga", 1, true))
local before = all.player.changed part:ApplyTheme(theme, "ROGUE", "COMBAT") flush() assert(all.player.changed == before) -- nothing new, no work

-- Two rows: the main proc stays below, nothing stands twice
db.amount = 6 part:ApplyTheme(theme, "ROGUE", "SUBTLETY") flush()
assert(root.h == 56 and count(slot("player", "own").list) == 1 and slot("player", "own").list[1329326] and slot("player", "own2").list[14143] and not slot("player", "own2").list[1329326])
assert(slot("target", "enemy").list[16511] and slot("target", "enemy2").list[1316709] and slot("player", "gear").list[17352] and slot("player", "gear2").list[16939])
-- One: in the middle, own procs and gear together
db.amount = 1 part:ApplyTheme(theme, "ROGUE", "SUBTLETY") flush()
assert(count(slot("target", "enemy").list) == 0 and count(slot("player", "gear").list) == 0 and slot("player", "own").list[17352] and slot("player", "own").list[14143] and left(1) == left(2))
db.amount = 3
-- Switches
db.own, db.names = false, false part:ApplyTheme(theme, "ROGUE", "SUBTLETY") flush()
assert(count(slot("player", "own").list) == 0 and shows.SetSpellName[1].alpha == 0 and count(slot("target", "enemy").list) > 0) db.own, db.names = true, true
-- The pet has the middle for Beast Mastery only
part:ApplyTheme(theme, "HUNTER", "BEASTMASTERY") flush()
assert(slot("pet", "pet").list[19615] and count(slot("target", "enemy").list) == 0 and not slot("pet", "pet").button.shows.mark)
part:ApplyTheme(theme, "HUNTER", "SURVIVAL") flush() assert(count(slot("pet", "pet").list) == 0 and slot("target", "enemy").list[1310536])
part:ApplyTheme(theme, "PRIEST", "HOLY") flush() assert(slot("target", "friend").list[14893] and slot("target", "friend").filter == "HELPFUL|PLAYER")

-- Data: every specialization has something of its own, nothing is named twice for one place
local classes = {SayAll=function() end} assert(loadfile("PythonUI/Core/ClassSpecs.lua"))("PythonUI", classes)
local everyone = {}
for class, specs in pairs(classes.Classes) do
    for i = 1, 3 do
        for _, amount in ipairs({1, 3, 6}) do
            db.amount = amount part:ApplyTheme(theme, class, specs[i].key) flush()
            local lists = part.Lists()
            assert(next(lists.own), class .. specs[i].key)
            local seen = {}
            for name, list in pairs(lists) do for spell in pairs(list) do assert(not seen[spell], class .. " " .. spell .. " " .. name) seen[spell] = true end end
        end
        assert(ns.ProcData[class].main[specs[i].key]) everyone[#everyone + 1] = class
    end
end
assert(#everyone == 27) db.amount = 3

-- Example: all places full, runs out by itself, and gives way to a fight
part:ApplyTheme(theme, "ROGUE", "SUBTLETY") flush() part:Example()
local frame for _, f in ipairs(made) do if f.scripts.OnUpdate then frame = f end end
assert(frame.shown and not containers().player.shown)
for _ = 1, 20 do if frame.shown then frame.scripts.OnUpdate(frame, 1) end end assert(not frame.shown and containers().player.shown)
part:Example() assert(frame.shown) events.scripts.OnEvent(events, "PLAYER_REGEN_DISABLED") assert(not frame.shown)
-- Moved, and back
db.procsPosition = {x=0.25, y=0.75} part:ApplyTheme(theme, "ROGUE", "SUBTLETY") flush() assert(root.points.CENTER and not root.points.BOTTOM)
part.actions[3].run() flush() assert(root.points.BOTTOM[1] == MainActionBar) assert(part.actions[2].label == "Move")
-- One switch for everything
part:SetEnabled(false) flush() assert(not root.shown and not events.events.PLAYER_TARGET_CHANGED) part:Example() assert(said[1] == "off")
part:SetEnabled(true) flush() assert(root.shown and #said == 1)
for name in NAMES:gmatch("%S+") do _G[name] = kept[name] end
