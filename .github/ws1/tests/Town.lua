-- Trainer reminder, vendor help and the gold goal.
local c, ns = ...
local clock, money = 100, 5000
GetTime, GetMoney = function() return clock end, function() return money end
local events
for _, f in ipairs(c.made) do if f.watched and f.watched.MERCHANT_SHOW then events = f end end
assert(events and events.watched.PLAYER_LEVEL_UP and events.watched.TRAINER_UPDATE)
local said, shown, report = {}, {}, ns.Report
ns.Report = function(_, text) said[#said + 1] = text end
ns.Notice = {SetScale=function() end, Show=function(_, ...) shown[#shown + 1] = {...} end}
local function fire(event, ...) events.scripts.OnEvent(events, event, ...) end
fire("MERCHANT_SHOW") -- before the login: nothing, no error
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local db = ns.Components.byID.town.db
assert(db.trainer and not db.sellJunk and not db.repair, "nothing is sold or paid without a yes")

---------------------------------------------------------------------------
-- Trainer
---------------------------------------------------------------------------
local craft, filter, services = false, true, {}
IsTradeskillTrainer = function() return craft end
GetTrainerServiceTypeFilter = function() return filter end
GetNumTrainerServices = function() return #services end
GetTrainerServiceInfo = function(i) return unpack(services[i]) end
GetTrainerServiceCost = function(i) return services[i].cost end
local function level(n) fire("PLAYER_LEVEL_UP", n) c:flush() end
level(12) assert(#shown == 0) -- never been at a trainer
services = {
    {"Frostbolt", "unavailable", 135, 14, "Rank 3", cost=1500}, {"Blink", "unavailable", 136, 20, "", cost=4000},
    {"Arcane Missiles", "available", 137, 14, "Rank 2", cost=900}, {"Fireball", "used", 138, 14, "Rank 3", cost=1},
    {nil, "unavailable", 139, 14}, {c.secret, "unavailable", 1, 14}, {"Polymorph", c.secret, 1, 14}, {"Odd", "unavailable", 1, c.secret},
}
fire("TRAINER_SHOW") fire("TRAINER_UPDATE") fire("TRAINER_UPDATE")
assert(#c.timers == 1) c:flush()
level(13) assert(#shown == 0)
level(14)
assert(#shown == 1 and shown[1][1] == "New at your trainer: level 14" and shown[1][2] == "Arcane Missiles (Rank 2), Frostbolt (Rank 3)\nCosts 24s")
assert(#shown[1][3] == 2)
-- Learned meanwhile; a craft trainer does not count.
services[1][2] = "used"
fire("TRAINER_UPDATE") c:flush()
level(14) assert(shown[2][2]:find("^Arcane Missiles") and not shown[2][2]:find("Frostbolt"))
craft, services = true, {{"Smelting", "unavailable", 1, 20, "", cost=5}}
fire("TRAINER_UPDATE") c:flush() craft = false
level(20) assert(shown[3][2] == "Blink\nCosts 40s")
-- Many at once
services = {}
for i = 1, 9 do services[i] = {"Spell " .. i, "unavailable", i, 30, "", cost=0} end
fire("TRAINER_UPDATE") c:flush() level(30)
assert(shown[4][2] == "Spell 1, Spell 2, Spell 3, Spell 4, Spell 5, Spell 6 and 3 more" and #shown[4][3] == 6)
level(c.secret) assert(#shown == 4)
db.trainer = false level(30) assert(#shown == 4) db.trainer = true
-- A hint about the filter, once
assert(#said == 0) filter = false
fire("TRAINER_UPDATE") c:flush() fire("TRAINER_UPDATE") c:flush()
assert(#said == 1 and said[1] == ns.L.trainerFilter)
ns.character.trainer = "broken" level(30) assert(#shown == 4)

---------------------------------------------------------------------------
-- Vendor
---------------------------------------------------------------------------
local junk, sells, cost, repairs, shift, smith = 3, 0, 700, 0, false, true
C_MerchantFrame = {IsSellAllJunkEnabled=function() return true end, GetNumJunkItems=function() return junk end,
    SellAllJunkItems=function() sells = sells + 1 junk = 0 end}
CanMerchantRepair = function() return smith end
GetRepairAllCost = function() return cost, cost > 0 end
RepairAllItems = function() repairs = repairs + 1 money = money - cost cost = 0 end
IsShiftKeyDown = function() return shift end
local function step() local due = c.timers c.timers = {} for _, t in ipairs(due) do t[2]() end end
local function reset(copper) said, sells, repairs, junk, cost, money = {}, 0, 0, 3, 700, copper c.timers = {} end
reset(5000)
fire("MERCHANT_SHOW") c:flush() assert(sells == 0 and repairs == 0 and #said == 0) -- both are off
db.sellJunk = true
fire("MERCHANT_SHOW") step() assert(sells == 1 and #said == 0) money = money + 250 step()
assert(repairs == 0 and #said == 1 and said[1] == "Sold gray items for 2s 50c.")
db.sellJunk, db.repair = false, true
reset(5000) fire("MERCHANT_SHOW") c:flush()
assert(sells == 0 and repairs == 1 and said[1] == "Repaired everything for 7s.")
-- Both: the sale pays for the repair.
db.sellJunk = true
reset(500) fire("MERCHANT_SHOW") step() assert(repairs == 0) money = money + 400 step()
assert(repairs == 1 and #said == 1 and said[1] == "Sold gray items for 4s. Repaired everything for 7s." and money == 200)
-- Not enough, nothing to do, no smith
reset(100) junk = 0 fire("MERCHANT_SHOW") c:flush() assert(repairs == 0 and said[1]:find("more than you have", 1, true))
reset(5000) junk, cost = 0, 0 fire("MERCHANT_SHOW") c:flush() assert(sells + repairs == 0 and #said == 0)
reset(5000) junk, smith = 0, false fire("MERCHANT_SHOW") c:flush() assert(repairs == 0 and #said == 0) smith = true
-- Shift skips it. A vendor that closes at once is left alone, and so is the repair after the sale.
reset(5000) shift = true fire("MERCHANT_SHOW") c:flush() assert(sells + repairs == 0) shift = false
reset(5000) fire("MERCHANT_SHOW") fire("MERCHANT_CLOSED") c:flush() assert(sells + repairs == 0)
reset(5000) fire("MERCHANT_SHOW") step() fire("MERCHANT_CLOSED") money = money + 10 c:flush() assert(sells == 1 and repairs == 0 and #said == 1)
reset(5000) fire("MERCHANT_SHOW") fire("MERCHANT_CLOSED") fire("MERCHANT_SHOW") c:flush() assert(sells == 1 and repairs == 1)
-- Values that the game hides, and a game without these functions
reset(5000) junk, cost = c.secret, 700 GetRepairAllCost = function() return c.secret, true end
fire("MERCHANT_SHOW") c:flush() assert(sells + repairs == 0 and #said == 0)
C_MerchantFrame, GetRepairAllCost = nil, nil fire("MERCHANT_SHOW") c:flush() assert(#said == 0)
ns.Components:Set("town", "enabled", false)
fire("MERCHANT_SHOW") fire("PLAYER_LEVEL_UP", 30) assert(#c.timers == 0)

---------------------------------------------------------------------------
-- Gold goal
---------------------------------------------------------------------------
local goal, tracker = ns.GoldGoal, ns.GoldTracker
money = 250000
ns.SpecWindow:Open("goldFarms")
assert(goal.frame and goal.box and goal:Get() == nil and goal.frame.text.shown == false and goal.box.text == "")
local function write(text) goal.box:SetText(text) goal.box.scripts.OnEnterPressed(goal.box) end
write("100")
assert(goal:Get() == 1000000 and ns.character.gold.goal == 1000000 and goal.box.text == "100")
assert(goal.frame.text.shown and goal.frame.text.text == "75g to go" and goal.frame.part.text == "25%")
assert(math.abs(goal.frame.fill.w - (ns.SpecWindow.CONTENT - 2) / 4) < .01)
-- With a pace: 50 gold an hour
tracker:Start() clock = clock + 360 tracker:Settle() tracker:Session().coins = 50000 tracker:Update()
assert(tracker:Rate() == 500000 and goal.frame.text.text == "75g to go, about 1 h 30 min at this pace")
write("30") assert(goal.frame.text.text == "5g to go, about 6 min at this pace")
write("999999") assert(goal.frame.text.text:find("19999 h", 1, true))
-- The goal stays when the session is reset. Reached, hidden money, Escape, removed, nonsense
tracker:Reset() tracker:Redraw() assert(goal:Get() == 9999990000)
write("20") assert(goal.frame.text.text == "You have it!" and goal.frame.part.text == "100%")
money = c.secret tracker:Update() assert(goal.frame.text.shown == false) money = 250000
goal.box:SetText("77") goal.box.scripts.OnEscapePressed(goal.box) assert(goal:Get() == 200000 and goal.box.text == "20")
write("") assert(goal:Get() == nil and goal.box.text == "")
write("0") assert(goal:Get() == nil)
ns.character.gold.goal = "x" tracker:Redraw() assert(goal:Get() == nil)

ns.Report, ns.Notice = report, nil
for name in ("GetTime GetMoney IsTradeskillTrainer GetTrainerServiceTypeFilter GetNumTrainerServices GetTrainerServiceInfo GetTrainerServiceCost CanMerchantRepair RepairAllItems IsShiftKeyDown"):gmatch("%S+") do _G[name] = nil end
c.timers = {}
