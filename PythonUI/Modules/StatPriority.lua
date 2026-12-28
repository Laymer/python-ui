local _, ns = ...
local L = ns.L
local stats = { id = "statPriority", title = L.stats }
ns.StatPriority = stats

function stats:Create(parent)
    self.parent, self.lines, self.buttons = parent, {}, {}
end

function stats:ApplyTheme(theme)
    self.colors = theme.colors
end

-- Keep separate pools so expanding and switching variants never leak regions.
function stats:Line(text, accent)
    self.n = self.n + 1
    local line = self.lines[self.n]
    if not line then
        line = self.parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        line:SetWidth(224)
        line:SetJustifyH("LEFT")
        line:SetNonSpaceWrap(true)
        self.lines[self.n] = line
    end
    line:SetTextColor(unpack(accent and self.colors.accent or self.colors.text))
    line:SetPoint("TOPLEFT", 2, -self.y)
    line:SetText(text)
    line:Show()
    self.y = self.y + math.ceil(line:GetStringHeight()) + 6
end

function stats:Button(label, fn)
    self.b = self.b + 1
    local button = self.buttons[self.b]
    if not button then
        button = CreateFrame("Button", nil, self.parent, "UIPanelButtonTemplate")
        button:SetSize(228, 22)
        self.buttons[self.b] = button
    end
    button:SetText(label)
    button:SetPoint("TOPLEFT", 0, -self.y)
    button:SetScript("OnClick", function()
        if InCombatLockdown() then return end
        fn()
        self:Refresh(self.class, self.key)
        ns.SpecWindow:Layout()
    end)
    button:Show()
    self.y = self.y + 27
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
    if ns.slot.override ~= "AUTO" then self:Line(L.manual, true) end
    if ns.state.preview then self:Line(L.staged, true) end
    self:Line(L.stats:upper(), true)
    local choices = applicable(entries, level)
    if #choices == 0 then
        if level < 1 or level >= 60 or #applicable(entries, 60) == 0 then return self:Line(L.unknown) end
        if not self.preview then
            self:Line(L.unknown)
            return self:Button(L.preview, function() self.preview = true end)
        end
        choices = applicable(entries, 60)
        self:Line(L.preview, true)
        self:Button(L.back, function() self.preview, self.expanded, self.selecting = false, false, false end)
    end

    local variants = ns.slot.variants
    local id = self.key .. ((level == 60 or self.preview) and ":60" or ":leveling")
    local selected
    if #choices == 1 then
        selected = choices[1]
        self:Line(selected.variant)
    else
        for _, entry in ipairs(choices) do
            if entry.variant == variants[id] then selected = entry end
        end
        if not selected or self.selecting then
            self:Line(L.choose)
            for _, entry in ipairs(choices) do
                self:Button(entry.variant, function()
                    variants[id], self.selecting, self.expanded = entry.variant, false, false
                end)
            end
            return
        end
        self:Button(selected.variant .. "  >", function() self.selecting = true end)
    end
    for i, group in ipairs(selected.stats) do
        if i > 3 and not self.expanded then break end
        self:Line(i .. "   " .. group)
    end
    if self.expanded then
        if selected.condition then self:Line(selected.condition) end
        self:Line(selected.date .. "  ·  " .. selected.gameVersion, true)
        self:Line(selected.source)
    end
    self:Button(self.expanded and L.less or L.more, function() self.expanded = not self.expanded end)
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
    self.n, self.b, self.y = 0, 0, 0
    self:Render((ns.Stats[class] or {})[key] or {}, level)
    self.parent:SetHeight(math.max(1, self.y))
end

ns.SpecWindow:RegisterModule(stats)
