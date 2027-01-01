-- The window that shows once after the update to 3.0, for each account: what is new, and a switch for each of it.
-- On a fresh installation it follows the window of the first start (Setup.lua).
local _, ns = ...
local L = ns.L

local Welcome = { VERSION = 3 }
ns.Welcome = Welcome

local WIDTH, HEIGHT = 480, 446
local INSET, ROW, STEP = 30, 40, 45
local NAME = "PythonUIWelcomeFrame" -- the game closes frames of this list with Escape

local function option(id, key)
    return function()
        local db = ns.Components.byID[id].db
        return db.enabled and db[key] and true or false
    end, function(on)
        if on then ns.Components:Set(id, "enabled", true) end
        ns.Components:Set(id, key, on)
    end
end

local ROWS = {
    { "legend", option("legend", "enabled") },
    { "air", option("actionBars", "air") },
    { "blink", option("living", "blink") },
    { "motion", option("living", "motion") },
    { "moments", option("moments", "enabled") },
    { "growing", function() return ns:Growing() end, function(on) ns:SetGrowing(on) end },
}

function Welcome:Create()
    local text, button = ns.Setup.Text, ns.Setup.Button
    local root = CreateFrame("Frame", NAME, UIParent)
    self.root = root
    root:Hide()
    root:SetSize(WIDTH, HEIGHT)
    root:SetPoint("CENTER", 0, 40)
    root:SetFrameStrata("DIALOG")
    root:EnableMouse(true)
    root:SetClampedToScreen(true)
    if UISpecialFrames then table.insert(UISpecialFrames, NAME) end
    self.plaque = ns.Plaque.New(root, { border = 0.36, smoke = 0.3, wrap = 0.26, crest = 74, keep = true })
    self.plaque.frame:SetAllPoints(root)
    self.plaque.frame:SetFrameLevel(root:GetFrameLevel())

    local host = CreateFrame("Frame", nil, root)
    host:SetAllPoints()
    host:SetFrameLevel(root:GetFrameLevel() + 5)
    local width = WIDTH - 2 * INSET
    self.title = text(host, "GameFontNormalLarge", width, "TOP", 0, -34)
    self.title:SetText(L.welcomeTitle)
    self.hint = text(host, "GameFontHighlight", width, "TOP", 0, -58)
    self.hint:SetText(L.welcomeHint)
    self.title:SetJustifyH("CENTER")
    self.hint:SetJustifyH("CENTER")
    self.rows = {}
    for i, info in ipairs(ROWS) do
        local row = button(host, width, ROW)
        row:SetPoint("TOPLEFT", INSET, -100 - (i - 1) * STEP)
        row.box, row.check = row:CreateTexture(nil, "ARTWORK"), row:CreateTexture(nil, "OVERLAY")
        row.box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
        row.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        for _, part in ipairs({ row.box, row.check }) do
            part:SetSize(26, 26)
            part:SetPoint("LEFT", 5, 0)
        end
        row.name = text(row, "GameFontNormal", width - 48, "TOPLEFT", 38, -6)
        row.note = text(row, "GameFontHighlightSmall", width - 48, "TOPLEFT", 38, -22)
        row.name:SetJustifyH("LEFT")
        row.note:SetJustifyH("LEFT")
        row.name:SetText(L.welcomeNames[info[1]])
        row.note:SetText(L.welcomeNotes[info[1]])
        row.get = info[2]
        row:SetScript("OnClick", function()
            info[3](not info[2]())
            self:Paint()
        end)
        self.rows[info[1]] = row
    end
    self.buttons = {}
    local third = (width - 20) / 3
    for i, info in ipairs({
        { L.welcomeGallery, function() ns.Gallery:Open() end },
        { L.welcomeSettings, function() if ns.category then ns:OpenSettings(ns.category) end end },
        { L.setupDone, function() end },
    }) do
        local b = button(host, third, 26)
        b:SetPoint("BOTTOMLEFT", INSET + (i - 1) * (third + 10), 28)
        b.name = text(b, "GameFontNormal", third - 8, "CENTER", 0, 0)
        b.name:SetText(info[1])
        b.name:SetJustifyH("CENTER")
        b:SetScript("OnClick", function()
            root:Hide()
            info[2]()
        end)
        self.buttons[i] = b
    end
end

function Welcome:Paint()
    if not self.root then return end
    local theme = ns.Themes:GetActive()
    local r, g, b = unpack(theme.colors.glow or theme.colors.accent)
    self.plaque:Paint(theme, { design = "ornate", ornaments = true, crest = true, smoke = true, motion = false, dark = 0.97 }, 1)
    self.plaque:SetShown(true)
    self.title:SetTextColor(r, g, b, 1)
    local function lit(item, on)
        item.ground:SetColorTexture(r, g, b, on and 0.2 or 0.06)
        item.line:SetColorTexture(r, g, b, on and 0.8 or 0.2)
        item.name:SetTextColor(unpack(on and { r, g, b, 1 } or theme.colors.text))
    end
    for _, row in pairs(self.rows) do
        local on = row.get()
        lit(row, on)
        row.check:SetShown(on)
    end
    for i, item in ipairs(self.buttons) do lit(item, i == #self.buttons) end
end

-- Out of combat: the changes are drawn at once then.
function Welcome:Open()
    ns:RunOutOfCombat("welcome.open", function()
        if not self.root then self:Create() end
        ns.database.welcome = self.VERSION
        self:Paint()
        self.root:Show()
    end)
end

function Welcome:Start()
    local seen = ns.database.welcome
    if not ns.Plaque or ns.Setup.first or type(seen) == "number" and seen >= self.VERSION then return end
    self:Open()
end
