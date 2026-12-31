-- The window of the first start: how much art, and whether to show the stat window. The answer also counts for
-- characters that log in for the first time later. Nobody who already used the addon is asked.
local _, ns = ...
local L = ns.L

local Setup = { STYLES = { "full", "calm", "minimal" } }
ns.Setup = Setup

local STILL, OFF = { motion = false }, { enabled = false }
local CHANGES = {
    calm = {
        actionBars = STILL, living = STILL, minimap = { motion = false, crown = false },
        portrait = STILL, targetFrame = STILL, focusFrame = STILL, frames = STILL, meters = STILL, loot = STILL,
        castBar = STILL, targetCast = STILL, scoreboard = STILL, matchSummary = STILL, runSummary = STILL, hud = STILL, wheel = { motion = false, crown = false }, buffReminder = STILL,
        party = STILL, pet = STILL, targetOfTarget = STILL, windows = { wrap = false, crest = false },
        chatBar = STILL, chatWindow = { news = false }, tooltip = STILL, combat = STILL, moments = STILL, homeward = { arrive = false, light = false },
    },
    minimal = {
        living = { blink = false, sleep = false, motion = false },
        actionBars = { motion = false, wrap = false, sideArt = false, hideGround = true, endCaps = false },
        minimap = { motion = false, crown = false, ornament = false, smoke = false },
        portrait = { motion = false, smoke = false, ornament = false, dragon = false, dress = false },
        targetFrame = { motion = false, smoke = false, ornament = false },
        focusFrame = { motion = false, smoke = false, ornament = false },
        party = OFF, pet = OFF, targetOfTarget = OFF,
        frames = { motion = false, smoke = false }, loot = { motion = false, smoke = false },
        meters = { motion = false, smoke = false, emblems = false },
        castBar = { motion = false, smoke = false, emblems = false },
        targetCast = { motion = false, smoke = false, emblem = false },
        scoreboard = { motion = false, smoke = false, emblem = false },
        matchSummary = { motion = false, smoke = false, emblem = false },
        runSummary = { motion = false, smoke = false, emblem = false }, hud = { motion = false, smoke = false },
        wheel = { motion = false, smoke = false, crown = false, emblems = false }, buffReminder = STILL,
        windows = { wrap = false, ring = false, crest = false },
        chatBar = { design = "slim", ornaments = false, emblem = false, smoke = false, haze = false, motion = false },
        chatWindow = { news = false },
        moments = { motion = false, smoke = false, emblem = false }, homeward = OFF,
        resources = { power = false }, raid = { emblem = false }, combat = { motion = false, health = false },
        tooltip = { design = "slim", ornaments = false, sigil = false, crest = false, smoke = false, motion = false },
    },
}

-- Every option that one of the styles changes, with its value in this style.
local function values(style)
    local result = {}
    for _, change in pairs(CHANGES) do
        for id, options in pairs(change) do
            local entry = ns.Components.byID[id]
            if entry then
                result[id] = result[id] or {}
                for key in pairs(options) do
                    local own = CHANGES[style] and CHANGES[style][id]
                    if own and own[key] ~= nil then
                        result[id][key] = own[key]
                    else
                        result[id][key] = entry.keys[key].default
                    end
                end
            end
        end
    end
    return result
end
Setup.Values = values

-- nil: the player has a mix of their own
function Setup:Current()
    for _, style in ipairs(self.STYLES) do
        local same = true
        for id, options in pairs(values(style)) do
            for key, value in pairs(options) do same = same and ns.Components.byID[id].db[key] == value end
        end
        if same then return style end
    end
end

local function statsShown()
    return ns.Components.byID.specWindow.db.enabled
end

function Setup:Save()
    ns.database.setup = { style = self:Current(), stats = statsShown() }
end

function Setup:Choose(style)
    ns.Components:SetAll(values(style))
    self:Save()
    self:Paint()
end

function Setup:ShowStats(shown)
    ns.Components:Set("specWindow", "enabled", shown)
    self:Save()
    self:Paint()
end

function Setup:Start()
    local saved = ns.database.setup
    if not ns.newCharacter then
        -- Parts that came with an update follow the style of the player.
        local new = type(saved) == "table" and CHANGES[saved.style] and values(saved.style) or {}
        for id in pairs(new) do
            if not ns.Components.byID[id].fresh then new[id] = nil end
        end
        if next(new) then ns.Components:SetAll(new) end
        return
    end
    if type(saved) ~= "table" then
        self.first = true -- what is new comes after it (Welcome.lua)
        return self:Open()
    end
    if CHANGES[saved.style] then ns.Components:SetAll(values(saved.style)) end
    if saved.stats == false then ns.Components:Set("specWindow", "enabled", false) end
end

local WIDTH, HEIGHT, PANEL_SCALE = 470, 262, 0.5
local INSET, CARD, GAP = 26, 134, 8
local NAME = "PythonUISetupFrame" -- the game closes frames of this list with Escape

local function text(parent, font, width, point, x, y)
    local line = parent:CreateFontString(nil, "OVERLAY", font)
    line:SetWidth(width)
    line:SetPoint(point, x, y)
    return line
end

local function button(parent, width, height)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    b.ground = b:CreateTexture(nil, "BACKGROUND")
    b.ground:SetAllPoints()
    b.line = b:CreateTexture(nil, "BORDER")
    b.line:SetPoint("BOTTOMLEFT")
    b.line:SetSize(width, 2)
    local shine = b:CreateTexture(nil, "HIGHLIGHT") -- shows under the mouse
    shine:SetAllPoints()
    shine:SetColorTexture(1, 1, 1, 0.1)
    return b
end

Setup.Text, Setup.Button = text, button

function Setup:Create()
    local root = CreateFrame("Frame", NAME, UIParent)
    self.root = root
    root:Hide()
    root:SetSize(WIDTH, HEIGHT)
    root:SetPoint("CENTER", 0, 40)
    root:SetFrameStrata("DIALOG")
    root:EnableMouse(true)
    root:SetClampedToScreen(true)
    if UISpecialFrames then table.insert(UISpecialFrames, NAME) end
    root:SetScript("OnHide", function()
        if not self.first then return end
        self.first = nil
        ns:Try("Welcome", ns.Welcome.Start, ns.Welcome)
    end)
    local panel = CreateFrame("Frame", nil, root)
    panel:SetScale(PANEL_SCALE)
    panel:SetAllPoints()
    self.surface = panel:CreateTexture(nil, "BACKGROUND")
    self.surface:SetAllPoints()

    local host = CreateFrame("Frame", nil, root)
    host:SetAllPoints()
    host:SetFrameLevel(root:GetFrameLevel() + 5)
    local width = WIDTH - 2 * INSET
    self.title = text(host, "GameFontNormalLarge", width, "TOP", 0, -26)
    self.title:SetText(L.setupTitle)
    self.hint = text(host, "GameFontHighlight", width, "TOP", 0, -48)
    self.hint:SetText(L.setupHint)

    self.cards = {}
    for i, style in ipairs(self.STYLES) do
        local card = button(host, CARD, 94)
        card:SetPoint("TOPLEFT", INSET + (i - 1) * (CARD + GAP), -72)
        card.name = text(card, "GameFontNormal", CARD - 12, "TOP", 0, -8)
        card.name:SetText(L.setupNames[style])
        card.note = text(card, "GameFontHighlightSmall", CARD - 16, "TOP", 0, -28)
        card.note:SetText(L.setupNotes[style])
        card:SetScript("OnClick", function() self:Choose(style) end)
        self.cards[style] = card
    end

    local stats = button(host, width, 24)
    stats:SetPoint("TOPLEFT", INSET, -174)
    local box = stats:CreateTexture(nil, "ARTWORK")
    box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
    box:SetSize(24, 24)
    box:SetPoint("LEFT", 2, 0)
    stats.check = stats:CreateTexture(nil, "OVERLAY")
    stats.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    stats.check:SetSize(24, 24)
    stats.check:SetPoint("LEFT", 2, 0)
    stats.name = text(stats, "GameFontHighlight", width - 36, "LEFT", 30, 0)
    stats.name:SetJustifyH("LEFT")
    stats.name:SetText(L.setupStats)
    stats:SetScript("OnClick", function() self:ShowStats(not statsShown()) end)
    self.stats = stats

    self.done = button(host, 120, 24)
    self.done:SetPoint("BOTTOMRIGHT", -INSET, 26)
    self.done.name = text(self.done, "GameFontNormal", 110, "CENTER", 0, 0)
    self.done.name:SetText(L.setupDone)
    self.done:SetScript("OnClick", function() root:Hide() end)
    self.later = text(host, "GameFontHighlightSmall", width - 130, "BOTTOMLEFT", INSET, 32)
    self.later:SetJustifyH("LEFT")
    self.later:SetText(L.setupLater)
end

function Setup:Paint()
    if not self.root then return end
    local theme = ns.Themes:GetActive()
    local r, g, b = unpack(theme.colors.glow or theme.colors.accent)
    self.surface:SetTexture(theme.textures.windowPanel)
    if theme == ns.Neutral then
        self.surface:ClearTextureSlice()
        self.surface:SetVertexColor(unpack(theme.colors.secondary))
    else
        self.surface:SetTextureSliceMargins(48, 48, 48, 48)
        self.surface:SetVertexColor(1, 1, 1, 1)
    end
    local function lit(item, on)
        item.ground:SetColorTexture(r, g, b, on and 0.3 or 0.08)
        item.line:SetColorTexture(r, g, b, on and 1 or 0.25)
        item.name:SetTextColor(unpack(on and { r, g, b, 1 } or theme.colors.text))
    end
    self.title:SetTextColor(r, g, b, 1)
    local current = self:Current()
    for style, card in pairs(self.cards) do lit(card, style == current) end
    lit(self.stats, false)
    self.stats.check:SetShown(statsShown())
    lit(self.done, true)
end

-- Out of combat: the changes are drawn at once then.
function Setup:Open()
    ns:RunOutOfCombat("setup.open", function()
        if not self.root then self:Create() end
        self:Save() -- closing it without a choice is an answer, too
        self:Paint()
        self.root:Show()
    end)
end
