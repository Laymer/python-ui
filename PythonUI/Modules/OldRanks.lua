-- The window that lists every old spell rank on the action bars. A click on a line keeps that rank, and nothing
-- changes before the player presses Update. The work itself is in SpellRanks.lua.
local _, ns = ...
local L = ns.L

local OldRanks = {}
ns.OldRanks = OldRanks

local NAME = "PythonUIRanksFrame" -- the game closes frames of this list with Escape
local WIDTH, ROW, MOST = 380, 26, 10
local OPTIONS = { design = "ornate", ornaments = true, sigil = true, crest = true, dark = 0.97 }

local function text(parent, font, width, ...)
    local line = parent:CreateFontString(nil, "OVERLAY", font)
    line:SetWidth(width)
    line:SetPoint(...)
    return line
end

-- The window with title, note and two buttons, also for QuestCleanup.lua. Returns the frame for the rows.
function OldRanks.Build(self, name, width, title, wide)
    local root = CreateFrame("Frame", name, UIParent)
    self.root = root
    root:Hide()
    root:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    root:SetFrameStrata("FULLSCREEN_DIALOG") -- in front of the settings, where its button is
    root:EnableMouse(true)
    if UISpecialFrames then table.insert(UISpecialFrames, name) end
    self.plaque = ns.Plaque.New(root, { border = 0.36, smoke = 0.25, wrap = 0.2, sigil = 90, crest = 52, keep = true })
    self.plaque.frame:SetAllPoints(root)
    self.plaque.frame:SetFrameLevel(root:GetFrameLevel())
    local host = CreateFrame("Frame", nil, root)
    host:SetAllPoints(root)
    host:SetFrameLevel(root:GetFrameLevel() + 4)
    self.title = text(host, "GameFontNormalLarge", width - 40, "TOP", 0, -22)
    self.title:SetText(title)
    self.note = text(host, "GameFontHighlightSmall", width - 50, "TOP", 0, -44)
    self.action = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
    self.close = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
    for i, button in ipairs({ self.action, self.close }) do
        button:SetSize(wide, 22)
        button:SetPoint("BOTTOM", (i == 1 and -1 or 1) * (wide / 2 + 5), 20)
    end
    self.close:SetText(L.setupDone)
    self.close:SetScript("OnClick", function() root:Hide() end)
    return host
end

function OldRanks.Show(self)
    local theme = ns.Themes:GetActive()
    self.title:SetTextColor(unpack(theme.colors.glow or theme.colors.accent))
    self:Paint()
    self.plaque:Paint(theme, OPTIONS, 1)
    self.plaque:SetShown(true)
    self.root:Show()
end

function OldRanks:Create()
    local host = self:Build(NAME, WIDTH, L.ranksTitle, 130)
    self.rows = {}
    for i = 1, MOST do
        local row = CreateFrame("Button", nil, host)
        row:SetSize(WIDTH - 44, ROW)
        row:SetPoint("TOP", 0, -76 - (i - 1) * ROW)
        row.check = row:CreateTexture(nil, "OVERLAY")
        row.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        row.check:SetSize(22, 22)
        row.check:SetPoint("LEFT", 0, 0)
        row.box = row:CreateTexture(nil, "ARTWORK")
        row.box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
        row.box:SetSize(22, 22)
        row.box:SetPoint("LEFT", 0, 0)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(20, 20)
        row.icon:SetPoint("LEFT", 26, 0)
        row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        row.name = text(row, "GameFontHighlight", WIDTH - 100, "LEFT", 52, 0)
        row.name:SetJustifyH("LEFT")
        row.name:SetWordWrap(false)
        row:SetScript("OnClick", function()
            local item = self.list[i]
            item.keep = not item.keep
            self:Paint()
        end)
        self.rows[i] = row
    end
    self.action:SetText(L.ranksUpdate)
    self.action:SetScript("OnClick", function() self:Update() end)
end

function OldRanks:Paint()
    local count = #self.list
    local any = false
    for i, row in ipairs(self.rows) do
        local item = self.list[i]
        row:SetShown(item ~= nil)
        if item then
            row.check:SetShown(not item.keep)
            row.icon:SetTexture(item.icon)
            row.name:SetText(item.from .. "  >  " .. item.to)
            row.name:SetAlpha(item.keep and 0.5 or 1)
            any = any or not item.keep
        end
    end
    self.note:SetText(count == 0 and L.ranksNone or count > MOST and L.ranksMany:format(MOST, count) or L.ranksNote)
    self.action:SetShown(count > 0)
    self.action:SetEnabled(any)
    self.root:SetSize(WIDTH, 134 + math.min(count, MOST) * ROW)
end

-- The buttons may only change outside of a fight.
function OldRanks:Update()
    local chosen = {}
    for i = 1, math.min(#self.list, MOST) do
        if not self.list[i].keep then chosen[#chosen + 1] = self.list[i] end
    end
    if InCombatLockdown() then ns:Report(L.ranksLater) end
    self.root:Hide()
    ns:RunOutOfCombat("oldRanks.update", function()
        local names = ns.SpellRanks:Replace(chosen)
        if not names then return ns:Report(L.ranksHold) end
        if names[1] then ns:Report(L.newRanks, table.concat(names, ", ")) end
        if #self.list > MOST then self:Open() end -- there were more than the window can show
    end)
end

function OldRanks:Open()
    ns:RunOutOfCombat("oldRanks.open", function()
        if not self.root then self:Create() end
        self.list = ns.SpellRanks:Old()
        self:Show()
    end)
end
