-- A gold goal below the session on the gold page (GoldTracker.lua): the player writes an amount, a bar shows how
-- much of it the character carries, and the pace of the session tells how long the rest takes.
local _, ns = ...
local L = ns.L

local Goal = {}
ns.GoldGoal = Goal

local GOLD, MOST = 10000, 999999
local BAR, LOW, HIGH = 16, 26, 64 -- height of the bar, of the frame without a goal, and with one

function Goal:Get()
    local goal = ns.GoldTracker:Data().goal
    return type(goal) == "number" and goal >= GOLD and goal <= MOST * GOLD and goal or nil
end

-- text: gold as the player wrote it. Nothing or zero: no goal
function Goal:Set(text)
    local gold = tonumber((tostring(text or ""):gsub("[^%d]", "")))
    ns.GoldTracker:Data().goal = gold and gold > 0 and math.min(gold, MOST) * GOLD or nil
end

local function duration(hours)
    local minutes = math.ceil(hours * 60)
    if minutes < 60 then return L.minutes:format(minutes) end
    if minutes >= 100 * 60 then return L.hours:format(math.floor(minutes / 60)) end
    return L.hoursMinutes:format(math.floor(minutes / 60), minutes % 60)
end

-- What stands below the bar, and how full the bar is (0 to 1)
function Goal:State()
    local goal = self:Get()
    local money = GetMoney and GetMoney()
    if not goal or not ns:Readable(money) or type(money) ~= "number" then return end
    if money >= goal then return L.goalDone, 1 end
    local rate = ns.GoldTracker:Rate()
    local left = L.goalLeft:format(ns:Money(goal - money))
    if rate and rate > 0 then left = left .. ", " .. L.goalTime:format(duration((goal - money) / rate)) end
    return left, math.max(0, money) / goal
end

function Goal:Create(parent)
    local width = ns.SpecWindow.CONTENT
    local frame = CreateFrame("Frame", nil, parent)
    self.frame = frame
    frame.label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.label:SetPoint("TOPLEFT", frame, "TOPLEFT", 2, -5)
    frame.label:SetText(L.goal)
    local box = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    self.box = box
    box:SetSize(70, 20)
    box:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -34, 0)
    box:SetAutoFocus(false)
    box:SetNumeric(true)
    box:SetMaxLetters(6)
    frame.unit = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.unit:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -2, -5)
    frame.unit:SetText(L.goalUnit)
    local function show()
        local goal = self:Get()
        box:SetText(goal and tostring(goal / GOLD) or "")
    end
    box:SetScript("OnEnterPressed", function()
        self:Set(box:GetText())
        box:ClearFocus()
    end)
    -- A click somewhere else counts like Enter. Escape puts the old amount back.
    box:SetScript("OnEscapePressed", function()
        show()
        box:ClearFocus()
    end)
    box:SetScript("OnEditFocusLost", function()
        self:Set(box:GetText())
        show()
        ns.GoldTracker:Redraw()
    end)
    show()

    frame.ground = frame:CreateTexture(nil, "BACKGROUND")
    frame.ground:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -LOW)
    frame.ground:SetSize(width, BAR)
    frame.ground:SetColorTexture(0, 0, 0, 0.55)
    frame.fill = frame:CreateTexture(nil, "ARTWORK")
    frame.fill:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    frame.fill:SetPoint("TOPLEFT", frame.ground, "TOPLEFT", 1, -1)
    frame.part = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.part:SetPoint("CENTER", frame.ground, "CENTER", 0, 0)
    frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.text:SetWidth(width)
    frame.text:SetPoint("TOP", frame.ground, "BOTTOM", 0, -4)
end

function Goal:Update()
    local frame = self.frame
    if not frame then return end
    local text, part = self:State()
    for _, region in ipairs({ frame.ground, frame.fill, frame.part, frame.text }) do region:SetShown(text ~= nil) end
    if not text then return end
    local width = ns.SpecWindow.CONTENT - 2
    frame.fill:SetSize(math.max(1, width * part), BAR - 2)
    frame.fill:SetTexCoord(0, math.max(0.01, part), 0, 1)
    frame.part:SetText(("%d%%"):format(math.floor(part * 100)))
    frame.text:SetText(text)
end

-- On the gold page, where it writes next
function Goal:Draw(page)
    if not self.frame then self:Create(page.parent) end
    local frame, theme = self.frame, ns.Themes:GetActive()
    local r, g, b = unpack(theme.colors.glow or theme.colors.accent)
    frame.label:SetTextColor(r, g, b)
    frame.fill:SetVertexColor(r * 0.8, g * 0.8, b * 0.8)
    local height = self:Get() and HIGH or LOW
    frame:SetSize(ns.SpecWindow.CONTENT, height)
    frame:SetPoint("TOPLEFT", page.parent, "TOPLEFT", 0, -page.y - 2)
    frame:Show()
    self:Update()
    page.y = page.y + height + 4
end
