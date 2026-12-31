-- The window that lists the quests in the log that are too low for the player. A click on a line keeps that quest or
-- drops it. Nothing happens before the player has pressed the button twice.
local _, ns = ...
local L = ns.L

local Cleanup = {}
ns.QuestCleanup = Cleanup

local NAME = "PythonUICleanupFrame" -- the game closes frames of this list with Escape
local WIDTH, ROW, MOST = 400, 24, 12
local OPTIONS = { design = "ornate", ornaments = true, sigil = true, crest = true, dark = 0.97 }
local RANGE = 8 -- levels, if the game does not tell when a quest is gray

local function text(parent, font, width, ...)
    local line = parent:CreateFontString(nil, "OVERLAY", font)
    line:SetWidth(width)
    line:SetPoint(...)
    return line
end

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and ns:Readable(value) then return value end
end

-- { { id, title, level, zone, keep }, ... } The own class's quests and finished ones are kept unless the player says so.
function Cleanup:Low()
    local list, zone, own = {}, nil, nil
    local log, level = C_QuestLog, read(UnitLevel, "player")
    if not log or type(level) ~= "number" then return list end
    local ok, class = pcall(UnitClass, "player")
    own = ok and ns:Readable(class) and class or nil
    local range = read(log.GetTrivialRange)
    range = type(range) == "number" and range > 0 and range or RANGE
    for index = 1, read(log.GetNumQuestLogEntries) or 0 do
        local info = read(log.GetInfo, index)
        if type(info) == "table" and ns:Readable(info.isHeader) and ns:Readable(info.title) and ns:Readable(info.isHidden) then
            local id, high = info.questID, info.difficultyLevel or info.level
            if info.isHeader then
                zone = info.title
            elseif not info.isHidden and ns:Readable(id) and type(id) == "number" and ns:Readable(high) and type(high) == "number" and type(info.title) == "string" then
                local low = high > 0 and level - high > range
                if low and read(log.CanAbandonQuest, id) ~= false then
                    local done = read(log.IsComplete, id) == true
                    list[#list + 1] = { id = id, title = info.title, level = high, zone = zone, done = done, keep = done or zone ~= nil and zone == own }
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.keep ~= b.keep then return not a.keep end
        if a.level ~= b.level then return a.level < b.level end
        return a.id < b.id
    end)
    return list
end

function Cleanup:Drop(id)
    local log = C_QuestLog
    if not (log and log.SetSelectedQuest and log.SetAbandonQuest and log.AbandonQuest) then return false end
    local before = read(log.GetSelectedQuest)
    log.SetSelectedQuest(id)
    log.SetAbandonQuest()
    local right = not log.GetAbandonQuest or read(log.GetAbandonQuest) == id -- never another one
    if right then log.AbandonQuest() end
    if type(before) == "number" and before > 0 and before ~= id then log.SetSelectedQuest(before) end
    return right
end

function Cleanup:Create()
    local root = CreateFrame("Frame", NAME, UIParent)
    self.root = root
    root:Hide()
    root:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    root:SetFrameStrata("FULLSCREEN_DIALOG") -- in front of the settings, where its button is
    root:EnableMouse(true)
    if UISpecialFrames then table.insert(UISpecialFrames, NAME) end
    self.plaque = ns.Plaque.New(root, { border = 0.36, smoke = 0.25, wrap = 0.2, sigil = 90, crest = 52, keep = true })
    self.plaque.frame:SetAllPoints(root)
    self.plaque.frame:SetFrameLevel(root:GetFrameLevel())
    local host = CreateFrame("Frame", nil, root)
    host:SetAllPoints(root)
    host:SetFrameLevel(root:GetFrameLevel() + 4)
    self.title = text(host, "GameFontNormalLarge", WIDTH - 40, "TOP", 0, -22)
    self.title:SetText(L.cleanTitle)
    self.note = text(host, "GameFontHighlightSmall", WIDTH - 50, "TOP", 0, -44)
    self.rows = {}
    for i = 1, MOST do
        local row = CreateFrame("Button", nil, host)
        row:SetSize(WIDTH - 44, ROW)
        row:SetPoint("TOP", 0, -78 - (i - 1) * ROW)
        for _, part in ipairs({ { "box", "ARTWORK", "Up" }, { "check", "OVERLAY", "Check" } }) do
            local picture = row:CreateTexture(nil, part[2])
            picture:SetTexture("Interface\\Buttons\\UI-CheckBox-" .. part[3])
            picture:SetSize(22, 22)
            picture:SetPoint("LEFT", 0, 0)
            row[part[1]] = picture
        end
        row.side = text(row, "GameFontHighlightSmall", 110, "RIGHT", -2, 0)
        row.side:SetJustifyH("RIGHT")
        row.side:SetWordWrap(false)
        row.name = text(row, "GameFontHighlight", WIDTH - 190, "LEFT", 28, 0)
        row.name:SetJustifyH("LEFT")
        row.name:SetWordWrap(false)
        row:SetScript("OnClick", function()
            local item = self.list[i]
            item.keep = not item.keep
            self.sure = false
            self:Paint()
        end)
        self.rows[i] = row
    end
    self.drop = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
    self.close = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
    for i, button in ipairs({ self.drop, self.close }) do
        button:SetSize(150, 22)
        button:SetPoint("BOTTOM", i == 1 and -82 or 82, 20)
    end
    self.close:SetText(L.setupDone)
    self.close:SetScript("OnClick", function() root:Hide() end)
    self.drop:SetScript("OnClick", function() self:Press() end)
end

function Cleanup:Count()
    local count = 0
    for i = 1, math.min(#self.list, MOST) do if not self.list[i].keep then count = count + 1 end end
    return count
end

function Cleanup:Paint()
    local all, chosen = #self.list, self:Count()
    for i, row in ipairs(self.rows) do
        local item = self.list[i]
        row:SetShown(item ~= nil)
        if item then
            row.check:SetShown(not item.keep)
            row.name:SetText("[" .. item.level .. "] " .. item.title)
            row.name:SetTextColor(0.72, 0.72, 0.72)
            row.side:SetText(item.done and L.cleanDone or item.zone or "")
            row.side:SetTextColor(item.done and 0.42 or 0.6, item.done and 0.92 or 0.6, item.done and 0.45 or 0.6)
        end
    end
    self.note:SetText(all == 0 and L.cleanNone or all > MOST and L.cleanMany:format(MOST, all) or L.cleanNote)
    self.drop:SetShown(all > 0)
    self.drop:SetEnabled(chosen > 0)
    self.drop:SetText((self.sure and L.cleanSure or L.cleanDrop):format(chosen))
    self.root:SetSize(WIDTH, 136 + math.min(all, MOST) * ROW)
end

-- The first time it only asks.
function Cleanup:Press()
    if not self.sure then
        self.sure = true
        return self:Paint()
    end
    self.sure = false
    local gone = {}
    for i = 1, math.min(#self.list, MOST) do
        local item = self.list[i]
        if not item.keep and self:Drop(item.id) then gone[#gone + 1] = item.title end
    end
    if gone[1] then ns:Report(L.cleanGone:format(table.concat(gone, ", "))) end
    self.root:Hide()
end

function Cleanup:Open()
    ns:RunOutOfCombat("questCleanup.open", function()
        if not self.root then self:Create() end
        local theme = ns.Themes:GetActive()
        self.title:SetTextColor(unpack(theme.colors.glow or theme.colors.accent))
        self.list, self.sure = self:Low(), false
        self:Paint()
        self.plaque:Paint(theme, OPTIONS, 1)
        self.plaque:SetShown(true)
        self.root:Show()
    end)
end
