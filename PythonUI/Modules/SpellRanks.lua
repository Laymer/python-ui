-- A new rank of a spell takes the place of the old one on the action bars, on every page and in every form.
--
-- Only a button that held the highest known rank until now is changed. A lower rank that the player keeps on
-- purpose, such as a cheap heal, stays, and so do macros. Whenever the game does not tell, nothing is changed.
-- The switch is the option "newRanks" of the component "actionBars".
local _, ns = ...
local L = ns.L

local Ranks = {}
ns.SpellRanks = Ranks

local SLOTS = 180
local SETTLE = 0.5  -- a trainer teaches several spells at once
local START = 5     -- after a loading screen the spellbook takes a moment

local top = {}      -- slot -> the spell on it, as long as that was the highest rank
local learned = {}  -- name -> the last spell learned with that name
local failed = {}   -- slot -> a spell that the game did not put there
local ready, planned = false, false
local entered = 0

local function read(fn, ...)
    if not fn then return end
    local value = fn(...)
    if ns:Readable(value) then return value end
end

local function wanted()
    local entry = ns.Components.byID.actionBars
    return entry and entry.db and entry.db.newRanks and true or false
end

local function spellOn(slot)
    local kind, id = GetActionInfo(slot)
    if ns:Readable(kind) and ns:Readable(id) and kind == "spell" and type(id) == "number" and id > 0 then return id end
end

-- true, false, or nil if the spell is not in the spellbook
local function isTop(id)
    local book = C_SpellBook
    if not (book and book.FindSpellBookSlotForSpell and book.IsSpellBookItemLowRank) then return end
    local index, bank = book.FindSpellBookSlotForSpell(id, true, false)
    if not (ns:Readable(index) and ns:Readable(bank)) then return end
    if not (index and bank) then -- in a flyout menu of the spellbook, or not known
        if read(book.IsSpellKnown, id) then return read(C_ActionBar and C_ActionBar.IsHighestSpellRank, id) end
        return
    end
    -- Asked for an old rank, the game may name the place of the new one.
    local item = read(book.GetSpellBookItemInfo, index, bank)
    if type(item) == "table" and ns:Readable(item.spellID) and ns:Readable(item.actionID)
        and item.spellID ~= id and item.actionID ~= id then return false end
    local low = read(book.IsSpellBookItemLowRank, index, bank)
    if low == nil then return end
    return not low
end

local function nameOf(id)
    local name = read(C_Spell and C_Spell.GetSpellName, id)
    return type(name) == "string" and name ~= "" and name or nil
end

-- The highest known rank of the spell with this number
local function newest(old)
    local name = nameOf(old)
    if not name then return end
    local info = read(C_Spell.GetSpellInfo, name)
    for _, id in pairs({ learned[name] or false, type(info) == "table" and info.spellID or false }) do
        if ns:Readable(id) and id and id ~= old and nameOf(id) == name and isTop(id)
            and read(C_SpellBook.IsSpellKnown, id) then return id end
    end
end

-- True if the spell is on the button afterwards. What was there is on the cursor then and goes away.
local function put(slot, id)
    C_Spell.PickupSpell(id)
    local kind, _, _, held = GetCursorInfo()
    if ns:Readable(kind) and kind == "spell" and (not ns:Readable(held) or held == nil or held == id) then
        if C_ActionBar and C_ActionBar.PutActionInSlot then C_ActionBar.PutActionInSlot(slot) else PlaceAction(slot) end
    end
    ClearCursor()
    return spellOn(slot) == id
end

local function titleOf(id)
    local rank = read(C_Spell.GetSpellSubtext, id)
    return (nameOf(id) or "?") .. (type(rank) == "string" and rank ~= "" and " (" .. rank .. ")" or "")
end

function Ranks:Look()
    if not ready then return end
    if not wanted() then
        top, learned = {}, {}
        return
    end
    if GetCursorInfo() then return self:Later(1) end -- the player is moving something
    local known, better, told, names = {}, {}, {}, {}
    local function highest(id)
        if known[id] == nil then
            local is = isTop(id)
            known[id] = is == nil and "unknown" or is
        end
        return known[id]
    end
    for slot = 1, SLOTS do
        local id = spellOn(slot)
        if not id then
            top[slot] = nil
        elseif highest(id) == true then
            top[slot] = id
        elseif top[slot] ~= id then
            top[slot] = nil -- put there as a low rank
        elseif highest(id) == false then
            if better[id] == nil then better[id] = newest(id) or false end
            local new = better[id]
            if new and failed[slot] ~= new then
                if put(slot, new) then
                    top[slot], failed[slot] = new, nil
                    if not told[new] then told[new], names[#names + 1] = true, titleOf(new) end
                else
                    failed[slot] = new
                end
            end
        end
    end
    if names[1] then ns:Report(L.newRanks, table.concat(names, ", ")) end
end

-- { { old =, new =, from =, to =, icon =, slots = { } }, ... }: every old rank on the bars, by name
function Ranks:Old()
    local list, byID = {}, {}
    for slot = 1, SLOTS do
        local id = spellOn(slot)
        if id and byID[id] == nil then
            local new = isTop(id) == false and newest(id)
            byID[id] = new and { old = id, new = new, from = titleOf(id), to = titleOf(new), icon = read(C_Spell.GetSpellTexture, new), slots = {} } or false
            if new then list[#list + 1] = byID[id] end
        end
        if id and byID[id] then table.insert(byID[id].slots, slot) end
    end
    table.sort(list, function(a, b) return a.from < b.from end)
    return list
end

-- Lines of Old() that the player has chosen, out of combat. Returns the names of what is on the bars now,
-- nil: there is something on the cursor.
function Ranks:Replace(list)
    if GetCursorInfo() then return end
    local names = {}
    for _, item in ipairs(list) do
        local done = false
        for _, slot in ipairs(item.slots) do
            if spellOn(slot) == item.old and put(slot, item.new) then top[slot], done = item.new, true end
        end
        if done then names[#names + 1] = item.to end
    end
    return names
end

function Ranks:Later(seconds)
    if planned then return end
    planned = true
    C_Timer.After(seconds or SETTLE, function()
        planned = false
        ns:RunOutOfCombat("spellRanks", function() Ranks:Look() end)
    end)
end

local events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "LEARNED_SPELL_IN_SKILL_LINE", "SPELLS_CHANGED", "ACTIONBAR_SLOT_CHANGED" }) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, id)
    if event == "PLAYER_ENTERING_WORLD" then
        ready, entered = false, entered + 1
        local mine = entered
        C_Timer.After(START, function()
            if mine ~= entered then return end
            ready = true
            Ranks:Later()
        end)
        return
    end
    if not ready then return end
    if event == "LEARNED_SPELL_IN_SKILL_LINE" and ns:Readable(id) and type(id) == "number" then
        local name = nameOf(id)
        if name then learned[name] = id end
    end
    Ranks:Later()
end)
