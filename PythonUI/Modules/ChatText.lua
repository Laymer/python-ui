-- A small window with text to copy, or with one line to type in.
--
--   ns.ChatText:Copy(title, text)               everything is marked already: Ctrl+C, then Escape
--   ns.ChatText:Ask(title, note, text, save)    save(text) after Enter or a click on Save
local _, ns = ...
local L, Skin = ns.L, ns.Skin

local Window = {}
ns.ChatText = Window

local NAME = "PythonUIChatText"
local WIDTH, LINE, TALL = 460, 112, 380
local INSET = 26

function Window:Create()
    local root = CreateFrame("Frame", NAME, UIParent)
    self.root = root
    root:Hide()
    root:SetSize(WIDTH, LINE)
    root:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    root:SetFrameStrata("FULLSCREEN_DIALOG") -- in front of the settings, where a button for it is
    root:EnableMouse(true)
    root:SetClampedToScreen(true)
    if UISpecialFrames then table.insert(UISpecialFrames, NAME) end
    self.ground = root:CreateTexture(nil, "BACKGROUND") -- without the art of a specialization
    self.ground:SetAllPoints()
    self.ground:SetColorTexture(0.05, 0.05, 0.07, 0.95)
    self.plaque = ns.Plaque.New(root, { border = 0.36, smoke = 0.25, wrap = 0.2, sigil = 70, keep = true })
    self.plaque.frame:SetAllPoints(root)
    self.plaque.frame:SetFrameLevel(root:GetFrameLevel())
    local host = CreateFrame("Frame", nil, root)
    host:SetAllPoints()
    host:SetFrameLevel(root:GetFrameLevel() + 4)
    self.title = host:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    self.title:SetPoint("TOP", 0, -18)
    self.note = host:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    self.note:SetWidth(WIDTH - 2 * INSET)
    self.note:SetPoint("TOP", 0, -42)

    local line = CreateFrame("EditBox", nil, host, "InputBoxTemplate")
    self.line = line
    line:SetSize(WIDTH - 2 * INSET - 90, 22)
    line:SetPoint("BOTTOMLEFT", INSET + 6, 20)
    line:SetAutoFocus(false)
    line:SetScript("OnEscapePressed", function() root:Hide() end)
    line:SetScript("OnEnterPressed", function() self:Done() end)
    self.button = CreateFrame("Button", nil, host, "UIPanelButtonTemplate")
    self.button:SetSize(76, 22)
    self.button:SetPoint("BOTTOMRIGHT", -INSET, 20)
    self.button:SetScript("OnClick", function() self:Done() end)

    local scroll = CreateFrame("ScrollFrame", NAME .. "Scroll", host, "UIPanelScrollFrameTemplate")
    self.scroll = scroll
    scroll:SetPoint("TOPLEFT", INSET, -62)
    scroll:SetPoint("BOTTOMRIGHT", -INSET - 22, 50)
    local many = CreateFrame("EditBox", nil, scroll)
    self.many = many
    many:SetMultiLine(true)
    many:SetAutoFocus(false)
    many:SetFontObject("ChatFontNormal")
    many:SetWidth(WIDTH - 2 * INSET - 26)
    many:SetScript("OnEscapePressed", function() root:Hide() end)
    scroll:SetScrollChild(many)
    root:SetScript("OnHide", function()
        self.save = nil
        many:SetText("")
        line:SetText("")
    end)
end

function Window:Done()
    local save, text = self.save, self.line:GetText()
    self.root:Hide()
    if save then save(text) end
end

function Window:Open(title, note, tall)
    if not self.root then self:Create() end
    self.save = nil
    self.root:SetSize(WIDTH, tall and TALL or LINE)
    self.title:SetText(title)
    self.note:SetText(note)
    self.scroll:SetShown(tall)
    self.line:SetShown(not tall)
    local theme = ns.Themes:GetActive()
    local art = Skin.Texture(theme, "frameBorder") ~= nil
    self.ground:SetShown(not art)
    self.plaque:Paint(theme, { design = "classic", sigil = true, dark = 0.95 }, 1)
    self.plaque:SetShown(art)
    self.title:SetTextColor(Skin.Color(theme, "glow"))
    self.root:Show()
end

function Window:Copy(title, text)
    local tall = text:find("\n", 1, true) ~= nil
    self:Open(title, L.chatCopyNote, tall)
    self.button:SetText(L.chatClose)
    local box = tall and self.many or self.line
    box:SetText(text)
    box:SetFocus()
    box:HighlightText()
end

function Window:Ask(title, note, text, save)
    self:Open(title, note, false)
    self.save = save
    self.button:SetText(L.chatSave)
    self.line:SetText(text)
    self.line:SetFocus()
end
