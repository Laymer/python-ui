-- Component "readyList": on the way into a new dungeon or raid, a short note about what is not ready: damaged gear,
-- missing buffs, poisons or blessings, little ammunition, full bags. Nothing wrong, no note. It goes away by itself
-- and is never there in combat. What the game does not tell is left out.
local _, ns = ...
local L = ns.L

local List = {
    id = "readyList", title = "Ready List",
    defaults = { enabled = true, scale = 1, gear = true, wear = 30, buffs = true, ammo = true, arrows = 200, bags = true, slots = 5 },
    options = {
        { type = "toggle", key = "gear", label = "Damaged gear" },
        { type = "slider", key = "wear", label = "Gear is damaged below this percentage", min = 10, max = 90, step = 5 },
        { type = "toggle", key = "buffs", label = "My missing buffs, poisons and blessings",
            tooltip = "The same ones that the Buff Reminder knows. It also works when the Buff Reminder is switched off." },
        { type = "toggle", key = "ammo", label = "Little ammunition", tooltip = "For hunters." },
        { type = "slider", key = "arrows", label = "Ammunition is little below", min = 50, max = 1000, step = 50 },
        { type = "toggle", key = "bags", label = "Few free bag slots" },
        { type = "slider", key = "slots", label = "Free bag slots are few below", min = 1, max = 20, step = 1 },
    },
}
ns.ReadyList = List

local WAIT = 4          -- seconds after the loading screen until the game knows the buffs
local AFTER = 2         -- seconds after a fight that was in the way
local LATE = 120        -- a fight later than this is part of the dungeon
local HOLD = 14
local TOP, REMINDER = 150, 90 -- REMINDER: the height of the Buff Reminder with two lines
local BUFFS, BAGS = 4, 4
local SHIRT, TABARD = 4, 19
local BAG, AMMO = "Interface\\Icons\\INV_Misc_Bag_08", "Interface\\Icons\\INV_Ammo_Arrow_02"

local db
local enabled = false
local entered           -- when the player came in, while a look is still to come
local note              -- the ticket of the note on the screen
local read = ns.Battle.Read

local function count(value) return ns:Readable(value) and type(value) == "number" and value >= 0 and value or nil end

---------------------------------------------------------------------------
-- What is not ready. Each returns a line and pictures, or nothing.
---------------------------------------------------------------------------

local function gear()
    local worn, worst, picture = 0, nil, nil
    for slot = 1, TABARD - 1 do
        if slot ~= SHIRT and GetInventoryItemDurability then
            local ok, now, full = pcall(GetInventoryItemDurability, slot)
            now, full = ok and count(now), ok and count(full)
            local left = now and full and full > 0 and now / full * 100
            if left and left < db.wear then
                worn = worn + 1
                if not worst or left < worst then worst, picture = left, read(GetInventoryItemTexture, "player", slot) end
            end
        end
    end
    if worn == 0 then return end
    local pieces = worn == 1 and L.readyPiece or L.readyPieces:format(worn)
    return worst == 0 and L.readyBroken:format(pieces) or L.readyGear:format(pieces, math.ceil(worst)), { picture }
end

local function buffs()
    local list = ns.BuffReminder and ns.BuffReminder:Missing() or {}
    local names, pictures, more = {}, {}, 0
    for _, item in ipairs(list) do
        if item.brief then -- it would be over before the first fight
        elseif #names < BUFFS then
            names[#names + 1] = item.name
            pictures[#pictures + 1] = read(C_Spell and C_Spell.GetSpellTexture, item.spell)
        else
            more = more + 1
        end
    end
    if #names == 0 then return end
    local text = table.concat(names, ", ")
    return L.readyBuffs:format(more > 0 and L.andMore:format(text, more) or text), pictures
end

-- Also for Supplies.lua
function List.Ammo(limit)
    if select(2, UnitClass("player")) ~= "HUNTER" or read(UnitUsesAmmo, "player") ~= true or not GetInventoryItemTexture then return end
    local ok, picture = pcall(GetInventoryItemTexture, "player", INVSLOT_AMMO or 0)
    if not ok or not ns:Readable(picture) then return end
    if not picture then return L.readyNoAmmo, { AMMO } end
    local left = count(read(GetInventoryItemCount, "player", INVSLOT_AMMO or 0))
    if left and left < limit then return L.readyAmmo:format(left), { picture } end
end

-- Also for Supplies.lua. nil: the game does not tell
function List.Free()
    if not (C_Container and C_Container.GetContainerNumFreeSlots) then return end
    local free = 0
    for bag = 0, BAGS do
        local ok, slots, family = pcall(C_Container.GetContainerNumFreeSlots, bag)
        slots = ok and count(slots)
        if not slots or not ns:Readable(family) then return end
        if family == nil or family == 0 then free = free + slots end -- not a quiver or a bag for herbs
    end
    return free
end

local function ammo() return List.Ammo(db.arrows) end

local function bags()
    local free = List.Free()
    if free and free < db.slots then return free == 0 and L.readyFull or L.readyBags:format(free), { BAG } end
end

local CHECKS = { { "gear", gear }, { "buffs", buffs }, { "ammo", ammo }, { "bags", bags } }

-- { lines }, { pictures }
function List:Look()
    local lines, pictures = {}, {}
    for _, check in ipairs(CHECKS) do
        if db[check[1]] then
            local line, own = check[2]()
            lines[#lines + 1] = line
            for _, picture in ipairs(line and own or {}) do pictures[#pictures + 1] = picture end
        end
    end
    return lines, pictures
end

---------------------------------------------------------------------------
-- The note
---------------------------------------------------------------------------

-- Below the Buff Reminder, which may tell about the same buffs at the same time
local function top()
    local reminder = ns.Components.byID.buffReminder
    local own = reminder and reminder.db
    if not own or not own.enabled or own.height > TOP + 180 then return TOP end
    return math.max(TOP, own.height + REMINDER * own.scale)
end

function List:Tell(lines, pictures)
    if not ns.Notice then return end
    note = ns.Notice:Show(L.readyTitle, table.concat(lines, "\n"), pictures, { top = top(), scale = db.scale, hold = HOLD })
end

function List:Hide()
    if note and ns.Notice then ns.Notice:Hide(note) end
    note = nil
end

local function later(seconds)
    local mine = entered
    C_Timer.After(seconds, function()
        if entered ~= mine or not enabled or InCombatLockdown() then return end -- the end of the fight looks again
        entered = nil
        ns:Try("readyList", function()
            local lines, pictures = List:Look()
            if #lines > 0 then List:Tell(lines, pictures) end
        end)
    end)
end

-- Called by Dungeon.lua with every new run
function List:Enter()
    if not enabled then return end
    entered = GetTime()
    later(WAIT)
end

function List:Leave()
    entered = nil
    self:Hide()
end

function List:Example()
    if not enabled then return ns:Report(L.readyOff) end
    if InCombatLockdown() then return end
    self:Tell({ L.readyGear:format(L.readyPieces:format(2), 12), L.readyBags:format(3) }, { "Interface\\Icons\\INV_Chest_Chain", BAG })
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then return List:Hide() end
    if not entered then return end
    if GetTime() - entered > LATE then entered = nil else later(AFTER) end
end)
for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do pcall(events.RegisterEvent, events, event) end

List.actions = { { title = List.title, label = L.battlePreview, run = function() List:Example() end } }

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

function List:OnInitialize(saved) db = saved end
function List:SetScale() end -- the next note has it
function List:SetEnabled(on)
    enabled = on and true or false
    if not enabled then self:Leave() end
end
function List:ApplyTheme() end

ns.Components:Register(List)
