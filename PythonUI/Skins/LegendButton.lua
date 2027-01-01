-- The button of the book "Your Legend": a small book in a round frame of the specialization, beside the menu of the
-- game. A click opens and closes the book, a drag moves the button, and a number tells how many new cards wait.
--
--   ns.LegendButton:Update(db, on)   db.button: the switch in the settings
--   ns.LegendButton:Count()          after a card was found or turned over
--   ns.LegendButton:Paint(theme)
local _, ns = ...
local L, Skin, Legend = ns.L, ns.Skin, ns.Legend

local Button = {}
ns.LegendButton = Button

local SIZE = 32
local FRAME = SIZE * 64 / 52      -- padButton: its opening has 52 of 64 pixels
local GAP = 16                    -- to the frame around the menu
local BOOK = "Interface\\AddOns\\PythonUI\\Media\\Legend\\SignQuests.blp"

local mover = Skin.NewMover({ key = "buttonPosition", title = "Book button", width = SIZE, height = SIZE, x = 0.7, y = 0.1,
    arrange = function(anchor)
        local root = Button.root
        if not root then return false end
        root:ClearAllPoints()
        if anchor then
            root:SetPoint("CENTER", anchor, "CENTER", 0, 0)
        elseif MicroMenuContainer then
            root:SetPoint("RIGHT", MicroMenuContainer, "LEFT", -GAP, 0)
        else
            root:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -GAP, 120)
        end
        return true
    end })

local function Tip(root)
    if not GameTooltip then return end
    GameTooltip:SetOwner(root, "ANCHOR_TOPRIGHT")
    GameTooltip:SetText(ns.Say(Legend.title))
    local new = Legend:Unseen()
    if new > 0 then GameTooltip:AddLine(L.legendNew:format(new), 1, 1, 1) end
    GameTooltip:AddLine(L.legendButton, 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

function Button:Create()
    local root = CreateFrame("Button", nil, UIParent)
    self.root = root
    root:SetSize(SIZE, SIZE)
    root:SetFrameStrata("MEDIUM")
    root:SetMovable(true)
    root.ground = root:CreateTexture(nil, "BACKGROUND")
    root.ground:SetAllPoints(root)
    root.ground:SetColorTexture(0.05, 0.05, 0.06, 0.95)
    local mask = root:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(root)
    root.ground:AddMaskTexture(mask)
    root.book = root:CreateTexture(nil, "ARTWORK")
    root.book:SetTexture(BOOK)
    root.book:SetSize(SIZE * 0.96, SIZE * 0.96)
    root.book:SetPoint("CENTER", root, "CENTER", 0, 0)
    root.frame = root:CreateTexture(nil, "OVERLAY")
    root.light = root:CreateTexture(nil, "HIGHLIGHT")
    for side, texture in ipairs({ root.frame, root.light }) do
        texture:SetTexCoord((side - 1) / 2, side / 2, 0, 1) -- the frame, and its light under the mouse
        texture:SetSize(FRAME, FRAME)
        texture:SetPoint("CENTER", root, "CENTER", 0, 0)
    end
    root.count = root:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    root.count:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", 3, -2)
    root:SetScript("OnClick", function() ns:Try("legend.button", function() ns.LegendBook:Toggle() end) end)
    root:RegisterForDrag("LeftButton")
    root:SetScript("OnDragStart", function()
        if GameTooltip then GameTooltip:Hide() end
        local x, y = root:GetCenter()
        if Skin.IsSecret(x) or not x then return end
        mover:Start(x, y)
    end)
    root:SetScript("OnDragStop", function() mover:Finish() end)
    root:SetScript("OnHide", function() mover:Finish() end)
    root:SetScript("OnEnter", Tip)
    root:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
end

function Button:Count()
    if not (self.root and self.on) then return end
    local new = Legend:Unseen()
    self.root.count:SetText(new > 0 and tostring(new) or "")
end

function Button:Paint(theme)
    self.theme = theme or self.theme
    if not (self.root and self.theme) then return end
    local path = Skin.Texture(self.theme, "padButton")
    for _, texture in ipairs({ self.root.frame, self.root.light }) do
        texture:SetTexture(path)
        texture:SetShown(path ~= nil)
    end
    self.root.count:SetTextColor(Skin.Color(self.theme, "text"))
end

function Button:Update(db, on)
    self.on = on and db.button and true or false
    ns:RunOutOfCombat("legend.button", function()
        if self.on and not self.root then self:Create() end
        mover:Update(db, self.on)
        if not self.root then return end
        if self.on and not mover:Placed() then mover.arrange() end
        self.root:SetShown(self.on)
        self:Paint()
        self:Count()
    end)
end

mover:Actions(Legend.actions)
