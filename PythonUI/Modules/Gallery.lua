-- The design gallery: all of the addon in the art of any specialization, also of other classes. Only a
-- look: nothing is saved, and the player's own art is back when the window closes.
local _, ns = ...
local L = ns.L

local Gallery = { list = {} }
ns.Gallery = Gallery

local WIDTH, HEIGHT = 390, 186
local ICON, STEP = 32, 38
local ORDER = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }
local OPTIONS = { design = "ornate", ornaments = true, sigil = true, crest = true, dark = 0.97 }

for _, class in ipairs(ORDER) do
    for number, spec in ipairs(ns.Classes[class]) do
        Gallery.list[#Gallery.list + 1] = { class = class, key = spec.key, name = spec.name, number = number }
    end
end

local function className(class)
    return LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class:sub(1, 1) .. class:sub(2):lower()
end

local function text(parent, font, width, ...)
    local line = parent:CreateFontString(nil, "OVERLAY", font)
    line:SetWidth(width)
    line:SetWordWrap(false)
    line:SetPoint(...)
    return line
end

local function button(parent, label, width, x, y, run)
    local result = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    result:SetSize(width, 22)
    result:SetPoint("TOP", x, y)
    result:SetText(label)
    result:SetScript("OnClick", run)
    return result
end

function Gallery:Create()
    local root = CreateFrame("Frame", nil, UIParent)
    self.root = root
    root:Hide()
    root:SetSize(WIDTH, HEIGHT)
    root:SetPoint("TOP", UIParent, "TOP", 0, -90)
    root:SetFrameStrata("HIGH")
    root:SetClampedToScreen(true)
    root:SetMovable(true)
    root:EnableMouse(true)
    root:RegisterForDrag("LeftButton")
    root:SetScript("OnDragStart", root.StartMoving)
    root:SetScript("OnDragStop", root.StopMovingOrSizing)
    root:SetScript("OnHide", function() self:Leave() end)
    self.plaque = ns.Plaque.New(root, { border = 0.36, smoke = 0.25, wrap = 0.2, sigil = 90, crest = 52, keep = true })
    self.plaque.frame:SetAllPoints(root)
    self.plaque.frame:SetFrameLevel(root:GetFrameLevel())
    local host = CreateFrame("Frame", nil, root)
    host:SetAllPoints(root)
    host:SetFrameLevel(root:GetFrameLevel() + 4)
    self.title = text(host, "GameFontNormalLarge", WIDTH - 40, "TOP", 0, -22)
    self.count = text(host, "GameFontHighlightSmall", WIDTH - 40, "TOP", 0, -42)

    self.classes = {}
    for i, class in ipairs(ORDER) do
        local icon = CreateFrame("Button", nil, host)
        icon:SetSize(ICON, ICON)
        icon:SetPoint("TOP", (i - (#ORDER + 1) / 2) * STEP, -60)
        local coords = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
        if coords then
            icon.picture = icon:CreateTexture(nil, "ARTWORK")
            icon.picture:SetAllPoints(icon)
            icon.picture:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
            icon.picture:SetTexCoord(unpack(coords))
        else
            text(icon, "GameFontNormalSmall", STEP, "CENTER", 0, 0):SetText(className(class):sub(1, 5))
        end
        icon:SetScript("OnClick", function() self:Show((i - 1) * 3 + 1) end)
        self.classes[class] = icon
    end
    self.specs = {}
    for i = 1, 3 do
        self.specs[i] = button(host, "", 116, (i - 2) * 120, -100, function() self:Show(self.index - self.list[self.index].number + i) end)
    end
    button(host, L.galleryBack, 90, -96, -132, function() self:Show(self.index - 1) end)
    button(host, L.galleryNext, 90, 0, -132, function() self:Show(self.index + 1) end)
    button(host, L.setupDone, 90, 96, -132, function() root:Hide() end)
    text(host, "GameFontDisableSmall", WIDTH - 40, "TOP", 0, -160):SetText(L.galleryNote)
end

function Gallery:Paint()
    local now = self.list[self.index]
    local theme = ns.Themes:Get(now.class, now.key)
    self.title:SetText(now.name .. " " .. className(now.class))
    self.title:SetTextColor(unpack(theme.colors.glow or theme.colors.accent))
    self.count:SetText(L.galleryCount:format(self.index, #self.list))
    for class, icon in pairs(self.classes) do icon:SetAlpha(class == now.class and 1 or 0.45) end
    for i, choice in ipairs(self.specs) do
        choice:SetText(self.list[self.index - now.number + i].name)
        choice:SetEnabled(i ~= now.number)
    end
    self.plaque:Paint(theme, OPTIONS, 1)
    self.plaque:SetShown(true)
end

-- index: any whole number, the list goes round
function Gallery:Show(index)
    self.index = (index - 1) % #self.list + 1
    local now = self.list[self.index]
    ns.Themes:Preview(now.class, now.key)
    self:Paint()
end

function Gallery:Leave()
    ns.Themes:Preview(nil)
end

-- It begins with the art that the player wears.
function Gallery:Open()
    if not self.root then self:Create() end
    if self.root:IsShown() then return self.root:Hide() end
    local _, class, key = ns.Themes:GetActive()
    local first = 1
    for i, item in ipairs(self.list) do
        if item.class == class and item.key == key then first = i end
    end
    self:Show(first)
    self.root:Show()
end
