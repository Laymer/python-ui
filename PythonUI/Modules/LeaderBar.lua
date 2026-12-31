-- Component "leaderBar": a small bar for whoever leads the group: the eight marks for the target, ready check,
-- countdown, clear marks and the Raid Check. Marks and countdown belong to the game, so its own secure buttons do them.
-- That makes the whole bar protected: it comes, goes and moves only outside of fights.
local _, ns = ...
local L, Panel = ns.L, ns.RaidPanel

local KEY = "leaderBar.layout"
local MARKS, MARK, STEP = 8, 22, 30
local WIDE, HIGH, GAP = 119, 21, 6
local WIDTH = 2 * WIDE + GAP + 28
local HEIGHT = 14 + MARK + 9 + 2 * HIGH + GAP + 14
local TOP = 0.008 -- of the screen
local OPTIONS = { design = "ornate", ornaments = true, dark = 0.94 }

local Bar = {
    id = "leaderBar", title = "Raid Leader Bar",
    defaults = { enabled = true, scale = 1, locked = false, show = "inside", party = true, seconds = 10 },
    options = {
        { type = "toggle", key = "locked", label = L.locked, tooltip = "Otherwise you can drag the bar by its edge, outside of fights." },
        { type = "select", key = "show", label = "When it shows",
            choices = { { value = "inside", label = "In dungeons and raids" }, { value = "always", label = "Always while I lead" } },
            tooltip = "Anywhere else, /pythonui leader shows it and hides it again." },
        { type = "toggle", key = "party", label = "Also when I lead a party of five", tooltip = "Off: only in raids, for the leader and the assistants." },
        { type = "slider", key = "seconds", label = "Seconds of the countdown before a pull", min = 3, max = 20, step = 1 },
    },
}
ns.LeaderBar = Bar

local function leads()
    if not Panel.Yes(IsInGroup) then return false end
    local leader = Panel.Yes(UnitIsGroupLeader, "player")
    if Panel.Yes(IsInRaid) then return leader or Panel.Yes(UnitIsGroupAssistant, "player") end
    return leader and Bar.db.party
end

local INSIDE = { party = true, raid = true }
-- called: what the player asked for with the command, until he goes somewhere else
local function due()
    if not leads() then return false end
    if Bar.called ~= nil then return Bar.called end
    if Bar.db.show == "always" then return true end
    local ok, inside, kind = pcall(IsInInstance)
    return ok and ns:Readable(inside) and ns:Readable(kind) and inside and INSIDE[kind] or false
end

local function tip(button, title, note)
    button:SetScript("OnEnter", function()
        GameTooltip:SetOwner(button, "ANCHOR_BOTTOM")
        GameTooltip:SetText(type(title) == "function" and title() or title)
        if note then GameTooltip:AddLine(note, 0.8, 0.8, 0.8, true) end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function command(name, usual) return type(_G[name]) == "string" and _G[name] or usual end

function Bar:Create()
    local root = CreateFrame("Frame", nil, UIParent)
    self.root = root
    root:Hide()
    root:SetSize(WIDTH, HEIGHT)
    root:SetFrameStrata("MEDIUM")
    root:SetMovable(true)
    root:SetClampedToScreen(true)
    root:EnableMouse(true)
    root:RegisterForDrag("LeftButton")
    root:SetScript("OnDragStart", function()
        if self.db.locked or InCombatLockdown() then return end
        self.dragging = true
        root:StartMoving()
    end)
    root:SetScript("OnDragStop", function() self:FinishDrag() end)
    self.plaque = ns.Plaque.New(root, { border = 0.36, smoke = 0.25, wrap = 0.18, keep = true })
    self.plaque.frame:SetAllPoints(root)
    self.plaque.frame:SetFrameLevel(root:GetFrameLevel())

    local function secure(...)
        local button = CreateFrame("Button", nil, root, ...)
        button:SetFrameLevel(root:GetFrameLevel() + 5)
        button:RegisterForClicks("AnyUp")
        return button
    end
    for i = 1, MARKS do
        local button = secure("SecureActionButtonTemplate")
        button:SetSize(MARK, MARK)
        button:SetPoint("CENTER", root, "TOP", (i - (MARKS + 1) / 2) * STEP, -14 - MARK / 2)
        button:SetAttribute("type", "raidtarget")
        button:SetAttribute("action", "toggle")
        button:SetAttribute("marker", i)
        button:SetAttribute("unit", "target")
        local picture = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. i
        button:SetNormalTexture(picture)
        button:SetHighlightTexture(picture, "ADD")
        tip(button, command("RAID_TARGET_" .. i, "?"), L.raidMarkTip)
    end
    self.buttons = {}
    for i = 1, 4 do
        local button = secure(i == 4 and "UIPanelButtonTemplate" or "SecureActionButtonTemplate, UIPanelButtonTemplate")
        button:SetSize(WIDE, HIGH)
        button:SetPoint("TOPLEFT", 14 + (i - 1) % 2 * (WIDE + GAP), -14 - MARK - 9 - math.floor((i - 1) / 2) * (HIGH + GAP))
        self.buttons[i] = button
    end
    local ready, pull, clear, check = unpack(self.buttons)
    ready:SetText(L.raidReady)
    ready:SetAttribute("type", "macro")
    ready:SetAttribute("macrotext", command("SLASH_READYCHECK1", "/readycheck"))
    pull:SetAttribute("type", "macro")
    tip(pull, function() return L.raidPull:format(self.db.seconds) end, L.raidPullTip)
    clear:SetText(L.raidClear)
    clear:SetAttribute("type", "raidtarget")
    clear:SetAttribute("action", "clear-all")
    check:SetText(L.raidCheck)
    check:SetScript("OnClick", function() ns.RaidCheck:Toggle() end)
end

function Bar:Place()
    local width, height = UIParent:GetSize()
    local w, h = WIDTH * self.scale, HEIGHT * self.scale
    local x, y = ns.TrackerParts.Corner(self.db.place, { x = 0.5 + w / width / 2, y = TOP }, w, h)
    self.root:ClearAllPoints()
    self.root:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / self.scale, -y / self.scale)
    self.box = { x, y, w, h }
    Panel.Settle()
end

function Bar:FinishDrag()
    if not self.dragging then return end
    self.db.place = ns.TrackerParts.Dropped(self) or self.db.place
    self:Place()
end

local function layout()
    local self = Bar
    local shown = self.on and self.theme and (self.example or due()) or false
    if not shown then
        if self.root then
            self:FinishDrag()
            self.root:Hide()
        end
        return
    end
    if not self.root then self:Create() end
    self.root:SetScale(self.scale)
    local pull, countdown = self.buttons[2], command("SLASH_COUNTDOWN1", "/countdown")
    pull:SetText(L.raidPull:format(self.db.seconds))
    pull:SetAttribute("macrotext1", countdown .. " " .. self.db.seconds)
    pull:SetAttribute("macrotext2", countdown .. " 0")
    self.buttons[4]:SetEnabled(ns.RaidCheck.on == true)
    self.plaque:Paint(self.theme, OPTIONS, 1)
    self.plaque:SetShown(true)
    if not self.dragging then self:Place() end
    self.root:Show()
end

local function request() ns:RunOutOfCombat(KEY, function() ns:Try("leaderBar", layout) end) end

function Bar:Example()
    if not self.on then return ns:Report(L.raidOff:format(self.title)) end
    self.example = not self.example
    request()
end

-- The command
function Bar:Toggle()
    if not self.on then return ns:Report(L.raidOff:format(self.title)) end
    if self.example then return self:Example() end
    if not leads() then return ns:Report(L.raidNoLead) end
    self.called = not due()
    request()
end

function Bar:Reset()
    self.db.place = nil
    request()
end

Bar.actions = {
    { title = Bar.title, label = L.questsExample, run = function() Bar:Example() end },
    { title = Bar.title, label = L.reset, run = function() Bar:Reset() end },
}

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then return Bar:FinishDrag() end -- the last moment in which it may move
    if event == "PLAYER_ENTERING_WORLD" or not Panel.Yes(IsInGroup) then Bar.called = nil end
    if Bar.on then request() end
end)
for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PARTY_LEADER_CHANGED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED" }) do
    pcall(events.RegisterEvent, events, event)
end

function Bar:OnInitialize(saved) self.db, self.scale = saved, saved.scale end
function Bar:SetScale(scale)
    self.scale = scale
    request()
end
function Bar:SetEnabled(on)
    self.on = on and true or false
    if not self.on then self.example = nil end
    request()
end
function Bar:ApplyTheme(theme)
    self.theme = theme
    request()
end

ns.Components:Register(Bar)
