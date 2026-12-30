-- Supplies when leaving town, the note about full bags, and long craft cooldowns.
local c, ns = ...
local names = { "C_Item", "C_Container", "C_Spell", "C_SpellBook", "C_TradeSkillUI", "IsPlayerSpell", "IsResting", "IsInInstance", "UnitIsDeadOrGhost", "UnitClass", "UnitLevel",
    "GetTime", "GetServerTime", "InCombatLockdown", "UnitUsesAmmo", "GetInventoryItemTexture", "GetInventoryItemCount" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
local time, server, combat, rest, place, dead, class, level, free = 1000, 500000, false, true, "none", false, "MAGE", 60, 20
local own, spells, recipe, cooldown, shaker, arrows = {}, {}, {}, {}, { 0, 0 }, 1000
GetTime, GetServerTime = function() return time end, function() return server end
InCombatLockdown = function() return combat end
IsResting = function() return rest end
IsInInstance = function() return place ~= "none", place end
UnitIsDeadOrGhost = function() return dead end
UnitClass = function() return class, class end
UnitLevel = function() return level end
UnitUsesAmmo = function() return true end
GetInventoryItemTexture = function() return "arrow" end
GetInventoryItemCount = function() return arrows end
IsPlayerSpell = function(id) return spells[id] or false end
C_SpellBook = {}
C_Item = { GetItemCount = function(id) return own[id] or 0 end, GetItemInfo = function(id) return "Item" .. id end, GetItemIconByID = function(id) return "icon" .. id end }
C_Container = { GetContainerNumFreeSlots = function(bag) return bag == 0 and free or 0, 0 end, GetItemCooldown = function() return shaker[1], shaker[2], 1 end }
C_Spell = { GetSpellName = function(id) return "Spell" .. id end, GetSpellTexture = function(id) return "spell" .. id end, GetSpellCooldown = function(id) return cooldown[id] end }
C_TradeSkillUI = { GetRecipeCooldown = function(id) return recipe[id] end }
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local S, L, Data = ns.Supplies, ns.L, ns.SupplyData
for _, option in ipairs(S.options) do assert(S.defaults[option.key] ~= nil, option.key) end
local shown, all, notice = nil, 0, ns.Notice
ns.Notice = { Show = function(_, title, text, icons) all = all + 1 shown = { title = title, text = text, icons = icons } return shown end,
    Hide = function(_, ticket) assert(ticket) if ticket == shown then shown = nil end end }
local frame
for _, f in ipairs(c.made) do local w = f.watched or {} if w.PLAYER_UPDATE_RESTING then frame = f end end
assert(frame)
local function on(event, ...) frame.scripts.OnEvent(frame, event, ...) end
-- The timers of now, not the ones that they start
local function pump() local due = {} for i, t in ipairs(c.timers) do due[i] = t end c.timers = {} for _, t in ipairs(due) do t[2]() end end
local function look() return table.concat((S:Look()), "\n") end
local function leave() rest = true on("PLAYER_UPDATE_RESTING") rest = false on("PLAYER_UPDATE_RESTING") pump() end

-- Food and water for the level of the player
assert(look() == L.supplyNoFood .. "\n" .. L.supplyNoWater)
own[4540] = 20 assert(look():find(L.supplyNoFood, 1, true)) -- bread of level 1 is nothing at 60
own[8952] = 4 own[8766] = 9 assert(look() == L.supplyFood:format(4) .. "\n" .. L.supplyWater:format(9))
own[8952] = 5 own[8766] = 10 assert(look() == "")
own[13724] = 1 own[8952] = 4 assert(look() == "") own[13724] = nil own[8952] = 5
level = 1 assert(not look():find(L.supplyNoFood, 1, true)) level = 60
class = "ROGUE" own[8766] = 0 assert(look() == "") class = "MAGE" own[8766] = 10
own[8952] = c.secret assert(not look():find("Food", 1, true)) own[8952] = 5
level = c.secret assert(look() == "") level = 60
-- Reagents: only for known spells, only the best rank, one is enough for a rune
spells[23028] = true assert(look() == L.supplyReagents:format("Item17020 (0)"))
own[17020] = 5 assert(look() == "") own[17020] = 4 assert(look() == L.supplyReagents:format("Item17020 (4)")) own[17020] = 9
spells[3561] = true assert(look() == L.supplyReagents:format("Item17031 (0)")) own[17031] = 1 assert(look() == "")
class = "DRUID" spells = { [20484] = true, [20748] = true } assert(look() == L.supplyReagents:format("Item17038 (0)")) spells = {} assert(look() == "")
class = "HUNTER" arrows = 10 assert(look() == L.readyAmmo:format(10)) arrows = 1000 class = "MAGE"

-- Leaving: the note, the same one not again at once, not where it does not belong
own[8952] = 1
leave() assert(shown.title == L.supplyTitle and shown.text == L.supplyFood:format(1) and #shown.icons == 1)
all = 0 leave() assert(all == 0) time = time + 1000 leave() assert(all == 1)
own[8952] = 0 leave() assert(all == 2 and shown.text == L.supplyNoFood)
time = time + 1000 all = 0
combat = true leave() combat = false place = "pvp" leave() place = "party" leave() place = "none" dead = true leave() dead = false assert(all == 0)
rest = true on("PLAYER_UPDATE_RESTING") rest = false on("PLAYER_UPDATE_RESTING") rest = true pump() assert(all == 0) -- back inside
on("PLAYER_UPDATE_RESTING") rest = false on("PLAYER_ENTERING_WORLD", true) pump() assert(all == 0) -- a login is not leaving
rest = true on("PLAYER_UPDATE_RESTING") rest = false on("PLAYER_ENTERING_WORLD", false, false) pump() assert(all == 1) -- a portal is
on("PLAYER_REGEN_DISABLED") assert(not shown)
rest = c.secret on("PLAYER_UPDATE_RESTING") rest = false on("PLAYER_UPDATE_RESTING") pump()
own[8952] = 20 all = 0

-- Bags: once, and again after there was room
free = 2 on("BAG_UPDATE_DELAYED") assert(all == 1 and shown.title == L.supplyBags and shown.text == L.readyBags:format(2))
free = 1 on("BAG_UPDATE_DELAYED") free = 3 on("BAG_UPDATE_DELAYED") free = 2 on("BAG_UPDATE_DELAYED") assert(all == 1)
free = 5 on("BAG_UPDATE_DELAYED") combat = true free = 0 on("BAG_UPDATE_DELAYED") assert(all == 1)
combat = false on("PLAYER_REGEN_ENABLED") assert(all == 2 and shown.text == L.readyFull)
free = 9 on("BAG_UPDATE_DELAYED") combat = true free = 1 on("BAG_UPDATE_DELAYED") free = 4 on("BAG_UPDATE_DELAYED") combat = false on("PLAYER_REGEN_ENABLED") assert(all == 2)
free = 20 on("BAG_UPDATE_DELAYED")
-- Another note is there: later
local busy = true
ns.Notice.root = { IsShown = function() return busy end }
free = 1 on("BAG_UPDATE_DELAYED") assert(all == 2) busy = false pump() assert(all == 3)
free = 20 on("BAG_UPDATE_DELAYED") all = 0

-- Crafts: from the open window, from the cooldowns of the player, and by their known length
local crafts = function() return ns.character.crafts end
recipe[17187] = 3600 * 40 on("TRADE_SKILL_SHOW") pump()
assert(crafts().transmute.ready == server + 144000 and not next(crafts(), "transmute"))
cooldown[18560] = { startTime = time - 100, duration = 342000 } on("TRADE_SKILL_LIST_UPDATE") pump()
assert(crafts()[18560].ready == server + 341900)
on("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11479) pump() assert(crafts()[11479].ready == server + 3600)
on("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", c.secret) on("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 1)
cooldown[4073] = { startTime = time, duration = 1.5 } shaker = { time, 255600 } on("TRADE_SKILL_SHOW") pump()
assert(not crafts()[4073] and crafts().shaker.ready == server + 255600)
local list = S:Crafts() assert(#list == 4 and list[1].name == "Spell11479" and list[2].name == L.craftTransmute and list[3].name == "Item15846")
-- The note, once
recipe, cooldown, shaker = {}, {}, { 0, 0 }
server = server + 3601 S:Check() assert(all == 1 and shown.title == L.craftTitle and shown.text == "Spell11479" and crafts()[11479].told)
S:Check() assert(all == 1)
server = server + 400000 combat = true S:Check() assert(all == 1) combat = false S:Check()
assert(all == 2 and shown.text == "Item15846, Spell18560, Transmute", shown.text)
for _, craft in ipairs(S:Crafts()) do assert(craft.left == 0) end
-- Nothing is left to wait for: the clock stops
for _ = 1, 3 do pump() end assert(#c.timers == 0)
on("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 18560) pump() assert(crafts()[18560].ready == server + 342000 and not crafts()[18560].told and #c.timers == 1)
pump() assert(#c.timers == 1)

-- On the page
GetProfessions = nil
ns.SpecWindow:Open("professions")
local page = ns.ProfessionPage
local function says(text) for _, line in ipairs(page.lines) do if line.shown and tostring(line.text):find(text, 1, true) then return true end end return false end
page:Redraw() assert(says(L.craftHeading) and says(L.craftLeft:format(L.craftDays:format(3, 23))) and says(L.craftReady))
server = server + 342000 - 7200 page:Redraw() assert(says(L.craftHours:format(2, 0)))
server = server + 7200 - 300 page:Redraw() assert(says(L.craftMinutes:format(5)))
ns.Components:Set("supplies", "crafts", false) page:Redraw() assert(not says(L.craftHeading)) all = 0
server = server + 1000 S:Check() assert(all == 0) ns.Components:Set("supplies", "crafts", true)
-- Broken saved data
ns.character.crafts = { a = 5, b = { ready = "x" }, transmute = { ready = 1, spell = 17187, told = true } } assert(#S:Crafts() == 1)
ns.character.crafts = 7 assert(#S:Crafts() == 0)
-- Off
S:Example() assert(shown.title == L.supplyTitle)
ns.Components:Set("supplies", "enabled", false) all = 0 own = {} time = time + 5000 leave() free = 0 on("BAG_UPDATE_DELAYED") assert(all == 0 and not shown)
c.timers = {}
ns.Notice = notice
for _, name in ipairs(names) do _G[name] = kept[name] end
