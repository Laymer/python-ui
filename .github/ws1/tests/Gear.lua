-- The gear page: complete lists, both factions, what counts as worn, and its buttons.
local c, ns = ...
local gear = ns.Gear
local faction = "Alliance"
UnitFactionGroup = function() return faction end
local slots = {}
for _, slot in ipairs(gear.slots) do slots[slot] = true end
local function each(class, key, mode, stage, least)
    for _, side in ipairs({"Alliance", "Horde"}) do
        faction = side
        local where = table.concat({class, key, mode, stage, side}, " ")
        local list = assert(ns:GearList(class, key, mode, stage), where)
        local count = 0
        for slot, item in pairs(list) do
            count = count + 1
            assert(slots[slot], where)
            local name, source = assert(gear.items[item], where .. " " .. item):match("^([^|]+)|([^|]*)$")
            assert(name and #name <= 60 and #source <= 110, where .. " " .. item)
        end
        assert(count >= least, where .. " has " .. count)
        if least > 5 then assert(list.main or list.two, where .. " no weapon") end
        for _, pair in ipairs({"ring", "trinket"}) do
            assert(not list[pair .. 1] or list[pair .. 1] ~= list[pair .. 2], where .. " same " .. pair)
        end
    end
end
local n = 0
for class, entry in pairs(ns.Classes) do
    for _, spec in ipairs(entry) do
        n = n + 1
        for _, mode in ipairs({"pve", "pvp"}) do
            each(class, spec.key, mode, "first", 13)
            each(class, spec.key, mode, "last", 13)
        end
        each(class, spec.key, "pve", "also", 0) -- not every guide has a second choice
    end
end
assert(n == 27)
each("DRUID", "FERAL", "tank", "first", 13)
each("DRUID", "FERAL", "tank", "last", 13)
for _, list in pairs(gear.classes) do
    for _, spec in pairs(list) do
        for _, mode in pairs(spec) do
            for _, text in pairs(mode) do assert(select(2, text:gsub(",", "")) == #gear.slots - 1) end
        end
    end
end
faction = c.secret -- not readable: no error
assert(ns:GearList("ROGUE", "SUBTLETY", "pve", "first").head)
faction = "Horde"

local create, listeners = CreateFrame, {}
CreateFrame = function(...)
    local f = create(...)
    f.RegisterEvent = function(_, event) if event == "GET_ITEM_INFO_RECEIVED" then listeners[#listeners + 1] = f end end
    return f
end
PythonUIDB = nil
c.class = "ROGUE"
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
ns:SetOverride("SUBTLETY")
local w, page = ns.SpecWindow, ns.GearPage
local function texts()
    local all = {}
    for i = 1, page.n do all[i] = page.lines[i].text end
    return table.concat(all, "\n")
end
local list = ns:GearList("ROGUE", "SUBTLETY", "pve", "first")
local later = ns:GearList("ROGUE", "SUBTLETY", "pve", "last")
w.tabs[5].scripts.OnClick()
assert(w.db.page == "gearUpgrades" and page.s >= 13 and page.h == 4)
assert(texts():match("0 of %d+ slots done") and not texts():match(ns.L.gearWorn))
assert(texts():find(gear.items[list.head]:match("^[^|]*"), 1, true)) -- the stored name until the game knows it

-- Worn: the item itself, one with the same name, a ring in the other place, or the better one.
local wearing, names, level = {}, {}, 60
GetInventoryItemID = function(_, place) return wearing[place] end
GetInventoryItemLink = function(_, place) return wearing[place] end
C_Item = {
    GetItemInfo = function(item) return names[item], item, 4, level end,
    GetItemIconByID = function(item) return item end,
}
ITEM_QUALITY_COLORS = {[4] = {r=.6, g=.2, b=.9}}
for _, spot in ipairs(page.spots) do assert(spot.item) end
local function equip(items)
    wearing = items
    page:Redraw(true)
    return tonumber(texts():match("(%d+) of %d+ slots done"))
end
assert(equip({[1] = list.head}) == 1 and texts():match(ns.L.gearWorn))
names[1], names[list.head] = "Same", "Same"
assert(equip({[1] = 1}) == 1)
names[1], names[list.head] = nil, nil
-- The page is drawn again when an item arrives, also a worn one, but not for an item that the game cannot load:
-- each drawing would ask for it again, without an end.
local function received(item, success)
    c:flush()
    for _, f in ipairs(listeners) do f.scripts.OnEvent(f, "GET_ITEM_INFO_RECEIVED", item, success) end
    return c:flush()
end
equip({[1] = 1})
assert(received(list.head, true) == 1 and received(987654, true) == 0)
assert(received(list.head, false) == 0, "asks forever")
assert(received(1, true) == 1, "a worn item")
CreateFrame = create
assert(equip({[12] = list.ring1}) == 1)
-- One ring never counts for two places.
local pve, a, b, d = ns.GearList, list.head, later.head, list.chest
assert(a ~= b and b ~= d)
function ns:GearList(class, key, mode, stage)
    if stage == "last" then return {ring1 = a, ring2 = b} end
    return {ring1 = b, ring2 = d}
end
assert(equip({[11] = b}) == 1 and equip({[12] = a}) == 1 and equip({[11] = a, [12] = b}) == 2)
ns.GearList = pve
assert(list.head ~= later.head and equip({[1] = later.head}) == 1 and texts():match(ns.L.gearAhead))
names[2] = "Old Helm"
assert(equip({[1] = 2}) == 0 and texts():match("Now: Old Helm, item level 60"))
assert(equip({[1] = c.secret}) == 0)

-- PvE and PvP, start and end: remembered, with parts of the old page gone.
local before = texts()
page.choices[2].scripts.OnClick()
assert(w.db.gearMode == "pvp" and texts() ~= before)
page.choices[4].scripts.OnClick()
assert(w.db.gearStage == "last")
c.class = "DRUID"
c:event("PLAYER_ENTERING_WORLD")
c:flush()
ns:SetOverride("FERAL")
assert(page.h == 5)
page.choices[2].scripts.OnClick()
assert(w.db.gearMode == "tank" and page.s >= 13)
c.class = "MAGE" -- has no bear
c:event("PLAYER_ENTERING_WORLD")
c:flush()
ns:SetOverride("FROST")
assert(page.h == 4 and page.s >= 13)
ns:SetOverride("DEFAULT")
assert(page.s == 0 and texts():find(ns.L.pickSpec, 1, true))
for _, pool in ipairs({page.spots, page.icons, page.choices}) do
    for _, part in ipairs(pool) do assert(not part.shown) end
end
-- Below 60: a pick for every level, the game's own weapon rules, and no item before its level.
local leveling = ns.Leveling
for class, entry in pairs(ns.Classes) do
    for _, spec in ipairs(entry) do
        local lines = assert(leveling.classes[class][spec.key], spec.key)
        for i = 1, 2 do assert(lines[i] == "=" or select(2, lines[i]:gsub(";", "")) == #leveling.slots - 1) end
        for _, side in ipairs({"Alliance", "Horde"}) do
            faction = side
            for at = 1, 59 do
                local best, also, coming = ns:LevelGear(class, spec.key, at)
                local where, count = table.concat({class, spec.key, side, at}, " "), 0
                for _, items in ipairs({best, also}) do
                    for _, item in pairs(items) do
                        local name, source = leveling.items[item]:match("^([^|]+)|([^|]+)$")
                        assert(name and #name <= 60 and #source <= 110, where .. " " .. item)
                    end
                end
                for _ in pairs(best) do count = count + 1 end
                assert(count >= (at < 10 and 1 or at < 30 and 8 or 13), where .. " has " .. count)
                assert(at < 10 or best.main or best.two, where .. " no weapon")
                assert(not (best.two and (best.main or best.off)), where .. " two weapons too many")
                assert(not best.ring1 or best.ring1 ~= best.ring2, where)
                for i, item in ipairs(coming) do
                    assert(item[1] > at and item[1] <= at + 5 and (i == 1 or item[1] >= coming[i - 1][1]), where)
                end
            end
        end
    end
end
assert(not ns:LevelGear("ROGUE", "DEFAULT", 20))
-- The page follows the level, and the lists for 60 stay one click away.
faction = "Alliance"
c.class, c.level = "ROGUE", 33
c:event("PLAYER_ENTERING_WORLD")
c:flush()
ns:SetOverride("SUBTLETY")
local best = ns:LevelGear("ROGUE", "SUBTLETY", 33)
local function name(item) return leveling.items[item]:match("^[^|]*") end
wearing = {}
page:Redraw()
assert(page.h == 2 and texts():find(name(best.head), 1, true) and texts():match(ns.L.gearNext) and texts():match("0 of %d+"))
assert(equip({[5] = best.chest}) == 1 and texts():match(ns.L.gearWorn))
c.level = 52 -- the game names the new level a moment after PLAYER_LEVEL_UP
c:event("PLAYER_LEVEL_CHANGED")
c:flush()
best = ns:LevelGear("ROGUE", "SUBTLETY", 52)
assert(texts():find(name(best.head), 1, true))
-- Something as good that no list knows counts as done, a worse one does not.
local worth, points = ns.ItemWorth, {}
function ns:ItemWorth(link) return points[link] end
points[best.head], points[901], points[902] = 50, 60, 40
assert(equip({[1] = 901}) == 1 and texts():match(ns.L.gearAhead) and equip({[1] = 902}) == 0)
points[best.ring1], points[best.ring2] = 50, 50
assert(equip({[11] = 901}) == 1 and equip({[11] = 901, [12] = 902}) == 1)
-- A two-hander against a pair
C_Item.GetItemInfo = function(item) return names[item], item, 4, level, nil, nil, nil, nil, item == 901 and "INVTYPE_2HWEAPON" or nil end
points[best.main], points[best.off] = 35, 20
assert(equip({[16] = 901}) == 2)
points[best.off] = 30
assert(equip({[16] = 901}) == 0)
ns.ItemWorth = worth
page.choices[2].scripts.OnClick()
assert(w.db.gearGoal and page.h == 6 and texts():find(gear.items[later.head]:match("^[^|]*"), 1, true))
page.choices[1].scripts.OnClick()
assert(not w.db.gearGoal and page.h == 2)
c.level = 60
c:event("PLAYER_LEVEL_UP")
c:flush()
assert(page.h == 4)
wearing = {}
-- Many items at once: one timer.
page:Later() page:Later()
assert(#c.timers == 1)
c:flush()
C_Item, GetInventoryItemID, GetInventoryItemLink, UnitFactionGroup, ITEM_QUALITY_COLORS = nil
