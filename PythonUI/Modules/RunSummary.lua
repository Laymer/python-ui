-- Component "runSummary": a small panel at the end of a dungeon or raid with the time, bosses, deaths, experience and
-- gold of the run, and the best time so far. Dungeon.lua opens it when the last boss dies. Where the game does not tell
-- which bosses there are, it opens when the player leaves after at least one of them. A ghost on the way back has not
-- left. All frames are our own, so it may appear in combat.
local _, ns = ...
local L, Runs = ns.L, ns.Runs

local Summary = {
    id = "runSummary", title = "Run Summary",
    defaults = { enabled = true, scale = 1, locked = false, best = true, hourly = true, emblem = true, smoke = true, motion = true },
    options = {
        { type = "toggle", key = "locked", label = L.locked },
        { type = "toggle", key = "best", label = "Your best time",
            tooltip = "The fastest time until the same boss. The time of a run ends when its last boss dies." },
        { type = "toggle", key = "hourly", label = "Experience and gold per hour" },
        { type = "toggle", key = "emblem", label = "Emblems at both sides" },
        { type = "toggle", key = "smoke", label = "Smoke around the panel" },
        { type = "toggle", key = "motion", label = "Moving smoke" },
    },
}
ns.RunSummary = Summary

local CELLS = { "time", "bosses", "deaths", "xp", "gold" }
local HEIGHT, LINE = 106, 14 -- LINE: less without the hourly numbers or the best time
local TOP = 215         -- under the Buff Reminder, and far from the action bars: the player may still fight
local STAY = 60         -- seconds on the screen after the player has left
local GHOST = 3         -- seconds after a ghost lives again until it is sure to be outside
local RATE = 60         -- seconds a run must last to say something about an hour

-- .now: { entry, run, going = the player has left, example }
local waiting           -- the same, of a ghost that may come back

ns.NewSummary(Summary, { cells = CELLS, names = L.runNames, anchor = { "TOP", TOP } })

local function number(value) return ns:Readable(value) and type(value) == "number" and value or nil end

---------------------------------------------------------------------------
-- When
---------------------------------------------------------------------------

function Summary:Open(run, entry, left)
    waiting = nil
    run.told = entry.killed
    if not self.on then return end
    self.now = { run = run, entry = entry }
    self:Draw()
    if left then self:Go() end
end

-- The player is outside: it leaves by itself.
function Summary:Go()
    local mine = self.now
    if mine.going then return end
    mine.going = true
    C_Timer.After(STAY, function() if self.now == mine then self:Close() end end)
end

-- outside: not in the next dungeon. entry nil: no boss died
function Summary:Left(run, entry, outside)
    if not entry then return end
    if self.now and self.now.run == run then
        self.now.entry = entry
        self:Draw()
        if self.now then self:Go() end
    elseif outside and (number(run.told) or 0) < entry.killed then
        if ns.Battle.Read(UnitIsDeadOrGhost, "player") then
            waiting = { run = run, entry = entry }
        else
            self:Open(run, entry, true)
        end
    end
end

-- Called with every way in
function Summary:Enter(run)
    waiting = nil
    if self.now and (self.now.run ~= run or self.now.going) then self:Close() end
end

-- Coins and experience of the last boss come a moment after its death.
function Summary:Update(run)
    if not self.now or self.now.run ~= run then return end
    self.now.entry = Runs:Note(run, ns.Dungeon.listed) or self.now.entry
    if self:Fill() then self:Paint() end -- the art fits itself into the new size
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function()
    local mine = waiting
    if not mine then return end
    C_Timer.After(GHOST, function()
        if waiting ~= mine or ns.Dungeon.run or ns.Battle.Read(UnitIsDeadOrGhost, "player") then return end
        ns:Try("runSummary", Summary.Open, Summary, mine.run, mine.entry, true)
    end)
end)
for _, event in ipairs({ "PLAYER_UNGHOST", "PLAYER_ALIVE" }) do pcall(events.RegisterEvent, events, event) end

function Summary:Example()
    if not self.on then return ns:Report(L.runOff) end
    self.now = { example = L.runNew:format("Edwin VanCleef", "31:52"), entry = { name = "The Deadmines", seconds = 1724, killed = 7, all = 7,
        own = 1, group = 2, xp = 9840, coins = 6350 } }
    self:Draw()
end

---------------------------------------------------------------------------
-- The panel
---------------------------------------------------------------------------

-- Writes the numbers. Returns whether the size has changed.
function Summary:Fill()
    local entry, cells = self.now.entry, self.cells
    local done = entry.all ~= nil and entry.killed >= entry.all
    self.heading:SetText(entry.name .. "  ·  " .. (done and L.runDone or L.runOver))
    if done then self.heading:SetTextColor(0.45, 1, 0.45) else self.heading:SetTextColor(0.85, 0.85, 0.85) end
    local gains = entry.xp and (entry.xp > 0 or ns.XpTracker:Level()) -- nothing to gain at level 60
    local function hourly(value, write)
        return self.db.hourly and value and value > 0 and entry.seconds >= RATE and L.runHour:format(write(value * 3600 / entry.seconds)) or ""
    end
    local short = ns.TrackerParts.short
    local function coins(value) return ns:Money(math.floor(value)) end
    cells.time.value:SetText(ns.TrackerParts.clock(entry.seconds))
    cells.bosses.value:SetText(entry.all and L.runOf:format(entry.killed, entry.all) or tostring(entry.killed))
    cells.deaths.value:SetText(tostring(entry.own + entry.group))
    cells.deaths.note:SetText(entry.own > 0 and L.runOwn:format(entry.own) or "")
    cells.xp.value:SetText(gains and short(entry.xp) or "--")
    cells.xp.note:SetText(hourly(gains and entry.xp, short))
    cells.gold.value:SetText(entry.coins and coins(entry.coins) or "--")
    cells.gold.note:SetText(hourly(entry.coins, function(value) return coins(value >= 10000 and value - value % 100 or value) end))
    local best = self.db.best and (self.now.example or Runs:BestLine(entry)) or ""
    self.foot:SetText(best)
    local new = self.now.example or entry.id and Runs:IsBest(entry)
    self.foot:SetTextColor(new and 1 or 0.75, new and 0.82 or 0.75, new and 0 or 0.75)
    self.foot:SetShown(best ~= "")
    local notes = self.db.hourly or entry.own > 0
    for _, cell in pairs(cells) do cell.note:SetShown(notes) end
    local height = HEIGHT - (best == "" and LINE or 0) - (notes and 0 or LINE)
    local changed = height ~= self.height
    self.height = height
    self.root:SetSize(self.width, height)
    return changed
end

ns.Components:Register(Summary)
