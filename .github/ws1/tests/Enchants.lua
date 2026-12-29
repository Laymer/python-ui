-- The enchant page: complete lists, what the worn pieces have, and the two sides of a feral druid.
local c, ns = ...
local data = ns.Enchants
local used, n = {}, 0
for class, entry in pairs(ns.Classes) do
    for _, spec in ipairs(entry) do
        n = n + 1
        for mode, text in pairs(assert(data.classes[class][spec.key], class .. spec.key)) do
            local where = class .. " " .. spec.key .. " " .. mode
            assert(select(2, text:gsub(",", "")) == #data.slots - 1, where)
            local list, count = ns:EnchantList(class, spec.key, mode), 0
            for _, choice in pairs(list) do
                count = count + 1
                assert(choice[1] ~= choice[2], where)
                for _, id in ipairs(choice) do
                    assert(data.names[id], where .. " " .. id):match("^[^|]+|[^|]+")
                    used[id] = true
                end
            end
            assert(count >= 9 and (list.main or list.two) and list.head and list.chest and list.feet, where)
            -- Kits fit on these four only.
            for slot, choice in pairs(list) do
                for _, id in ipairs(choice) do
                    local kit = data.names[id]:match("|Armor kit$")
                    assert(not kit or slot == "chest" or slot == "hands" or slot == "legs" or slot == "feet", where .. " " .. slot)
                    assert(not data.names[id]:match("|Arcanum$") or slot == "head" or slot == "legs", where .. " " .. slot)
                end
            end
        end
    end
end
assert(n == 27)
for id in pairs(data.names) do assert(used[id], "unused " .. id) end

PythonUIDB = nil
c.class = "ROGUE"
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
ns:SetOverride("SUBTLETY")
local w, page = ns.SpecWindow, ns.EnchantPage
local function texts()
    local all = {}
    for i = 1, page.n do all[i] = page.lines[i].text end
    return table.concat(all, "\n")
end
w.tabs[5].scripts.OnClick()
assert(w.db.page == "enchants" and page.s == 10 and page.h == 0)
assert(not texts():find("worn pieces") and texts():find("Crusader", 1, true) and not texts():find(ns.L.enchantNone, 1, true))
-- The tooltip shows spells and items.
local shown
GameTooltip = {SetOwner=function() end, SetHyperlink=function(_, link) shown = link end, Show=function() end, Hide=function() end}
page.spots[1].scripts.OnEnter() assert(shown == "item:11647")
page.spots[2].scripts.OnEnter() assert(shown == "spell:1249059")
page.spots[2].scripts.OnClick()
GameTooltip = nil

local worn = {}
GetInventoryItemLink = function(_, place) return worn[place] end
GetInventoryItemID = function(_, place) return worn[place] ~= c.secret and worn[place] and 5 or nil end
local where = "INVTYPE_WEAPON"
C_Item = {GetItemInfoInstant=function() return 5, "", "", where, 1, 2, 7 end}
Enum.TooltipDataLineType = {ItemEnchantmentPermanent=15}
C_TooltipInfo = {GetInventoryItem=function(_, place)
    return {lines={{type=0, leftText="Old Helm"}, {type=c.secret}, {type=15, leftText=place == 1 and "+8 Agility" or c.secret}}}
end}
worn = {[1]="|Hitem:10:2543:0|h", [2]="|Hitem:11::0|h", [5]="|Hitem:12:0:0|h", [8]="|Hitem:13:77:0|h", [16]=c.secret}
page:Redraw(true)
local all = texts()
assert(all:find("2 of 4 worn pieces enchanted", 1, true) and all:find("Now: +8 Agility", 1, true))
assert(all:find(ns.L.enchantOther, 1, true) and select(2, all:gsub(ns.L.enchantNone, "")) == 2)
-- A two-hander counts for its own line only.
ns:SetOverride("DEFAULT")
assert(page.s == 0 and texts():find(ns.L.pickSpec, 1, true))
c.class = "MAGE"
c:event("PLAYER_ENTERING_WORLD")
c:flush()
ns:SetOverride("FROST")
worn = {[16]="|Hitem:10:9:0|h"}
page:Redraw(true)
assert(texts():find("1 of 1 worn", 1, true))
where = "INVTYPE_2HWEAPON"
page:Redraw(true)
assert(texts():find("1 of 1 worn", 1, true))
c.class = "DRUID"
c:event("PLAYER_ENTERING_WORLD")
c:flush()
ns:SetOverride("FERAL")
assert(page.h == 2 and texts():find("Crusader", 1, true))
page.choices[2].scripts.OnClick()
assert(w.db.gearMode == "tank" and texts():find("Wild Leather Armor Kit", 1, true) and not texts():find("Crusader", 1, true))
C_Item, C_TooltipInfo, GetInventoryItemLink, GetInventoryItemID, Enum.TooltipDataLineType = nil
c.timers = {}
