-- Component "matchSummary": a small panel at the end of a battleground with the player's own numbers and the place
-- in the team. The game keeps these numbers secret while a match runs. HonorTracker.lua waits for them and opens the
-- panel, and closes it when the player leaves. All frames are our own, so it may appear in combat.
local _, ns = ...
local L = ns.L

---------------------------------------------------------------------------
-- What this panel and the one of a dungeon (RunSummary.lua) share: the frame with a heading and five numbers, its
-- place, its look and its component. A panel has Fill, which writes the numbers, and keeps what it shows in .now, nil: nothing.
-- style: cells = { ids }, names = { id = text }, anchor = { point of the screen, y }
---------------------------------------------------------------------------

local COLUMN, SIDE = 92, 30
local DARK = 0.86

local function share(value) return ns:Readable(value) and type(value) == "number" and value >= 0 and value <= 1 end

local function text(parent, font, width)
    local line = parent:CreateFontString(nil, "OVERLAY", font)
    line:SetWidth(width)
    line:SetWordWrap(false)
    line:SetJustifyH("CENTER")
    return line
end

local Panel = {}

function ns.NewSummary(summary, style)
    for name, fn in pairs(Panel) do summary[name] = fn end
    summary.style, summary.on, summary.scale = style, false, 1
    summary.width = #style.cells * COLUMN + 2 * SIDE
    summary.actions = {
        { title = summary.title, label = L.battlePreview, run = function() summary:Example() end },
        { title = summary.title, label = L.reset, run = function() summary:Reset() end },
    }
    return summary
end

function Panel:Close()
    self.now = nil
    if self.root then
        self:FinishDrag()
        self.root:Hide()
    end
end

function Panel:Place()
    local root, place, scale = self.root, self.db.place, self.scale
    root:ClearAllPoints()
    if type(place) == "table" and share(place.x) and share(place.y) then
        local width, height = UIParent:GetSize()
        root:SetPoint("TOP", UIParent, "TOPLEFT", place.x * width / scale, -place.y * height / scale)
    else
        root:SetPoint("TOP", UIParent, self.style.anchor[1], 0, -self.style.anchor[2] / scale)
    end
end

function Panel:FinishDrag()
    if not self.dragging then return end
    local place = ns.TrackerParts.Dropped(self)
    if place then -- the middle of the panel stays where it is, whatever its size
        place.x = math.min(1, place.x + self.width * self.scale / 2 / UIParent:GetSize())
        self.db.place = place
    end
    self:Place()
end

function Panel:Reset()
    self.db.place = nil
    if self.root then self:Place() end
end

-- Returns the frame for more texts.
function Panel:Create()
    local root = CreateFrame("Frame", nil, UIParent)
    self.root = root
    root:Hide()
    root:SetFrameStrata("HIGH") -- as the window of the game
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    root:EnableMouse(true)
    root:RegisterForDrag("LeftButton")
    root:SetScript("OnDragStart", function()
        if self.db.locked then return end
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
    self.heading = text(host, "GameFontNormal", self.width - 90)
    self.heading:SetPoint("TOP", 0, -10)
    self.cells = {}
    for i, key in ipairs(self.style.cells) do
        local cell = { value = text(host, "GameFontHighlightLarge", COLUMN - 4), name = text(host, "GameFontNormalSmall", COLUMN - 4),
            note = text(host, "GameFontHighlightSmall", COLUMN - 4) }
        local x = SIDE + (i - 1) * COLUMN + 2
        cell.value:SetPoint("TOPLEFT", x, -30)
        cell.name:SetPoint("TOPLEFT", x, -51)
        cell.note:SetPoint("TOPLEFT", x, -65)
        cell.note:SetTextColor(0.75, 0.75, 0.75)
        cell.name:SetText(self.style.names[key])
        self.cells[key] = cell
    end
    self.foot = text(host, "GameFontHighlightSmall", self.width - 2 * SIDE)
    self.foot:SetPoint("BOTTOM", 0, 12)
    local close = CreateFrame("Button", nil, host, "UIPanelCloseButton")
    close:SetSize(20, 20)
    close:SetPoint("TOPRIGHT", -5, -5)
    close:SetScript("OnClick", function() self:Close() end)
    self.close = close
end

function Panel:Paint()
    local theme, db = self.theme, self.db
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

function Panel:Draw()
    if not (self.on and self.now) then return self:Close() end
    if not self.root then self:Create() end
    self.root:SetScale(self.scale)
    self:Fill() -- first the size: the art fits itself into it
    self:Paint()
    if not self.dragging then self:Place() end
    self.root:Show()
end

function Panel:OnInitialize(saved) self.db = saved end

function Panel:SetScale(value)
    self.scale = value
    if self.now then self:Draw() end
end

function Panel:SetEnabled(on)
    self.on = on and true or false
    self:Draw()
end

function Panel:ApplyTheme(now)
    self.theme = now
    if self.now then self:Draw() end
end

---------------------------------------------------------------------------
-- The panel of a battleground
---------------------------------------------------------------------------

local Summary = {
    id = "matchSummary", title = "Match Summary",
    defaults = { enabled = true, scale = 1, locked = false, places = true, emblem = true, smoke = true, motion = true },
    options = {
        { type = "toggle", key = "locked", label = L.locked },
        { type = "toggle", key = "places", label = "Your place in the team",
            tooltip = "For kills, damage and healing." },
        { type = "toggle", key = "emblem", label = "Emblems at both sides" },
        { type = "toggle", key = "smoke", label = "Smoke around the panel" },
        { type = "toggle", key = "motion", label = "Moving smoke" },
    },
}
ns.MatchSummary = Summary

local CELLS = { "honor", "kills", "deaths", "damage", "healing" }
local FIELDS = { honor = "honorGained", kills = "honorableKills", deaths = "deaths", damage = "damageDone", healing = "healingDone" }
local RANKED = { "kills", "damage", "healing" }
local HEIGHT, LOW = 92, 80 -- LOW: without the line with the places
local BELOW = 282   -- under the window of the game, which is 520 high and stands in the middle
local MOST = 100    -- players on the list
local COLORS = { won = { 0.45, 1, 0.45 }, lost = { 1, 0.5, 0.45 }, draw = { 0.85, 0.85, 0.85 } }

local function count(value)
    return ns:Readable(value) and type(value) == "number" and value >= 0 and value < math.huge and value or nil
end

local short = ns.TrackerParts.short

---------------------------------------------------------------------------
-- The numbers
---------------------------------------------------------------------------

-- { kills = { place, of }, damage = ..., healing = ... }. The player may have filtered the list of the game: without
-- the own side on it there is no place.
local function places(own, guid)
    local result, better, team, found = {}, {}, 0, false
    if not count(own.faction) then return result end
    for i = 1, math.min(count(ns.Battle.Read(GetNumBattlefieldScores)) or 0, MOST) do
        local info = ns.Battle.Read(C_PvP.GetScoreInfo, i)
        if type(info) == "table" and count(info.faction) == own.faction then
            team = team + 1
            found = found or (ns:Readable(info.guid) and info.guid == guid)
            for _, key in ipairs(RANKED) do
                local value, mine = count(info[FIELDS[key]]), count(own[FIELDS[key]])
                if not value or not mine then
                    better[key] = math.huge
                elseif value > mine then
                    better[key] = (better[key] or 0) + 1
                end
            end
        end
    end
    if not found then return result end
    for _, key in ipairs(RANKED) do
        local above = better[key] or 0
        if above < team and own[FIELDS[key]] > 0 then result[key] = { above + 1, team } end
    end
    return result
end

ns.NewSummary(Summary, { cells = CELLS, names = L.summaryNames, anchor = { "CENTER", BELOW } })

-- match: the entry of the list on the PvP page. info: the player's line of the scoreboard.
function Summary:Open(match, info, guid)
    if not self.on or type(info) ~= "table" then return end
    local values = {}
    for key, name in pairs(FIELDS) do values[key] = count(info[name]) end
    local title
    for _, map in pairs(ns.Battle.MAPS) do if map.id == match.map then title = map.title end end
    self.now = { result = match.result, title = title, seconds = match.seconds, values = values, places = places(info, guid) }
    self:Draw()
end

function Summary:Example()
    if not self.on then return ns:Report(L.summaryOff) end
    self.now = { result = "won", title = "Arathi Basin", seconds = 1104,
        values = { honor = 486, kills = 31, deaths = 4, damage = 48300, healing = 6120 },
        places = { kills = { 3, 15 }, damage = { 2, 15 }, healing = { 6, 15 } } }
    self:Draw()
end

function Summary:Fill()
    local shown = self.now
    local low = not (self.db.places and next(shown.places))
    self.root:SetSize(self.width, low and LOW or HEIGHT)
    local line = L.summaryResults[shown.result]
    if shown.title then line = line .. "  ·  " .. shown.title end
    if count(shown.seconds) then line = line .. "  ·  " .. ns.TrackerParts.clock(shown.seconds) end
    self.heading:SetText(line)
    self.heading:SetTextColor(unpack(COLORS[shown.result]))
    for key, cell in pairs(self.cells) do
        local value, place = shown.values[key], shown.places[key]
        cell.value:SetText(value and short(value) or "--")
        cell.note:SetText(place and L.summaryPlace:format(place[1], place[2]) or "")
        local first = place and place[1] == 1
        cell.note:SetTextColor(first and 1 or 0.75, first and 0.82 or 0.75, first and 0 or 0.75)
        cell.note:SetShown(not low)
    end
end

ns.Components:Register(Summary)
