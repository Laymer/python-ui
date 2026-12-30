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

local COLUMN, SIDE = 92, 30
local CELLS = { "time", "bosses", "deaths", "xp", "gold" }
local WIDTH, HEIGHT, LINE = #CELLS * COLUMN + 2 * SIDE, 106, 14 -- LINE: less without the hourly numbers or the best time
local TOP = 215         -- under the Buff Reminder, and far from the action bars: the player may still fight
local STAY = 60         -- seconds on the screen after the player has left
local GHOST = 3         -- seconds after a ghost lives again until it is sure to be outside
local RATE = 60         -- seconds a run must last to say something about an hour
local DARK = 0.86

local db, theme
local shown             -- { entry, run, going = the player has left, example }
local waiting           -- the same, of a ghost that may come back
local enabled, scale = false, 1

local function number(value) return ns:Readable(value) and type(value) == "number" and value or nil end

---------------------------------------------------------------------------
-- When
---------------------------------------------------------------------------

function Summary:Open(run, entry, left)
    waiting = nil
    run.told = entry.killed
    if not enabled then return end
    shown = { run = run, entry = entry }
    self:Draw()
    if left then self:Go() end
end

-- The player is outside: it leaves by itself.
function Summary:Go()
    local mine = shown
    if mine.going then return end
    mine.going = true
    C_Timer.After(STAY, function() if shown == mine then self:Close() end end)
end

function Summary:Close()
    shown = nil
    if self.root then
        self:FinishDrag()
        self.root:Hide()
    end
end

-- outside: not in the next dungeon. entry nil: no boss died
function Summary:Left(run, entry, outside)
    if not entry then return end
    if shown and shown.run == run then
        shown.entry = entry
        self:Draw()
        if shown then self:Go() end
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
    if shown and (shown.run ~= run or shown.going) then self:Close() end
end

-- Coins and experience of the last boss come a moment after its death.
function Summary:Update(run)
    if not shown or shown.run ~= run then return end
    shown.entry = Runs:Note(run, ns.Dungeon.listed) or shown.entry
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
    if not enabled then return ns:Report(L.runOff) end
    shown = { example = L.runNew:format("Edwin VanCleef", "31:52"), entry = { name = "The Deadmines", seconds = 1724, killed = 7, all = 7,
        own = 1, group = 2, xp = 9840, coins = 6350 } }
    self:Draw()
end

---------------------------------------------------------------------------
-- The panel
---------------------------------------------------------------------------

local function part(value) return number(value) and value >= 0 and value <= 1 end

function Summary:Place()
    local root, place = self.root, db.place
    root:ClearAllPoints()
    if type(place) == "table" and part(place.x) and part(place.y) then
        local width, height = UIParent:GetSize()
        root:SetPoint("TOP", UIParent, "TOPLEFT", place.x * width / scale, -place.y * height / scale)
    else
        root:SetPoint("TOP", UIParent, "TOP", 0, -TOP / scale)
    end
end

function Summary:FinishDrag()
    if not self.dragging then return end
    self.dragging = false
    self.root:StopMovingOrSizing()
    local left, bottom, w, h = self.root:GetRect()
    local width, height = UIParent:GetSize()
    if number(left) and number(bottom) and width > 0 and height > 0 then
        db.place = { x = math.max(0, math.min(1, (left + w / 2) * scale / width)),
            y = math.max(0, math.min(1, (height - (bottom + h) * scale) / height)) }
    end
    self:Place()
end

function Summary:Reset()
    db.place = nil
    if self.root then self:Place() end
end

local function text(parent, font, width)
    local line = parent:CreateFontString(nil, "OVERLAY", font)
    line:SetWidth(width)
    line:SetWordWrap(false)
    line:SetJustifyH("CENTER")
    return line
end

function Summary:Create()
    local root = CreateFrame("Frame", nil, UIParent)
    self.root = root
    root:Hide()
    root:SetFrameStrata("HIGH")
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    root:EnableMouse(true)
    root:RegisterForDrag("LeftButton")
    root:SetScript("OnDragStart", function()
        if db.locked then return end
        root:StartMoving()
        self.dragging = true
    end)
    root:SetScript("OnDragStop", function() self:FinishDrag() end)
    self.ground = root:CreateTexture(nil, "BACKGROUND") -- without the art of a specialization
    self.ground:SetAllPoints()
    if ns.Plaque then
        self.plaque = ns.Plaque.New(root, { border = 0.36, wrap = 0.2, smoke = 0.36, flanks = 46, keep = true })
        self.plaque.frame:SetAllPoints(root)
    end
    local host = CreateFrame("Frame", nil, root)
    host:SetAllPoints()
    host:SetFrameLevel(root:GetFrameLevel() + 10)
    self.heading = text(host, "GameFontNormal", WIDTH - 90)
    self.heading:SetPoint("TOP", 0, -10)
    self.cells = {}
    for i, key in ipairs(CELLS) do
        local cell = { value = text(host, "GameFontHighlightLarge", COLUMN - 4), name = text(host, "GameFontNormalSmall", COLUMN - 4),
            note = text(host, "GameFontHighlightSmall", COLUMN - 4) }
        local x = SIDE + (i - 1) * COLUMN + 2
        cell.value:SetPoint("TOPLEFT", x, -30)
        cell.name:SetPoint("TOPLEFT", x, -51)
        cell.note:SetPoint("TOPLEFT", x, -65)
        cell.note:SetTextColor(0.75, 0.75, 0.75)
        cell.name:SetText(L.runNames[key])
        self.cells[key] = cell
    end
    self.best = text(host, "GameFontHighlightSmall", WIDTH - 2 * SIDE)
    self.best:SetPoint("BOTTOM", 0, 12)
    local close = CreateFrame("Button", nil, host, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", -5, -5)
    close:SetScript("OnClick", function() self:Close() end)
    self.close = close
end

function Summary:Paint()
    local textures = theme and theme ~= ns.Neutral and theme.textures
    local art = self.plaque ~= nil and textures and textures.frameBorder ~= nil or false
    if art then
        self.plaque:Paint(theme, { design = "classic", ornaments = true, emblem = db.emblem, smoke = db.smoke, motion = db.motion, dark = DARK }, 1)
    end
    if self.plaque then self.plaque:SetShown(art) end
    self.ground:SetShown(not art)
    self.ground:SetColorTexture(0.05, 0.05, 0.06, DARK)
    local r, g, b = 1, 0.82, 0
    if theme then r, g, b = unpack(theme.colors.glow or theme.colors.accent) end
    for _, cell in pairs(self.cells) do cell.name:SetTextColor(r, g, b, 1) end
end

-- Writes the numbers. Returns whether the size has changed.
function Summary:Fill()
    local entry, cells = shown.entry, self.cells
    local done = entry.all ~= nil and entry.killed >= entry.all
    self.heading:SetText(entry.name .. "  ·  " .. (done and L.runDone or L.runOver))
    if done then self.heading:SetTextColor(0.45, 1, 0.45) else self.heading:SetTextColor(0.85, 0.85, 0.85) end
    local gains = entry.xp and (entry.xp > 0 or ns.XpTracker:Level()) -- nothing to gain at level 60
    local function hourly(value, write)
        return db.hourly and value and value > 0 and entry.seconds >= RATE and L.runHour:format(write(value * 3600 / entry.seconds)) or ""
    end
    local function short(value) return Runs:Short(value) end
    local function coins(value) return ns:Money(math.floor(value)) end
    cells.time.value:SetText(ns.TrackerParts.clock(entry.seconds))
    cells.bosses.value:SetText(entry.all and L.runOf:format(entry.killed, entry.all) or tostring(entry.killed))
    cells.deaths.value:SetText(tostring(entry.own + entry.group))
    cells.deaths.note:SetText(entry.own > 0 and L.runOwn:format(entry.own) or "")
    cells.xp.value:SetText(gains and short(entry.xp) or "--")
    cells.xp.note:SetText(hourly(gains and entry.xp, short))
    cells.gold.value:SetText(entry.coins and coins(entry.coins) or "--")
    cells.gold.note:SetText(hourly(entry.coins, function(value) return coins(value >= 10000 and value - value % 100 or value) end))
    local best = db.best and (shown.example or Runs:BestLine(entry)) or ""
    self.best:SetText(best)
    local new = shown.example or entry.id and Runs:IsBest(entry)
    self.best:SetTextColor(new and 1 or 0.75, new and 0.82 or 0.75, new and 0 or 0.75)
    self.best:SetShown(best ~= "")
    local notes = db.hourly or entry.own > 0
    for _, cell in pairs(cells) do cell.note:SetShown(notes) end
    local height = HEIGHT - (best == "" and LINE or 0) - (notes and 0 or LINE)
    local changed = height ~= self.height
    self.height = height
    self.root:SetSize(WIDTH, height)
    return changed
end

function Summary:Draw()
    if not (enabled and shown) then return self:Close() end
    if not self.root then self:Create() end
    self.root:SetScale(scale)
    self:Fill() -- first the size: the art fits itself into it
    self:Paint()
    if not self.dragging then self:Place() end
    self.root:Show()
end

Summary.actions = {
    { title = Summary.title, label = L.battlePreview, run = function() Summary:Example() end },
    { title = Summary.title, label = L.reset, run = function() Summary:Reset() end },
}

---------------------------------------------------------------------------
-- Component
---------------------------------------------------------------------------

function Summary:OnInitialize(saved)
    db = saved
end

function Summary:SetScale(value)
    scale = value
    if shown then self:Draw() end
end

function Summary:SetEnabled(on)
    enabled = on and true or false
    self:Draw()
end

function Summary:ApplyTheme(now)
    theme = now
    if shown then self:Draw() end
end

ns.Components:Register(Summary)
