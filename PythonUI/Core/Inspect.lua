-- Finds out the specialization of the player's target. The game tells it only after an inspection,
-- which needs the other player to be close by. Known ones are remembered for the session.
--
--   ns.Inspect:Watch(callback)   start, callback runs after a new target and after its talents arrived
--   ns.Inspect:Spec(unit)        "SUBTLETY", "DEFAULT" (no clear one) or nil (not known yet)
local _, ns = ...
local Inspect = { known = {} }
ns.Inspect = Inspect

local FIRST, AGAIN = 0.3, 2.5 -- seconds: running through targets asks for none of them
local MOST = 5                -- questions for one target without an answer; one too far away is looked at again
local FRESH = 900             -- seconds until a known one is asked again

local ticket = 0

local function guidOf(unit)
    local guid = UnitGUID(unit)
    return ns:Readable(guid) and type(guid) == "string" and guid or nil
end

local function yes(value)
    return ns:Readable(value) and value and true or false
end

function Inspect:Spec(unit)
    local entry = self.known[guidOf(unit) or false]
    return entry and entry.key
end

local function ask(mine, asked)
    if mine ~= ticket or not yes(UnitIsPlayer("target")) or yes(UnitIsUnit("target", "player")) then return end
    local entry = Inspect.known[guidOf("target") or false]
    if entry and GetTime() - entry.time < FRESH then return end
    -- The player's own inspection comes first.
    if not (InspectFrame and InspectFrame:IsShown()) and CanInspect and yes(CanInspect("target", false)) then
        NotifyInspect("target")
        asked = asked + 1
    end
    if asked < MOST then C_Timer.After(AGAIN, function() ask(mine, asked) end) end
end

function Inspect:Watch(callback)
    if self.frame then return end
    self.frame = CreateFrame("Frame")
    self.frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    self.frame:RegisterEvent("INSPECT_READY")
    self.frame:SetScript("OnEvent", function(_, event, guid)
        if event == "PLAYER_TARGET_CHANGED" then
            ticket = ticket + 1
            local mine = ticket
            C_Timer.After(FIRST, function() ask(mine, 0) end)
            return callback()
        end
        local target = guidOf("target")
        if not target or not ns:Readable(guid) or guid ~= target then return end
        local _, token = UnitClass("target")
        local key = ns:Readable(token) and ns:ReadInspected(token)
        if not key then return end
        self.known[target] = { key = key, time = GetTime() }
        callback()
    end)
end
