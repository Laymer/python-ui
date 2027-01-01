-- What happens in a dungeon or raid: how long the run takes, the bosses, and the deaths of the group.
-- DungeonWindow.lua draws it. It works only inside, looks once a second and listens to the start and end of boss
-- fights. Chat and the combat log are never read. A value that the game keeps to itself is left out.
--
--   ns.Dungeon.run       nil: outside. Kept in the saved data, so it goes on after a reload or a way back as a ghost:
--       { id, name, kind, began = server time, zone = this copy of the dungeon, own, group = deaths,
--         xp, coins = what the player gained, done = all bosses died, told = bosses that a summary has told about,
--         left = server time when the player went out, bosses = { { id, name, tries, killed = seconds or true } } }
--   ns.Dungeon.listed    the game told which bosses there are. Without: only the ones that were fought are known
local _, ns = ...

local Dungeon = {}
ns.Dungeon = Dungeon

local KINDS = { party = true, raid = true }
local AWAY = 30 * 60    -- seconds outside after which it is a new run
local LONGEST = 12 * 3600
local LOOK = 10         -- seconds between two looks at the list of bosses
local MOST = 40         -- bosses, and members of a group

local read = ns.Battle.Read

local function number(value) return ns:Readable(value) and type(value) == "number" and value or nil end
local function text(value) return ns:Readable(value) and type(value) == "string" and value ~= "" and value or nil end

local function now() return number(read(GetServerTime)) or 0 end

local function same(a, b) return a and b and a:lower() == b:lower() end

local function draw() if ns.DungeonWindow then ns.DungeonWindow:Draw() end end

---------------------------------------------------------------------------
-- The run
---------------------------------------------------------------------------

function Dungeon:Seconds()
    return self.run and math.max(0, now() - self.run.began) or 0
end

function Dungeon:Start(id, name, kind, began)
    self.run = { id = id, name = name, kind = kind, began = began, own = 0, group = 0, xp = 0, coins = 0, bosses = {} }
    self.listed = false
    ns.character.dungeon = self.run
end

-- key: "xp" or "coins". Told by XpTracker.lua and GoldTracker.lua
function Dungeon:Gain(key, amount)
    if self.run then self.run[key] = (number(self.run[key]) or 0) + amount end
end

-- A saved run that goes on: the same dungeon, and not too long ago
local function continues(saved, id)
    if type(saved) ~= "table" or saved.id ~= id or type(saved.bosses) ~= "table" or not number(saved.began)
        or not number(saved.own) or not number(saved.group) then return false end
    local time = now()
    if time < saved.began or time - saved.began > LONGEST then return false end
    if saved.left ~= nil and (not number(saved.left) or time - saved.left > AWAY) then return false end
    for _, boss in ipairs(saved.bosses) do
        if type(boss) ~= "table" or type(boss.name) ~= "string" or type(boss.tries) ~= "number" then return false end
    end
    return true
end

-- The same dungeon, but a new copy of it after a reset. Everything since the way in belongs to it.
function Dungeon:Again()
    local run = self.run
    self:Start(run.id, run.name, run.kind, self.entered)
    self:Bosses()
end

-- An enemy carries the number of the copy: Creature-0-server-map-COPY-kind-each.
function Dungeon:Copy()
    if not self.run or not read(UnitCanAttack, "player", "target") then return end
    local guid = text(read(UnitGUID, "target"))
    local zone = guid and guid:match("^Creature%-%d+%-%d+%-%d+%-(%d+)%-")
    if not zone then return end
    if self.run.zone and self.run.zone ~= zone then self:Again() end
    self.run.zone = zone
end

---------------------------------------------------------------------------
-- Bosses
---------------------------------------------------------------------------

function Dungeon:Boss(id, name)
    for _, boss in ipairs(self.run.bosses) do
        if id and boss.id == id or same(boss.name, name) then
            boss.id = boss.id or id
            return boss
        end
    end
    if not name or #self.run.bosses >= MOST then return end
    local boss = { id = id, name = name, tries = 0 }
    self.run.bosses[#self.run.bosses + 1] = boss
    return boss
end

-- The list of the game: in its order, with what this run knows about each
function Dungeon:Bosses()
    if not self.run or not GetInstanceLockTimeRemaining then return end
    local ok, _, _, total = pcall(GetInstanceLockTimeRemaining)
    total = ok and number(total) or 0
    if total < 1 or total > MOST then return end
    local told, list, taken = {}, {}, {}
    for i = 1, total do
        local good, name, _, killed = pcall(GetInstanceLockTimeRemainingEncounter, i)
        name = good and text(name)
        if not name then return end -- half a list is none
        told[i] = { name, ns:Readable(killed) and killed == true }
    end
    for _, item in ipairs(told) do
        local boss = self:Boss(nil, item[1])
        if boss and not taken[boss] then
            if not item[2] then
                boss.open = self.visit
            elseif not boss.killed and boss.open == self.visit then -- the end of its fight was missed
                boss.killed, boss.visit = self:Seconds(), self.visit
            else
                boss.killed = boss.killed or true
            end
            list[#list + 1], taken[boss] = boss, true
        end
    end
    for _, boss in ipairs(self.run.bosses) do if not taken[boss] then list[#list + 1] = boss end end
    self.run.bosses, self.listed = list, true
end

function Dungeon:Pull(id, name)
    id, name = number(id), text(name)
    if not self.run or not (id or name) then return end
    local boss = self:Boss(id, name)
    if boss and boss.killed and boss.visit ~= self.visit then -- it was dead before the player went out
        self:Again()
        boss = self:Boss(id, name)
    end
    if boss then boss.fight = true end
end

function Dungeon:Fought(id, name, success)
    id, name, success = number(id), text(name), number(success)
    if not self.run or not (id or name) or not success then return end
    local boss = self:Boss(id, name)
    if boss then boss.fight = nil end
    if not boss or boss.killed and boss.killed ~= true then return end
    if success == 1 then
        boss.killed, boss.visit = self:Seconds(), self.visit
    elseif not boss.killed then
        boss.tries = boss.tries + 1
    end
end

-- The last boss of a complete list is dead: the run is over.
function Dungeon:Finish()
    local run = self.run
    if not run or not self.listed or run.done then return end
    local killed, all = self:Count()
    if killed == all and ns.Legend then ns:Try("legend", ns.Legend.Cleared, ns.Legend, run) end
    local entry = killed == all and ns.Runs:Note(run, true)
    if not entry then return end
    run.done = true
    ns.RunSummary:Open(run, entry)
end

-- killed, all of them
function Dungeon:Count()
    local killed = 0
    for _, boss in ipairs(self.run.bosses) do if boss.killed then killed = killed + 1 end end
    return killed, #self.run.bosses
end

---------------------------------------------------------------------------
-- Deaths. Somebody who is dead when first seen does not count.
---------------------------------------------------------------------------

function Dungeon:Look(unit)
    if not read(UnitExists, unit) or read(UnitIsConnected, unit) == false then return end
    local dead = read(UnitIsDeadOrGhost, unit)
    if dead == nil then return end
    if dead and read(UnitIsFeignDeath, unit) then dead = false end
    local key = unit == "player" and unit or text(read(UnitGUID, unit)) or unit
    local before = self.dead[key]
    self.dead[key] = dead and true or false
    if dead and before == false then
        local whose = unit == "player" and "own" or "group"
        self.run[whose] = self.run[whose] + 1
    end
end

function Dungeon:Group()
    self:Look("player")
    local count = math.min(number(read(GetNumGroupMembers)) or 0, MOST)
    local raid = read(IsInRaid)
    for i = 1, raid and count or count - 1 do
        local unit = (raid and "raid" or "party") .. i
        if not (raid and read(UnitIsUnit, unit, "player")) then self:Look(unit) end
    end
end

---------------------------------------------------------------------------
-- In and out
---------------------------------------------------------------------------

local inside = CreateFrame("Frame")
local NEWS = { "ENCOUNTER_START", "ENCOUNTER_END", "PLAYER_TARGET_CHANGED" }

function Dungeon:Poll()
    if not self.run then return end
    self:Group()
    self.looks = self.looks + 1
    if self.looks % LOOK == 0 then self:Bosses() end
    ns.RunSummary:Update(self.run)
    self:Finish()
    draw()
end

inside:SetScript("OnEvent", function(_, event, id, name, _, _, success)
    ns:Try("dungeon", function()
        if event == "PLAYER_TARGET_CHANGED" then return Dungeon:Copy() end
        if event == "ENCOUNTER_START" then Dungeon:Pull(id, name) else Dungeon:Fought(id, name, success) end
        Dungeon:Finish()
        draw()
    end)
end)

local function where()
    local ok, name, kind, _, _, _, _, _, id = pcall(GetInstanceInfo or function() end)
    if ok and ns:Readable(kind) and KINDS[kind] and number(id) then return id, text(name) or "?", kind end
end

function Dungeon:Leave()
    if self.run then self.run.left = now() end
    self.run, self.listed = nil, false
end

-- fresh: after a loading screen, which may lead from one dungeon into the next
function Dungeon:Check(fresh)
    local id, name, kind = where()
    if (self.run and self.run.id) == id and not (fresh and id) then return end
    local before, listed, new = self.run, self.listed, false
    self:Leave()
    if id then
        self.dead, self.looks, self.entered, self.visit = {}, 0, now(), now()
        local saved = ns.character.dungeon
        if continues(saved, id) then
            self.run, saved.left = saved, nil
            for _, boss in ipairs(saved.bosses) do boss.fight = nil end
        else
            self:Start(id, name, kind, self.entered)
            new = true
        end
        self:Bosses()
        ns.RunSummary:Enter(self.run)
    end
    if before and before ~= self.run then ns.RunSummary:Left(before, ns.Runs:Note(before, listed), not id) end
    if new then ns.ReadyList:Enter() elseif not id then ns.ReadyList:Leave() end
    for _, event in ipairs(NEWS) do
        if id then pcall(inside.RegisterEvent, inside, event) else pcall(inside.UnregisterEvent, inside, event) end
    end
    local wait = 0
    inside:SetScript("OnUpdate", id and function(_, elapsed)
        wait = wait + elapsed
        if wait < 1 then return end
        wait = 0
        ns:Try("dungeon", self.Poll, self)
    end or nil)
    if ns.DungeonWindow then ns.DungeonWindow:Enter(self.run) end
    if id then self:Poll() end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event)
    if not ns.character then return end
    if event == "PLAYER_LOGOUT" then
        if Dungeon.run then
            Dungeon.run.left = now()
            ns:Try("dungeon", ns.Runs.Note, ns.Runs, Dungeon.run, Dungeon.listed)
        end
        return
    end
    C_Timer.After(0.5, function() ns:Try("dungeon", Dungeon.Check, Dungeon, event == "PLAYER_ENTERING_WORLD") end)
end)
for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_LOGOUT" }) do pcall(events.RegisterEvent, events, event) end
