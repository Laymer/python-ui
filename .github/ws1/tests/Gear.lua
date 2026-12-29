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
w.tabs[4].scripts.OnClick()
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
local events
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
assert(equip({[12] = list.ring1}) == 1)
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
-- Many items at once: one timer.
page:Later() page:Later()
assert(#c.timers == 1)
c:flush()
C_Item, GetInventoryItemID, GetInventoryItemLink, UnitFactionGroup, ITEM_QUALITY_COLORS = nil
