-- Finds out the specialization of the target, the focus and the members of the group. The game tells it only after an inspection, which
-- needs the other player to be close by and on the same side. Enemies give theirs away: by a spell or a buff
-- that takes a talent (Signatures.lua). The deepest talent seen decides, and an inspection beats them all.
-- Known ones are remembered for the session.
--
--   ns.Inspect:Watch(callback)   start, callback runs after a new target or focus and after something new is known
--   ns.Inspect:AskGroup()        asks about the members of the group one after the other, those nearby
--   ns.Inspect:Pending(unit)     true for a moment, while the answer of the game is on its way
--   ns.Inspect:Spec(unit)        "SUBTLETY", "DEFAULT" (no clear one) or nil (not known yet)
local _, ns = ...
local Inspect = { known = {}, seen = {} }
ns.Inspect = Inspect

local GAP, AGAIN = 1, 2.5     -- seconds between questions: for a new target, for the same one
local PATIENCE = 1            -- seconds that Pending lasts for an answer that does not come
local MOST = 5                -- questions for one target without an answer; one too far away is looked at again
local SAME = 30               -- seconds in which another answer about the same one brings nothing new
local FRESH = 900             -- seconds until a known one is asked again

local ROUND, SLOW = 3, 6      -- seconds between two members of the group: one answers, all are too far away

local GROUP = { "party1", "party2", "party3", "party4" }
local tickets, waiting = {}, {} -- of "target" and "focus"
local lastAsked, lastGuid = -math.huge
local callbacks = {}

local function changed()
    for _, callback in ipairs(callbacks) do callback() end
end

local function guidOf(unit)
    local guid = UnitGUID(unit)
    return ns:Readable(guid) and type(guid) == "string" and guid or nil
end

local function yes(value)
    return ns:Readable(value) and value and true or false
end

-- The tree with the deepest talent seen, nil if there is none or two are equal
local function guess(points)
    local most, key = 0
    for spec, needed in pairs(points or {}) do
        if needed > most then most, key = needed, spec elseif needed == most then key = nil end
    end
    return key
end

function Inspect:Spec(unit)
    local guid = guidOf(unit) or false
    local entry = self.known[guid]
    return entry and entry.key or guess(self.seen[guid])
end

function Inspect:Pending(unit)
    if next(waiting) == nil then return false end
    local guid = guidOf(unit)
    return guid ~= nil and (waiting.target == guid or waiting.focus == guid)
end

---------------------------------------------------------------------------
-- What gives a specialization away
---------------------------------------------------------------------------

-- class -> name of the spell -> { key, points }. By name, because every rank has a number of its own.
local byName, any
local names = {} -- number of a spell -> its name, false if it is of no use

local function nameOf(id)
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
    return ns:Readable(name) and type(name) == "string" and name or nil
end

local function telling(id)
    if not ns:Readable(id) or type(id) ~= "number" then return end
    if not byName then
        byName, any = {}, {}
        for class, specs in pairs(ns.Signatures) do
            byName[class] = {}
            for key, spells in pairs(specs) do
                for spell, points in pairs(spells) do
                    local name = nameOf(spell)
                    if name then byName[class][name], any[name] = { key = key, points = points }, true end
                end
            end
        end
    end
    if names[id] == nil then
        local name = nameOf(id)
        names[id] = name and any[name] and name or false
    end
    return names[id]
end

-- True if that spell of this unit tells something new.
local function note(unit, id)
    local name = telling(id)
    if not name or not yes(UnitIsPlayer(unit)) then return end
    local guid = guidOf(unit)
    local _, class = UnitClass(unit)
    local sign = guid and ns:Readable(class) and byName[class] and byName[class][name]
    if not sign then return end
    local points = Inspect.seen[guid] or {}
    if (points[sign.key] or 0) >= sign.points then return end
    points[sign.key] = sign.points
    Inspect.seen[guid] = points
    return true
end

-- Buffs such as Shadowform. Only the unit's own ones count, not those from others.
local function readAuras(unit)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) or not yes(UnitIsPlayer(unit)) then return end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
    for i = 1, 40 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
        if not ok or not ns:Readable(aura) or not aura then return end
        if telling(aura.spellId) then
            local source = aura.sourceUnit
            if ns:Readable(source) and source and yes(UnitIsUnit(source, unit)) then note(unit, aura.spellId) end
        end
    end
end

---------------------------------------------------------------------------
-- Asking the game
---------------------------------------------------------------------------

local function other(unit)
    return yes(UnitIsPlayer(unit)) and not yes(UnitIsUnit(unit, "player"))
end

-- The player's own inspection comes first.
local function reachable(unit)
    return not (InspectFrame and InspectFrame:IsShown()) and CanInspect and yes(CanInspect(unit, false))
end

local function question(unit)
    NotifyInspect(unit)
    lastAsked, lastGuid = GetTime(), guidOf(unit)
end

local function ask(unit, mine, asked)
    if mine ~= tickets[unit] or not other(unit) then return end
    local guid = guidOf(unit) or false
    local entry = Inspect.known[guid]
    if entry and GetTime() - entry.time < FRESH then return end
    -- The game is still busy with a question about somebody else
    local busy = lastGuid ~= guid and GetTime() - lastAsked < GAP * 0.9
    if not busy and reachable(unit) then
        question(unit)
        asked = asked + 1
    end
    if asked < MOST then C_Timer.After(busy and GAP or AGAIN, function() ask(unit, mine, asked) end) end
end

-- Asks at once. Whoever runs through many targets is asked about the last one only: the game answers one
-- question after the other, and drops those that come too fast.
function Inspect:Begin(unit)
    local mine, guid = (tickets[unit] or 0) + 1, guidOf(unit)
    tickets[unit] = mine
    local wait = math.max(0, lastAsked + GAP - GetTime())
    waiting[unit] = guid and not self.known[guid] and other(unit) and reachable(unit) and guid or nil
    if waiting[unit] then
        C_Timer.After(wait + PATIENCE, function()
            if mine ~= tickets[unit] or not waiting[unit] then return end
            waiting[unit] = nil
            changed()
        end)
    end
    if wait > 0 then C_Timer.After(wait, function() ask(unit, mine, 0) end) else ask(unit, mine, 0) end
end

---------------------------------------------------------------------------
-- The group
---------------------------------------------------------------------------

local tries = {}              -- guid -> questions without an answer
local running, turn = false, 0

-- One question for each round. The target and the focus go first. Ends when there is nobody left to ask.
local function round()
    local open, asked = false, false
    for step = 1, #GROUP do
        local unit = GROUP[(turn + step - 1) % #GROUP + 1]
        local guid = other(unit) and guidOf(unit)
        if guid and not Inspect.known[guid] and (tries[guid] or 0) < MOST then
            open = true
            if next(waiting) == nil and GetTime() - lastAsked >= GAP * 2 and reachable(unit) then
                question(unit)
                tries[guid], asked, turn = (tries[guid] or 0) + 1, true, (turn + step) % #GROUP
                break
            end
        end
    end
    running = open
    if open then C_Timer.After(asked and ROUND or SLOW, round) end
end

function Inspect:AskGroup()
    if running then return end
    running = true
    C_Timer.After(1, round) -- the names of new members come a moment later
end

local WATCHED = { "target", "focus", unpack(GROUP) }

local function unitOf(guid)
    for _, unit in ipairs(WATCHED) do
        if guidOf(unit) == guid then return unit end
    end
end

local function watched(unit)
    for _, one in ipairs(WATCHED) do
        if yes(UnitIsUnit(unit, one)) then return true end
    end
end

function Inspect:Watch(callback)
    callbacks[#callbacks + 1] = callback
    if self.frame then return end
    self.frame = CreateFrame("Frame")
    for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "INSPECT_READY", "UNIT_SPELLCAST_SUCCEEDED" }) do
        pcall(self.frame.RegisterEvent, self.frame, event)
    end
    self.frame:SetScript("OnEvent", function(_, event, guid, _, spell)
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            local unit = guid
            if ns:Readable(unit) and note(unit, spell) and watched(unit) then changed() end
            return
        elseif event ~= "INSPECT_READY" then
            local unit = event == "PLAYER_FOCUS_CHANGED" and "focus" or "target"
            readAuras(unit)
            self:Begin(unit)
            return changed()
        end
        local unit = ns:Readable(guid) and type(guid) == "string" and unitOf(guid)
        if not unit then return end
        -- Other addons ask, too, and reading a whole talent tree takes a moment.
        local last = self.known[guid]
        if last and GetTime() - last.time < SAME then return end
        local _, token = UnitClass(unit)
        local key = ns:Readable(token) and ns:ReadInspected(token)
        if not key then return end
        self.known[guid] = { key = key, time = GetTime() }
        for who, other in pairs(waiting) do
            if other == guid then waiting[who] = nil end
        end
        changed()
    end)
end
