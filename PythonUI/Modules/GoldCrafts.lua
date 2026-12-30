-- Which crafts bring gold, on the page of the professions. With prices of the own realm, from the addon Auctionator:
-- what one craft sells for, less the fee of the auction house and the materials. Without them: a few steady sellers
-- that guides name, and no numbers.
local _, ns = ...
local L, Data = ns.L, ns.RecipeData

local Gold = {}
ns.GoldCrafts = Gold

local CALLER = "Python UI"
local KEEP = 0.95           -- the auction house takes 5%
local OLD = 7               -- days: older prices say little
local HIGHEST = 300
local MINE, LEARN, STEADY = 5, 3, 4
local FRESH = 60            -- seconds until the list is made again

local lists = {}            -- skill line -> recipes
local made, madeAt, madeFor
local listening = false
local read = ns.Battle.Read

local function count(value) return ns:Readable(value) and type(value) == "number" and value > 0 and value < math.huge and value or nil end

local function recipes(line)
    if lists[line] then return lists[line] end
    local list = {}
    for text in (Data[line] or ""):gmatch("[^;]+") do
        local all = {}
        for number in text:gmatch("%d+") do all[#all + 1] = tonumber(number) end
        local recipe = { spell = all[1], item = all[2], amount = all[3], skill = all[4], needs = {} }
        for at = 5, #all, 2 do recipe.needs[#recipe.needs + 1] = { all[at], all[at + 1] } end
        list[#list + 1] = recipe
    end
    lists[line] = list
    return list
end

---------------------------------------------------------------------------
-- What the player has learned
---------------------------------------------------------------------------

local function saved()
    local character = ns.character
    if not character then return {} end
    if type(character.recipes) ~= "table" then character.recipes = {} end
    return character.recipes
end

-- While a profession is open: the game lists its recipes
function Gold:ReadRecipes()
    local api = C_TradeSkillUI
    local all = read(api and api.GetAllRecipeIDs)
    if type(all) ~= "table" or read(api.IsTradeSkillLinked) == true or read(api.IsTradeSkillGuild) == true then return end
    local known, new = saved(), false
    for _, spell in ipairs(all) do
        local info = ns:Readable(spell) and read(api.GetRecipeInfo, spell)
        if type(info) == "table" and ns:Readable(info.learned) and info.learned == true and not known[spell] then known[spell], new = true, true end
    end
    if new then
        made = nil
        return true
    end
end

local function learned(spell)
    return saved()[spell] == true or read(IsPlayerSpell, spell) == true
end

---------------------------------------------------------------------------
-- Prices
---------------------------------------------------------------------------

local function api()
    local all = Auctionator and Auctionator.API and Auctionator.API.v1
    if not all or not all.GetAuctionPriceByItemID then return end
    if not listening and all.RegisterForDBUpdate then
        listening = true
        pcall(all.RegisterForDBUpdate, CALLER, function() made = nil end)
    end
    return all
end

-- What one costs at the auction house. nil: nobody knows, or it is too old
local function auction(prices, id)
    local price = count(read(prices.GetAuctionPriceByItemID, CALLER, id))
    if not price then return end
    local age = prices.GetAuctionAgeByItemID and read(prices.GetAuctionAgeByItemID, CALLER, id)
    if type(age) == "number" and age > OLD then return end
    return price
end

local function cost(prices, id)
    local vendor = Data.vendor[id] or count(prices.GetVendorPriceByItemID and read(prices.GetVendorPriceByItemID, CALLER, id))
    local price = auction(prices, id)
    return vendor and price and math.min(vendor, price) or vendor or price
end

-- profit, materials of one craft
local function profit(prices, recipe)
    local price = auction(prices, recipe.item)
    if not price then return end
    local all = 0
    for _, need in ipairs(recipe.needs) do
        local one = cost(prices, need[1])
        if not one then return end
        all = all + one * need[2]
    end
    return math.floor(price * recipe.amount * KEEP - all), all
end

---------------------------------------------------------------------------
-- The list
---------------------------------------------------------------------------

local function nameOf(recipe)
    local name = read(C_Item and C_Item.GetItemInfo, recipe.item)
    if type(name) == "string" then return name end
    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, recipe.item) end
    name = read(C_Spell and C_Spell.GetSpellName, recipe.spell)
    return type(name) == "string" and name or nil
end

local function first(list, most)
    table.sort(list, function(a, b)
        if a.profit ~= b.profit then return (a.profit or 0) > (b.profit or 0) end
        return a.order < b.order
    end)
    local result = {}
    for _, entry in ipairs(list) do
        if #result == most then break end
        entry.name = nameOf(entry)
        if entry.name then result[#result + 1] = entry end
    end
    return result
end

-- { mine = { { name, profit, materials, skill }, ... }, learn = { ... }, steady = { ... }, prices = true, known = true, crafts = true }
function Gold:Find(skills)
    local prices = api()
    local mine, learn, steady, any, known, crafts = {}, {}, {}, false, false, false
    for _, skill in ipairs(skills) do
        local good = {}
        for i, spell in ipairs(Data.good[skill.line] or {}) do good[spell] = i end
        for i, recipe in ipairs(recipes(skill.line)) do
            crafts = true
            local own = learned(recipe.spell)
            known = known or own
            if own or recipe.skill <= skill.rank or skill.rank >= HIGHEST then
                local entry = { item = recipe.item, spell = recipe.spell, skill = skill.name, order = #mine + #learn + i }
                local gain, materials
                if prices then gain, materials = profit(prices, recipe) end
                any = any or gain ~= nil
                if gain and gain > 0 then
                    entry.profit, entry.materials = gain, materials
                    local list = own and mine or learn
                    list[#list + 1] = entry
                elseif good[recipe.spell] then
                    entry.own, entry.order = own, -recipe.skill -- the best one for the skill first
                    steady[#steady + 1] = entry
                end
            end
        end
    end
    return { mine = first(mine, MINE), learn = first(learn, LEARN), steady = any and {} or first(steady, STEADY), prices = any, known = known, crafts = crafts }
end

function Gold:List(skills)
    local id = {}
    for i, skill in ipairs(skills) do id[i] = tostring(skill.line) .. ":" .. skill.rank end
    id = table.concat(id, " ")
    if not made or madeFor ~= id or GetTime() - madeAt > FRESH then
        made, madeFor, madeAt = self:Find(skills), id, GetTime()
    end
    return made
end

function Gold:Draw(page, skills)
    if #skills == 0 then return end
    local list = self:List(skills)
    if not list.crafts then return end
    page:Line(L.goldCrafts, page.styles.heading)
    local function draw(entries, text)
        for i, entry in ipairs(entries) do
            page:Stat(tostring(i), entry.name, { { reason = text(entry) } }, i == 1 and 1 or 0.45)
        end
    end
    if list.prices then
        draw(list.mine, function(entry) return L.goldCraftProfit:format(ns:Money(entry.profit), ns:Money(entry.materials)) end)
        if #list.mine == 0 then page:Line(list.known and L.goldCraftNone or L.goldCraftOpen, page.styles.note) end
        if #list.learn > 0 then
            page:Line(L.goldCraftLearn, page.styles.heading)
            draw(list.learn, function(entry) return L.goldCraftNew:format(entry.skill, ns:Money(entry.profit)) end)
        end
        page:Line(L.goldCraftNote, page.styles.note)
    else
        draw(list.steady, function(entry) return entry.own and L.goldCraftSteady:format(entry.skill) or L.goldCraftSteadyNew:format(entry.skill) end)
        page:Line(api() and L.goldCraftScan or L.goldCraftAddon, page.styles.note)
    end
    page.y = page.y + 4
end
