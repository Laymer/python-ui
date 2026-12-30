-- Crafts for gold: profits from prices, what is learned, what is worth learning, and the list without prices.
local c, ns = ...
local names = { "C_Item", "C_Spell", "C_TradeSkillUI", "IsPlayerSpell", "Auctionator", "GetTime", "GetProfessions", "GetProfessionInfo" }
local kept = {}
for _, name in ipairs(names) do kept[name] = _G[name] end
local time, spells, price, age, vendor, update = 1000, {}, {}, {}, {}, nil
GetTime = function() return time end
IsPlayerSpell = function(id) return spells[id] or false end
C_Item = { GetItemInfo = function(id) return "Item" .. tostring(id) end }
C_Spell = { GetSpellName = function(id) return "Spell" .. id end }
Auctionator = nil
GetProfessions = function() return 1 end
local rank = 300
GetProfessionInfo = function() return "Alchemy", "icon", rank, 300, 1, 0, 171 end
PythonUIDB = nil
c:event("ADDON_LOADED", "PythonUI")
c:event("PLAYER_LOGIN")
c:flush()
local G, L, Data, page = ns.GoldCrafts, ns.L, ns.RecipeData, ns.ProfessionPage

-- The data: whole numbers in the right count, every steady seller is there
local total = 0
for line, text in pairs(Data) do
    if type(line) == "number" then
        local have = {}
        for recipe in text:gmatch("[^;]+") do
            local n = select(2, recipe:gsub("%d+", "")) assert(n >= 6 and n % 2 == 0, recipe) total = total + 1
            have[tonumber(recipe:match("%d+"))] = true
        end
        for _, spell in ipairs(Data.good[line] or {}) do assert(have[spell], spell) end
    end
end
assert(total > 1500)

local function skill(r) return { { name = "Alchemy", rank = r, most = 300, line = 171 } } end
-- Without prices: steady sellers for the skill, the best first, no numbers
local list = G:Find(skill(180))
assert(not list.prices and #list.steady == 2 and list.steady[1].spell == 6624 and list.steady[2].spell == 6617 and not list.steady[1].own)
assert(#G:Find(skill(300)).steady == 4)
assert(not G:Find({ { name = "Herbalism", rank = 100, line = 182 } }).crafts and not G:Find({}).crafts)

-- Prices: 5% fee, vials from the vendor, the cheaper way counts
Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(who, id) assert(who == "Python UI") return price[id] end,
    GetAuctionAgeByItemID = function(_, id) return age[id] end, GetVendorPriceByItemID = function(_, id) return vendor[id] end,
    RegisterForDBUpdate = function(_, fn) update = fn end } } }
assert(not G:Find(skill(300)).prices and #G:Find(skill(300)).steady == 4 and update)
price = { [13444] = 10000, [13463] = 1000, [13467] = 2000 } -- Major Mana Potion: 2 Dreamfoil, 1 Icecap, 1 Crystal Vial for 500
list = G:Find(skill(300))
assert(list.prices and #list.steady == 0 and #list.mine == 0 and #list.learn == 1 and list.learn[1].profit == 9500 - 4500 and list.learn[1].materials == 4500)
spells[17580] = true list = G:Find(skill(300)) assert(list.known and #list.mine == 1 and #list.learn == 0)
assert(#G:Find(skill(200)).mine == 1) spells = {} assert(#G:Find(skill(200)).learn == 0) -- too high to learn
price[8925] = 100 assert(G:Find(skill(300)).learn[1].materials == 4100) price[8925] = nil
vendor[13467] = 500 assert(G:Find(skill(300)).learn[1].materials == 3000) vendor = {}
-- Old, missing and secret prices, and no profit
age[13444] = 8 assert(not G:Find(skill(300)).prices) age[13444] = 7 assert(G:Find(skill(300)).prices) age = {}
price[13467] = nil assert(not G:Find(skill(300)).prices) price[13467] = c.secret assert(not G:Find(skill(300)).prices)
price[13467] = 9000 list = G:Find(skill(300)) assert(list.prices and #list.learn == 0 and #list.steady == 0) price[13467] = 2000
Auctionator.API.v1.GetAuctionAgeByItemID = function() error("no") end assert(G:Find(skill(300)).prices)

-- The recipes of an open window are kept, not the ones of somebody else
local linked = false
C_TradeSkillUI = { GetAllRecipeIDs = function() return { 17580, 17573, c.secret } end, IsTradeSkillLinked = function() return linked end,
    GetRecipeInfo = function(id) return { learned = id == 17580 } end }
linked = true assert(not G:ReadRecipes() and not (ns.character.recipes or {})[17580])
linked = false assert(G:ReadRecipes() and ns.character.recipes[17580] and not ns.character.recipes[17573] and not G:ReadRecipes())

-- The page, and new prices
local function says(text) for _, line in ipairs(page.lines) do if line.shown and tostring(line.text):find(text, 1, true) then return true end end return false end
ns.SpecWindow:Open("professions") page:Redraw()
assert(says(L.goldCrafts) and says("Item13444") and says(L.goldCraftProfit:format(ns:Money(5000), ns:Money(4500))) and says(L.goldCraftNote))
price[13444] = 20000 page:Redraw() assert(says(ns:Money(5000))) update() page:Redraw() assert(says(ns:Money(14500)))
ns.character.recipes = nil update() page:Redraw() assert(says(L.goldCraftOpen) and says(L.goldCraftLearn))
Auctionator = nil time = time + 61 page:Redraw() assert(says(L.goldCraftAddon) and says(L.goldCraftSteadyNew:format("Alchemy")))
ns.character.recipes = 5 time = time + 61 page:Redraw()
ns.Components:Set("professions", "gold", false) c:flush() page:Redraw() assert(not says(L.goldCrafts))
for _, name in ipairs(names) do _G[name] = kept[name] end
