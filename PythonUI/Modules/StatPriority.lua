local _, ns = ...
local L = ns.L
local stats = { id = "statPriority", title = L.stats, tab = "PvE" }
ns.StatPriority = stats

local WIDTH = ns.SpecWindow.CONTENT
local INDENT, INSET = 22, 10 -- text beside the rank, space to the right
local TOP = 3               -- the most important lines get a brighter card

function stats:Create(parent)
    self.parent, self.lines, self.buttons, self.cards = parent, {}, {}, {}
end

function stats:ApplyTheme(theme)
    self.colors = { accent = theme.colors.glow or theme.colors.accent, text = theme.colors.text }
end

-- Separate pools, so switching variants never leaks regions.
-- style: { font =, color = "accent"|"text", dim =, x =, align = }. Returns the height of the text.
function stats:Text(text, style, y)
    self.n = self.n + 1
    local line = self.lines[self.n]
    if not line then
        line = self.parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        line:SetNonSpaceWrap(true) -- long addresses break instead of leaving the box
        self.lines[self.n] = line
    end
    local x = style.x or 0
    line:SetFontObject(style.font or "GameFontHighlight")
    line:SetJustifyH(style.align or "LEFT")
    line:SetWidth(style.width or WIDTH - x - INSET)
    local r, g, b = unpack(self.colors[style.color or "text"])
    line:SetTextColor(r, g, b, style.dim or 1)
    line:ClearAllPoints()
    line:SetPoint("TOPLEFT", self.parent, "TOPLEFT", x, -y)
    line:SetText(text)
    line:Show()
    return math.ceil(line:GetStringHeight())
end

function stats:Line(text, style)
    self.y = self.y + self:Text(text, style or {}, self.y) + 4
end

local HEADING = { font = "GameFontNormal", color = "accent", align = "CENTER", width = WIDTH }
local CENTERED = { align = "CENTER", width = WIDTH }
local SMALL = { font = "GameFontHighlightSmall", dim = 0.8 }
stats.styles = {
    heading = HEADING, small = SMALL,
    note = { font = "GameFontHighlightSmall", align = "CENTER", x = INSET, dim = 0.85 },
}
local REASON = { font = "GameFontHighlightSmall", x = INDENT }

function stats:Card(y, height, strength)
    self.c = self.c + 1
    local card = self.cards[self.c]
    if not card then
        card = { ground = self.parent:CreateTexture(nil, "BACKGROUND"), edge = self.parent:CreateTexture(nil, "BORDER") }
        self.cards[self.c] = card
    end
    local r, g, b = unpack(self.colors.accent)
    for part, width in pairs({ ground = WIDTH, edge = 3 }) do
        card[part]:ClearAllPoints()
        card[part]:SetPoint("TOPLEFT", self.parent, "TOPLEFT", 0, -y)
        card[part]:SetSize(width, height)
        card[part]:Show()
    end
    card.ground:SetColorTexture(r, g, b, 0.16 * strength)
    card.edge:SetColorTexture(r, g, b, strength)
end

-- A card with a rank, the name of the stat and the reason below it.
function stats:Stat(mark, name, reasons, strength)
    local top, y = self.y, self.y + 4
    self:Text(mark, { font = "GameFontNormal", color = "accent", dim = math.max(0.75, strength), x = 4, width = 18, align = "CENTER" }, y)
    y = y + self:Text(name, { font = "GameFontNormal", color = strength > 0 and "accent" or "text", x = INDENT }, y) + 2
    for _, item in ipairs(reasons) do
        if item.reason then
            local text = #reasons > 1 and item.label .. ": " .. item.reason or item.reason
            y = y + self:Text(text, REASON, y) + 2
        end
    end
    self:Card(top, y + 2 - top, strength)
    self.y = y + 2 + 3
end

-- list, skipped: { { label =, reason = }, ... }
function stats:Stats(list, skipped)
    for i, item in ipairs(list) do self:Stat(i, item.label, { item }, i <= TOP and 1 or 0.45) end
    if #skipped == 0 then return end
    self.y = self.y + 6
    self:Line(L.skip, HEADING)
    for _, item in ipairs(skipped) do self:Stat("x", item.label, { item }, 0) end
end

function stats:Button(label, fn)
    self.b = self.b + 1
    local button = self.buttons[self.b]
    if not button then
        button = CreateFrame("Button", nil, self.parent, "UIPanelButtonTemplate")
        button:SetSize(WIDTH, 20)
        self.buttons[self.b] = button
    end
    button:SetText(label)
    button:SetPoint("TOPLEFT", 0, -self.y)
    button:SetScript("OnClick", function()
        fn() -- only frames of our own, also fine in combat
        self:Refresh(self.class, self.key)
        ns.SpecWindow:Layout()
    end)
    button:Show()
    self.y = self.y + 24
end

local function applicable(entries, level)
    local choices = {}
    for _, entry in ipairs(entries) do
        if level >= entry.minLevel and level <= entry.maxLevel then
            choices[#choices + 1] = entry
        end
    end
    return choices
end

function stats:Render(entries, level)
    if ns.slot.override ~= "AUTO" then self:Line(L.manual, HEADING) end
    if ns.state.preview then self:Line(L.staged, HEADING) end
    local choices = applicable(entries, level)
    if #choices == 0 then
        self:Line(L.unknown, CENTERED)
        if level < 1 or level >= 60 or #applicable(entries, 60) == 0 then return end
        if not self.preview then
            return self:Button(L.preview, function() self.preview = true end)
        end
        self.y = 0
        for _, line in ipairs(self.lines) do line:Hide() end
        choices = applicable(entries, 60)
        self:Line(L.preview, HEADING)
        self:Button(L.back, function() self.preview, self.expanded, self.selecting = false, false, false end)
    end

    local variants = ns.slot.variants
    local id = self.key .. ((level == 60 or self.preview) and ":60" or ":leveling")
    local selected
    if #choices == 1 then
        selected = choices[1]
        self:Line(selected.variant, HEADING)
    else
        for _, entry in ipairs(choices) do
            if entry.variant == variants[id] then selected = entry end
        end
        if not selected or self.selecting then
            self:Line(L.choose, HEADING)
            for _, entry in ipairs(choices) do
                self:Button(entry.variant, function()
                    variants[id], self.selecting, self.expanded = entry.variant, false, false
                end)
            end
            return
        end
        self:Button(selected.variant .. "  >", function() self.selecting = true end)
    end
    if selected.condition then self:Line(selected.condition, self.styles.note) end

    self.y = self.y + 2
    for i, group in ipairs(selected.stats) do
        self:Stat(i, group, ns:StatReasons(self.class, self.key, selected, group), i <= TOP and 1 or 0.45)
    end
    self:Stats({}, ns:SkippedStats(self.class, self.key, selected))
    self.y = self.y + 4
    self:Button(self.expanded and L.less or L.more, function() self.expanded = not self.expanded end)
    if self.expanded then
        self:Line(selected.date .. "  ·  " .. selected.gameVersion, SMALL)
        self:Line(selected.source, SMALL)
    end
end

function stats:Draw(level)
    self:Render((ns.Stats[self.class] or {})[self.key] or {}, level)
end

function stats:Refresh(class, key)
    local level = UnitLevel("player")
    if not ns:Readable(level) or type(level) ~= "number" then level = 0 end
    if self.class ~= class or self.key ~= key or self.slot ~= ns.slot or level ~= self.level then
        self.preview, self.expanded, self.selecting = false, false, false
    end
    self.class, self.key, self.slot, self.level = class, key, ns.slot, level
    for _, line in ipairs(self.lines) do line:Hide() end
    for _, button in ipairs(self.buttons) do button:Hide() end
    for _, card in ipairs(self.cards) do
        card.ground:Hide()
        card.edge:Hide()
    end
    self.n, self.b, self.c, self.y = 0, 0, 0, 0
    self:Draw(level)
    self.parent:SetHeight(math.max(1, self.y))
end

ns.SpecWindow:RegisterModule(stats)