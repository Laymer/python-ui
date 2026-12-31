-- What the small raid windows share (HealerMana.lua, TankTargets.lua, RaidCheck.lua): place, header, example, and who
-- is in the group. All frames are our own, so they may change in combat. What the game keeps secret there goes
-- straight into its bars and texts, and nothing here decides by it.
local _, ns = ...
local L = ns.L

local Panel = {}
ns.RaidPanel = Panel

local HEADER, RIM, GROUND = 31, 24, 14
local BUTTONS = "Interface\\Buttons\\UI-"
Panel.GREEN, Panel.RED, Panel.GRAY = { 0.45, 0.9, 0.45 }, { 1, 0.45, 0.4 }, { 0.72, 0.72, 0.72 }

local read = ns.Read
local function yes(fn, ...) return read(fn, ...) and true or false end
Panel.Yes = yes

---------------------------------------------------------------------------
-- The group
---------------------------------------------------------------------------

function Panel.Units()
    local units = {}
    local raid = yes(IsInRaid)
    if not raid then units[1] = "player" end
    for i = 1, raid and 40 or 4 do
        local unit = (raid and "raid" or "party") .. i
        if yes(UnitExists, unit) then units[#units + 1] = unit end
    end
    return units
end

function Panel.Class(unit)
    local ok, _, class = pcall(UnitClass, unit)
    return ok and ns:Readable(class) and class or nil
end

-- The name for a text of ours. It may be secret: then only SetText and SetFormattedText take it, and not even "or" may.
function Panel.Name(unit)
    local ok, name = pcall(UnitName, unit)
    if not ok or ns:Readable(name) and type(name) ~= "string" then return "?" end
    return name
end

function Panel.Tint(text, class)
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color then text:SetTextColor(color.r, color.g, color.b) else text:SetTextColor(1, 1, 1) end
end

local HEALING = { PRIEST = { DISCIPLINE = true, HOLY = true }, PALADIN = { HOLY = true }, SHAMAN = { RESTORATION = true }, DRUID = { RESTORATION = true } }

-- In a fight the game may keep roles secret: what was true before still counts.
-- Not if somebody else has that place in the group now.
local function remembered(find)
    local known, who = {}, {}
    return function(unit, ...)
        local guid = read(UnitGUID, unit)
        if known[unit] == nil or not InCombatLockdown() or guid and who[unit] and guid ~= who[unit] then
            known[unit] = find(unit, ...) and true or false
            who[unit] = guid
        end
        return known[unit]
    end
end

-- The role that was chosen decides. Without one: the specialization, if it is known, and then the class.
Panel.Heals = remembered(function(unit, class)
    local specs = HEALING[class or false]
    if not specs then return false end
    local role = read(UnitGroupRolesAssigned, unit)
    if role == "HEALER" then return true elseif role == "TANK" or role == "DAMAGER" then return false end
    local spec
    if unit == "player" or yes(UnitIsUnit, unit, "player") then spec = select(3, ns.Themes:GetActive()) else spec = ns.Inspect and ns.Inspect:Spec(unit) end
    if not spec or spec == "DEFAULT" then return true end
    return specs[spec] == true
end)

Panel.Tanks = remembered(function(unit)
    local role = read(UnitGroupRolesAssigned, unit)
    return role == "TANK" or yes(GetPartyAssignment, "MAINTANK", unit)
        or (role == nil or role == "NONE") and ns.Inspect and ns.Inspect:Spec(unit) == "PROTECTION"
end)

-- Battlegrounds are no dungeons.
local INSIDE = { party = true, raid = true }
function Panel.Inside()
    local ok, inside, kind = pcall(IsInInstance)
    return ok and ns:Readable(inside) and ns:Readable(kind) and inside and INSIDE[kind] and yes(IsInGroup) or false
end

---------------------------------------------------------------------------
-- Parts
---------------------------------------------------------------------------

function Panel.Text(frame, font, align)
    local text = frame:CreateFontString(nil, "OVERLAY", font)
    text:SetJustifyH(align)
    text:SetWordWrap(false)
    return text
end

function Panel.Bar(frame, width, height)
    local bar = CreateFrame("StatusBar", nil, frame)
    bar:EnableMouse(false)
    bar:SetSize(width, height)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetMinMaxValues(0, 100)
    local edge = bar:CreateTexture(nil, "BACKGROUND", nil, -1)
    edge:SetPoint("TOPLEFT", -1, 1)
    edge:SetPoint("BOTTOMRIGHT", 1, -1)
    edge:SetColorTexture(0, 0, 0, 1)
    local ground = bar:CreateTexture(nil, "BACKGROUND")
    ground:SetAllPoints()
    ground:SetColorTexture(0.09, 0.09, 0.1, 1)
    return bar
end

local percent
-- 0 to 100 for a bar of ours, maybe secret. fn: UnitHealthPercent or UnitPowerPercent, ...: what comes before the curve
function Panel.Percent(fn, now, most, ...)
    if fn and C_CurveUtil and C_CurveUtil.CreateCurve then
        if not percent then
            percent = C_CurveUtil.CreateCurve()
            percent:AddPoint(0, 0)
            percent:AddPoint(1, 100)
        end
        local values = { ... }
        values[#values + 1] = percent
        local ok, value = pcall(fn, unpack(values))
        if ok and not (ns:Readable(value) and type(value) ~= "number") then return value end
    end
    local unit, kind = ...
    now, most = read(now, unit, type(kind) == "number" and kind or nil), read(most, unit, type(kind) == "number" and kind or nil)
    return now and most and most > 0 and now / most * 100 or 0
end

---------------------------------------------------------------------------
-- Room: a window that nobody has moved yet goes to the nearest free place
---------------------------------------------------------------------------

local APART = 6
local panels, settling = {}, false

local function boxes(own)
    local list = {}
    local tracker = ns.QuestTracker and ns.QuestTracker:Box()
    if tracker then list[1] = tracker end
    local others = { ns.DungeonWindow or false, ns.BattleWindow or false, ns.LeaderBar or false }
    -- Of its own kind: those before it, and those that the player has moved
    local before = true
    for _, panel in ipairs(panels) do
        if panel == own then before = false elseif before or panel.db.place then others[#others + 1] = panel end
    end
    for _, window in ipairs(others) do
        if window and window ~= own and window.box and window.root and window.root:IsShown() then list[#list + 1] = window.box end
    end
    return list
end

local function free(list, x, y, w, h)
    for _, box in ipairs(list) do
        if x < box[1] + box[3] and x + w > box[1] and y < box[2] + box[4] and y + h > box[2] then return false end
    end
    return true
end

local function room(own, x, y, w, h)
    local list = boxes(own)
    if free(list, x, y, w, h) then return x, y end
    local width, height = UIParent:GetSize()
    local across, down = { x }, { y }
    for _, box in ipairs(list) do
        across[#across + 1], across[#across + 2] = box[1] - w - APART, box[1] + box[3] + APART
        down[#down + 1], down[#down + 2] = box[2] - h - APART, box[2] + box[4] + APART
    end
    local bestX, bestY, near = x, y, nil
    for _, nx in ipairs(across) do
        for _, ny in ipairs(down) do
            local far = math.abs(nx - x) + math.abs(ny - y)
            if nx >= 0 and ny >= 0 and nx + w <= width and ny + h <= height and (not near or far < near) and free(list, nx, ny, w, h) then
                bestX, bestY, near = nx, ny, far
            end
        end
    end
    return bestX, bestY
end

-- Something came, went or grew: all of them look for their place again.
function Panel.Settle()
    if settling then return end
    settling = true
    for _, panel in ipairs(panels) do
        if panel.root and panel.root:IsShown() and not panel.dragging then ns:Try(panel.id, panel.Place, panel) end
    end
    settling = false
end

---------------------------------------------------------------------------
-- The window. component needs: Fill(self) which draws self.body and returns its height, and Wanted(self)
---------------------------------------------------------------------------

-- place: right edge and top in parts of the screen. closes: the button in the header closes it
function Panel.New(component, options)
    local window = component
    local place, width, every = options.place, options.width, options.every
    window.content, window.scale = width - 2 * RIM, 1

    function window:Place()
        local w, h = width * self.scale, self.root:GetHeight() * self.scale
        local x, y = ns.TrackerParts.Corner(self.db.place, place, w, h)
        if not self.db.place then x, y = room(self, x, y, w, h) end
        self.root:ClearAllPoints()
        self.root:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / self.scale, -y / self.scale)
        self.box = { x, y, w, h }
    end

    function window:FinishDrag()
        if not self.dragging then return end
        self.db.place = ns.TrackerParts.Dropped(self) or self.db.place
        self:Place()
    end

    function window:Reset()
        self.db.place = nil
        if self.root then self:Place() end
    end

    function window:Create()
        ns.TrackerParts.Window(self, self.db, width, RIM)
        self.ground = self.panel:CreateTexture(nil, "BACKGROUND", nil, -1)
        self.ground:SetColorTexture(0.05, 0.045, 0.04, 1)
        self.ground:SetPoint("TOPLEFT", GROUND, -GROUND)
        self.ground:SetPoint("BOTTOMRIGHT", -GROUND, GROUND)
        if options.closes then
            self.toggle:SetScript("OnClick", function() self:Close() end)
            self.toggle:SetNormalTexture(BUTTONS .. "MinusButton-Up")
            self.toggle:SetPushedTexture(BUTTONS .. "MinusButton-Down")
        end
        local wait = 0
        self.root:SetScript("OnUpdate", function(_, elapsed)
            wait = wait + elapsed
            if wait < every then return end
            wait = 0
            ns:Try(self.id, self.Draw, self)
        end)
        self:Build()
        if self.theme then ns.TrackerParts.PaintWindow(self, self.theme) end
    end

    function window:Hide()
        if not self.root then return end
        self:FinishDrag()
        local was = self.root:IsShown()
        self.root:Hide()
        if was then Panel.Settle() end
    end

    function window:Draw()
        if not (self.db and self.theme) then return end
        if not (self.on and (self.example or self:Wanted())) then return self:Hide() end
        if not self.root then self:Create() end
        local open = options.closes or not self.db.minimized
        if not options.closes then
            local sign = open and "MinusButton-" or "PlusButton-"
            self.toggle:SetNormalTexture(BUTTONS .. sign .. "Up")
            self.toggle:SetPushedTexture(BUTTONS .. sign .. "Down")
        end
        local high = self:Fill(open)
        if not high then return self:Hide() end -- nobody to show
        self.panel:SetShown(open)
        self.body:SetShown(open)
        if self.aura then self.aura:SetShown(open and self.theme ~= ns.Neutral) end
        local height = open and HEADER + 6 + high + RIM or HEADER + 4
        local new = not self.root:IsShown()
        local moved = height ~= self.height or new
        if moved then
            self.height = height
            self.root:SetHeight(height)
            if not self.dragging then self:Place() end
        end
        self.root:Show()
        if new then self.root:Raise() end
        if moved then Panel.Settle() end
    end

    function window:Example()
        if not self.on then return ns:Report(L.raidOff:format(self.title)) end
        self.example = not self.example
        self:Draw()
    end

    function window:OnInitialize(saved) self.db, self.scale = saved, saved.scale end
    function window:SetScale(scale)
        self.scale = scale
        if not self.root then return end
        self.root:SetScale(scale)
        self:Place()
    end
    function window:SetEnabled(on)
        self.on = on and true or false
        if not self.on then self.example = nil end
        self:Draw()
    end
    function window:ApplyTheme(theme)
        self.theme = theme
        if self.root then ns.TrackerParts.PaintWindow(self, theme) end
        self:Draw()
    end

    window.actions = {
        { title = window.title, label = L.questsExample, run = function() window:Example() end },
        { title = window.title, label = L.reset, run = function() window:Reset() end },
    }
    local queued = false
    local events = CreateFrame("Frame")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then window.example = nil end -- an example is in the way of a fight
        if queued then return end
        queued = true -- many of them come at once
        C_Timer.After(0.3, function()
            queued = false
            if window.on then ns:Try(window.id, window.Draw, window) end
        end)
    end)
    for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_ROLES_ASSIGNED", "PLAYER_REGEN_DISABLED" }) do
        pcall(events.RegisterEvent, events, event)
    end
    panels[#panels + 1] = window
    ns.Components:Register(window)
    return window
end
