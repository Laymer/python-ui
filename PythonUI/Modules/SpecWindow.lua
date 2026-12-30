local _, ns = ...
local L = ns.L
local window = {
    id = "specWindow", title = L.window, defaults = { locked = true, minimized = false, miniGold = true, miniXp = false, miniHonor = false, page = "statPriority",
        gearMode = "pve", gearStage = "first", gearGoal = false },
    options = {
        {type = "toggle", key = "locked", label = L.locked},
        {type = "toggle", key = "miniGold", label = L.goldMiniOption},
        {type = "toggle", key = "miniXp", label = L.xpMiniOption},
        {type = "toggle", key = "miniHonor", label = L.honorMiniOption},
    },
    modules = {}, tabs = {}, selected = 1,
}
ns.SpecWindow = window

-- The rim of windowPanel is 35 pixels wide, drawn at half size. Nothing may be written on it.
local WIDTH, RIM, PANEL_SCALE = 250, 20, 0.5
local HEADER_TOP, HEADER_HEIGHT = 2, 31
local MAX_VIEW = 230 -- longer lists scroll
local CORNER = 4     -- distance from the upper left corner of the screen
local LEGEND_RIGHT, LEGEND_BOTTOM = 305, 201 -- the button list of the controller interface
local BUTTONS = "Interface\\Buttons\\UI-"
window.CONTENT = WIDTH - 2 * RIM
window.HEADER = HEADER_TOP + HEADER_HEIGHT
local TAB, TAB_GAP, TAB_ROOM = 20, 3, 8 -- with less room around the words the tabs take two rows

local function number(v)
    return ns:Readable(v) and type(v) == "number" and math.abs(v) < math.huge
end

local function clamp(v, max)
    return math.max(0, math.min(v, max))
end

-- Convert visible frame bounds to UIParent units with a top-left origin.
local function bounds(frame, height)
    if not frame then return end
    local visible = frame:IsVisible()
    if not ns:Readable(visible) or not visible then return end
    local x, y, w, h = frame:GetRect()
    local scale = frame:GetEffectiveScale()
    if not (number(x) and number(y) and number(w) and number(h) and number(scale)) then return end
    scale = scale / UIParent:GetEffectiveScale()
    return x * scale, height - (y + h) * scale, (x + w) * scale, height - y * scale
end

-- The controller interface lists its buttons in the same corner. That list changes its size with
-- every trigger, so the window leaves room for the tallest one.
local function legendShown()
    return GamepadPersistentInputLegend ~= nil and InputUtil ~= nil and InputUtil.IsGamepadUIEnabled ~= nil
        and InputUtil.IsGamepadUIEnabled() and GetCVarBool("GamepadShowPersistentInputLegend") and true or false
end

function window:WatchLegend()
    local legend = GamepadPersistentInputLegend
    if not (legend and legend.HideAllGroups) then return end
    local before = legendShown()
    hooksecurefunc(legend, "HideAllGroups", function() -- also runs before each change of the list
        local now = legendShown()
        if now ~= before then
            before = now
            self:Place()
        end
    end)
end

function window:Place()
    local width, height = UIParent:GetSize()
    local w, h = WIDTH * self.scale, self.root:GetHeight() * self.scale
    local x, y, pos = CORNER, CORNER, self.db.position
    if pos then
        x, y = pos.x * width, pos.y * height
    else
        local function avoid(frame, group)
            local ok, left, top, right, bottom = pcall(bounds, frame, height)
            if ok and left and x < right and x + w > left and y < bottom and y + h > top then
                if group and right + 8 + w <= width then
                    x = right + 8
                else
                    y = bottom + 8
                end
            end
        end
        if legendShown() and x < LEGEND_RIGHT and y < LEGEND_BOTTOM then y = LEGEND_BOTTOM end
        avoid(PlayerFrame)
        avoid(PetFrame)
        avoid(PartyFrame, true)
        avoid(CompactPartyFrame, true)
        avoid(CompactRaidFrameContainer, true)
        for i = 1, 4 do avoid(_G["PartyMemberFrame" .. i], true) end
    end
    self.root:ClearAllPoints()
    self.root:SetPoint("TOPLEFT", UIParent, "TOPLEFT",
        clamp(x, width - w) / self.scale, -clamp(y, height - h) / self.scale)
end

function window:FinishDrag()
    if not self.dragging then return end
    self.dragging = false
    self.root:StopMovingOrSizing()
    ns:RunOutOfCombat("specWindow.position", function()
        local w, h = UIParent:GetSize()
        local x, y = bounds(self.root, h)
        if x and w > 0 and h > 0 then self.db.position = {x = clamp(x/w, 1), y = clamp(y/h, 1)} end
        self:Place()
    end)
end

function window:Reset()
    self.db.position = nil
    ns:RunOutOfCombat("specWindow.position", function() self:Place() end)
end

window.actions = { { title = L.window, label = L.reset, run = function() window:Reset() end } }

local function createModule(module)
    local container = CreateFrame("Frame", nil, window.host)
    container:SetPoint("TOPLEFT")
    container:SetSize(window.CONTENT, 1)
    module:Create(container)
    return container
end

function window:RegisterModule(module)
    if type(module) ~= "table" or type(module.id) ~= "string" or type(module.title) ~= "string"
        or type(module.Create) ~= "function" or type(module.Refresh) ~= "function"
        or type(module.ApplyTheme) ~= "function" then return false end
    for _, item in ipairs(self.modules) do
        if module.id == item.module.id then return false end
    end
    local item = {module = module}
    self.modules[#self.modules + 1] = item
    if self.host then
        item.container = createModule(module)
        self:PlaceTabs()
        self:ApplyTheme(ns.Themes:GetActive())
    end
    return true
end

function window:OnInitialize(db)
    self.db = db
    local p = db.position
    if type(p) ~= "table" or not number(p.x) or not number(p.y)
        or p.x < 0 or p.x > 1 or p.y < 0 or p.y > 1 then db.position = nil end

    local root = CreateFrame("Frame", nil, UIParent)
    self.root = root
    root:Hide()
    root:SetSize(WIDTH, 160)
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    if ns.Aura then
        self.aura = ns.Aura.New(root, { smoke = 0.45, keep = true })
        self.aura.frame:SetFrameLevel(root:GetFrameLevel())
        self.aura.frame:SetPoint("TOPLEFT", root, "TOPLEFT", 14, -14)
        self.aura.frame:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -14, 14)
    end
    self.panel = CreateFrame("Frame", nil, root)
    self.panel:SetScale(PANEL_SCALE)
    self.panel:SetAllPoints()
    self.surface = self.panel:CreateTexture(nil, "BACKGROUND")
    self.surface:SetAllPoints()

    local header = CreateFrame("Frame", nil, root)
    header:SetSize(WIDTH, HEADER_HEIGHT)
    header:SetPoint("TOP", 0, -HEADER_TOP)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if db.locked or InCombatLockdown() then return end
        root:StartMoving()
        self.dragging = true
    end)
    header:SetScript("OnDragStop", function() self:FinishDrag() end)
    header:RegisterEvent("PLAYER_REGEN_DISABLED")
    header:SetScript("OnEvent", function() self:FinishDrag() end)
    self.banner = header:CreateTexture(nil, "ARTWORK")
    self.banner:SetAllPoints()
    self.name = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    self.name:SetPoint("CENTER")
    self.name:SetWidth(WIDTH - 104) -- between the emblem and the button
    self.name:SetWordWrap(false)
    self.toggle = CreateFrame("Button", nil, header)
    self.toggle:SetSize(16, 16)
    self.toggle:SetPoint("RIGHT", -32, 0) -- left of the ornament
    self.toggle:SetHighlightTexture(BUTTONS .. "PlusButton-Hilight", "ADD")
    self.toggle:SetScript("OnClick", function()
        self.db.minimized = not self.db.minimized
        self:Layout() -- only frames of our own, also fine in combat
    end)
    self.nav = CreateFrame("Frame", nil, root) -- one tab for each page
    self.nav:SetPoint("TOP", 0, -HEADER_TOP - HEADER_HEIGHT - 4)
    self.nav:SetSize(self.CONTENT, 20)

    local scroll = CreateFrame("ScrollFrame", nil, root)
    self.scroll = scroll
    scroll:SetWidth(self.CONTENT)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        scroll:SetVerticalScroll(clamp(scroll:GetVerticalScroll() - delta * 32, scroll:GetVerticalScrollRange()))
        self:UpdateBar()
    end)
    self.bar = root:CreateTexture(nil, "OVERLAY") -- shows that there is more to read
    self.host = CreateFrame("Frame", nil, scroll)
    self.host:SetSize(self.CONTENT, 1)
    scroll:SetScrollChild(self.host)
    for _, item in ipairs(self.modules) do item.container = createModule(item.module) end
    self:PlaceTabs()
    self:WatchLegend()
end

local function createTab(index)
    local tab = CreateFrame("Button", nil, window.nav)
    tab.ground = tab:CreateTexture(nil, "BACKGROUND")
    tab.ground:SetAllPoints()
    tab.line = tab:CreateTexture(nil, "BORDER")
    tab.line:SetPoint("BOTTOMLEFT")
    tab.shine = tab:CreateTexture(nil, "HIGHLIGHT") -- shows under the mouse
    tab.shine:SetAllPoints()
    tab.shine:SetColorTexture(1, 1, 1, 0.1)
    tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tab.label:SetPoint("CENTER")
    tab:SetScript("OnClick", function() window:Select(index) end)
    return tab
end

function window:PlaceTabs()
    local gap, count = TAB_GAP, #self.modules
    local words = {}
    local all = self.CONTENT + gap
    for i, item in ipairs(self.modules) do
        local tab = self.tabs[i] or createTab(i)
        self.tabs[i] = tab
        tab.label:SetWordWrap(false)
        tab.label:SetWidth(0) -- as long as the word
        tab.label:SetText(item.module.tab or item.module.title)
        words[i] = math.ceil(tab.label:GetStringWidth())
        all = all - words[i] - gap
    end
    self.rows = all / count < TAB_ROOM and count > 1 and 2 or 1
    local each = math.ceil(count / self.rows)
    self.nav:SetHeight(self.rows * (TAB + gap) - gap)
    local x, rest, row = 0, 0, 0
    for i, item in ipairs(self.modules) do
        if (i - 1) % each == 0 then
            local last = math.min(count, i + each - 1)
            x, row, rest = 0, (i - 1) / each, self.CONTENT + gap
            for other = i, last do rest = rest - words[other] - gap end
            rest = rest / (last - i + 1)
        end
        local tab, width = self.tabs[i], words[i] + rest
        tab:SetSize(width, TAB)
        tab:ClearAllPoints()
        tab:SetPoint("TOPLEFT", self.nav, "TOPLEFT", x, -row * (TAB + gap))
        tab.line:SetSize(width, 2)
        tab.label:SetWidth(width)
        x = x + width + gap
        if item.module.id == self.db.page then self.selected = i end
    end
end

function window:UpdatePage()
    local r, g, b = unpack(self.theme.colors.glow or self.theme.colors.accent)
    for i, item in ipairs(self.modules) do
        local tab, open = self.tabs[i], i == self.selected
        item.container:SetShown(open)
        tab.ground:SetColorTexture(r, g, b, open and 0.3 or 0.08)
        tab.line:SetColorTexture(r, g, b, open and 1 or 0.25)
        tab.label:SetTextColor(unpack(open and { r, g, b, 1 } or self.theme.colors.text))
    end
end

-- Only frames of our own, also fine in combat.
function window:Select(index)
    self.selected, self.db.page = index, self.modules[index].module.id
    self:UpdatePage()
    self:Layout(true)
end

-- Opens a page by its id, also from the minimized window.
function window:Open(id)
    self.db.minimized = false
    for i, item in ipairs(self.modules) do
        if item.module.id == id then self:Select(i) end
    end
end

function window:UpdateBar()
    local content, height = self.host:GetHeight(), self.scroll:GetHeight()
    self.bar:SetShown(content > height + 1)
    if content <= height + 1 then return end
    local size = height * height / content
    local at = self.scroll:GetVerticalScroll() / (content - height)
    self.bar:SetSize(3, size)
    self.bar:ClearAllPoints()
    self.bar:SetPoint("TOPRIGHT", self.scroll, "TOPRIGHT", 0, -clamp(at, 1) * (height - size))
end

-- Minimized, only the header with the name and the button stays.
function window:UpdateMinimized()
    local open = not self.db.minimized
    local sign = open and "MinusButton-" or "PlusButton-"
    self.toggle:SetNormalTexture(BUTTONS .. sign .. "Up")
    self.toggle:SetPushedTexture(BUTTONS .. sign .. "Down")
    self.panel:SetShown(open)
    self.scroll:SetShown(open)
    self.nav:SetShown(open and #self.modules > 1)
    if self.aura then self.aura:SetShown(open and self.theme ~= ns.Neutral) end
    local lines = ns.GoldTracker and ns.GoldTracker:ShowMini(not open and self.db.miniGold, 0) or 0
    lines = lines + (ns.XpTracker and ns.XpTracker:ShowMini(not open and self.db.miniXp, lines) or 0)
    lines = lines + (ns.HonorTracker and ns.HonorTracker:ShowMini(not open and self.db.miniHonor, lines) or 0)
    if not open then
        self.bar:Hide()
        self.root:SetHeight(HEADER_HEIGHT + 2 * HEADER_TOP + lines)
        self:Place()
    end
    return open
end

-- fromTop: another page or list. Otherwise the reader keeps the place: the window is drawn again after every
-- fight, with every pet and whenever the group changes.
function window:Layout(fromTop)
    if not self:UpdateMinimized() then return end
    local item = self.modules[self.selected]
    local content = item.container:GetHeight()
    local offset = HEADER_TOP + HEADER_HEIGHT + (#self.modules > 1 and self.rows * (TAB + TAB_GAP) + 5 or 4)
    local height = math.min(content, MAX_VIEW, math.max(32, UIParent:GetHeight() / self.scale - offset - RIM - 3))
    local at = fromTop and 0 or self.scroll:GetVerticalScroll()
    self.host:SetHeight(content)
    self.scroll:ClearAllPoints()
    self.scroll:SetPoint("TOP", 0, -offset)
    self.scroll:SetHeight(height)
    self.scroll:SetVerticalScroll(clamp(at, math.max(0, content - height)))
    self.root:SetHeight(math.max(60, offset + height + RIM + 3)) -- room for both rims
    self:UpdateBar()
    self:Place()
end

function window:ApplyTheme(theme, class, key)
    self.theme = theme
    ns:RunOutOfCombat("specWindow.render", function()
        local spec = ns:Spec(class, key)
        self.name:SetText(spec and spec.name or class or L.unknown)
        self.name:SetTextColor(unpack(theme.colors.text))
        self.banner:SetTexture(theme.textures.windowHeader)
        local neutral = theme == ns.Neutral
        self.banner:SetVertexColor(unpack(neutral and theme.colors.primary or {1,1,1,1}))
        self.surface:SetTexture(theme.textures.windowPanel)
        if neutral then
            self.surface:ClearTextureSlice()
            self.surface:SetVertexColor(unpack(theme.colors.secondary))
        else
            self.surface:SetTextureSliceMargins(48, 48, 48, 48)
            self.surface:SetVertexColor(1, 1, 1, 1)
        end
        self.bar:SetColorTexture(unpack(theme.colors.glow or theme.colors.accent))
        if self.aura and not neutral then self.aura:Paint(theme, { motion = true }) end
        self:UpdatePage()
        for _, item in ipairs(self.modules) do
            item.module:ApplyTheme(theme)
            item.module:Refresh(class, key)
        end
        local other = self.class ~= class or self.key ~= key
        self.class, self.key = class, key
        self:Layout(other)
    end)
end

function window:SetScale(scale)
    self.scale = scale
    ns:RunOutOfCombat("specWindow.scale", function()
        self.root:SetScale(self.scale)
        if self.theme then self:Layout() end
    end)
end

function window:SetEnabled(enabled)
    ns:RunOutOfCombat("specWindow.visible", function() self.root:SetShown(enabled) end)
end

ns.Components:Register(window)
