-- Finds out the specialization of the player's target. The game tells it only after an inspection, which
-- needs the other player to be close by and on the same side. Enemies give theirs away: by a spell or a buff
-- that takes a talent (Signatures.lua). The deepest talent seen decides, and an inspection beats them all.
-- Known ones are remembered for the session.
--
--   ns.Inspect:Watch(callback)   start, callback runs after a new target and after something new is known about it
--   ns.Inspect:Pending(unit)     true for a moment, while the answer of the game is on its way
--   ns.Inspect:Spec(unit)        "SUBTLETY", "DEFAULT" (no clear one) or nil (not known yet)
local _, ns = ...
local Inspect = { known = {}, seen = {} }
ns.Inspect = Inspect

local GAP, AGAIN = 1, 2.5     -- seconds between questions: for a new target, for the same one
local PATIENCE = 1            -- seconds that Pending lasts for an answer that does not come
local MOST = 5                -- questions for one target without an answer; one too far away is looked at again
local FRESH = 900             -- seconds until a known one is asked again

local ticket, lastAsked = 0, -math.huge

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
    return self.waiting ~= nil and self.waiting == guidOf(unit)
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

-- Buffs such as Shadowform. Only the target's own ones count, not those from others.
local function readAuras()
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) or not yes(UnitIsPlayer("target")) then return end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
    for i = 1, 40 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "target", i, "HELPFUL")
        if not ok or not ns:Readable(aura) or not aura then return end
        if telling(aura.spellId) then
            local source = aura.sourceUnit
            if ns:Readable(source) and source and yes(UnitIsUnit(source, "target")) then note("target", aura.spellId) end
        end
    end
end

---------------------------------------------------------------------------
-- Asking the game
---------------------------------------------------------------------------

local function other()
    return yes(UnitIsPlayer("target")) and not yes(UnitIsUnit("target", "player"))
end

-- The player's own inspection comes first.
local function reachable()
    return not (InspectFrame and InspectFrame:IsShown()) and CanInspect and yes(CanInspect("target", false))
end

local function ask(mine, asked)
    if mine ~= ticket or not other() then return end
    local entry = Inspect.known[guidOf("target") or false]
    if entry and GetTime() - entry.time < FRESH then return end
    if reachable() then
        NotifyInspect("target")
        lastAsked = GetTime()
        asked = asked + 1
    end
    if asked < MOST then C_Timer.After(AGAIN, function() ask(mine, asked) end) end
end

-- Asks at once. Whoever runs through many targets is asked about the last one only: the game answers one
-- question after the other, and drops those that come too fast.
function Inspect:Begin(callback)
    ticket = ticket + 1
    local mine, guid = ticket, guidOf("target")
    local wait = math.max(0, lastAsked + GAP - GetTime())
    self.waiting = guid and not self.known[guid] and other() and reachable() and guid or nil
    if self.waiting then
        C_Timer.After(wait + PATIENCE, function()
            if mine ~= ticket or not self.waiting then return end
            self.waiting = nil
            callback()
        end)
    end
    if wait > 0 then C_Timer.After(wait, function() ask(mine, 0) end) else ask(mine, 0) end
end

function Inspect:Watch(callback)
    if self.frame then return end
    self.frame = CreateFrame("Frame")
    self.frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    self.frame:RegisterEvent("INSPECT_READY")
    self.frame:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
    self.frame:SetScript("OnEvent", function(_, event, guid, _, spell)
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            local unit = guid
            if ns:Readable(unit) and note(unit, spell) and yes(UnitIsUnit(unit, "target")) then callback() end
            return
        elseif event == "PLAYER_TARGET_CHANGED" then
            readAuras()
            self:Begin(callback)
            return callback()
        end
        local target = guidOf("target")
        if not target or not ns:Readable(guid) or guid ~= target then return end
        local _, token = UnitClass("target")
        local key = ns:Readable(token) and ns:ReadInspected(token)
        if not key then return end
        self.known[target], self.waiting = { key = key, time = GetTime() }, nil
        callback()
    end)
end
