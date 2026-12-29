-- Gold per hour: what counts, what does not, reloads, kept sessions, and the line of the minimized window.
local c, ns = ...
local clock, money, zone, prices, asked = 1000, 50000, "Tanaris", {}, {}
GetTime = function() return clock end
GetMoney = function() return money end
GetRealZoneText = function() return zone end
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %s.", "You receive loot: %sx%d."
C_Item = {
    GetItemInfo = function(link)
        local price = prices[tonumber(link:match("item:(%d+)"))]
        if price then return "name", nil, nil, nil, nil, nil, nil, nil, nil, nil, price end
    end,
    RequestLoadItemDataByID = function(id) asked[#asked + 1] = id end,
}
Enum.PlayerInteractionType = { Merchant = 5, MailInfo = 17, Auctioneer = 21, Gossip = 3 }
-- The frame with the events of the tracker was made while the addon loaded.
local handler
local made = CreateFrame
CreateFrame = function(...)
    local frame = made(...)
    local set = frame.SetScript
    frame.SetScript = function(self, name, fn) if name == "OnEvent" then handler = fn end set(self, name, fn) end
    return frame
end
assert(loadfile("PythonUI/Modules/GoldTracker.lua"))("PythonUI", ns)
CreateFrame = made
local fire = handler
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
local tracker, w = ns.GoldTracker, ns.SpecWindow
local function on(event, ...) fire(nil, event, ...) end
local function earn(copper) money = money + copper on("PLAYER_MONEY") end
local function loot(id, count)
    on("CHAT_MSG_LOOT", "You receive loot: |cffffffff|Hitem:" .. id .. "::::|h[Some Cloth]|h|r" .. (count and "x" .. count or "") .. ".")
end
local function session() return tracker:Session() end
on("PLAYER_ENTERING_WORLD", true, false)

-- Nothing counts before the start.
earn(500) loot(1)
assert(session().coins == 0 and not tracker:HasSession() and next(tracker.waiting) == nil)
w:Open("goldFarms")
local panel = tracker.panel
assert(panel and panel.rate.text == "--" and panel.unit.text == ns.L.goldReady and panel.buttons[1].text == "Start" and panel.buttons[2].text == "Reset")
panel.buttons[1].scripts.OnClick()
assert(session().running and panel.buttons[1].text == "Pause")

earn(10000) earn(-3000) earn(2500)
assert(session().coins == 12500, "spending is not taken off")
prices[7] = 25
loot(7) loot(7, 4)
assert(session().items == 125)
on("CHAT_MSG_LOOT", "Somebody receives loot: |cffffffff|Hitem:7::::|h[Some Cloth]|h|r.")
on("CHAT_MSG_LOOT", c.secret)
assert(session().items == 125)
loot(9, 3) -- the game does not know the item yet
assert(session().items == 125 and asked[1] == 9)
prices[9] = 100
on("GET_ITEM_INFO_RECEIVED", 9, true) on("GET_ITEM_INFO_RECEIVED", 9, true)
assert(session().items == 425)

-- A vendor, the mail and a trade do not count, nor what arrives right after them.
for _, kind in ipairs({ 5, 17, 21 }) do
    on("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", kind)
    earn(9000)
    on("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", kind)
    earn(9000)
    clock = clock + 3
end
on("TRADE_SHOW") on("TRADE_CLOSED") earn(70000)
clock = clock + 3
assert(session().coins == 12500)
on("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 3) -- quests come from there
earn(500)
assert(session().coins == 13000)
on("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 5) -- its close is missed
on("LOOT_OPENED") earn(1000)
assert(session().coins == 14000)
money = c.secret on("PLAYER_MONEY") money = 100000 on("PLAYER_MONEY")
assert(session().coins == 14000)

-- The number after one minute
assert(math.abs(tracker:Settle().time - 12) < .001 and tracker:Rate() == nil)
clock = clock + 48
tracker:Update()
assert(tracker:Rate() == (14000 + 425) * 60 and panel.rate.text == ns:Money((14000 + 425) * 60) and panel.unit.text == "an hour")
assert(panel.values[1].text == "1:00" and panel.values[2].text == "1g 40s" and panel.values[3].text == "4s 25c")

-- Time runs for the zone where it was spent, and stops in a pause.
zone = "Un'Goro Crater" on("ZONE_CHANGED_NEW_AREA")
clock = clock + 300
panel.buttons[1].scripts.OnClick()
assert(not session().running and session().time == 360 and session().zones.Tanaris == 60 and session().zones["Un'Goro Crater"] == 300)
clock = clock + 500 earn(800)
assert(tracker:Settle().time == 360 and session().coins == 14000 and panel.buttons[1].text == "Continue")

-- A reload goes on, a new login waits.
panel.buttons[1].scripts.OnClick()
clock = clock + 10
on("PLAYER_LOGOUT")
tracker.mark, clock = nil, 20
on("PLAYER_ENTERING_WORLD", false, true)
clock = clock + 5
assert(session().running and tracker:Settle().time == 375)
on("PLAYER_ENTERING_WORLD", true, false)
assert(not session().running and tracker:Settle().time == 375)

-- The line below the header while the window is minimized
w.toggle.scripts.OnClick()
local mini = tracker.mini
assert(w.db.minimized and mini.shown and mini.text.text:find("paused", 1, true) and w.root.h == 57)
ns.Components:Set("specWindow", "miniGold", false)
c:flush() w:Layout()
assert(not mini.shown and w.root.h == 35)
ns.Components:Set("specWindow", "miniGold", true)
c:flush() w:Layout()
mini.scripts.OnClick()
assert(not w.db.minimized and w.db.page == "goldFarms" and not mini.shown)

-- Compared with the list: the farm of the zone, else the best paid one
session().coins = 60 * 10000 * 375 / 3600 session().items = 0
zone = "Tanaris"
assert(tracker:Compare("PALADIN", 60) == "12g an hour more than the estimate for Zul'Farrak bosses (48g).")
zone = "Moonglade"
assert(tracker:Compare("PALADIN", 60):find("less than the estimate for Gromsblood", 1, true))
zone = c.secret
assert(tracker:Compare("PALADIN", 60) and tracker:Compare("PALADIN", 5) == nil)

-- Reset keeps a session of five minutes for the place where most of it was spent.
panel.buttons[2].scripts.OnClick()
assert(not tracker:HasSession() and #tracker:Data().history == 1)
local places = tracker:Places()
assert(#places == 1 and places[1].zone == "Un'Goro Crater" and places[1].runs == 1 and places[1].rate == 600000)
tracker:Start() clock = clock + 100 tracker:Reset()
assert(#tracker:Data().history == 1, "too short to keep")
local history = tracker:Data().history
history[2] = { zone = "Tanaris", time = 3600, coins = 900000, items = 0 }
history[3] = { zone = "Tanaris", time = 3600, coins = 500000, items = 0 }
history[4], history[5] = "broken", { zone = 5, time = -1 }
places = tracker:Places()
assert(#places == 2 and places[1].zone == "Tanaris" and places[1].rate == 700000 and places[1].runs == 2)
ns.GoldPage:Refresh("ROGUE", "COMBAT")
for i = 1, 40 do history[i] = { zone = "Zone " .. i, time = 3600, coins = i, items = 0 } end
zone = "Tanaris"
tracker:Start() clock = clock + 400 tracker:Reset()
assert(#tracker:Data().history == 30 and tracker:Data().history[30].zone == "Tanaris")
w:Select(1) w:Open("goldFarms")

-- Broken saved data does not stop the page.
ns.character.gold = { session = { time = "x" }, history = 5 }
tracker:Update()
assert(session().time == 0 and #tracker:Places() == 0)
-- Another language, with its own order
LOOT_ITEM_SELF_MULTIPLE = "%2$d mal %1$s erhalten"
GetTime, GetMoney, GetRealZoneText, C_Item, LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = nil, nil, nil, nil, nil, nil
Enum.PlayerInteractionType = nil
