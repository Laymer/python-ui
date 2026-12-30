-- The window for saved setups (Core/Profiles.lua): the list on the left, what to do with a line of it on the right,
-- below that the choice for each kind of place, and the code to share.
local _, ns = ...
local L, Profiles = ns.L, ns.Profiles

local Window = { top = 0 }
ns.ProfileWindow = Window

local NAME = "PythonUIProfilesFrame" -- the game closes frames of this list with Escape
local WIDTH, HEIGHT, INSET = 580, 474, 28
local LIST, ROW, ROWS = 236, 22, 12
local RIGHT, SIDE = INSET + LIST + 20, WIDTH - 2 * INSET - LIST - 20 -- where the right part begins, and its width
local OPTIONS = { design = "ornate", ornaments = true, sigil = true, crest = true, dark = 0.97 }
local GOOD, BAD = { 0.55, 1, 0.55 }, { 1, 0.5, 0.45 }

local function text(parent, font, width, align, x, y)
    local line = parent:CreateFontString(nil, "OVERLAY", font)
    line:SetWidth(width)
    line:SetJustifyH(align)
    line:SetPoint("TOPLEFT", x, y)
    return line
end

local function button(parent, label, width, x, y, run)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetPoint("TOPLEFT", x, y)
    b:SetText(label)
    b:SetScript("OnClick", run)
    return b
end

local function box(parent, width, x, y)
    local b = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    b:SetSize(width, 20)
    b:SetPoint("TOPLEFT", x, y)
    b:SetAutoFocus(false)
    b:SetScript("OnEscapePressed", function() b:ClearFocus() end)
    return b
end

-- What a function of Profiles returned
function Window:Say(ok, message, name)
    if name then self.pick = { name = name } end
    self.sure = nil
    self:Paint()
    local color = ok and GOOD or BAD
    self.message:SetTextColor(color[1], color[2], color[3])
    self.message:SetText(message or "")
end

function Window:Lines()
    local lines, names, others = { { heading = L.profileSets } }, Profiles:Names(), Profiles:Characters()
    for _, name in ipairs(names) do lines[#lines + 1] = { name = name } end
    if #names == 0 then lines[#lines + 1] = { note = L.profileNone } end
    lines[#lines + 1] = { heading = L.profileOthers }
    for _, other in ipairs(others) do lines[#lines + 1] = { name = other.name, character = other.character, class = other.class } end
    if #others == 0 then lines[#lines + 1] = { note = L.profileNoOthers } end
    return lines
end

function Window:Create()
    local root = CreateFrame("Frame", NAME, UIParent)
    self.root = root
    root:Hide()
    root:SetSize(WIDTH, HEIGHT)
    root:SetPoint("CENTER", UIParent, "CENTER", 0, 30)
    root:SetFrameStrata("FULLSCREEN_DIALOG") -- in front of the settings, where its button is
    root:EnableMouse(true)
    root:SetClampedToScreen(true)
    if UISpecialFrames then table.insert(UISpecialFrames, NAME) end
    self.ground = root:CreateTexture(nil, "BACKGROUND") -- without the art of a specialization
    self.ground:SetAllPoints()
    if ns.Plaque then
        self.plaque = ns.Plaque.New(root, { border = 0.36, smoke = 0.25, wrap = 0.2, sigil = 90, crest = 52, keep = true })
        self.plaque.frame:SetAllPoints(root)
        self.plaque.frame:SetFrameLevel(root:GetFrameLevel())
    end
    local host = CreateFrame("Frame", nil, root)
    host:SetAllPoints()
    host:SetFrameLevel(root:GetFrameLevel() + 4)

    self.heading = text(host, "GameFontNormalLarge", WIDTH - 2 * INSET, "CENTER", INSET, -22)
    self.heading:SetText(L.profiles)
    text(host, "GameFontHighlightSmall", WIDTH - 2 * INSET, "CENTER", INSET, -44):SetText(L.profilesHint)

    local list = CreateFrame("Frame", nil, host)
    list:SetPoint("TOPLEFT", INSET, -68)
    list:SetSize(LIST, ROWS * ROW)
    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(_, way)
        self.top = self.top - way * 3
        self:Paint()
    end)
    local ground = list:CreateTexture(nil, "BACKGROUND")
    ground:SetAllPoints()
    ground:SetColorTexture(0, 0, 0, 0.35)
    self.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Button", nil, list)
        row:SetSize(LIST, ROW)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
        row.light = row:CreateTexture(nil, "BORDER")
        row.light:SetAllPoints()
        local shine = row:CreateTexture(nil, "HIGHLIGHT")
        shine:SetAllPoints()
        shine:SetColorTexture(1, 1, 1, 0.08)
        row.label = text(row, "GameFontHighlight", LIST - 16, "LEFT", 8, -5)
        row.label:SetWordWrap(false)
        row:SetScript("OnClick", function()
            local line = row.line
            if not (line and line.name) then return end
            self.pick, self.sure = { name = line.name, character = line.character }, nil
            if not line.character then self.name:SetText(line.name) end
            self.message:SetText("")
            self:Paint()
        end)
        self.rows[i] = row
    end

    local half = (SIDE - 6) / 2
    self.chosen = text(host, "GameFontNormal", SIDE, "LEFT", RIGHT, -70)
    self.chosen:SetWordWrap(false)
    self.about = text(host, "GameFontHighlightSmall", SIDE, "LEFT", RIGHT, -88)
    self.load = button(host, L.profileLoad, half, RIGHT, -108, function()
        local pick = self.pick
        if pick.character then self:Say(Profiles:Copy(pick.character, pick.name)) else self:Say(Profiles:Load(pick.name)) end
    end)
    self.over = button(host, L.profileOver, half, RIGHT + half + 6, -108, function() self:Say(Profiles:Save(self.pick.name, true)) end)
    self.rename = button(host, L.profileRename, half, RIGHT, -134, function()
        self:Say(Profiles:Rename(self.pick.name, self.name:GetText()))
    end)
    self.delete = button(host, L.profileDelete, half, RIGHT + half + 6, -134, function()
        if not self.sure then
            self.sure = true
            return self:Paint()
        end
        local name = self.pick.name
        self.pick = nil
        self:Say(Profiles:Delete(name))
    end)
    text(host, "GameFontNormalSmall", SIDE, "LEFT", RIGHT, -166):SetText(L.profileLabel)
    self.name = box(host, half - 8, RIGHT + 6, -181)
    self.name:SetMaxLetters(24)
    local function save() self:Say(Profiles:Save(self.name:GetText())) end
    self.name:SetScript("OnEnterPressed", function()
        self.name:ClearFocus()
        save()
    end)
    self.new = button(host, L.profileNew, half, RIGHT + half + 6, -180, save)

    local auto = CreateFrame("Button", nil, host)
    auto:SetSize(SIDE, 22)
    auto:SetPoint("TOPLEFT", RIGHT, -214)
    for key, picture in pairs({ box = "Up", check = "Check" }) do
        auto[key] = auto:CreateTexture(nil, key == "box" and "ARTWORK" or "OVERLAY")
        auto[key]:SetTexture("Interface\\Buttons\\UI-CheckBox-" .. picture)
        auto[key]:SetSize(22, 22)
        auto[key]:SetPoint("LEFT", -2, 0)
    end
    text(auto, "GameFontHighlightSmall", SIDE - 24, "LEFT", 24, -6):SetText(L.profileAuto)
    auto:SetScript("OnClick", function()
        Profiles:SetAuto(not Profiles:Own().auto)
        self:Paint()
    end)
    self.auto = auto
    self.kinds = {}
    for i, kind in ipairs(Profiles.KINDS) do
        local y = -238 - (i - 1) * 24
        text(host, "GameFontHighlightSmall", half, "LEFT", RIGHT, y - 6):SetText(L.profileKinds[kind])
        local b = button(host, "", half, RIGHT + half + 6, y, function(_, mouse) self:Next(kind, mouse == "RightButton" and -1 or 1) end)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        local label = b.GetFontString and b:GetFontString()
        if label then -- a long name ends in dots
            label:SetWidth(half - 14)
            label:SetWordWrap(false)
        end
        self.kinds[kind] = b
    end
    text(host, "GameFontDisableSmall", SIDE, "LEFT", RIGHT, -312):SetText(L.profileAutoNote)

    text(host, "GameFontNormalSmall", 300, "LEFT", INSET, -346):SetText(L.profileShare)
    self.code = box(host, WIDTH - 2 * INSET - 8, INSET + 6, -360)
    self.code:SetScript("OnEnterPressed", function() self.code:ClearFocus() end)
    self.export = button(host, L.profileExport, 150, INSET, -386, function()
        local code = Profiles:Export()
        self.code:SetText(code or "")
        if code then
            self.code:SetFocus()
            self.code:HighlightText()
        end
        self:Say(code ~= nil, code and L.profileCodeShown or L.profileNoCode)
    end)
    self.import = button(host, L.profileImport, 150, INSET + 156, -386, function() self:Say(Profiles:UseCode(self.code:GetText())) end)
    self.message = text(host, "GameFontHighlightSmall", WIDTH - 2 * INSET - 290, "LEFT", INSET, -432)
    self.undo = button(host, L.profileUndo, 150, WIDTH - INSET - 286, -428, function() self:Say(Profiles:Undo()) end)
    self.done = button(host, L.setupDone, 130, WIDTH - INSET - 130, -428, function() root:Hide() end)
    Profiles.changed = function() if root:IsVisible() then self:Paint() end end
end

-- The next setup for a kind of place: the own one, then the saved ones
function Window:Next(kind, way)
    local names, at = Profiles:Names(), 0
    for i, name in ipairs(names) do if name == Profiles:Own()[kind] then at = i end end
    Profiles:Assign(kind, names[(at + way) % (#names + 1)])
    self:Paint()
end

function Window:Paint()
    local theme, own = ns.Themes:GetActive(), Profiles:Own()
    local r, g, b = unpack(theme.colors.glow or theme.colors.accent)
    self.heading:SetTextColor(r, g, b)
    local lines, pick, found = self:Lines(), self.pick, false
    self.top = math.max(0, math.min(self.top, #lines - ROWS))
    for _, line in ipairs(lines) do
        line.picked = pick ~= nil and line.name == pick.name and line.character == pick.character
        found = found or line.picked
    end
    if not found then pick, self.pick = nil, nil end
    for i, row in ipairs(self.rows) do
        local line = lines[self.top + i]
        row.line = line
        row:SetShown(line ~= nil)
        if line then
            local class = line.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[line.class]
            row.label:SetText(line.heading or line.note or line.name)
            row.light:SetColorTexture(r, g, b, line.picked and 0.3 or line.heading and 0.12 or 0)
            if line.heading then
                row.label:SetTextColor(r, g, b)
            elseif line.note then
                row.label:SetTextColor(0.6, 0.6, 0.6)
            elseif class then
                row.label:SetTextColor(class.r, class.g, class.b)
            else
                row.label:SetTextColor(1, 1, 1)
            end
        end
    end
    local saved = pick and not pick.character
    self.chosen:SetText(pick and pick.name or L.profilePick)
    self.about:SetText(not pick and "" or not saved and L.profileCopyNote
        or Profiles.Same(Profiles:Clean(Profiles:List()[pick.name]), Profiles:Capture()) and L.profileInUse or L.profileOther)
    self.load:SetText(pick and pick.character and L.profileCopy or L.profileLoad)
    self.load:SetEnabled(pick ~= nil)
    for _, item in ipairs({ self.over, self.rename, self.delete }) do item:SetEnabled(saved == true) end
    self.delete:SetText(self.sure and L.profileSure or L.profileDelete)
    self.auto.check:SetShown(own.auto == true)
    for kind, item in pairs(self.kinds) do
        item:SetText(Profiles:Has(own[kind]) and own[kind] or L.profileOwn)
        item:SetEnabled(own.auto == true)
    end
    self.undo:SetEnabled(type(own.undo) == "table")
end

function Window:Open()
    if not self.root then self:Create() end
    local theme = ns.Themes:GetActive()
    local art = self.plaque ~= nil and theme ~= ns.Neutral and theme.textures.frameBorder ~= nil
    if art then self.plaque:Paint(theme, OPTIONS, 1) end
    if self.plaque then self.plaque:SetShown(art) end
    self.ground:SetShown(not art)
    self.ground:SetColorTexture(0.05, 0.05, 0.06, 0.97)
    self.sure = nil
    self.message:SetText("")
    self.code:SetText("")
    self:Paint()
    self.root:Show()
end
