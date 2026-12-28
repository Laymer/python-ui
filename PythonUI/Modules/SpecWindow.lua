local _, ns = ...
local L = ns.L
local window = {
    id = "specWindow", title = L.window, defaults = { locked = true },
    options = { {type = "toggle", key = "locked", label = L.locked} },
    modules = {}, selected = 1,
}
ns.SpecWindow = window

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

function window:Place()
    local width, height = UIParent:GetSize()
    local w, h = 256 * self.scale, self.root:GetHeight() * self.scale
    local x, y, pos = 16, 16, self.db.position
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

local function createModule(module)
    local container = CreateFrame("Frame", nil, window.host)
    container:SetPoint("TOPLEFT")
    container:SetSize(228, 1)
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
    root:SetSize(256, 96)
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    self.panel = CreateFrame("Frame", nil, root)
    self.panel:SetPoint("TOPLEFT", root, "TOPLEFT", 0, 0)
    self.surface = self.panel:CreateTexture(nil, "BACKGROUND")
    self.surface:SetPoint("BOTTOMLEFT")

    local header = CreateFrame("Frame", nil, root)
    header:SetSize(256, 32)
    header:SetPoint("TOP")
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
    self.name = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    self.name:SetPoint("CENTER")
    self.name:SetWidth(176)
    self.nav = CreateFrame("Button", nil, root, "UIPanelButtonTemplate")
    self.nav:SetPoint("TOP", 0, -36)
    self.nav:SetSize(224, 22)
    self.nav:SetScript("OnClick", function()
        self.selected = self.selected % #self.modules + 1
        self:ApplyTheme(ns.Themes:GetActive())
    end)

    local scroll = CreateFrame("ScrollFrame", nil, root)
    self.scroll = scroll
    scroll:SetWidth(228)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta)
        scroll:SetVerticalScroll(clamp(scroll:GetVerticalScroll() - delta * 32, scroll:GetVerticalScrollRange()))
    end)
    self.host = CreateFrame("Frame", nil, scroll)
    self.host:SetSize(228, 1)
    scroll:SetScrollChild(self.host)
    for _, item in ipairs(self.modules) do item.container = createModule(item.module) end
end

function window:Layout()
    local item = self.modules[self.selected]
    local content = item.container:GetHeight()
    local offset = #self.modules > 1 and 64 or 42
    local height = math.min(content, math.max(32, UIParent:GetHeight()/self.scale - offset - 30))
    self.host:SetHeight(content)
    self.scroll:ClearAllPoints()
    self.scroll:SetPoint("TOP", 0, -offset)
    self.scroll:SetHeight(height)
    self.scroll:SetVerticalScroll(0)
    local body = offset + height + 12 - 32
    self.root:SetHeight(body + 32)
    -- Scale the destination corners together. Native slicing reads source
    -- pixels, so WS3 can change the panel resolution without changing UVs.
    local factor = math.min(1, (body - 1) / 96)
    self.panel:SetScale(factor)
    self.panel:SetSize(256 / factor, (body + 32) / factor)
    self.surface:SetSize(256 / factor, body / factor)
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
            self.surface:SetVertexColor(unpack(theme.colors.background))
        else
            self.surface:SetTextureSliceMargins(48, 48, 48, 48)
            self.surface:SetVertexColor(1, 1, 1, 1)
        end
        self.nav:SetShown(#self.modules > 1)
        self.nav:SetText(self.modules[self.selected].module.title .. "  >")
        for i, item in ipairs(self.modules) do
            item.container:SetShown(i == self.selected)
            item.module:ApplyTheme(theme)
            item.module:Refresh(class, key)
        end
        self:Layout()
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
