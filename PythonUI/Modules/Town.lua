-- Component "town": a message when a new level unlocks spells at the trainer, and help at vendors.
--
-- Trainer: the game tells what a trainer teaches only while his window is open. The list is kept for each
-- character and compared with every new level.
-- Vendor: sells gray items and repairs, each with a switch of its own. Both are off until the player wants them.
local _, ns = ...
local L = ns.L

local Town = {
    id = "town",
    title = "Town and Leveling",
    defaults = { enabled = true, scale = 1, trainer = true, sellJunk = false, repair = false },
    options = {
        { key = "trainer", label = "Tell me about new spells at my trainer", type = "toggle",
            tooltip = "When you reach a level that unlocks something. Visit your trainer once, so that the addon knows the list." },
        { key = "sellJunk", label = "Sell gray items at vendors", type = "toggle",
            tooltip = "As soon as the vendor opens. The buyback tab has them until you log out. Hold Shift while you open a vendor to skip it." },
        { key = "repair", label = "Repair everything at vendors", type = "toggle",
            tooltip = "With your own gold. Hold Shift while you open a vendor to skip it." },
    },
}
ns.Town = Town

local AFTER_LEVEL = 5   -- the game shows its own message for the new level first
local OPEN, SOLD = 0.3, 1.2 -- seconds until the vendor is ready, and until the money has arrived
local MOST = 6          -- names in one message
local db
local enabled = false
local visit = 0         -- a new number for every vendor
local open = false
local reading, hinted = false, false

local function read(fn, ...)
    if not fn then return end
    local value = fn(...)
    if ns:Readable(value) then return value end
end

---------------------------------------------------------------------------
-- Trainer
---------------------------------------------------------------------------

local function list()
    local character = ns.character
    if not character then return {} end
    if type(character.trainer) ~= "table" then character.trainer = {} end
    return character.trainer
end

function Town:ReadTrainer()
    if read(IsTradeskillTrainer) then return end
    local count = read(GetNumTrainerServices)
    if type(count) ~= "number" or not GetTrainerServiceInfo then return end
    local known = list()
    for index = 1, count do
        local name, kind, icon, level, rank = GetTrainerServiceInfo(index)
        if ns:Readable(name) and ns:Readable(kind) and ns:Readable(level) and type(name) == "string" and name ~= "" then
            rank = ns:Readable(rank) and type(rank) == "string" and rank or ""
            local key = name .. "|" .. rank
            if kind == "used" then
                known[key] = nil
            elseif (kind == "available" or kind == "unavailable") and type(level) == "number" and level > 0 then
                local cost = read(GetTrainerServiceCost, index)
                known[key] = {
                    name = rank ~= "" and name .. " (" .. rank .. ")" or name, level = level,
                    cost = type(cost) == "number" and cost or 0, icon = ns:Readable(icon) and icon or nil,
                }
            end
        end
    end
    -- What the player has filtered out is not in the list.
    if not hinted and read(GetTrainerServiceTypeFilter, "unavailable") == false then
        hinted = true
        ns:Report(L.trainerFilter)
    end
end

-- { { name, level, cost, icon }, ... } that this level unlocks, by name
function Town:Unlocked(level)
    local result = {}
    for _, item in pairs(list()) do
        if type(item) == "table" and item.level == level and type(item.name) == "string" then result[#result + 1] = item end
    end
    table.sort(result, function(a, b) return a.name < b.name end)
    return result
end

function Town:Tell(level)
    local spells = self:Unlocked(level)
    if #spells == 0 then return end
    local names, icons, cost = {}, {}, 0
    for i, item in ipairs(spells) do
        cost = cost + (type(item.cost) == "number" and item.cost or 0)
        if i <= MOST then names[i], icons[#icons + 1] = item.name, item.icon end
    end
    local text = table.concat(names, ", ")
    if #spells > MOST then text = L.andMore:format(text, #spells - MOST) end
    if cost > 0 then text = text .. "\n" .. L.trainerCost:format(ns:Money(cost)) end
    ns.Notice:Show(L.trainerNew:format(level), text, icons)
end

---------------------------------------------------------------------------
-- Vendor
---------------------------------------------------------------------------

local function money()
    local value = read(GetMoney)
    return type(value) == "number" and value or 0
end

local function sell()
    local vendor = C_MerchantFrame
    if not (db.sellJunk and vendor and vendor.SellAllJunkItems) then return false end
    local count = read(vendor.GetNumJunkItems)
    if not read(vendor.IsSellAllJunkEnabled) or type(count) ~= "number" or count <= 0 then return false end
    vendor.SellAllJunkItems()
    return true
end

local function repair()
    if not (db.repair and RepairAllItems and GetRepairAllCost and read(CanMerchantRepair)) then return end
    local cost, can = GetRepairAllCost()
    if not (ns:Readable(cost) and ns:Readable(can)) or not can or type(cost) ~= "number" or cost <= 0 then return end
    if cost > money() then return L.vendorPoor:format(ns:Money(cost)) end
    RepairAllItems()
    return L.vendorRepaired:format(ns:Money(cost))
end

function Town:Vendor()
    visit = visit + 1
    local mine = visit
    if not enabled or not (db.sellJunk or db.repair) or read(IsShiftKeyDown) then return end
    C_Timer.After(OPEN, function()
        if mine ~= visit or not open then return end
        local before, sold = money(), sell()
        local function finish()
            local parts = {}
            local earned = sold and money() - before or 0
            if earned > 0 then parts[1] = L.vendorSold:format(ns:Money(earned)) end
            -- After the sale, so that its money can pay for it
            if mine == visit and open then parts[#parts + 1] = repair() end
            if parts[1] then ns:Report(table.concat(parts, " ")) end
        end
        if sold then C_Timer.After(SOLD, function() ns:Try("town.vendor", finish) end) else finish() end
    end)
end

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

local handlers = {
    PLAYER_LEVEL_UP = function(level)
        if not db.trainer or not ns:Readable(level) or type(level) ~= "number" then return end
        C_Timer.After(AFTER_LEVEL, function() ns:Try("town.level", Town.Tell, Town, level) end)
    end,
    MERCHANT_SHOW = function() open = true Town:Vendor() end,
    MERCHANT_CLOSED = function() open = false end,
}
local function trainer()
    if reading then return end
    reading = true
    C_Timer.After(0.2, function()
        reading = false
        ns:Try("town.trainer", Town.ReadTrainer, Town)
    end)
end
handlers.TRAINER_SHOW, handlers.TRAINER_UPDATE, handlers.TRAINER_SERVICE_INFO_NAME_UPDATE = trainer, trainer, trainer

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, ...)
    if db and enabled then handlers[event](...) end
end)
for event in pairs(handlers) do pcall(events.RegisterEvent, events, event) end

Town.actions = { { title = L.ranksTitle, label = L.ranksLook, run = function() ns.OldRanks:Open() end } }

function Town:OnInitialize(savedOptions) db = savedOptions end
function Town:SetScale(scale)
    if ns.Notice then ns.Notice:SetScale(scale) end
end
function Town:SetEnabled(on) enabled = on and true or false end
function Town:ApplyTheme() end

ns.Components:Register(Town)
